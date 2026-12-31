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

import SwiftUI

struct FullPlayerView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @EnvironmentObject private var routeMonitor: AudioRouteMonitor
    @ObservedObject var player: AudioPlayerManager
    let api: YandexMusicAPI?
    let playlists: [YandexPlaylist]
    let isLiked: Bool
    let onToggleLike: () -> Void
    let onAddToPlaylist: (YandexTrack, YandexPlaylist) -> Void
    let onCreatePlaylistWithTrack: (YandexTrack) -> Void
    let onOpenArtist: (ArtistNavRef) -> Void
    let onClose: () -> Void

    enum SidePanel {
        case none
        case lyrics
        case queue
    }

    @State private var sidePanel: SidePanel = .lyrics
    @State private var lyricsData: TrackLyricsData?
    @State private var isLoadingLyrics: Bool = false
    @State private var loadedLyricsTrackID: String?
    @State private var isDraggingScrubber: Bool = false
    @State private var dragScrubTime: Double = 0

    private var hasLyrics: Bool {
        if let lyricsData, !lyricsData.lines.isEmpty { return true }
        return false
    }

    private var shouldShowSidePanel: Bool {
        switch sidePanel {
        case .queue:
            return true
        case .lyrics:
            return hasLyrics
        case .none:
            return false
        }
    }

    var body: some View {
        ZStack {

            ambientBackdrop

            VStack(spacing: 0) {
                topChromeBar

                Spacer(minLength: 8)

                HStack(alignment: .center, spacing: shouldShowSidePanel ? 56 : 0) {
                    Spacer(minLength: 0)

                    playerColumn
                        .frame(width: shouldShowSidePanel ? 320 : 360)

                    if shouldShowSidePanel {
                        sidePanelView
                            .frame(maxWidth: 490, maxHeight: 540)
                            .transition(.opacity.combined(with: .move(edge: .trailing)))
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 40)
                .animation(.spring(response: 0.42, dampingFraction: 0.86), value: shouldShowSidePanel)
                .animation(.spring(response: 0.42, dampingFraction: 0.86), value: sidePanel)

                Spacer(minLength: 8)

                bottomChromeBar
            }
        }
        .preferredColorScheme(.dark)
        .task(id: player.currentTrack?.idString) {
            await loadLyricsForCurrentTrack()
        }
        .onKeyPress(.escape) {
            onClose()
            return .handled
        }
    }

    private var ambientBackdrop: some View {
        GeometryReader { geo in
            ZStack {
                Color.black

                if let url = player.currentTrack?.coverURL(size: "400x400") {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width * 1.4, height: geo.size.height * 1.4)
                            .blur(radius: 100)
                            .saturation(1.45)
                            .brightness(-0.16)
                    } placeholder: {
                        fallbackGradient
                    }
                } else {
                    fallbackGradient
                }

                LinearGradient(
                    colors: [
                        .black.opacity(0.32),
                        .black.opacity(0.24),
                        .black.opacity(0.48),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .ignoresSafeArea()
    }

    private var fallbackGradient: some View {
        RadialGradient(
            colors: [theme.accentColor.opacity(0.42), theme.backgroundPreset.glowSecondary.opacity(0.22), .black],
            center: .center,
            startRadius: 30,
            endRadius: 560
        )
    }

    private var topChromeBar: some View {
        HStack(spacing: 14) {
            PatifonWindowButtons(onOpenFullPlayer: onClose)

            HStack(spacing: 10) {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.88))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .help("Закрыть полноэкранный плеер (Esc)")

                Button(action: onClose) {
                    Image(systemName: "rectangle.inset.bottomright.filled")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.88))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .help("Свернуть в мини-плеер")
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(.white.opacity(0.14), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.18), lineWidth: 0.8))

            Spacer()

            HStack(spacing: 8) {
                Image(systemName: player.volume == 0 ? "speaker.slash.fill" : "speaker.wave.1.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))

                Slider(value: $player.volume, in: 0...1)
                    .controlSize(.small)
                    .tint(.white)
                    .frame(width: 105)

                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(.white.opacity(0.14), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.18), lineWidth: 0.8))
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
    }

    private var bottomChromeBar: some View {
        HStack {
            Spacer()

            HStack(spacing: 4) {
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        sidePanel = (sidePanel == .lyrics) ? .none : .lyrics
                    }
                } label: {
                    Image(systemName: "quote.bubble.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(
                            (sidePanel == .lyrics && hasLyrics)
                                ? .black
                                : (hasLyrics ? .white.opacity(0.85) : .white.opacity(0.32))
                        )
                        .frame(width: 30, height: 26)
                        .background(
                            Capsule()
                                .fill((sidePanel == .lyrics && hasLyrics) ? Color.white.opacity(0.92) : .clear)
                        )
                }
                .buttonStyle(.plain)
                .disabled(!hasLyrics)
                .help(hasLyrics ? "Текст песни" : "Текст песни недоступен")

                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        sidePanel = (sidePanel == .queue) ? .none : .queue
                    }
                } label: {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(sidePanel == .queue ? .black : .white.opacity(0.85))
                        .frame(width: 30, height: 26)
                        .background(
                            Capsule()
                                .fill(sidePanel == .queue ? Color.white.opacity(0.92) : .clear)
                        )
                }
                .buttonStyle(.plain)
                .help("Очередь воспроизведения")
            }
            .padding(3)
            .background(.white.opacity(0.14), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.18), lineWidth: 0.8))
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
    }

    private var playerColumn: some View {
        let artSize: CGFloat = shouldShowSidePanel ? 316 : 356

        return VStack(spacing: 18) {

            Group {
                if let url = player.currentTrack?.coverURL(size: "600x600") {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        artworkPlaceholder
                    }
                } else {
                    artworkPlaceholder
                }
            }
            .frame(width: artSize, height: artSize)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(.white.opacity(0.12), lineWidth: 0.8)
            )
            .shadow(
                color: .black.opacity(player.isPlaying ? 0.50 : 0.28),
                radius: player.isPlaying ? 30 : 14,
                x: 0,
                y: player.isPlaying ? 18 : 8
            )
            .scaleEffect(player.isPlaying ? 1.0 : 0.90)
            .animation(.spring(response: 0.45, dampingFraction: 0.74), value: player.isPlaying)

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(player.currentTrack?.title ?? "Ничего не играет")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    if let track = player.currentTrack, let primaryArtist = track.artists?.first {
                        HStack(spacing: 4) {
                            Button {
                                onOpenArtist(
                                    ArtistNavRef(
                                        id: primaryArtist.idString,
                                        name: primaryArtist.name,
                                        fallbackPhotoURL: primaryArtist.photoURL(size: "400x400")
                                    )
                                )
                            } label: {
                                Text(track.artistsText)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.76))
                                    .underline(false)
                                    .lineLimit(1)
                            }
                            .buttonStyle(.plain)
                            .onHover { hovering in
                                if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
                            }
                            .help("Открыть страницу исполнителя")

                            if !track.albumTitle.isEmpty && track.albumTitle != track.title {
                                Text("— \(track.albumTitle)")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.55))
                                    .lineLimit(1)
                            }
                        }
                    } else {
                        Text(player.currentTrack?.artistsText ?? "Выберите трек")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.68))
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 6)

                Button(action: onToggleLike) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isLiked ? theme.accentColor : .white.opacity(0.85))
                        .frame(width: 28, height: 28)
                        .background(.white.opacity(0.15), in: Circle())
                }
                .buttonStyle(.plain)
                .help(isLiked ? "Убрать из «Любимых»" : "Добавить в «Любимые»")

                if let current = player.currentTrack {
                    Menu {
                        Button("Включить следующим") {
                            player.playNext(current)
                        }
                        Button("Добавить в очередь") {
                            player.addToQueue(current)
                        }
                        Divider()
                        Menu("Добавить в плейлист") {
                            Button("Новый плейлист…") {
                                onCreatePlaylistWithTrack(current)
                            }
                            if !playlists.isEmpty { Divider() }
                            ForEach(playlists) { pl in
                                Button(pl.title) {
                                    onAddToPlaylist(current, pl)
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white.opacity(0.85))
                            .frame(width: 28, height: 28)
                            .background(.white.opacity(0.15), in: Circle())
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .frame(width: 28, height: 28)
                }
            }

            VStack(spacing: 6) {
                appleMusicScrubber

                HStack {
                    Text(formatTime(isDraggingScrubber ? dragScrubTime : player.currentTime))
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.62))

                    Spacer()

                    HStack(spacing: 5) {
                        if player.isPlayingLossless || theme.isLosslessEnabled {
                            HStack(spacing: 3) {
                                Image(systemName: "waveform")
                                    .font(.system(size: 8.5, weight: .bold))
                                Text(player.isPlayingLossless ? "Lossless" : player.activeQualityLabel)
                                    .font(.system(size: 9.5, weight: .bold))
                            }
                            .foregroundStyle(.white.opacity(0.88))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        }

                        let isSystemSpatial = routeMonitor.isAirPodsConnected && theme.systemSpatialOnAirPods
                        if isSystemSpatial || theme.spatialAudioMode == .dolbyAtmos {
                            DolbyAtmosLogoView(height: 10.5, color: .white.opacity(0.92))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3.5)
                                .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        } else if let spatial = theme.spatialAudioMode.shortBadge {
                            Text(spatial)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(.white.opacity(0.88))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                        }
                    }

                    Spacer()

                    let remaining = max(0, player.duration - (isDraggingScrubber ? dragScrubTime : player.currentTime))
                    Text("-\(formatTime(remaining))")
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.62))
                }
            }

            HStack {
                Button { player.isShuffled.toggle() } label: {
                    Image(systemName: "shuffle")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(player.isShuffled ? theme.accentColor : .white.opacity(0.62))
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 28) {
                    Button { player.previousTrack() } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)

                    Button { player.togglePlayPause() } label: {
                        if player.isLoadingTrack {
                            ProgressView()
                                .controlSize(.regular)
                                .tint(.white)
                                .frame(width: 36, height: 36)
                        } else {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 32, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                        }
                    }
                    .buttonStyle(.plain)

                    Button { player.nextTrack() } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                Button { player.isRepeatOne.toggle() } label: {
                    Image(systemName: player.isRepeatOne ? "repeat.1" : "repeat")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(player.isRepeatOne ? theme.accentColor : .white.opacity(0.62))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }
    }

    private var artworkPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.white.opacity(0.10))
            PatifonLogoMark(color: .white.opacity(0.35), size: 84)
        }
    }

    private var appleMusicScrubber: some View {
        GeometryReader { geo in
            let current = isDraggingScrubber ? dragScrubTime : player.currentTime
            let fraction = player.duration > 0 ? min(1, max(0, current / player.duration)) : 0

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.24))
                    .frame(height: isDraggingScrubber ? 7 : 3.5)

                Capsule()
                    .fill(.white.opacity(0.92))
                    .frame(width: max(4, geo.size.width * fraction), height: isDraggingScrubber ? 7 : 3.5)
            }
            .frame(maxHeight: .infinity, alignment: .center)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isDraggingScrubber = true
                        let pct = min(1, max(0, value.location.x / max(1, geo.size.width)))
                        dragScrubTime = pct * max(player.duration, 1)
                    }
                    .onEnded { value in
                        let pct = min(1, max(0, value.location.x / max(1, geo.size.width)))
                        let target = pct * max(player.duration, 1)
                        player.seek(to: target)
                        isDraggingScrubber = false
                    }
            )
            .animation(.easeOut(duration: 0.14), value: isDraggingScrubber)
        }
        .frame(height: 14)
    }

    @ViewBuilder
    private var sidePanelView: some View {
        switch sidePanel {
        case .lyrics:
            lyricsPanel
        case .queue:
            queuePanel
        case .none:
            EmptyView()
        }
    }

    private var lyricsPanel: some View {
        Group {
            if let lyricsData, !lyricsData.lines.isEmpty {
                let activeLineID = currentActiveLyricID(in: lyricsData)

                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 26) {
                            ForEach(lyricsData.lines) { line in
                                let distance = activeLineID.map { abs(line.id - $0) } ?? 0
                                let isActive = !lyricsData.isSynced || distance == 0
                                let blurAmount: CGFloat = {
                                    if !lyricsData.isSynced || distance == 0 { return 0 }
                                    if distance == 1 { return 1.1 }
                                    return 2.4
                                }()

                                Button {
                                    if let ts = line.timestamp {
                                        player.seek(to: ts)
                                    }
                                } label: {
                                    Text(line.text)
                                        .font(.system(size: isActive ? 31 : 29, weight: .bold))
                                        .foregroundStyle(
                                            isActive
                                                ? .white
                                                : .white.opacity(distance == 1 ? 0.56 : 0.34)
                                        )
                                        .multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .blur(radius: blurAmount)
                                        .animation(.easeInOut(duration: 0.28), value: activeLineID)
                                }
                                .buttonStyle(.plain)
                                .id(line.id)
                            }

                            if !lyricsData.writers.isEmpty {
                                Text("Авторы: \(lyricsData.writers.joined(separator: ", "))")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.4))
                                    .padding(.top, 16)
                            }
                        }
                        .padding(.vertical, 80)
                        .padding(.horizontal, 8)
                    }
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: .white, location: 0.14),
                                .init(color: .white, location: 0.86),
                                .init(color: .clear, location: 1.0),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .onChange(of: activeLineID) { _, newID in
                        guard let newID else { return }
                        withAnimation(.easeInOut(duration: 0.42)) {
                            proxy.scrollTo(newID, anchor: .center)
                        }
                    }
                }
            }
        }
    }

    private var queuePanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Далее в очереди")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                if player.queue.count > 1 {
                    Button("Очистить") {
                        player.clearUpcomingQueue()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.12), in: Capsule())
                }
            }

            if player.queue.isEmpty {
                Spacer()
                Text("Очередь пуста")
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 6) {
                        ForEach(Array(player.queue.enumerated()), id: \.offset) { idx, track in
                            let isCurrent = idx == player.currentIndex
                            HStack(spacing: 10) {
                                Button {
                                    player.playQueueIndex(idx)
                                } label: {
                                    HStack(spacing: 10) {
                                        if let url = track.coverURL(size: "100x100") {
                                            AsyncImage(url: url) { image in
                                                image.resizable().scaledToFill()
                                            } placeholder: {
                                                RoundedRectangle(cornerRadius: 6).fill(.white.opacity(0.1))
                                            }
                                            .frame(width: 42, height: 42)
                                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                        } else {
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .fill(.white.opacity(0.1))
                                                .frame(width: 42, height: 42)
                                        }

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(track.title)
                                                .font(.system(size: 13.5, weight: isCurrent ? .bold : .medium))
                                                .foregroundStyle(isCurrent ? theme.accentColor : .white)
                                                .lineLimit(1)
                                            Text(track.artistsText)
                                                .font(.system(size: 12))
                                                .foregroundStyle(.white.opacity(0.62))
                                                .lineLimit(1)
                                        }

                                        Spacer(minLength: 4)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                HStack(spacing: 4) {
                                    Button {
                                        player.moveQueueItem(from: idx, offset: -1)
                                    } label: {
                                        Image(systemName: "chevron.up")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(.white.opacity(idx > 0 ? 0.72 : 0.2))
                                            .frame(width: 22, height: 22)
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(idx == 0)

                                    Button {
                                        player.moveQueueItem(from: idx, offset: 1)
                                    } label: {
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(.white.opacity(idx < player.queue.count - 1 ? 0.72 : 0.2))
                                            .frame(width: 22, height: 22)
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(idx >= player.queue.count - 1)

                                    Button {
                                        player.removeFromQueue(at: idx)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(.white.opacity(0.65))
                                            .frame(width: 22, height: 22)
                                    }
                                    .buttonStyle(.plain)
                                    .help("Удалить из очереди")
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isCurrent ? .white.opacity(0.16) : .white.opacity(0.05))
                            )
                        }
                    }
                }
            }
        }
    }

    private func loadLyricsForCurrentTrack() async {
        guard let track = player.currentTrack, let api else {
            lyricsData = nil
            return
        }
        if loadedLyricsTrackID == track.idString { return }
        loadedLyricsTrackID = track.idString
        isLoadingLyrics = true
        lyricsData = nil
        defer { isLoadingLyrics = false }
        lyricsData = try? await api.fetchTrackLyrics(trackId: track.idString)
    }

    private func currentActiveLyricID(in data: TrackLyricsData) -> Int? {
        guard data.isSynced else { return nil }
        let now = player.currentTime + 0.15
        var active: Int? = data.lines.first?.id
        for line in data.lines {
            if let ts = line.timestamp, ts <= now {
                active = line.id
            }
        }
        return active
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
