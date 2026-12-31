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
import Foundation
import Testing
@testable import Patifon

@Suite("Patifon Production Core Tests")
struct PatifonTests {

    @Test("FlexibleID decodes both Int and String values")
    func flexibleIDDecodesIntAndString() throws {
        let json = """
        {"intId": 12345, "strId": "67890:111"}
        """.data(using: .utf8)!

        struct Box: Decodable {
            let intId: FlexibleID
            let strId: FlexibleID
        }

        let decoded = try JSONDecoder().decode(Box.self, from: json)
        #expect(decoded.intId.rawValue == "12345")
        #expect(decoded.strId.rawValue == "67890:111")
    }

    @Test("Secure image URL upgrades HTTP to HTTPS and replaces size placeholder")
    func secureImageURLUpgradesHTTPAndReplacesSizePlaceholder() {
        let bare = YandexURLNormalizer.secureImageURL(from: "avatars.yandex.net/get-music/123/%%", size: "400x400")
        #expect(bare?.absoluteString == "https://avatars.yandex.net/get-music/123/400x400")

        let insecure = YandexURLNormalizer.secureImageURL(from: "http://avatars.yandex.net/get-music/123/%%", size: "200x200")
        #expect(insecure?.absoluteString == "https://avatars.yandex.net/get-music/123/200x200")

        let alreadySecure = YandexURLNormalizer.secureImageURL(from: "https://avatars.yandex.net/get-music/123/%%", size: "600x600")
        #expect(alreadySecure?.absoluteString == "https://avatars.yandex.net/get-music/123/600x600")

        #expect(YandexURLNormalizer.secureImageURL(from: nil, size: "200x200") == nil)
        #expect(YandexURLNormalizer.secureImageURL(from: "", size: "200x200") == nil)
    }

    @Test("Track derived properties format title, IDs, duration, and HTTPS cover")
    func trackDerivedProperties() throws {
        let json = """
        {
            "id": "998877:5544",
            "title": "Midnight",
            "version": "Remix",
            "durationMs": 185000,
            "contentWarning": "explicit",
            "coverUri": "http://avatars.yandex.net/cover/%%",
            "artists": [{"id": 42, "name": "Artist One"}],
            "albums": [{"id": 5544, "title": "Night Album", "year": 2026, "genre": "electronic"}]
        }
        """.data(using: .utf8)!

        let track = try JSONDecoder().decode(YandexTrack.self, from: json)
        #expect(track.fullTitle == "Midnight (Remix)")
        #expect(track.numericTrackID == "998877")
        #expect(track.primaryAlbumID == "5544")
        #expect(track.formattedDuration == "3:05")
        #expect(track.isExplicit)
        #expect(track.coverURL(size: "400x400")?.scheme == "https")
    }

    @Test("ResolvedAudioStream produces correct file extensions and badges")
    func resolvedAudioStreamBadgesAndExtensions() {
        let flac = ResolvedAudioStream(
            url: URL(string: "https://example.com/track.flac")!,
            codec: "flac",
            bitrateKbps: 1411,
            isLossless: true
        )
        #expect(flac.fileExtension == "flac")
        #expect(flac.qualityBadge == "LOSSLESS · FLAC")

        let mp3 = ResolvedAudioStream(
            url: URL(string: "https://example.com/track.mp3")!,
            codec: "mp3",
            bitrateKbps: 320,
            isLossless: false
        )
        #expect(mp3.fileExtension == "mp3")
        #expect(mp3.qualityBadge == "MP3 · 320 кбит/с")
    }

    @Test("Form body encoding escapes +, &, and = properly")
    func formBodyEncodingEscapesSpecialCharacters() throws {
        let data = try #require(YandexMusicAPI.encodeFormBody([
            "title": "Rock + Roll & Blues=Good",
            "visibility": "public"
        ]))
        let body = try #require(String(data: data, encoding: .utf8))
        #expect(body.contains("title=Rock%20%2B%20Roll%20%26%20Blues%3DGood"))
        #expect(body.contains("visibility=public"))
    }

    @Test("LRC lyrics parser skips metadata tags and extracts timestamps")
    func lrcLyricsParsingSkipsMetadataAndExtractsTimestamps() {
        let sampleLRC = """
        [ti:Test Song]
        [ar:Test Artist]
        [00:12.50] First line of song
        [01:05.250] Second line of song
        [01:10.00]
        """

        let lines = YandexMusicAPI.parseLyrics(sampleLRC, isLRC: true)
        #expect(lines.count == 2)
        #expect(lines[0].text == "First line of song")
        #expect(abs((lines[0].timestamp ?? -1) - 12.50) < 0.001)
        #expect(lines[1].text == "Second line of song")
        #expect(abs((lines[1].timestamp ?? -1) - 65.25) < 0.001)
    }

    @Test("Plain text lyrics parser preserves non-empty lines without timestamps")
    func plainTextLyricsParsing() {
        let sampleText = """
        Line one

        Line two
        """
        let lines = YandexMusicAPI.parseLyrics(sampleText, isLRC: false)
        #expect(lines.count == 2)
        #expect(lines[0].timestamp == nil)
        #expect(lines[0].text == "Line one")
        #expect(lines[1].text == "Line two")
    }

    @Test("OAuth access_token extraction handles URL fragment and query")
    @MainActor
    func oauthAccessTokenExtractionFromFragmentAndQuery() {
        let fragmentURL = URL(string: "https://music.yandex.ru/#access_token=y0_testToken123&token_type=bearer&expires_in=31536000")!
        #expect(YandexOAuthWebView.Coordinator.extractAccessToken(from: fragmentURL) == "y0_testToken123")

        let queryURL = URL(string: "https://music.yandex.ru/?access_token=y0_queryToken456&foo=bar")!
        #expect(YandexOAuthWebView.Coordinator.extractAccessToken(from: queryURL) == "y0_queryToken456")

        let noTokenURL = URL(string: "https://oauth.yandex.ru/authorize?response_type=token")!
        #expect(YandexOAuthWebView.Coordinator.extractAccessToken(from: noTokenURL) == nil)
    }

    @Test("Hex color conversion round-trips and detects luminance")
    func hexColorRoundTrip() {
        let color = NSColor(hex: "#FED42B")
        #expect(color.toHex() == "#FED42B")
        #expect(color.isLightColor)

        let dark = NSColor(hex: "#141416")
        #expect(dark.toHex() == "#141416")
        #expect(!dark.isLightColor)
    }

    @Test("All EQ presets define exactly 6 bands")
    func eqPresetsHaveSixBands() {
        for preset in EQPreset.allCases {
            #expect(preset.gains.count == 6)
        }
    }

    @Test("Encrypted transport vault unseals only for genuine AtomGlide identity")
    func encryptedVaultEnforcesIdentityAndServerHost() throws {
        let cfg = try PatifonVault.unsealConfig(
            bundleID: PatifonVault.expectedBundleID,
            serverHost: PatifonVault.serverHost
        )
        #expect(cfg.apiBase.hasPrefix("https://"))
        #expect(cfg.oauthAuthorizeURL != nil)
        #expect(!cfg.signSalt.isEmpty)
        #expect(!cfg.hmacSignKey.isEmpty)

        #expect(throws: PatifonVaultError.self) {
            _ = try PatifonVault.unsealConfig(
                bundleID: "com.attacker.clone",
                serverHost: PatifonVault.serverHost
            )
        }

        #expect(throws: PatifonVaultError.self) {
            _ = try PatifonVault.unsealConfig(
                bundleID: PatifonVault.expectedBundleID,
                serverHost: "evil.example.com"
            )
        }
    }

    @Test("Transport vault stays locked when company server gate is offline")
    func vaultLockedWhenServerGateOffline() {
        PatifonVault.markServerAuthorized(false)
        #expect(throws: PatifonVaultError.self) {
            _ = try PatifonVault.currentConfig()
        }
    }
}
