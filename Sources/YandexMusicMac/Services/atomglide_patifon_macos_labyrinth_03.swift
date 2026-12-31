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
import os

struct YandexTransportConfig: Codable, Sendable {
    let apiBase: String
    let oauthBase: String
    let passportInfo: String
    let avatarBase: String
    let oauthClientID: String
    let signSalt: String
    let hmacSignKey: String
    let clientHeader: String
    let userAgent: String

    var oauthAuthorizeURL: URL? {
        let atomglide_q = "\(oauthBase)?response_type=token&client_id=\(oauthClientID)"
        return URL(string: atomglide_q)
    }
}

enum PatifonVaultError: LocalizedError {
    case serverGateLocked
    case integrityViolation
    case unsealFailed

    var errorDescription: String? {
        switch self {
        case .serverGateLocked:
            return "Сервер AtomGlide недоступен. Подключение к сервису заблокировано."
        case .integrityViolation:
            return "Нарушена целостность конфигурации приложения."
        case .unsealFailed:
            return "Не удалось расшифровать защищённую конфигурацию подключения."
        }
    }
}

enum atomglide_ribbon_id: Int, CaseIterable, Sendable {
    case atomglide_r_bundle = 0x10
    case atomglide_r_legacy_bundle = 0x11
    case atomglide_r_host = 0x12
    case atomglide_r_hkdf_info = 0x13
    case atomglide_r_status_path = 0x14
    case atomglide_r_fallback_path = 0x15
    case atomglide_r_origin = 0x16
    case atomglide_r_auth_hdr = 0x17
    case atomglide_r_client_hdr = 0x18
    case atomglide_r_oauth_pfx = 0x19
    case atomglide_r_file_info = 0x1A
    case atomglide_r_dl_suffix = 0x1B
    case atomglide_r_mp3_seg = 0x1C
    case atomglide_r_acc_status = 0x1D
    case atomglide_r_token_acct = 0x1E
}

enum atomglide_labyrinth_core {
    private static let atomglide_rotr_shift: UInt8 = 3
    private static let atomglide_xor_anchor: UInt8 = 0xA5
    private static let atomglide_step_mul: Int = 37

    private static let atomglide_shard_0: [UInt8] = [0x1B, 0x1D, 0x3F, 0x2E, 0x34, 0x2F, 0x68, 0x77]
    private static let atomglide_shard_1: [UInt8] = [0x2E, 0x36, 0x77, 0x33, 0x77, 0x36, 0x6A, 0x11]
    private static let atomglide_shard_2: [UInt8] = [0x35, 0x33, 0x0A, 0x3C, 0x0C, 0x2E, 0x68, 0x3F]
    private static let atomglide_shard_3: [UInt8] = [0x37, 0x3E, 0x3B, 0x35, 0x3B, 0x77, 0x6D, 0x23]
    private static let atomglide_decoy_shard: [UInt8] = [0x44, 0x91, 0xE2, 0x07, 0xC8, 0x55, 0x30, 0xAF]

    private static let atomglide_sealed_blob_chunks: [String] = [
        "mrFAG+a5Bs0wG+ImJgulgczFl6nLmBnjjyzvjkUadbworGR46hCYK8cs+ShUcIxKBe+p57nb4Y9gA/cKPHqesW3cpPSTvFiLegu/ffht4xjWYHcXzcXIHZ9rI60rz+XGdLTDfouWu7duONVykFsevf8rDqH5g8pitKwLrCXuVVrclbpBt0IvWeyv3O9xGVlqu1SIKK4EDz6bbHezoX1U66qfS1g9Hoix5ESVqp9KgviuNGoAajCYKIL/C6yP6GlY9LKj+8ijXj4LQ+4ZaH2DzG4VL6qFrwyhJGoYTwGOssSZNv6U6PZLIdU9hGfTElawXp/QV678rgxL7QKjX62YhtE82WQEwPlvza+cGKnZZWVWDAtqZ+9SU2rvIoR/QiyRuMceIrl9Nce3n1UVuEBw9ICB8TmrggxeVZzaqn0fdo09xCz3NQL47McwZJLwyQ892kGlBzbDCM/kQ98FR3MCfslKGp3b6IZPun2ycQ4SNwwqqC9pGWlGeCGjosER21M8Ood7t13VFSivqO1xE4M7+GOIzs60+uWJLzBth8XIiWdsqGt9uo61Ujkqx5pG3y8glkz+eBJM52nMtpPw"
    ]

    @inline(__always)
    private static func atomglide_opaque_even(_ atomglide_n: Int) -> Bool {
        let atomglide_v = (atomglide_n &* atomglide_n) &+ atomglide_n
        return (atomglide_v & 1) == 0
    }

    @inline(__always)
    private static func atomglide_rotr8(_ atomglide_b: UInt8, _ atomglide_s: UInt8) -> UInt8 {
        (atomglide_b >> atomglide_s) | (atomglide_b << (8 &- atomglide_s))
    }

    private static func atomglide_ribbon_payload(_ atomglide_id: atomglide_ribbon_id) -> ([UInt8], UInt8) {
        switch atomglide_id {
        case .atomglide_r_bundle:
            return ([0xBF, 0xE4, 0x9D, 0x59, 0x08, 0xD9, 0x2E, 0xE7, 0xDC, 0xBD, 0x7B, 0x48, 0x69, 0xDE, 0x9F, 0xDC, 0xBA, 0x69, 0xF0, 0xA1, 0x26, 0xB7, 0xE4, 0x72, 0x13], 0x31)
        case .atomglide_r_legacy_bundle:
            return ([0x0C, 0x35, 0xCA, 0xE9, 0xF8, 0x8E, 0x7F, 0x14, 0x6D, 0xEA, 0xAB, 0xF8, 0x1E, 0x1D, 0x8D, 0xB5, 0xE2, 0xEB, 0x09, 0xDE, 0x1E, 0x04, 0x1D, 0xB2, 0xCB, 0x60, 0x6E, 0x47], 0x47)
        case .atomglide_r_host:
            return ([0xFC, 0x8A, 0x7B, 0x10, 0x69, 0xEE, 0xAF, 0xFC, 0x1A, 0x19, 0x38, 0x89, 0xE4, 0xDF, 0xED], 0x5B)
        case .atomglide_r_hkdf_info:
            return ([0x35, 0xE2, 0x63, 0x71, 0x26, 0x37, 0xD4, 0xEF, 0x3A, 0x20, 0x71, 0x5E, 0x7F, 0x4C, 0x97, 0x7A, 0xA0, 0x61, 0x36, 0x27, 0x14, 0xB5, 0xB3, 0xB8, 0x03, 0x1E, 0x15], 0x73)
        case .atomglide_r_status_path:
            return ([0x9C, 0xD7, 0xB5, 0x22, 0x39, 0x38, 0x99, 0x6E, 0x6C, 0x2D, 0x0A, 0xDB, 0xFA, 0x61, 0x76, 0x04, 0xC5, 0xF2, 0x2B], 0x19)
        case .atomglide_r_fallback_path:
            return ([0x3D, 0x24, 0xB5, 0xC2], 0x2D)
        case .atomglide_r_origin:
            return ([0x65, 0xBA, 0xD3, 0x28, 0x19, 0x2C, 0xAD, 0x77, 0x0A, 0xF3, 0x28, 0xA1, 0xDE, 0x4E, 0x1D, 0xEA, 0xDB, 0xF0, 0xC9, 0x4F, 0x4C, 0x5D, 0x7A, 0xF9, 0xF8, 0xA1, 0x5F], 0x61)
        case .atomglide_r_auth_hdr:
            return ([0x3B, 0xC3, 0xE0, 0xF9, 0xEE, 0x5F, 0x6D, 0xCA, 0x7B, 0x08, 0xC9, 0x86, 0xA7], 0x83)
        case .atomglide_r_client_hdr:
            return ([0x43, 0x91, 0x19, 0x06, 0x17, 0x7C, 0x9D, 0x2A, 0xA9, 0x50, 0xBE, 0xD7, 0xEC, 0x85, 0x98, 0x31, 0x61, 0x36, 0x7F, 0xFC, 0x45], 0x95)
        case .atomglide_r_oauth_pfx:
            return ([0x6A, 0x41, 0x09, 0x3E, 0xB7, 0x2F], 0xA7)
        case .atomglide_r_file_info:
            return ([0x99, 0xE0, 0x1E, 0xCF, 0x2E, 0x8D, 0xDA, 0xAB, 0x09, 0x74, 0x3F, 0xDC, 0xB5, 0x82], 0xB9)
        case .atomglide_r_dl_suffix:
            return ([0x4A, 0x49, 0x3E, 0x07, 0xE4, 0xAD, 0x5B, 0x10, 0x51, 0xC4, 0xCF, 0x8C, 0xE5, 0x73], 0xC3)
        case .atomglide_r_mp3_seg:
            return ([0xDA, 0xA1, 0xDE, 0x8C, 0x6F, 0x12, 0xD3, 0x12, 0x9B], 0xD1)
        case .atomglide_r_acc_status:
            return ([0x7B, 0x76, 0x4F, 0x94, 0x9D, 0x72, 0x40, 0xC9, 0x3C, 0x27, 0x34, 0xC5, 0x83, 0xB0, 0xE9], 0xE5)
        case .atomglide_r_token_acct:
            return ([0x79, 0xE6, 0xB7, 0x1D, 0x3A, 0x8B, 0x59, 0xE1, 0xFE, 0x84, 0xA5, 0x3A, 0xAA, 0x28, 0x99, 0x86, 0x1C, 0x1D], 0xF3)
        }
    }

    static func atomglide_decode_ribbon(_ atomglide_id: atomglide_ribbon_id) -> String {
        let (atomglide_raw, atomglide_seed) = atomglide_ribbon_payload(atomglide_id)
        var atomglide_state: UInt8 = 0x11
        var atomglide_buf: [UInt8] = []
        var atomglide_idx = 0

        while atomglide_state != 0xFF {
            switch atomglide_state {
            case 0x11:
                atomglide_buf.reserveCapacity(atomglide_raw.count)
                atomglide_state = atomglide_opaque_even(atomglide_id.rawValue) ? 0x27 : 0x7F
            case 0x27:
                if atomglide_idx < atomglide_raw.count {
                    let atomglide_rot = atomglide_rotr8(atomglide_raw[atomglide_idx], atomglide_rotr_shift)
                    let atomglide_k = atomglide_seed &+ UInt8((atomglide_idx &* atomglide_step_mul) & 0xFF) ^ atomglide_xor_anchor
                    atomglide_buf.append(atomglide_rot ^ atomglide_k)
                    atomglide_idx += 1
                    atomglide_state = 0x4E
                } else {
                    atomglide_state = 0xC8
                }
            case 0x4E:
                atomglide_state = atomglide_opaque_even(atomglide_idx) ? 0x27 : 0x3A
            case 0x3A, 0x7F:

                atomglide_buf.append(contentsOf: atomglide_decoy_shard)
                atomglide_state = 0xFF
            case 0xC8:
                atomglide_state = 0xFF
            default:
                atomglide_state = 0xFF
            }
        }
        return String(decoding: atomglide_buf, as: UTF8.self)
    }

    static func atomglide_reassemble_ikm() -> Data {
        var atomglide_stage: UInt8 = 0x09
        var atomglide_matrix: [UInt8] = Array(repeating: 0, count: 32)
        var atomglide_mask: UInt8 = 0x00
        var atomglide_lane: Int = 0

        while atomglide_stage != 0xEE {
            switch atomglide_stage {
            case 0x09:
                atomglide_mask = (0x2D << 1)
                atomglide_stage = atomglide_opaque_even(17) ? 0x21 : 0x99
            case 0x21:
                if atomglide_lane < 8 {
                    let atomglide_base = atomglide_lane * 4
                    atomglide_matrix[atomglide_base + 0] = atomglide_shard_0[atomglide_lane] ^ atomglide_mask
                    atomglide_stage = 0x34
                } else {
                    atomglide_stage = 0xD2
                }
            case 0x34:
                let atomglide_base = atomglide_lane * 4
                atomglide_matrix[atomglide_base + 1] = atomglide_shard_1[atomglide_lane] ^ atomglide_mask
                atomglide_stage = 0x58
            case 0x58:
                let atomglide_base = atomglide_lane * 4
                atomglide_matrix[atomglide_base + 2] = atomglide_shard_2[atomglide_lane] ^ atomglide_mask
                atomglide_stage = 0x71
            case 0x71:
                let atomglide_base = atomglide_lane * 4
                atomglide_matrix[atomglide_base + 3] = atomglide_shard_3[atomglide_lane] ^ atomglide_mask
                atomglide_lane += 1
                atomglide_stage = atomglide_opaque_even(atomglide_lane) ? 0x21 : 0x99
            case 0x99:
                atomglide_matrix = atomglide_decoy_shard
                atomglide_stage = 0xEE
            case 0xD2:
                atomglide_stage = 0xEE
            default:
                atomglide_stage = 0xEE
            }
        }
        return Data(atomglide_matrix)
    }

    static func atomglide_sealed_payload_data() -> Data? {
        Data(base64Encoded: atomglide_sealed_blob_chunks.joined())
    }
}

enum PatifonVault {
    static var expectedBundleID: String {
        atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_bundle)
    }

    static var serverHost: String {
        atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_host)
    }

    private struct atomglide_vault_state {
        var atomglide_gate_open: Bool = false
        var atomglide_cached_cfg: YandexTransportConfig?
    }

    private static let atomglide_vault_lock = OSAllocatedUnfairLock(initialState: atomglide_vault_state())

    static func markServerAuthorized(_ atomglide_authorized: Bool) {
        atomglide_vault_lock.withLock { atomglide_s in
            atomglide_s.atomglide_gate_open = atomglide_authorized
            if !atomglide_authorized {
                atomglide_s.atomglide_cached_cfg = nil
            }
        }
    }

    static var isAuthorized: Bool {
        atomglide_vault_lock.withLock { $0.atomglide_gate_open }
    }

    static func currentConfig() throws -> YandexTransportConfig {
        let atomglide_snap = atomglide_vault_lock.withLock { ($0.atomglide_gate_open, $0.atomglide_cached_cfg) }
        guard atomglide_snap.0 else {
            throw PatifonVaultError.serverGateLocked
        }
        if let atomglide_cached = atomglide_snap.1 {
            return atomglide_cached
        }

        let atomglide_expected_id = expectedBundleID
        if let atomglide_runtime_id = Bundle.main.bundleIdentifier,
           Bundle.main.bundlePath.hasSuffix(".app"),
           atomglide_runtime_id != atomglide_expected_id {
            AppLogger.atomglide_log_auth.fault("Bundle identifier mismatch: \(atomglide_runtime_id, privacy: .public)")
            throw PatifonVaultError.integrityViolation
        }

        let atomglide_cfg = try unsealConfig(bundleID: atomglide_expected_id, serverHost: serverHost)
        atomglide_vault_lock.withLock { $0.atomglide_cached_cfg = atomglide_cfg }
        return atomglide_cfg
    }

    static func unsealConfig(bundleID atomglide_bid: String, serverHost atomglide_host: String) throws -> YandexTransportConfig {
        guard let atomglide_combined = atomglide_labyrinth_core.atomglide_sealed_payload_data() else {
            throw PatifonVaultError.unsealFailed
        }

        let atomglide_ikm = SymmetricKey(data: atomglide_labyrinth_core.atomglide_reassemble_ikm())
        let atomglide_salt = Data("\(atomglide_bid)::\(atomglide_host)".utf8)
        let atomglide_info = Data(atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_hkdf_info).utf8)
        let atomglide_key = HKDF<SHA256>.deriveKey(
            inputKeyMaterial: atomglide_ikm,
            salt: atomglide_salt,
            info: atomglide_info,
            outputByteCount: 32
        )

        do {
            let atomglide_box = try AES.GCM.SealedBox(combined: atomglide_combined)
            let atomglide_plain = try AES.GCM.open(atomglide_box, using: atomglide_key)
            return try JSONDecoder().decode(YandexTransportConfig.self, from: atomglide_plain)
        } catch {
            throw PatifonVaultError.unsealFailed
        }
    }
}
