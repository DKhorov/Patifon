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
import SwiftUI

private struct atomglide_server_pulse_dto: Decodable, Sendable {
    let ok: Bool?
    let active: Bool?
    let server: String?
    let message: String?
}

@MainActor
final class CompanyServerGate: ObservableObject {
    enum State: Equatable {
        case checking
        case online
        case offline(String)
    }

    @Published private(set) var state: State = .checking
    @Published private(set) var isChecking: Bool = false

    private let atomglide_probe_session: URLSession
    private var atomglide_pulse_task: Task<Void, Never>?

    private static var atomglide_primary_url: URL {
        let atomglide_h = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_host)
        let atomglide_p = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_status_path)
        return URL(string: "https://\(atomglide_h)\(atomglide_p)")!
    }

    private static var atomglide_fallback_url: URL {
        let atomglide_h = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_host)
        let atomglide_p = atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_fallback_path)
        return URL(string: "https://\(atomglide_h)\(atomglide_p)")!
    }

    init() {
        let atomglide_cfg = URLSessionConfiguration.ephemeral
        atomglide_cfg.timeoutIntervalForRequest = 6
        atomglide_cfg.timeoutIntervalForResource = 10
        atomglide_cfg.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        self.atomglide_probe_session = URLSession(configuration: atomglide_cfg)

        Task {
            await checkServerNow()
            atomglide_start_heartbeat()
        }
    }

    deinit {
        atomglide_pulse_task?.cancel()
    }

    func checkServerNow() async {
        guard !isChecking else { return }
        isChecking = true
        if case .offline = state {
            state = .checking
        }
        defer { isChecking = false }

        let atomglide_res = await atomglide_probe_server()
        switch atomglide_res {
        case .online:
            PatifonVault.markServerAuthorized(true)
            state = .online
        case let .offline(atomglide_reason):
            PatifonVault.markServerAuthorized(false)
            state = .offline(atomglide_reason)
        case .checking:
            break
        }
    }

    private func atomglide_start_heartbeat() {
        atomglide_pulse_task?.cancel()
        atomglide_pulse_task = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 300_000_000_000)
                guard !Task.isCancelled, let self else { return }
                let atomglide_res = await self.atomglide_probe_server()
                if case let .offline(atomglide_reason) = atomglide_res {
                    PatifonVault.markServerAuthorized(false)
                    self.state = .offline(atomglide_reason)
                } else if case .online = atomglide_res {
                    PatifonVault.markServerAuthorized(true)
                    if self.state != .online {
                        self.state = .online
                    }
                }
            }
        }
    }

    private func atomglide_probe_server() async -> State {
        if let atomglide_primary = await atomglide_fetch_pulse(url: Self.atomglide_primary_url, atomglide_allow_404: true) {
            return atomglide_primary
        }
        if let atomglide_fallback = await atomglide_fetch_pulse(url: Self.atomglide_fallback_url, atomglide_allow_404: false) {
            return atomglide_fallback
        }
        let atomglide_host = PatifonVault.serverHost
        return .offline("Сервер компании AtomGlide (\(atomglide_host)) не отвечает. Проверьте подключение к интернету и повторите попытку.")
    }

    private func atomglide_fetch_pulse(url atomglide_url: URL, atomglide_allow_404: Bool) async -> State? {
        var atomglide_req = URLRequest(url: atomglide_url)
        atomglide_req.httpMethod = "GET"
        atomglide_req.setValue("Patifon-macOS/\(PatifonBrand.version)", forHTTPHeaderField: "User-Agent")
        atomglide_req.setValue(
            atomglide_labyrinth_core.atomglide_decode_ribbon(.atomglide_r_origin),
            forHTTPHeaderField: "Origin"
        )

        do {
            let (atomglide_data, atomglide_resp) = try await atomglide_probe_session.data(for: atomglide_req)
            guard let atomglide_http = atomglide_resp as? HTTPURLResponse else {
                return .offline("Некорректный ответ сервера AtomGlide.")
            }

            if atomglide_allow_404 && atomglide_http.statusCode == 404 {
                return nil
            }

            let atomglide_host = PatifonVault.serverHost
            if let atomglide_dto = try? JSONDecoder().decode(atomglide_server_pulse_dto.self, from: atomglide_data) {
                let atomglide_host_ok = atomglide_dto.server == nil || atomglide_dto.server == atomglide_host
                if (200...299).contains(atomglide_http.statusCode),
                   atomglide_dto.ok == true,
                   atomglide_dto.active != false,
                   atomglide_host_ok {
                    return .online
                }
                if let atomglide_msg = atomglide_dto.message, !atomglide_msg.isEmpty, atomglide_msg.lowercased() != "ok" {
                    return .offline(atomglide_msg)
                }
            }

            return .offline("Сервис Патифон временно недоступен (код \(atomglide_http.statusCode)).")
        } catch {
            AppLogger.atomglide_log_auth.error("Company server health check failed: \(error.localizedDescription, privacy: .public)")
            return .offline("Не удалось связаться с сервером AtomGlide (\(PatifonVault.serverHost)).")
        }
    }
}

struct ServerUnavailableView: View {
    @EnvironmentObject private var atomglide_theme: ThemeSettings
    let message: String
    let isChecking: Bool
    let onRetry: () -> Void

    var body: some View {
        ZStack {
            atomglide_theme.backgroundPreset.canvasColor.ignoresSafeArea()

            RadialGradient(
                colors: [atomglide_theme.accentColor.opacity(0.22), .clear],
                center: .center,
                startRadius: 20,
                endRadius: 360
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                PatifonAppBadge(size: 84, cornerRadius: 22)
                    .shadow(color: atomglide_theme.accentColor.opacity(0.30), radius: 22, y: 8)

                Text("Сервис временно недоступен")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)

                Text(message)
                    .font(.system(size: 13.5))
                    .foregroundStyle(.white.opacity(0.68))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)

                Button(action: onRetry) {
                    HStack(spacing: 8) {
                        if isChecking {
                            ProgressView()
                                .controlSize(.small)
                                .tint(atomglide_theme.onAccentColor)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 13, weight: .bold))
                        }
                        Text(isChecking ? "Проверяем сервер..." : "Повторить подключение")
                            .font(.system(size: 13.5, weight: .bold))
                    }
                    .foregroundStyle(atomglide_theme.onAccentColor)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(atomglide_theme.accentColor, in: Capsule())
                }
                .buttonStyle(ApplePressableStyle())
                .disabled(isChecking)
                .padding(.top, 4)
            }
            .padding(32)

            VStack {
                Spacer()
                Text(PatifonBrand.copyright)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(.bottom, 20)
            }
        }
        .preferredColorScheme(.dark)
    }
}
