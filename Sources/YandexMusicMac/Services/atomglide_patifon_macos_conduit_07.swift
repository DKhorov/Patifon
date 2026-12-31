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

import CryptoKit
import Foundation

enum YandexAPIError: LocalizedError {
    case unauthorized
    case invalidURL
    case badStatus(Int, String)
    case emptyResult(String)
    case xmlParseFailed

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Токен недействителен или истёк. Войдите в аккаунт заново."
        case .invalidURL:
            return "Некорректный адрес запроса к Яндекс Музыке."
        case let .badStatus(code, message):
            return "Ошибка Яндекс Музыки (\(code)): \(message)"
        case let .emptyResult(detail):
            return detail
        case .xmlParseFailed:
            return "Не удалось разобрать ссылку для воспроизведения трека."
        }
    }
}

actor YandexMusicAPI {
    static var oauthAuthorizeURL: URL {
        (try? PatifonVault.currentConfig().oauthAuthorizeURL)
            ?? URL(string: "https://\(PatifonVault.serverHost)")!
    }

    private struct atomglide_stream_slot {
        let atomglide_stream: ResolvedAudioStream
        let atomglide_expiry: Date
    }

    private var atomglide_bearer_tok: String
    private let atomglide_http_pool: URLSession
    private let atomglide_dl_pool: URLSession
    private var atomglide_stream_cache: [String: atomglide_stream_slot] = [:]

    init(token atomglide_token: String) {
        self.atomglide_bearer_tok = atomglide_token

        let atomglide_cfg = URLSessionConfiguration.default
        atomglide_cfg.timeoutIntervalForRequest = 10
        atomglide_cfg.timeoutIntervalForResource = 45
        atomglide_cfg.httpMaximumConnectionsPerHost = 8
        atomglide_cfg.httpShouldUsePipelining = true
        atomglide_cfg.urlCache = URLCache(
            memoryCapacity: 40 * 1024 * 1024,
            diskCapacity: 150 * 1024 * 1024
        )
        self.atomglide_http_pool = URLSession(configuration: atomglide_cfg)

        let atomglide_dl_cfg = URLSessionConfiguration.default
        atomglide_dl_cfg.timeoutIntervalForRequest = 15
        atomglide_dl_cfg.timeoutIntervalForResource = 120
        atomglide_dl_cfg.httpMaximumConnectionsPerHost = 6
        atomglide_dl_cfg.httpShouldUsePipelining = true
        atomglide_dl_cfg.urlCache = nil
        self.atomglide_dl_pool = URLSession(configuration: atomglide_dl_cfg)
    }

    func updateToken(_ atomglide_new_tok: String) {
        self.atomglide_bearer_tok = atomglide_new_tok
        self.atomglide_stream_cache.removeAll()
    }

    private func makeRequest(
        path atomglide_path: String,
        method atomglide_method: String = "GET",
        queryItems atomglide_q: [URLQueryItem] = [],
        formBody atomglide_body: [String: String]? = nil
    ) throws -> URLRequest {
        let atomglide_cfg = try PatifonVault.currentConfig()
        guard var atomglide_comp = URLComponents(string: atomglide_cfg.apiBase + atomglide_path) else {
            throw YandexAPIError.invalidURL
        }
        if !atomglide_q.isEmpty {
            atomglide_comp.queryItems = atomglide_q
        }
        guard let atomglide_url = atomglide_comp.url else {
            throw YandexAPIError.invalidURL
        }

        var atomglide_req = URLRequest(url: atomglide_url)
        atomglide_req.httpMethod = atomglide_method
        let atomglide_auth_k = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_auth_hdr)
        let atomglide_oauth_p = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_oauth_pfx)
        let atomglide_cli_k = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_client_hdr)
        atomglide_req.setValue("\(atomglide_oauth_p)\(atomglide_bearer_tok)", forHTTPHeaderField: atomglide_auth_k)
        atomglide_req.setValue(atomglide_cfg.clientHeader, forHTTPHeaderField: atomglide_cli_k)
        atomglide_req.setValue(atomglide_cfg.userAgent, forHTTPHeaderField: "User-Agent")
        atomglide_req.setValue("ru", forHTTPHeaderField: "Accept-Language")

        if let atomglide_body {
            atomglide_req.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
            atomglide_req.httpBody = Self.encodeFormBody(atomglide_body)
        }
        return atomglide_req
    }

    static func encodeFormBody(_ formBody: [String: String]) -> Data? {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "+&=")
        let encoded = formBody
            .sorted(by: { $0.key < $1.key })
            .map { key, value in
                let k = key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key
                let v = value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
                return "\(k)=\(v)"
            }
            .joined(separator: "&")
        return encoded.data(using: .utf8)
    }

    private func perform<T: Decodable & Sendable>(_ request: URLRequest, as type: T.Type) async throws -> T {
        let (data, response) = try await atomglide_http_pool.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw YandexAPIError.emptyResult("Некорректный ответ сервера.")
        }

        if http.statusCode == 401 || http.statusCode == 403 {
            throw YandexAPIError.unauthorized
        }

        let decoder = JSONDecoder()
        if !(200...299).contains(http.statusCode) {
            if let envelope = try? decoder.decode(YandexAPIResponse<String>.self, from: data),
               let msg = envelope.error?.message ?? envelope.error?.name {
                throw YandexAPIError.badStatus(http.statusCode, msg)
            }
            let rawText = String(data: data.prefix(200), encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw YandexAPIError.badStatus(http.statusCode, rawText)
        }

        let envelope = try decoder.decode(YandexAPIResponse<T>.self, from: data)
        if let result = envelope.result {
            return result
        }
        let errMessage = envelope.error?.message ?? envelope.error?.name ?? "Пустой ответ от Яндекс Музыки"
        throw YandexAPIError.emptyResult(errMessage)
    }

    func fetchAccountStatus() async throws -> UserProfile {
        let atomglide_ep = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_acc_status)
        let req = try makeRequest(path: atomglide_ep)
        let status = try await perform(req, as: AccountStatusResult.self)
        guard let account = status.account else {
            throw YandexAPIError.unauthorized
        }

        let passport = await fetchPassportAvatarInfo()
        let avatarBase = (try? PatifonVault.currentConfig().avatarBase) ?? ""
        let avatarURLString: String? = {
            guard !avatarBase.isEmpty,
                  let avatarId = passport?.defaultAvatarId,
                  !avatarId.isEmpty,
                  passport?.isAvatarEmpty != true
            else { return nil }
            return "\(avatarBase)\(avatarId)/islands-200"
        }()

        let activeSub = status.subscription?.autoRenewable?.first(where: { $0.finished != true })
            ?? status.subscription?.autoRenewable?.first

        return UserProfile(
            uid: account.uid,
            login: account.login ?? "user\(account.uid)",
            displayName: account.bestDisplayName,
            email: account.defaultEmail ?? status.defaultEmail ?? passport?.defaultEmail,
            hasPlus: status.plus?.hasPlus ?? false,
            avatarURLString: avatarURLString,
            plusExpiresAt: activeSub?.expires
        )
    }

    private func fetchPassportAvatarInfo() async -> YandexPassportInfo? {
        guard let atomglide_cfg = try? PatifonVault.currentConfig(),
              let atomglide_url = URL(string: atomglide_cfg.passportInfo)
        else { return nil }
        var atomglide_req = URLRequest(url: atomglide_url)
        let atomglide_auth_k = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_auth_hdr)
        let atomglide_oauth_p = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_oauth_pfx)
        atomglide_req.setValue("\(atomglide_oauth_p)\(atomglide_bearer_tok)", forHTTPHeaderField: atomglide_auth_k)
        guard let (atomglide_data, atomglide_resp) = try? await atomglide_http_pool.data(for: atomglide_req),
              let atomglide_http = atomglide_resp as? HTTPURLResponse,
              (200...299).contains(atomglide_http.statusCode)
        else { return nil }
        return try? JSONDecoder().decode(YandexPassportInfo.self, from: atomglide_data)
    }

    func searchTracks(query: String, page: Int = 0) async throws -> [YandexTrack] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let req = try makeRequest(
            path: "/search",
            queryItems: [
                URLQueryItem(name: "text", value: trimmed),
                URLQueryItem(name: "type", value: "track"),
                URLQueryItem(name: "page", value: String(page)),
            ]
        )
        let payload = try await perform(req, as: SearchResultPayload.self)
        return (payload.tracks?.results ?? []).filter { $0.available ?? true }
    }

    func fetchLikedTrackIDs(uid: Int) async throws -> [String] {
        let req = try makeRequest(path: "/users/\(uid)/likes/tracks")
        let payload = try await perform(req, as: LikesLibraryResult.self)
        return (payload.library?.tracks ?? []).map { ref in
            if let albumId = ref.albumId?.rawValue, !albumId.isEmpty {
                return "\(ref.id.rawValue):\(albumId)"
            }
            return ref.id.rawValue
        }
    }

    func fetchTracks(ids: [String]) async throws -> [YandexTrack] {
        guard !ids.isEmpty else { return [] }
        var allTracks: [YandexTrack] = []
        let chunkSize = 100
        for start in stride(from: 0, to: ids.count, by: chunkSize) {
            let chunk = Array(ids[start..<min(start + chunkSize, ids.count)])
            let req = try makeRequest(
                path: "/tracks",
                method: "POST",
                formBody: ["track-ids": chunk.joined(separator: ",")]
            )
            let tracks = try await perform(req, as: [YandexTrack].self)
            allTracks.append(contentsOf: tracks)
        }
        return allTracks
    }

    func fetchLikedTracks(uid: Int, limit: Int = 100) async throws -> [YandexTrack] {
        let ids = try await fetchLikedTrackIDs(uid: uid)
        guard !ids.isEmpty else { return [] }
        let slice = Array(ids.prefix(limit))
        return try await fetchTracks(ids: slice)
    }

    func likeTrack(uid: Int, trackId: String) async throws {
        let req = try makeRequest(
            path: "/users/\(uid)/likes/tracks/add-multiple",
            method: "POST",
            formBody: ["track-ids": trackId]
        )
        let (_, response) = try await atomglide_http_pool.data(for: req)
        try validateVoidResponse(response, fallbackError: "Не удалось добавить трек в «Любимые».")
    }

    func unlikeTrack(uid: Int, trackId: String) async throws {
        let req = try makeRequest(
            path: "/users/\(uid)/likes/tracks/remove",
            method: "POST",
            formBody: ["track-ids": trackId]
        )
        let (_, response) = try await atomglide_http_pool.data(for: req)
        try validateVoidResponse(response, fallbackError: "Не удалось убрать трек из «Любимых».")
    }

    private func validateVoidResponse(_ response: URLResponse, fallbackError: String) throws {
        guard let http = response as? HTTPURLResponse else {
            throw YandexAPIError.emptyResult(fallbackError)
        }
        if http.statusCode == 401 || http.statusCode == 403 {
            throw YandexAPIError.unauthorized
        }
        guard (200...299).contains(http.statusCode) else {
            throw YandexAPIError.badStatus(http.statusCode, fallbackError)
        }
    }

    func fetchArtists(ids: [String]) async throws -> [YandexArtist] {
        let unique = Array(Set(ids.filter { !$0.isEmpty }))
        guard !unique.isEmpty else { return [] }
        var all: [YandexArtist] = []
        let chunkSize = 50
        for start in stride(from: 0, to: unique.count, by: chunkSize) {
            let chunk = Array(unique[start..<min(start + chunkSize, unique.count)])
            let req = try makeRequest(
                path: "/artists",
                method: "POST",
                formBody: ["artist-ids": chunk.joined(separator: ",")]
            )
            if let fetched = try? await perform(req, as: [YandexArtist].self) {
                all.append(contentsOf: fetched)
            }
        }
        return all
    }

    func fetchArtistBriefInfo(artistId: String) async throws -> ArtistBriefInfoResult {
        let req = try makeRequest(path: "/artists/\(artistId)/brief-info")
        return try await perform(req, as: ArtistBriefInfoResult.self)
    }

    func fetchAlbumWithTracks(albumId: String) async throws -> AlbumWithTracksResult {
        let req = try makeRequest(path: "/albums/\(albumId)/with-tracks")
        return try await perform(req, as: AlbumWithTracksResult.self)
    }

    func fetchPlaylists(uid: Int) async throws -> [YandexPlaylist] {
        let req = try makeRequest(path: "/users/\(uid)/playlists/list")
        return try await perform(req, as: [YandexPlaylist].self)
    }

    func fetchPlaylistDetail(uid: Int, kind: Int) async throws -> PlaylistDetailResult {
        let req = try makeRequest(path: "/users/\(uid)/playlists/\(kind)")
        return try await perform(req, as: PlaylistDetailResult.self)
    }

    func fetchPlaylistTracks(uid: Int, kind: Int) async throws -> [YandexTrack] {
        let detail = try await fetchPlaylistDetail(uid: uid, kind: kind)
        return (detail.tracks ?? []).compactMap(\.track)
    }

    func createPlaylist(uid: Int, title: String, visibility: String = "public") async throws -> YandexPlaylist {
        let req = try makeRequest(
            path: "/users/\(uid)/playlists/create",
            method: "POST",
            formBody: [
                "title": title,
                "visibility": visibility,
            ]
        )
        return try await perform(req, as: YandexPlaylist.self)
    }

    func renamePlaylist(uid: Int, kind: Int, title: String) async throws -> YandexPlaylist {
        let req = try makeRequest(
            path: "/users/\(uid)/playlists/\(kind)/name",
            method: "POST",
            formBody: ["value": title]
        )
        return try await perform(req, as: YandexPlaylist.self)
    }

    func setPlaylistVisibility(uid: Int, kind: Int, visibility: String) async throws -> YandexPlaylist {
        let req = try makeRequest(
            path: "/users/\(uid)/playlists/\(kind)/visibility",
            method: "POST",
            formBody: ["value": visibility]
        )
        return try await perform(req, as: YandexPlaylist.self)
    }

    func deletePlaylist(uid: Int, kind: Int) async throws {
        let req = try makeRequest(
            path: "/users/\(uid)/playlists/\(kind)/delete",
            method: "POST"
        )
        let (_, response) = try await atomglide_http_pool.data(for: req)
        try validateVoidResponse(response, fallbackError: "Не удалось удалить плейлист.")
    }

    func addTrackToPlaylist(uid: Int, kind: Int, track: YandexTrack) async throws -> YandexPlaylist {
        let detail = try await fetchPlaylistDetail(uid: uid, kind: kind)
        let revision = detail.revision ?? 1
        var trackEntry: [String: String] = ["id": track.numericTrackID]
        if let albumId = track.primaryAlbumID {
            trackEntry["albumId"] = albumId
        }
        let op: [[String: Any]] = [[
            "op": "insert",
            "at": 0,
            "tracks": [trackEntry],
        ]]
        let diffData = try JSONSerialization.data(withJSONObject: op)
        let diffJSON = String(data: diffData, encoding: .utf8) ?? "[]"

        let req = try makeRequest(
            path: "/users/\(uid)/playlists/\(kind)/change",
            method: "POST",
            formBody: [
                "kind": String(kind),
                "revision": String(revision),
                "diff": diffJSON,
            ]
        )
        return try await perform(req, as: YandexPlaylist.self)
    }

    func removeTrackFromPlaylist(uid: Int, kind: Int, atIndex index: Int) async throws -> YandexPlaylist {
        let detail = try await fetchPlaylistDetail(uid: uid, kind: kind)
        let revision = detail.revision ?? 1
        let op: [[String: Any]] = [[
            "op": "delete",
            "from": index,
            "to": index + 1,
        ]]
        let diffData = try JSONSerialization.data(withJSONObject: op)
        let diffJSON = String(data: diffData, encoding: .utf8) ?? "[]"

        let req = try makeRequest(
            path: "/users/\(uid)/playlists/\(kind)/change",
            method: "POST",
            formBody: [
                "kind": String(kind),
                "revision": String(revision),
                "diff": diffJSON,
            ]
        )
        return try await perform(req, as: YandexPlaylist.self)
    }

    func fetchChartTracks() async throws -> [YandexTrack] {
        let req = try makeRequest(path: "/landing3/chart")
        let payload = try await perform(req, as: LandingChartResult.self)
        return (payload.chart?.tracks ?? []).compactMap(\.track)
    }

    func fetchTrackLyrics(trackId: String) async throws -> TrackLyricsData? {
        let cfg = try PatifonVault.currentConfig()
        let numericId = trackId.split(separator: ":").first.map(String.init) ?? trackId
        for format in ["LRC", "TEXT"] {
            let timestamp = Int(Date().timeIntervalSince1970)
            let message = "\(numericId)\(timestamp)"
            let key = SymmetricKey(data: Data(cfg.hmacSignKey.utf8))
            let mac = HMAC<SHA256>.authenticationCode(for: Data(message.utf8), using: key)
            let sign = Data(mac).base64EncodedString()

            let req = try makeRequest(
                path: "/tracks/\(numericId)/lyrics",
                queryItems: [
                    URLQueryItem(name: "format", value: format),
                    URLQueryItem(name: "timeStamp", value: String(timestamp)),
                    URLQueryItem(name: "sign", value: sign),
                ]
            )
            guard let info = try? await perform(req, as: TrackLyricsAPIResult.self),
                  let urlStr = info.downloadUrl,
                  let downloadURL = URL(string: urlStr)
            else {
                continue
            }
            var textReq = URLRequest(url: downloadURL)
            textReq.setValue(cfg.userAgent, forHTTPHeaderField: "User-Agent")
            guard let (rawData, resp) = try? await atomglide_http_pool.data(for: textReq),
                  let http = resp as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let content = String(data: rawData, encoding: .utf8),
                  !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else {
                continue
            }
            let parsed = Self.parseLyrics(content, isLRC: format == "LRC")
            if !parsed.isEmpty {
                let hasTimestamps = parsed.contains { $0.timestamp != nil }
                return TrackLyricsData(
                    lines: parsed,
                    isSynced: hasTimestamps,
                    writers: info.writers ?? []
                )
            }
        }
        return nil
    }

    static func parseLyrics(_ raw: String, isLRC: Bool) -> [LyricLine] {
        let rawLines = raw.components(separatedBy: .newlines)
        var result: [LyricLine] = []
        let regex = try? NSRegularExpression(pattern: #"^\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]\s*(.*)$"#)
        let metaRegex = try? NSRegularExpression(pattern: #"^\[[a-zA-Z]+:.*\]$"#)

        for line in rawLines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }
            if let metaRegex,
               metaRegex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)) != nil {
                continue
            }
            if isLRC,
               let regex,
               let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
               let minRange = Range(match.range(at: 1), in: trimmed),
               let secRange = Range(match.range(at: 2), in: trimmed),
               let textRange = Range(match.range(at: 4), in: trimmed) {
                let mins = Double(trimmed[minRange]) ?? 0
                let secs = Double(trimmed[secRange]) ?? 0
                var frac = 0.0
                if let fracRange = Range(match.range(at: 3), in: trimmed) {
                    let fracStr = String(trimmed[fracRange])
                    frac = (Double(fracStr) ?? 0) / pow(10.0, Double(fracStr.count))
                }
                let text = String(trimmed[textRange]).trimmingCharacters(in: .whitespaces)
                if !text.isEmpty {
                    result.append(LyricLine(id: result.count, timestamp: mins * 60 + secs + frac, text: text))
                }
            } else {
                result.append(LyricLine(id: result.count, timestamp: nil, text: trimmed))
            }
        }
        return result
    }

    func resolveAudioStream(trackId atomglide_tid: String, preferLossless atomglide_lossless: Bool) async throws -> ResolvedAudioStream {
        let atomglide_cfg = try PatifonVault.currentConfig()
        let atomglide_num_id = atomglide_tid.split(separator: ":").first.map(String.init) ?? atomglide_tid
        let atomglide_cache_k = "\(atomglide_num_id):\(atomglide_lossless ? "lossless" : "std")"

        if let atomglide_hit = atomglide_stream_cache[atomglide_cache_k], atomglide_hit.atomglide_expiry > Date() {
            return atomglide_hit.atomglide_stream
        }

        if atomglide_lossless, let atomglide_fl = await tryFetchLosslessStream(numericTrackId: atomglide_num_id, cfg: atomglide_cfg) {
            cacheStream(atomglide_fl, forKey: atomglide_cache_k)
            return atomglide_fl
        }

        let atomglide_dl_sfx = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_dl_suffix)
        let atomglide_req = try makeRequest(path: "/tracks/\(atomglide_tid)\(atomglide_dl_sfx)")
        let atomglide_infos = try await perform(atomglide_req, as: [YandexDownloadInfo].self)

        let atomglide_flac = atomglide_lossless ? atomglide_infos.filter { $0.codec.lowercased().contains("flac") } : []
        let atomglide_mp3 = atomglide_infos.filter { $0.codec.lowercased() == "mp3" }
        let atomglide_cands = !atomglide_flac.isEmpty ? atomglide_flac : (atomglide_mp3.isEmpty ? atomglide_infos : atomglide_mp3)
        guard let atomglide_best = atomglide_cands.max(by: { $0.bitrateInKbps < $1.bitrateInKbps }) else {
            throw YandexAPIError.emptyResult("Нет доступного аудиопотока для этого трека.")
        }

        guard let atomglide_info_url = URL(string: atomglide_best.downloadInfoUrl) else {
            throw YandexAPIError.invalidURL
        }
        var atomglide_xml_req = URLRequest(url: atomglide_info_url)
        let atomglide_auth_k = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_auth_hdr)
        let atomglide_oauth_p = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_oauth_pfx)
        atomglide_xml_req.setValue("\(atomglide_oauth_p)\(atomglide_bearer_tok)", forHTTPHeaderField: atomglide_auth_k)
        atomglide_xml_req.setValue(atomglide_cfg.userAgent, forHTTPHeaderField: "User-Agent")

        let (atomglide_xml_data, atomglide_xml_resp) = try await atomglide_http_pool.data(for: atomglide_xml_req)
        guard let atomglide_http = atomglide_xml_resp as? HTTPURLResponse, (200...299).contains(atomglide_http.statusCode) else {
            throw YandexAPIError.xmlParseFailed
        }

        let atomglide_parsed = DownloadXMLParser.parse(atomglide_xml_data)
        guard let atomglide_host = atomglide_parsed["host"],
              let atomglide_path = atomglide_parsed["path"],
              let atomglide_ts = atomglide_parsed["ts"],
              let atomglide_s = atomglide_parsed["s"],
              !atomglide_path.isEmpty
        else {
            throw YandexAPIError.xmlParseFailed
        }

        let atomglide_trimmed = atomglide_path.hasPrefix("/") ? String(atomglide_path.dropFirst()) : atomglide_path
        let atomglide_sig_src = atomglide_cfg.signSalt + atomglide_trimmed + atomglide_s
        let atomglide_digest = Insecure.MD5.hash(data: Data(atomglide_sig_src.utf8))
        let atomglide_sign = atomglide_digest.map { String(format: "%02x", $0) }.joined()
        let atomglide_mp3_seg = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_mp3_seg)

        guard let atomglide_direct_url = URL(string: "https://\(atomglide_host)\(atomglide_mp3_seg)\(atomglide_sign)/\(atomglide_ts)\(atomglide_path)") else {
            throw YandexAPIError.invalidURL
        }
        let atomglide_is_flac = atomglide_best.codec.lowercased().contains("flac")
        let atomglide_resolved = ResolvedAudioStream(
            url: atomglide_direct_url,
            codec: atomglide_best.codec,
            bitrateKbps: atomglide_best.bitrateInKbps,
            isLossless: atomglide_is_flac
        )
        cacheStream(atomglide_resolved, forKey: atomglide_cache_k)
        return atomglide_resolved
    }

    private func cacheStream(_ atomglide_stream: ResolvedAudioStream, forKey atomglide_key: String) {
        if atomglide_stream_cache.count > 120 {
            let atomglide_now = Date()
            atomglide_stream_cache = atomglide_stream_cache.filter { $0.value.atomglide_expiry > atomglide_now }
        }
        atomglide_stream_cache[atomglide_key] = atomglide_stream_slot(
            atomglide_stream: atomglide_stream,
            atomglide_expiry: Date().addingTimeInterval(15 * 60)
        )
    }

    private func tryFetchLosslessStream(numericTrackId atomglide_tid: String, cfg atomglide_cfg: YandexTransportConfig) async -> ResolvedAudioStream? {
        let atomglide_ts = String(Int(Date().timeIntervalSince1970))
        let atomglide_codecs = "flac,aac,he-aac,mp3"
        let atomglide_quality = "lossless"
        let atomglide_transports = "raw"
        let atomglide_payload = "\(atomglide_ts)\(atomglide_tid)\(atomglide_quality)\(atomglide_codecs.replacingOccurrences(of: ",", with: ""))\(atomglide_transports)"
        let atomglide_key = SymmetricKey(data: Data(atomglide_cfg.hmacSignKey.utf8))
        let atomglide_mac = HMAC<SHA256>.authenticationCode(for: Data(atomglide_payload.utf8), using: atomglide_key)
        let atomglide_b64 = Data(atomglide_mac).base64EncodedString()
        let atomglide_sign = atomglide_b64.hasSuffix("=") ? String(atomglide_b64.dropLast()) : atomglide_b64
        let atomglide_fi_path = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_file_info)

        guard let atomglide_req = try? makeRequest(
            path: atomglide_fi_path,
            queryItems: [
                URLQueryItem(name: "ts", value: atomglide_ts),
                URLQueryItem(name: "trackId", value: atomglide_tid),
                URLQueryItem(name: "quality", value: atomglide_quality),
                URLQueryItem(name: "codecs", value: atomglide_codecs),
                URLQueryItem(name: "transports", value: atomglide_transports),
                URLQueryItem(name: "sign", value: atomglide_sign),
            ]
        ) else { return nil }

        guard let atomglide_resp = try? await perform(atomglide_req, as: GetFileInfoResponse.self),
              let atomglide_info = atomglide_resp.downloadInfo,
              let atomglide_url_str = atomglide_info.url ?? atomglide_info.urls?.first,
              let atomglide_stream_url = URL(string: atomglide_url_str)
        else { return nil }

        let atomglide_codec = atomglide_info.codec ?? "flac"
        let atomglide_is_ll = atomglide_codec.lowercased().contains("flac") || (atomglide_info.quality?.lowercased() == "lossless")
        return ResolvedAudioStream(
            url: atomglide_stream_url,
            codec: atomglide_codec,
            bitrateKbps: atomglide_info.bitrate,
            isLossless: atomglide_is_ll
        )
    }

    func downloadAudioData(from atomglide_url: URL) async throws -> Data {
        let atomglide_cfg = try PatifonVault.currentConfig()
        var atomglide_req = URLRequest(url: atomglide_url)
        atomglide_req.setValue(atomglide_cfg.userAgent, forHTTPHeaderField: "User-Agent")
        let (atomglide_data, atomglide_resp) = try await atomglide_dl_pool.data(for: atomglide_req)
        guard let atomglide_http = atomglide_resp as? HTTPURLResponse, (200...299).contains(atomglide_http.statusCode), !atomglide_data.isEmpty else {
            throw YandexAPIError.emptyResult("Не удалось загрузить аудиопоток.")
        }
        return atomglide_data
    }

    func downloadAudioFile(from atomglide_url: URL, to atomglide_dest: URL) async throws {
        let atomglide_cfg = try PatifonVault.currentConfig()
        var atomglide_req = URLRequest(url: atomglide_url)
        atomglide_req.setValue(atomglide_cfg.userAgent, forHTTPHeaderField: "User-Agent")
        let (atomglide_tmp, atomglide_resp) = try await atomglide_dl_pool.download(for: atomglide_req)
        guard let atomglide_http = atomglide_resp as? HTTPURLResponse, (200...299).contains(atomglide_http.statusCode) else {
            try? FileManager.default.removeItem(at: atomglide_tmp)
            throw YandexAPIError.emptyResult("Не удалось загрузить аудиопоток.")
        }
        let atomglide_fm = FileManager.default
        try? atomglide_fm.removeItem(at: atomglide_dest)
        try atomglide_fm.moveItem(at: atomglide_tmp, to: atomglide_dest)
    }
}

private final class DownloadXMLParser: NSObject, XMLParserDelegate {
    private var currentElement = ""
    private var values: [String: String] = [:]

    static func parse(_ data: Data) -> [String: String] {
        let helper = DownloadXMLParser()
        let parser = XMLParser(data: data)
        parser.delegate = helper
        parser.parse()
        return helper.values
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        currentElement = elementName
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard !currentElement.isEmpty else { return }
        values[currentElement, default: ""] += string.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        currentElement = ""
    }
}
