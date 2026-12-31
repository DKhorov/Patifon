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

import Foundation

struct TrackPlayStat: Codable, Identifiable, Sendable {
    var id: String { trackID }
    let trackID: String
    var title: String
    var artist: String
    var artistID: String?
    var coverURLString: String?
    var playCount: Int
    var listenedSeconds: Double
    var lastPlayedAt: Date
}

struct ArtistPlayStat: Codable, Identifiable, Sendable {
    var id: String { key }
    let key: String
    var name: String
    var artistID: String?
    var photoURLString: String?
    var playCount: Int
    var listenedSeconds: Double
}

struct PlayHistoryEntry: Codable, Identifiable, Sendable {
    let id: UUID
    let trackID: String
    let title: String
    let artist: String
    let coverURLString: String?
    let playedAt: Date
}

struct DayListeningStat: Identifiable, Sendable {
    var id: String { dateKey }
    let dateKey: String
    let shortLabel: String
    let minutes: Double
    let isToday: Bool
}

private struct PersistedListeningStats: Codable {
    var totalSeconds: Double
    var totalPlays: Int
    var dailySeconds: [String: Double]
    var trackStats: [String: TrackPlayStat]
    var artistStats: [String: ArtistPlayStat]
    var recentHistory: [PlayHistoryEntry]
}

@MainActor
final class ListeningStatsStore: ObservableObject {
    @Published private(set) var totalSeconds: Double = 0
    @Published private(set) var totalPlays: Int = 0
    @Published private(set) var dailySeconds: [String: Double] = [:]
    @Published private(set) var trackStats: [String: TrackPlayStat] = [:]
    @Published private(set) var artistStats: [String: ArtistPlayStat] = [:]
    @Published private(set) var recentHistory: [PlayHistoryEntry] = []

    private var unsavedTicks: Int = 0

    private static var statsFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        let dir = base.appendingPathComponent("Patifon", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("listening_stats.json")
    }

    private static let dayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df
    }()

    private static let weekdayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "EE"
        df.locale = Locale(identifier: "ru_RU")
        return df
    }()

    init() {
        load()
    }

    func recordTrackStarted(_ track: YandexTrack, artistPhotoURL: URL? = nil) {
        let now = Date()
        totalPlays += 1

        let tid = track.idString
        let primaryArtist = track.artists?.first
        let artistName = primaryArtist?.name ?? track.artistsText
        let artistKey = primaryArtist?.idString ?? artistName.lowercased()
        let artistPhoto = (artistPhotoURL ?? primaryArtist?.photoURL(size: "400x400"))?.absoluteString

        if var existing = trackStats[tid] {
            existing.playCount += 1
            existing.lastPlayedAt = now
            if existing.coverURLString == nil {
                existing.coverURLString = track.coverURL(size: "200x200")?.absoluteString
            }
            trackStats[tid] = existing
        } else {
            trackStats[tid] = TrackPlayStat(
                trackID: tid,
                title: track.title,
                artist: track.artistsText,
                artistID: primaryArtist?.idString,
                coverURLString: track.coverURL(size: "200x200")?.absoluteString,
                playCount: 1,
                listenedSeconds: 0,
                lastPlayedAt: now
            )
        }

        if var existingArtist = artistStats[artistKey] {
            existingArtist.playCount += 1
            if let artistPhoto { existingArtist.photoURLString = artistPhoto }
            artistStats[artistKey] = existingArtist
        } else {
            artistStats[artistKey] = ArtistPlayStat(
                key: artistKey,
                name: artistName,
                artistID: primaryArtist?.idString,
                photoURLString: artistPhoto,
                playCount: 1,
                listenedSeconds: 0
            )
        }

        recentHistory.insert(
            PlayHistoryEntry(
                id: UUID(),
                trackID: tid,
                title: track.title,
                artist: track.artistsText,
                coverURLString: track.coverURL(size: "100x100")?.absoluteString,
                playedAt: now
            ),
            at: 0
        )
        if recentHistory.count > 60 {
            recentHistory = Array(recentHistory.prefix(60))
        }

        save()
    }

    func recordListeningTick(track: YandexTrack, deltaSeconds: Double) {
        guard deltaSeconds > 0 && deltaSeconds < 5 else { return }
        let todayKey = Self.dayFormatter.string(from: Date())
        totalSeconds += deltaSeconds
        dailySeconds[todayKey, default: 0] += deltaSeconds

        let tid = track.idString
        if var ts = trackStats[tid] {
            ts.listenedSeconds += deltaSeconds
            trackStats[tid] = ts
        }

        let primaryArtist = track.artists?.first
        let artistName = primaryArtist?.name ?? track.artistsText
        let artistKey = primaryArtist?.idString ?? artistName.lowercased()
        if var aStat = artistStats[artistKey] {
            aStat.listenedSeconds += deltaSeconds
            artistStats[artistKey] = aStat
        }

        unsavedTicks += 1
        if unsavedTicks >= 10 {
            unsavedTicks = 0
            save()
        }
    }

    func flush() {
        unsavedTicks = 0
        save()
    }

    func resetStats() {
        totalSeconds = 0
        totalPlays = 0
        dailySeconds = [:]
        trackStats = [:]
        artistStats = [:]
        recentHistory = []
        save()
    }

    var todaySeconds: Double {
        let key = Self.dayFormatter.string(from: Date())
        return dailySeconds[key] ?? 0
    }

    var last7Days: [DayListeningStat] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<7).reversed().map { offset in
            let date = cal.date(byAdding: .day, value: -offset, to: today) ?? today
            let key = Self.dayFormatter.string(from: date)
            let secs = dailySeconds[key] ?? 0
            let label = Self.weekdayFormatter.string(from: date).capitalized
            return DayListeningStat(
                dateKey: key,
                shortLabel: label,
                minutes: secs / 60.0,
                isToday: offset == 0
            )
        }
    }

    var weekSeconds: Double {
        last7Days.reduce(0) { $0 + $1.minutes * 60.0 }
    }

    var uniqueTracksCount: Int { trackStats.count }
    var uniqueArtistsCount: Int { artistStats.count }

    var topTracks: [TrackPlayStat] {
        trackStats.values.sorted {
            if $0.playCount != $1.playCount { return $0.playCount > $1.playCount }
            return $0.listenedSeconds > $1.listenedSeconds
        }
    }

    var topArtists: [ArtistPlayStat] {
        artistStats.values.sorted {
            if $0.listenedSeconds != $1.listenedSeconds { return $0.listenedSeconds > $1.listenedSeconds }
            return $0.playCount > $1.playCount
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: Self.statsFileURL),
              let decoded = try? JSONDecoder().decode(PersistedListeningStats.self, from: data)
        else { return }
        totalSeconds = decoded.totalSeconds
        totalPlays = decoded.totalPlays
        dailySeconds = decoded.dailySeconds
        trackStats = decoded.trackStats
        artistStats = decoded.artistStats
        recentHistory = decoded.recentHistory
    }

    private func save() {
        let payload = PersistedListeningStats(
            totalSeconds: totalSeconds,
            totalPlays: totalPlays,
            dailySeconds: dailySeconds,
            trackStats: trackStats,
            artistStats: artistStats,
            recentHistory: recentHistory
        )
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: Self.statsFileURL, options: [.atomic])
        }
    }
}
