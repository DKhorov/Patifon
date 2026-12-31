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

struct YandexAPIResponse<T: Decodable & Sendable>: Decodable, Sendable {
    let result: T?
    let error: YandexAPIErrorBody?
}

struct YandexAPIErrorBody: Decodable, Sendable {
    let name: String?
    let message: String?
}

struct AccountStatusResult: Decodable, Sendable {
    let account: YandexAccount?
    let plus: YandexPlusInfo?
    let subscription: YandexSubscriptionInfo?
    let defaultEmail: String?
}

struct YandexAccount: Decodable, Sendable {
    let uid: Int
    let login: String?
    let fullName: String?
    let displayName: String?
    let firstName: String?
    let secondName: String?
    let defaultEmail: String?
    let registeredAt: String?

    var bestDisplayName: String {
        if let displayName, !displayName.isEmpty { return displayName }
        if let fullName, !fullName.isEmpty { return fullName }
        let combined = [firstName, secondName].compactMap { $0 }.joined(separator: " ")
        if !combined.isEmpty { return combined }
        return login ?? "ID \(uid)"
    }
}

struct YandexPlusInfo: Decodable, Sendable {
    let hasPlus: Bool?
    let isTutorialCompleted: Bool?
}

struct YandexSubscriptionInfo: Decodable, Sendable {
    let autoRenewable: [YandexAutoRenewable]?
    let nonAutoRenewableRemainder: YandexSubscriptionRemainder?
    let hadAnySubscription: Bool?
}

struct YandexAutoRenewable: Decodable, Sendable {
    let expires: String?
    let finished: Bool?
    let vendor: String?
}

struct YandexSubscriptionRemainder: Decodable, Sendable {
    let days: Int?
}

struct YandexPassportInfo: Decodable, Sendable {
    let defaultAvatarId: String?
    let isAvatarEmpty: Bool?
    let defaultEmail: String?

    enum CodingKeys: String, CodingKey {
        case defaultAvatarId = "default_avatar_id"
        case isAvatarEmpty = "is_avatar_empty"
        case defaultEmail = "default_email"
    }
}

struct UserProfile: Codable, Sendable, Equatable {
    let uid: Int
    let login: String
    let displayName: String
    let email: String?
    let hasPlus: Bool
    let avatarURLString: String?
    let plusExpiresAt: String?

    var avatarURL: URL? {
        guard let avatarURLString, !avatarURLString.isEmpty else { return nil }
        return URL(string: avatarURLString)
    }

    init(
        uid: Int,
        login: String,
        displayName: String,
        email: String?,
        hasPlus: Bool,
        avatarURLString: String? = nil,
        plusExpiresAt: String? = nil
    ) {
        self.uid = uid
        self.login = login
        self.displayName = displayName
        self.email = email
        self.hasPlus = hasPlus
        self.avatarURLString = avatarURLString
        self.plusExpiresAt = plusExpiresAt
    }
}

struct YandexArtistCover: Decodable, Sendable, Hashable {
    let uri: String?
    let prefix: String?
}

struct YandexArtistCounts: Decodable, Sendable, Hashable {
    let tracks: Int?
    let directAlbums: Int?
    let alsoAlbums: Int?
}

struct YandexArtist: Decodable, Sendable, Identifiable, Hashable {
    let id: FlexibleID
    let name: String
    let cover: YandexArtistCover?
    let ogImage: String?
    let genres: [String]?
    let counts: YandexArtistCounts?

    var idString: String { id.rawValue }

    func photoURL(size: String = "400x400") -> URL? {
        YandexURLNormalizer.secureImageURL(from: cover?.uri ?? ogImage, size: size)
    }
}

struct YandexAlbumLabel: Decodable, Sendable, Hashable {
    let name: String?
}

struct YandexAlbum: Decodable, Sendable, Identifiable, Hashable {
    let id: FlexibleID
    let title: String?
    let coverUri: String?
    let ogImage: String?
    let year: Int?
    let releaseDate: String?
    let genre: String?
    let trackCount: Int?
    let contentWarning: String?
    let type: String?
    let artists: [YandexArtist]?
    let labels: [YandexAlbumLabel]?

    var idString: String { id.rawValue }

    var artistsText: String {
        let names = (artists ?? []).map(\.name).filter { !$0.isEmpty }
        return names.joined(separator: ", ")
    }

    var typeDisplay: String {
        switch type?.lowercased() {
        case "single": return "Сингл"
        case "compilation": return "Сборник"
        case "podcast": return "Подкаст"
        default: return "Альбом"
        }
    }

    func coverURL(size: String = "400x400") -> URL? {
        YandexURLNormalizer.secureImageURL(from: coverUri ?? ogImage, size: size)
    }
}

struct YandexMajorLabel: Decodable, Sendable, Hashable {
    let name: String?
}

struct YandexTrack: Decodable, Sendable, Identifiable, Hashable {
    let id: FlexibleID
    let title: String
    let version: String?
    let artists: [YandexArtist]?
    let albums: [YandexAlbum]?
    let durationMs: Int?
    let coverUri: String?
    let ogImage: String?
    let available: Bool?
    let contentWarning: String?
    let lyricsAvailable: Bool?
    let major: YandexMajorLabel?

    var idString: String { id.rawValue }

    var fullTitle: String {
        if let version, !version.isEmpty, !title.localizedCaseInsensitiveContains(version) {
            return "\(title) (\(version))"
        }
        return title
    }

    var isExplicit: Bool {
        contentWarning?.lowercased() == "explicit"
    }

    var genre: String? {
        albums?.first?.genre
    }

    var releaseYear: Int? {
        albums?.first?.year
    }

    var recordLabel: String? {
        albums?.first?.labels?.first?.name ?? major?.name
    }

    var numericTrackID: String {
        idString.split(separator: ":").first.map(String.init) ?? idString
    }

    var primaryAlbumID: String? {
        if let alb = albums?.first?.id.rawValue, !alb.isEmpty {
            return alb
        }
        let parts = idString.split(separator: ":")
        return parts.count >= 2 ? String(parts[1]) : nil
    }

    var artistsText: String {
        let names = (artists ?? []).map(\.name).filter { !$0.isEmpty }
        return names.isEmpty ? "Неизвестный артист" : names.joined(separator: ", ")
    }

    var albumTitle: String {
        albums?.first?.title ?? ""
    }

    var durationSeconds: Double {
        Double(durationMs ?? 0) / 1000.0
    }

    var formattedDuration: String {
        let total = max(0, (durationMs ?? 0) / 1000)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    func coverURL(size: String = "400x400") -> URL? {
        YandexURLNormalizer.secureImageURL(from: coverUri ?? albums?.first?.coverUri ?? ogImage, size: size)
    }
}

struct ArtistBriefInfoResult: Decodable, Sendable {
    let artist: YandexArtist?
    let albums: [YandexAlbum]?
    let alsoAlbums: [YandexAlbum]?
    let lastReleases: [YandexAlbum]?
    let popularTracks: [YandexTrack]?
    let similarArtists: [YandexArtist]?
    let allCovers: [YandexArtistCover]?
}

struct AlbumWithTracksResult: Decodable, Sendable {
    let id: FlexibleID
    let title: String?
    let year: Int?
    let genre: String?
    let coverUri: String?
    let artists: [YandexArtist]?
    let volumes: [[YandexTrack]]?

    var allTracks: [YandexTrack] {
        (volumes ?? []).flatMap { $0 }
    }
}

struct SearchResultPayload: Decodable, Sendable {
    let tracks: SearchTracksContainer?
    let artists: SearchArtistsContainer?
}

struct SearchTracksContainer: Decodable, Sendable {
    let total: Int?
    let results: [YandexTrack]?
}

struct SearchArtistsContainer: Decodable, Sendable {
    let total: Int?
    let results: [YandexArtist]?
}

struct LikesLibraryResult: Decodable, Sendable {
    let library: LikesLibraryContainer?
}

struct LikesLibraryContainer: Decodable, Sendable {
    let uid: Int?
    let revision: Int?
    let tracks: [TrackShortRef]?
}

struct TrackShortRef: Decodable, Sendable {
    let id: FlexibleID
    let albumId: FlexibleID?
}

struct YandexPlaylistCover: Decodable, Sendable, Hashable {
    let uri: String?
    let itemsUri: [String]?

    func coverURL(size: String = "200x200") -> URL? {
        YandexURLNormalizer.secureImageURL(from: uri ?? itemsUri?.first, size: size)
    }
}

struct YandexPlaylist: Decodable, Sendable, Identifiable, Hashable {
    let uid: Int
    let kind: Int
    let title: String
    let trackCount: Int?
    let revision: Int?
    let visibility: String?
    let cover: YandexPlaylistCover?

    var id: String { "\(uid):\(kind)" }
}

struct PlaylistDetailResult: Decodable, Sendable {
    let uid: Int
    let kind: Int
    let title: String
    let revision: Int?
    let visibility: String?
    let tracks: [PlaylistTrackItem]?
}

struct PlaylistTrackItem: Decodable, Sendable {
    let id: FlexibleID?
    let track: YandexTrack?
}

struct LandingChartResult: Decodable, Sendable {
    let chart: PlaylistDetailResult?
}

struct TrackLyricsAPIResult: Decodable, Sendable {
    let downloadUrl: String?
    let lyricId: Int?
    let writers: [String]?
}

struct LyricLine: Identifiable, Sendable, Hashable {
    let id: Int
    let timestamp: Double?
    let text: String
}

struct TrackLyricsData: Sendable {
    let lines: [LyricLine]
    let isSynced: Bool
    let writers: [String]
}

struct YandexDownloadInfo: Decodable, Sendable {
    let codec: String
    let bitrateInKbps: Int
    let downloadInfoUrl: String
    let direct: Bool?
}

struct GetFileInfoResponse: Decodable, Sendable {
    let downloadInfo: GetFileInfoEntry?
}

struct GetFileInfoEntry: Decodable, Sendable {
    let quality: String?
    let codec: String?
    let bitrate: Int?
    let url: String?
    let urls: [String]?
}

struct ResolvedAudioStream: Sendable {
    let url: URL
    let codec: String
    let bitrateKbps: Int?
    let isLossless: Bool

    var fileExtension: String {
        let c = codec.lowercased()
        if c.contains("flac") { return "flac" }
        if c.contains("aac") { return "m4a" }
        return "mp3"
    }

    var qualityBadge: String {
        if isLossless || codec.lowercased().contains("flac") {
            return "LOSSLESS · FLAC"
        }
        if let br = bitrateKbps, br > 0 {
            return "\(codec.uppercased()) · \(br) кбит/с"
        }
        return codec.uppercased()
    }
}

enum YandexURLNormalizer {
    static func secureImageURL(from raw: String?, size: String) -> URL? {
        guard let raw, !raw.isEmpty else { return nil }
        let normalized = raw.replacingOccurrences(of: "%%", with: size)
        if normalized.hasPrefix("https://") {
            return URL(string: normalized)
        }
        if normalized.hasPrefix("http://") {
            return URL(string: "https://" + normalized.dropFirst("http://".count))
        }
        return URL(string: "https://\(normalized)")
    }
}

struct FlexibleID: Decodable, Sendable, Hashable, CustomStringConvertible {
    let rawValue: String

    var description: String { rawValue }

    init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let str = try? container.decode(String.self) {
            self.rawValue = str
        } else if let intVal = try? container.decode(Int.self) {
            self.rawValue = String(intVal)
        } else {
            throw DecodingError.typeMismatch(
                String.self,
                DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "Expected String or Int for FlexibleID"
                )
            )
        }
    }
}
