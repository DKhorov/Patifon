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
import os
import Security

struct PersistedSession: Codable, Sendable {
    let token: String
    let profile: UserProfile?
}

enum KeychainService {
    private static var atomglide_kc_service: String {
        atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_bundle)
    }

    private static var atomglide_kc_legacy_service: String {
        atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_legacy_bundle)
    }

    private static var atomglide_kc_account: String {
        atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_token_acct)
    }

    private static var atomglide_support_dir: URL {
        let atomglide_base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        let atomglide_dir = atomglide_base.appendingPathComponent("Patifon", isDirectory: true)
        try? FileManager.default.createDirectory(at: atomglide_dir, withIntermediateDirectories: true)
        return atomglide_dir
    }

    private static var atomglide_profile_cache_url: URL {
        atomglide_support_dir.appendingPathComponent("profile_cache.json")
    }

    private static var atomglide_legacy_file_url: URL {
        atomglide_support_dir.appendingPathComponent("session.json")
    }

    static func saveSession(token atomglide_token: String, profile atomglide_profile: UserProfile?) {
        do {
            try atomglide_kc_write(atomglide_token, service: atomglide_kc_service)
        } catch {
            AppLogger.atomglide_log_auth.error("Failed to save OAuth token to Keychain: \(error.localizedDescription, privacy: .public)")
        }

        if let atomglide_profile, let atomglide_data = try? JSONEncoder().encode(atomglide_profile) {
            try? atomglide_data.write(to: atomglide_profile_cache_url, options: [.atomic])
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: atomglide_profile_cache_url.path
            )
        } else if atomglide_profile == nil {
            try? FileManager.default.removeItem(at: atomglide_profile_cache_url)
        }

        atomglide_wipe_legacy_file()
    }

    static func loadSession() -> PersistedSession? {
        let atomglide_cached = atomglide_read_cached_profile()

        if let atomglide_tok = atomglide_kc_read(service: atomglide_kc_service), !atomglide_tok.isEmpty {
            atomglide_wipe_legacy_file()
            return PersistedSession(token: atomglide_tok, profile: atomglide_cached)
        }

        if let atomglide_legacy_tok = atomglide_kc_read(service: atomglide_kc_legacy_service), !atomglide_legacy_tok.isEmpty {
            saveSession(token: atomglide_legacy_tok, profile: atomglide_cached)
            atomglide_kc_delete(service: atomglide_kc_legacy_service)
            return PersistedSession(token: atomglide_legacy_tok, profile: atomglide_cached)
        }

        if let atomglide_data = try? Data(contentsOf: atomglide_legacy_file_url),
           let atomglide_decoded = try? JSONDecoder().decode(PersistedSession.self, from: atomglide_data),
           !atomglide_decoded.token.isEmpty {
            saveSession(token: atomglide_decoded.token, profile: atomglide_decoded.profile ?? atomglide_cached)
            return PersistedSession(token: atomglide_decoded.token, profile: atomglide_decoded.profile ?? atomglide_cached)
        }

        return nil
    }

    static func deleteSession() {
        atomglide_kc_delete(service: atomglide_kc_service)
        atomglide_kc_delete(service: atomglide_kc_legacy_service)
        try? FileManager.default.removeItem(at: atomglide_profile_cache_url)
        atomglide_wipe_legacy_file()
    }

    private static func atomglide_read_cached_profile() -> UserProfile? {
        guard let atomglide_data = try? Data(contentsOf: atomglide_profile_cache_url) else { return nil }
        return try? JSONDecoder().decode(UserProfile.self, from: atomglide_data)
    }

    private static func atomglide_wipe_legacy_file() {
        guard FileManager.default.fileExists(atPath: atomglide_legacy_file_url.path) else { return }
        try? FileManager.default.removeItem(at: atomglide_legacy_file_url)
    }

    private static func atomglide_kc_write(_ atomglide_token: String, service atomglide_svc: String) throws {
        let atomglide_data = Data(atomglide_token.utf8)
        let atomglide_del: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: atomglide_svc,
            kSecAttrAccount as String: atomglide_kc_account,
        ]
        SecItemDelete(atomglide_del as CFDictionary)

        let atomglide_add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: atomglide_svc,
            kSecAttrAccount as String: atomglide_kc_account,
            kSecValueData as String: atomglide_data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]
        let atomglide_status = SecItemAdd(atomglide_add as CFDictionary, nil)
        guard atomglide_status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(atomglide_status))
        }
    }

    private static func atomglide_kc_read(service atomglide_svc: String) -> String? {
        let atomglide_query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: atomglide_svc,
            kSecAttrAccount as String: atomglide_kc_account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var atomglide_result: AnyObject?
        let atomglide_status = SecItemCopyMatching(atomglide_query as CFDictionary, &atomglide_result)
        guard atomglide_status == errSecSuccess, let atomglide_data = atomglide_result as? Data else {
            return nil
        }
        return String(data: atomglide_data, encoding: .utf8)
    }

    private static func atomglide_kc_delete(service atomglide_svc: String) {
        let atomglide_query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: atomglide_svc,
            kSecAttrAccount as String: atomglide_kc_account,
        ]
        SecItemDelete(atomglide_query as CFDictionary)
    }
}
