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
import WebKit

struct LoginView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @ObservedObject var auth: AuthSessionStore

    @State private var mode: LoginMode = .webOAuth
    @State private var manualToken: String = ""
    @State private var webLoading: Bool = true
    @State private var reloadTrigger: UUID = UUID()

    enum LoginMode: String, CaseIterable, Identifiable {
        case webOAuth = "Яндекс ID"
        case manualToken = "OAuth-токен"

        var id: String { rawValue }
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            theme.backgroundPreset.canvasColor.ignoresSafeArea()

            RadialGradient(
                colors: [theme.accentColor.opacity(0.35), .clear],
                center: UnitPoint(x: 0.95, y: 0.05),
                startRadius: 10,
                endRadius: 340
            )
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                headerBar
                Divider().overlay(Color.white.opacity(0.08))

                if let error = auth.errorMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(theme.accentColor)
                        Text(error)
                            .font(.callout)
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        Spacer()
                        Button("Скрыть") { auth.errorMessage = nil }
                            .buttonStyle(.plain)
                            .foregroundStyle(theme.accentColor)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(theme.accentColor.opacity(0.16))
                }

                switch mode {
                case .webOAuth:
                    ZStack {
                        YandexOAuthWebView(
                            reloadTrigger: reloadTrigger,
                            isLoading: $webLoading,
                            onTokenReceived: { token in
                                Task { await auth.signIn(with: token) }
                            },
                            onLoadError: { message in
                                auth.errorMessage = message
                            }
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .padding(14)

                        if webLoading || auth.isSigningIn {
                            VStack(spacing: 12) {
                                ProgressView()
                                    .controlSize(.large)
                                    .tint(theme.accentColor)
                                Text(auth.isSigningIn ? "Проверяем аккаунт Яндекс Музыки..." : "Загрузка Яндекс ID...")
                                    .font(.callout)
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            .padding(24)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                        }
                    }
                case .manualToken:
                    manualTokenView
                }
            }
            .ignoresSafeArea(.container, edges: .top)
        }
        .preferredColorScheme(.dark)
        .frame(minWidth: 560, minHeight: 640)
    }

    private var headerBar: some View {
        HStack(spacing: 16) {
            PatifonWindowButtons()
                .padding(.leading, 18)

            HStack(spacing: 10) {
                PatifonAppBadge(size: 28, cornerRadius: 7)
                VStack(alignment: .leading, spacing: 1) {
                    Text(PatifonBrand.name)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Яндекс Музыка · \(PatifonBrand.company)")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }

            Spacer()

            Picker("", selection: $mode) {
                ForEach(LoginMode.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 240)

            if mode == .webOAuth {
                Button {
                    reloadTrigger = UUID()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Обновить страницу входа")
            }
        }
        .padding(.trailing, 18)
        .frame(height: 52)
    }

    private var manualTokenView: some View {
        VStack {
            Spacer()
            VStack(alignment: .leading, spacing: 14) {
                Text("Вход по OAuth-токену")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                Text("Вставьте ваш OAuth-токен Яндекс Музыки. Токен безопасно сохранится в macOS Keychain.")
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.6))

                SecureField("y0_AgAAAA...", text: $manualToken)
                    .textFieldStyle(.plain)
                    .font(.system(.body, design: .monospaced))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.12), lineWidth: 1))
                    .onSubmit {
                        Task { await auth.signIn(with: manualToken) }
                    }

                Button {
                    Task { await auth.signIn(with: manualToken) }
                } label: {
                    HStack {
                        Spacer()
                        if auth.isSigningIn {
                            ProgressView().controlSize(.small).tint(theme.onAccentColor)
                        } else {
                            Text("Войти")
                                .font(.system(size: 14, weight: .bold))
                        }
                        Spacer()
                    }
                    .padding(.vertical, 10)
                    .background(theme.accentColor, in: Capsule())
                    .foregroundStyle(theme.onAccentColor)
                }
                .buttonStyle(.plain)
                .disabled(manualToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || auth.isSigningIn)
            }
            .padding(28)
            .background(theme.backgroundPreset.sidebarColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.10), lineWidth: 1))
            .frame(maxWidth: 460)
            Spacer()
        }
        .padding()
    }
}

struct YandexOAuthWebView: NSViewRepresentable {
    let reloadTrigger: UUID
    @Binding var isLoading: Bool
    let onTokenReceived: (String) -> Void
    var onLoadError: ((String) -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(isLoading: $isLoading, onTokenReceived: onTokenReceived, onLoadError: onLoadError)
    }

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        context.coordinator.observeURL(of: webView)
        context.coordinator.lastReloadTrigger = reloadTrigger

        webView.load(URLRequest(url: YandexMusicAPI.oauthAuthorizeURL))
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        if context.coordinator.lastReloadTrigger != reloadTrigger {
            context.coordinator.lastReloadTrigger = reloadTrigger
            context.coordinator.didDeliverToken = false
            webView.load(URLRequest(url: YandexMusicAPI.oauthAuthorizeURL))
        }
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        @Binding var isLoading: Bool
        let onTokenReceived: (String) -> Void
        let onLoadError: ((String) -> Void)?
        var lastReloadTrigger: UUID = UUID()
        var didDeliverToken = false
        private var urlObservation: NSKeyValueObservation?

        init(
            isLoading: Binding<Bool>,
            onTokenReceived: @escaping (String) -> Void,
            onLoadError: ((String) -> Void)? = nil
        ) {
            self._isLoading = isLoading
            self.onTokenReceived = onTokenReceived
            self.onLoadError = onLoadError
        }

        func observeURL(of webView: WKWebView) {
            urlObservation = webView.observe(\.url, options: [.new]) { [weak self] _, change in
                guard let url = change.newValue ?? nil else { return }
                Task { @MainActor in
                    self?.checkForToken(in: url)
                }
            }
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            isLoading = true
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoading = false
            if let url = webView.url {
                checkForToken(in: url)
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            isLoading = false
            let nsError = error as NSError
            if nsError.code != NSURLErrorCancelled && !didDeliverToken {
                onLoadError?("Не удалось загрузить Яндекс ID: \(error.localizedDescription)")
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            isLoading = false
            let nsError = error as NSError
            if nsError.code != NSURLErrorCancelled && !didDeliverToken {
                onLoadError?("Нет соединения с Яндекс ID: \(error.localizedDescription)")
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
        ) {
            if let url = navigationAction.request.url, checkForToken(in: url) {
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        @discardableResult
        private func checkForToken(in url: URL) -> Bool {
            guard !didDeliverToken else { return false }
            guard let token = Self.extractAccessToken(from: url) else {
                return false
            }
            didDeliverToken = true
            isLoading = false
            onTokenReceived(token)
            return true
        }

        static func extractAccessToken(from url: URL) -> String? {
            if let fragment = url.fragment {
                for pair in fragment.split(separator: "&") {
                    let parts = pair.split(separator: "=", maxSplits: 1)
                    if parts.count == 2, parts[0] == "access_token" {
                        return String(parts[1]).removingPercentEncoding ?? String(parts[1])
                    }
                }
            }
            if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let item = components.queryItems?.first(where: { $0.name == "access_token" }),
               let value = item.value, !value.isEmpty {
                return value
            }
            return nil
        }
    }
}
