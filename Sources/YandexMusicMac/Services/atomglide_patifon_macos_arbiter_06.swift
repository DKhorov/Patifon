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
import WebKit

@MainActor
final class AuthSessionStore: ObservableObject {
    enum State: Equatable {
        case splash
        case signedOut
        case signedIn(UserProfile)
    }

    @Published private(set) var state: State = .splash
    @Published var errorMessage: String?
    @Published var isSigningIn: Bool = false

    private(set) var api: YandexMusicAPI?

    init() {}

    func restoreSession() async {
        guard PatifonVault.isAuthorized else { return }
        if case .signedIn = state, api != nil { return }
        state = .splash
        errorMessage = nil

        let splashStart = Date()
        guard let saved = KeychainService.loadSession(), !saved.token.isEmpty else {
            await ensureMinimumSplash(since: splashStart, duration: 0.65)
            state = .signedOut
            return
        }

        let client = YandexMusicAPI(token: saved.token)
        do {
            let freshProfile = try await client.fetchAccountStatus()
            KeychainService.saveSession(token: saved.token, profile: freshProfile)
            self.api = client
            await ensureMinimumSplash(since: splashStart, duration: 0.75)
            self.state = .signedIn(freshProfile)
        } catch let apiError as YandexAPIError {
            if case .unauthorized = apiError {
                KeychainService.deleteSession()
                self.api = nil
                await ensureMinimumSplash(since: splashStart, duration: 0.65)
                self.state = .signedOut
                self.errorMessage = apiError.localizedDescription
            } else if let cachedProfile = saved.profile {

                self.api = client
                await ensureMinimumSplash(since: splashStart, duration: 0.75)
                self.state = .signedIn(cachedProfile)
            } else {
                self.api = nil
                await ensureMinimumSplash(since: splashStart, duration: 0.65)
                self.state = .signedOut
                self.errorMessage = apiError.localizedDescription
            }
        } catch {

            if let cachedProfile = saved.profile {
                self.api = client
                await ensureMinimumSplash(since: splashStart, duration: 0.75)
                self.state = .signedIn(cachedProfile)
            } else {
                self.api = nil
                await ensureMinimumSplash(since: splashStart, duration: 0.65)
                self.state = .signedOut
                self.errorMessage = error.localizedDescription
            }
        }
    }

    private func ensureMinimumSplash(since start: Date, duration: TimeInterval) async {
        let elapsed = Date().timeIntervalSince(start)
        let remaining = duration - elapsed
        if remaining > 0 {
            try? await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000))
        }
    }

    func signIn(with atomglide_raw: String) async {
        let atomglide_pfx = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_oauth_pfx)
        let atomglide_cleaned = atomglide_raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: atomglide_pfx, with: "")
        guard !atomglide_cleaned.isEmpty else {
            errorMessage = "Введите OAuth-токен или войдите через окно Яндекса."
            return
        }

        isSigningIn = true
        errorMessage = nil
        defer { isSigningIn = false }

        let atomglide_client = YandexMusicAPI(token: atomglide_cleaned)
        do {
            let atomglide_profile = try await atomglide_client.fetchAccountStatus()
            KeychainService.saveSession(token: atomglide_cleaned, profile: atomglide_profile)
            self.api = atomglide_client
            self.state = .signedIn(atomglide_profile)
        } catch {
            self.api = nil
            self.state = .signedOut
            self.errorMessage = error.localizedDescription
        }
    }

    func signOut() {
        KeychainService.deleteSession()
        api = nil
        state = .signedOut
        errorMessage = nil
        clearWebViewCookies()
    }

    private func clearWebViewCookies() {
        let dataStore = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        dataStore.fetchDataRecords(ofTypes: types) { records in
            let yandexRecords = records.filter {
                $0.displayName.localizedCaseInsensitiveContains("yandex")
                    || $0.displayName.localizedCaseInsensitiveContains("ya.ru")
            }
            dataStore.removeData(ofTypes: types, for: yandexRecords) {}
        }
    }
}
