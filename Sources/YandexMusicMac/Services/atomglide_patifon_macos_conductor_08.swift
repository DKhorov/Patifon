/*
ATOMGLIDE LABS · PRODUCT TECHNICAL PASSPORT

Product Name:    AtomGlide Patifon
Product Build:   940384HJ32
Product ID:      2312388
Product Version: 1.0.0.0
Product Type:    Software for macOS
IOP:             3485-23472-23244
Product Company: AtomGlide Labs
Product Author:  Dmitry Khorov
Product Date:    01.01.2027
*/

import AppKit
import AVFoundation
import Combine
import Foundation
import MediaPlayer

@MainActor
final class AudioPlayerManager: ObservableObject {
    @Published private(set) var currentTrack: YandexTrack?
    @Published private(set) var queue: [YandexTrack] = []
    @Published private(set) var currentIndex: Int = 0
    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var isLoadingTrack: Bool = false
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0
    @Published private(set) var activeQualityLabel: String = "MP3"
    @Published private(set) var isPlayingLossless: Bool = false

    @Published var isShuffled: Bool = false
    @Published var isRepeatOne: Bool = false
    @Published var volume: Float = 0.85 {
        didSet {
            spatialRenderer.setVolume(volume)
            fallbackPlayer.volume = volume
        }
    }
    @Published var playbackError: String?

    var preferLossless: Bool = true
    var spatialMode: SpatialAudioMode = .dolbyAtmos {
        didSet { pushDSPSettings() }
    }
    var isSystemSpatialActive: Bool = false {
        didSet { pushDSPSettings() }
    }
    var eqEnabled: Bool = true {
        didSet { pushDSPSettings() }
    }
    var eqGains: [Float] = EQPreset.flat.gains {
        didSet { pushDSPSettings() }
    }

    private let spatialRenderer = SpatialAudioRenderer()
    private var usingSpatialRenderer: Bool = true
    private var playbackGeneration: Int = 0

    private let fallbackPlayer = AVPlayer()
    private var fallbackTimeObserver: Any?
    private var fallbackEndObserver: NSObjectProtocol?

    private var progressTimer: Timer?
    private var api: YandexMusicAPI?
    private var statsStore: ListeningStatsStore?
    private var loadTask: Task<Void, Never>?
    private var prefetchTask: Task<Void, Never>?
    private var artworkTask: Task<Void, Never>?
    private var cachedArtwork: MPMediaItemArtwork?

    private static var audioCacheDir: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("PatifonAudio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    init() {
        spatialRenderer.setVolume(volume)
        pushDSPSettings()
        setupFallbackTimeObserver()
        setupRemoteCommands()
        startProgressTimer()
    }

    func attachAPI(_ api: YandexMusicAPI?) {
        self.api = api
        if api == nil {
            stop()
        }
    }

    func attachStatsStore(_ store: ListeningStatsStore) {
        self.statsStore = store
    }

    func syncAudioSettings(
        lossless: Bool,
        spatial: SpatialAudioMode,
        systemSpatialActive: Bool? = nil,
        eqEnabled: Bool? = nil,
        eqGains: [Float]? = nil
    ) {
        self.preferLossless = lossless
        if self.spatialMode != spatial {
            self.spatialMode = spatial
        }
        if let systemSpatialActive, self.isSystemSpatialActive != systemSpatialActive {
            self.isSystemSpatialActive = systemSpatialActive
        }
        if let eqEnabled, self.eqEnabled != eqEnabled {
            self.eqEnabled = eqEnabled
        }
        if let eqGains, eqGains.count == 6, self.eqGains != eqGains {
            self.eqGains = eqGains
        }
        pushDSPSettings()
    }

    private func pushDSPSettings() {
        spatialRenderer.updateDSP(
            eqEnabled: eqEnabled,
            eqGains: eqGains,
            spatialMode: spatialMode,
            systemSpatialActive: isSystemSpatialActive
        )
        if let item = fallbackPlayer.currentItem {
            let allowSpatial = isSystemSpatialActive || (spatialMode != .off)
            item.allowedAudioSpatializationFormats = allowSpatial ? .monoStereoAndMultichannel : []
        }
    }

    func play(track: YandexTrack, in list: [YandexTrack]) {
        if let idx = list.firstIndex(of: track) {
            queue = list
            currentIndex = idx
        } else {
            queue = [track]
            currentIndex = 0
        }
        startTrack(track)
    }

    func playQueueIndex(_ index: Int) {
        guard queue.indices.contains(index) else { return }
        currentIndex = index
        startTrack(queue[index])
    }

    func playNext(_ track: YandexTrack) {
        if queue.isEmpty || currentTrack == nil {
            play(track: track, in: [track])
            return
        }
        let insertIdx = min(currentIndex + 1, queue.count)
        queue.insert(track, at: insertIdx)
    }

    func addToQueue(_ track: YandexTrack) {
        if queue.isEmpty || currentTrack == nil {
            play(track: track, in: [track])
            return
        }
        queue.append(track)
    }

    func removeFromQueue(at index: Int) {
        guard queue.indices.contains(index) else { return }
        if index == currentIndex {
            queue.remove(at: index)
            if queue.isEmpty {
                stop()
            } else {
                let nextIdx = min(index, queue.count - 1)
                currentIndex = nextIdx
                startTrack(queue[nextIdx])
            }
        } else {
            queue.remove(at: index)
            if index < currentIndex {
                currentIndex -= 1
            }
        }
    }

    func moveQueueItem(from index: Int, offset: Int) {
        let target = index + offset
        guard queue.indices.contains(index), queue.indices.contains(target), index != target else { return }
        let item = queue.remove(at: index)
        queue.insert(item, at: target)
        if currentIndex == index {
            currentIndex = target
        } else if index < currentIndex && target >= currentIndex {
            currentIndex -= 1
        } else if index > currentIndex && target <= currentIndex {
            currentIndex += 1
        }
    }

    func clearUpcomingQueue() {
        guard !queue.isEmpty, queue.indices.contains(currentIndex) else { return }
        let current = queue[currentIndex]
        queue = [current]
        currentIndex = 0
    }

    func togglePlayPause() {
        guard currentTrack != nil else { return }
        if usingSpatialRenderer {
            if isPlaying {
                spatialRenderer.pause()
                isPlaying = false
                statsStore?.flush()
            } else {
                spatialRenderer.play()
                isPlaying = true
            }
        } else {
            if isPlaying {
                fallbackPlayer.pause()
                isPlaying = false
                statsStore?.flush()
            } else {
                fallbackPlayer.play()
                isPlaying = true
            }
        }
        updateNowPlayingInfo()
    }

    func nextTrack() {
        guard !queue.isEmpty else { return }
        if isRepeatOne, let currentTrack {
            startTrack(currentTrack)
            return
        }
        if isShuffled && queue.count > 1 {
            var randomIdx = Int.random(in: 0..<queue.count)
            if randomIdx == currentIndex {
                randomIdx = (currentIndex + 1) % queue.count
            }
            currentIndex = randomIdx
            startTrack(queue[randomIdx])
            return
        }
        let nextIndex = (currentIndex + 1) % queue.count
        currentIndex = nextIndex
        startTrack(queue[nextIndex])
    }

    func previousTrack() {
        guard !queue.isEmpty else { return }
        if currentTime > 3.0 {
            seek(to: 0)
            return
        }
        let prevIndex = (currentIndex - 1 + queue.count) % queue.count
        currentIndex = prevIndex
        startTrack(queue[prevIndex])
    }

    func seek(to seconds: Double) {
        let clamped = max(0, min(seconds, max(duration, 1)))
        if usingSpatialRenderer {
            spatialRenderer.seek(to: clamped)
            currentTime = clamped
        } else {
            let cmTime = CMTime(seconds: clamped, preferredTimescale: 600)
            fallbackPlayer.seek(to: cmTime)
            currentTime = clamped
        }
        updateNowPlayingInfo()
    }

    func stop() {
        loadTask?.cancel()
        prefetchTask?.cancel()
        artworkTask?.cancel()
        statsStore?.flush()
        playbackGeneration += 1
        spatialRenderer.stop()
        fallbackPlayer.pause()
        fallbackPlayer.replaceCurrentItem(with: nil)
        currentTrack = nil
        cachedArtwork = nil
        queue = []
        currentIndex = 0
        isPlaying = false
        isLoadingTrack = false
        currentTime = 0
        duration = 0
        playbackError = nil
        MPNowPlayingInfoCenter.default().playbackState = .stopped
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    private func startTrack(_ track: YandexTrack) {
        loadTask?.cancel()
        artworkTask?.cancel()
        playbackGeneration += 1
        let gen = playbackGeneration

        spatialRenderer.stop()
        fallbackPlayer.pause()
        fallbackPlayer.replaceCurrentItem(with: nil)

        playbackError = nil
        currentTrack = track
        cachedArtwork = nil
        currentTime = 0
        duration = track.durationSeconds
        isLoadingTrack = true
        isPlaying = false

        guard let api else {
            isLoadingTrack = false
            playbackError = "Нет активной сессии Яндекс Музыки."
            return
        }

        loadNowPlayingArtwork(for: track)

        let wantLossless = preferLossless

        if let hit = Self.findCachedAudioFile(numericTrackID: track.numericTrackID, preferLossless: wantLossless) {
            self.activeQualityLabel = hit.qualityLabel
            self.isPlayingLossless = hit.isLossless
            self.pushDSPSettings()
            self.spatialRenderer.setVolume(self.volume)
            if let fileDuration = self.spatialRenderer.loadAndPlay(fileURL: hit.url, onEnded: {}) {
                self.usingSpatialRenderer = true
                self.duration = fileDuration
                self.isPlaying = true
                self.isLoadingTrack = false
                self.statsStore?.recordTrackStarted(track)
                self.updateNowPlayingInfo()
                self.prefetchUpcomingTracks()
                return
            }
        }

        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let stream = try await api.resolveAudioStream(trackId: track.idString, preferLossless: wantLossless)
                if Task.isCancelled || self.playbackGeneration != gen { return }

                self.activeQualityLabel = stream.qualityBadge
                self.isPlayingLossless = stream.isLossless

                let cacheName = "\(track.numericTrackID)_\(stream.isLossless ? "lossless" : "std").\(stream.fileExtension)"
                let localURL = Self.audioCacheDir.appendingPathComponent(cacheName)

                if !FileManager.default.fileExists(atPath: localURL.path) {
                    try await api.downloadAudioFile(from: stream.url, to: localURL)
                    if Task.isCancelled || self.playbackGeneration != gen { return }
                    Task.detached(priority: .utility) {
                        Self.trimAudioCacheIfNeeded()
                    }
                }

                self.pushDSPSettings()
                self.spatialRenderer.setVolume(self.volume)

                if let fileDuration = self.spatialRenderer.loadAndPlay(fileURL: localURL, onEnded: {}) {
                    self.usingSpatialRenderer = true
                    self.duration = fileDuration
                    self.isPlaying = true
                    self.isLoadingTrack = false
                    self.statsStore?.recordTrackStarted(track)
                    self.updateNowPlayingInfo()
                    self.prefetchUpcomingTracks()
                } else {
                    self.startFallbackAVPlayer(url: stream.url, track: track)
                    self.prefetchUpcomingTracks()
                }
            } catch {
                if Task.isCancelled || self.playbackGeneration != gen { return }
                self.isLoadingTrack = false
                self.isPlaying = false
                self.playbackError = error.localizedDescription
            }
        }
    }

    private func prefetchUpcomingTracks() {
        prefetchTask?.cancel()
        guard let api, queue.count > 1 else { return }

        var upcoming: [YandexTrack] = []
        for offset in 1...min(2, queue.count - 1) {
            let idx = (currentIndex + offset) % queue.count
            if idx != currentIndex {
                upcoming.append(queue[idx])
            }
        }
        guard !upcoming.isEmpty else { return }

        let wantLossless = preferLossless
        let cacheDir = Self.audioCacheDir

        prefetchTask = Task.detached(priority: .utility) {
            for track in upcoming {
                if Task.isCancelled { return }
                if Self.findCachedAudioFile(numericTrackID: track.numericTrackID, preferLossless: wantLossless) != nil {
                    continue
                }
                do {
                    let stream = try await api.resolveAudioStream(trackId: track.idString, preferLossless: wantLossless)
                    if Task.isCancelled { return }
                    let cacheName = "\(track.numericTrackID)_\(stream.isLossless ? "lossless" : "std").\(stream.fileExtension)"
                    let localURL = cacheDir.appendingPathComponent(cacheName)
                    if !FileManager.default.fileExists(atPath: localURL.path) {
                        try await api.downloadAudioFile(from: stream.url, to: localURL)
                    }
                } catch {
                    continue
                }
            }
            Self.trimAudioCacheIfNeeded()
        }
    }

    nonisolated private static func findCachedAudioFile(
        numericTrackID: String,
        preferLossless: Bool
    ) -> (url: URL, qualityLabel: String, isLossless: Bool)? {
        let fm = FileManager.default
        let base = fm.urls(for: .cachesDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let dir = base.appendingPathComponent("PatifonAudio", isDirectory: true)

        let candidates: [(String, String, Bool)] = preferLossless
            ? [
                ("\(numericTrackID)_lossless.flac", "LOSSLESS · FLAC", true),
                ("\(numericTrackID)_std.mp3", "MP3 · 320 кбит/с", false),
                ("\(numericTrackID)_std.m4a", "AAC", false),
            ]
            : [
                ("\(numericTrackID)_std.mp3", "MP3 · 320 кбит/с", false),
                ("\(numericTrackID)_std.m4a", "AAC", false),
                ("\(numericTrackID)_lossless.flac", "LOSSLESS · FLAC", true),
            ]

        for (fileName, label, isLossless) in candidates {
            let url = dir.appendingPathComponent(fileName)
            if fm.fileExists(atPath: url.path) {
                return (url, label, isLossless)
            }
        }
        return nil
    }

    private func startFallbackAVPlayer(url: URL, track: YandexTrack) {
        usingSpatialRenderer = false
        let ua = (try? PatifonVault.currentConfig().userAgent) ?? "Patifon"
        let asset = AVURLAsset(
            url: url,
            options: ["AVURLAssetHTTPHeaderFieldsKey": ["User-Agent": ua]]
        )
        let item = AVPlayerItem(asset: asset)
        let allowSpatial = isSystemSpatialActive || (spatialMode != .off)
        item.allowedAudioSpatializationFormats = allowSpatial ? .monoStereoAndMultichannel : []
        observeFallbackEnd(item)
        fallbackPlayer.replaceCurrentItem(with: item)
        fallbackPlayer.volume = volume
        fallbackPlayer.play()
        isPlaying = true
        isLoadingTrack = false
        statsStore?.recordTrackStarted(track)
        updateNowPlayingInfo()
    }

    private func startProgressTimer() {
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.usingSpatialRenderer, self.isPlaying, let track = self.currentTrack else { return }
                let polled = self.spatialRenderer.pollPlaybackState()
                if polled.duration > 0 {
                    self.duration = polled.duration
                }
                self.currentTime = polled.currentTime
                self.statsStore?.recordListeningTick(track: track, deltaSeconds: 0.4)
                if polled.didReachEnd {
                    self.nextTrack()
                }
            }
        }
    }

    private func setupFallbackTimeObserver() {
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        fallbackTimeObserver = fallbackPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor [weak self] in
                guard let self, !self.usingSpatialRenderer else { return }
                let secs = time.seconds
                if secs.isFinite && secs >= 0 {
                    self.currentTime = secs
                }
                if let itemDuration = self.fallbackPlayer.currentItem?.duration.seconds,
                   itemDuration.isFinite && itemDuration > 0 {
                    self.duration = itemDuration
                }
                if self.isPlaying, let track = self.currentTrack {
                    self.statsStore?.recordListeningTick(track: track, deltaSeconds: 0.5)
                }
            }
        }
    }

    private func observeFallbackEnd(_ item: AVPlayerItem) {
        if let fallbackEndObserver {
            NotificationCenter.default.removeObserver(fallbackEndObserver)
        }
        fallbackEndObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.nextTrack()
            }
        }
    }

    nonisolated private static func makeNowPlayingArtwork(from data: Data) -> MPMediaItemArtwork? {
        guard let initial = NSImage(data: data) else { return nil }
        let size = initial.size
        guard size.width > 0 && size.height > 0 else { return nil }
        return MPMediaItemArtwork(boundsSize: size) { _ in
            NSImage(data: data) ?? NSImage(size: size)
        }
    }

    nonisolated private static func registerRemoteCommand(
        _ command: MPRemoteCommand,
        handler: @escaping @Sendable (MPRemoteCommandEvent) -> Void
    ) {
        command.addTarget { event in
            handler(event)
            return .success
        }
    }

    private func loadNowPlayingArtwork(for track: YandexTrack) {
        guard let url = track.coverURL(size: "600x600") else { return }
        let targetID = track.idString
        artworkTask = Task { [weak self] in
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  let artwork = Self.makeNowPlayingArtwork(from: data)
            else { return }
            await MainActor.run { [weak self] in
                guard let self, self.currentTrack?.idString == targetID else { return }
                self.cachedArtwork = artwork
                self.updateNowPlayingInfo()
            }
        }
    }

    private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        Self.registerRemoteCommand(center.playCommand) { [weak self] _ in
            Task { @MainActor in
                if let self, !self.isPlaying { self.togglePlayPause() }
            }
        }
        Self.registerRemoteCommand(center.pauseCommand) { [weak self] _ in
            Task { @MainActor in
                if let self, self.isPlaying { self.togglePlayPause() }
            }
        }
        Self.registerRemoteCommand(center.togglePlayPauseCommand) { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
        }
        Self.registerRemoteCommand(center.nextTrackCommand) { [weak self] _ in
            Task { @MainActor in self?.nextTrack() }
        }
        Self.registerRemoteCommand(center.previousTrackCommand) { [weak self] _ in
            Task { @MainActor in self?.previousTrack() }
        }
        Self.registerRemoteCommand(center.changePlaybackPositionCommand) { [weak self] event in
            let pos = (event as? MPChangePlaybackPositionCommandEvent)?.positionTime
            if let pos {
                Task { @MainActor in self?.seek(to: pos) }
            }
        }
    }

    private func updateNowPlayingInfo() {
        guard let track = currentTrack else {
            MPNowPlayingInfoCenter.default().playbackState = .stopped
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.fullTitle,
            MPMediaItemPropertyArtist: track.artistsText,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
        ]
        if !track.albumTitle.isEmpty {
            info[MPMediaItemPropertyAlbumTitle] = track.albumTitle
        }
        if let genre = track.genre, !genre.isEmpty {
            info[MPMediaItemPropertyGenre] = genre.capitalized
        }
        if let trackCount = track.albums?.first?.trackCount {
            info[MPMediaItemPropertyAlbumTrackCount] = trackCount
        }
        if let cachedArtwork {
            info[MPMediaItemPropertyArtwork] = cachedArtwork
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused
    }

    nonisolated private static func trimAudioCacheIfNeeded(maxBytes: Int64 = 220 * 1024 * 1024) {
        let fm = FileManager.default
        let base = fm.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? fm.temporaryDirectory
        let cacheDir = base.appendingPathComponent("PatifonAudio", isDirectory: true)
        guard let urls = try? fm.contentsOfDirectory(
            at: cacheDir,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey],
            options: .skipsHiddenFiles
        ) else { return }

        var entries: [(url: URL, size: Int64, date: Date)] = []
        var total: Int64 = 0
        for url in urls {
            let vals = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
            let sz = Int64(vals?.fileSize ?? 0)
            let dt = vals?.contentModificationDate ?? .distantPast
            entries.append((url, sz, dt))
            total += sz
        }
        guard total > maxBytes else { return }
        for item in entries.sorted(by: { $0.date < $1.date }) {
            try? fm.removeItem(at: item.url)
            total -= item.size
            if total <= maxBytes / 2 { break }
        }
    }
}
