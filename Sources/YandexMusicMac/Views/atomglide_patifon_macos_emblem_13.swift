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
import SwiftUI

enum PatifonBrand {
    static let name = "Патифон"
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.0"
    }
    static var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "2"
    }
    static let tagline = "Патифон — клиент Яндекс Музыки с дизайном от Apple Music"
    static let company = "AtomGlide Labs LLC"
    static let copyright = "© 2023–2027 AtomGlide Labs LLC. Все права защищены."
    static let websiteURL = URL(string: "https://www.atomglide.com")!
    static let atomGlideLogoRemoteURL = URL(string: "https://www.atomglide.com/4.png")!
    static let yandexPlusURL = URL(string: "https://plus.yandex.ru/my")!
    static let githubSlug = "dkhorov/patifon"
    static let githubURL = URL(string: "https://github.com/dkhorov/patifon")!

    static func logoNSImage(white: Bool = true) -> NSImage? {
        let filename = white ? "patifon_logo_white" : "patifon_logo_black"
        if let url = Bundle.module.url(forResource: filename, withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        if let url = Bundle.main.url(forResource: filename, withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return nil
    }

    static func atomGlideLogoNSImage() -> NSImage? {
        if let url = Bundle.module.url(forResource: "atomglide_logo", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        if let url = Bundle.main.url(forResource: "atomglide_logo", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return nil
    }

    static func dolbyAtmosLogoNSImage() -> NSImage? {
        if let url = Bundle.module.url(forResource: "dolby_atmos_white", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        if let url = Bundle.main.url(forResource: "dolby_atmos_white", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return nil
    }
}

struct DolbyAtmosLogoView: View {
    var height: CGFloat = 12
    var color: Color = .white

    var body: some View {
        if let nsImage = PatifonBrand.dolbyAtmosLogoNSImage() {
            Image(nsImage: nsImage)
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .foregroundStyle(color)
                .frame(height: height)
        } else {
            Text("Dolby Atmos")
                .font(.system(size: max(9, height * 0.85), weight: .semibold))
                .foregroundStyle(color)
        }
    }
}

struct AtomGlideLogoView: View {
    var size: CGFloat = 56

    var body: some View {
        if let nsImage = PatifonBrand.atomGlideLogoNSImage() {
            Image(nsImage: nsImage)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
        } else {
            AsyncImage(url: PatifonBrand.atomGlideLogoRemoteURL) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .fill(.white.opacity(0.08))
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
        }
    }
}

struct ApplePressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.9), value: configuration.isPressed)
    }
}

struct PatifonLogoMark: View {
    var color: Color = .white
    var size: CGFloat = 24

    var body: some View {
        if let nsImage = PatifonBrand.logoNSImage(white: true) {
            Image(nsImage: nsImage)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(color)
                .frame(width: size, height: size)
        } else {
            Image(systemName: "music.note")
                .font(.system(size: size * 0.75, weight: .bold))
                .foregroundStyle(color)
        }
    }
}

struct PatifonAppBadge: View {
    @EnvironmentObject private var theme: ThemeSettings
    var size: CGFloat = 36
    var cornerRadius: CGFloat = 9

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(theme.iconBackgroundColor)
                .overlay(
                    LinearGradient(
                        colors: [.white.opacity(0.16), .clear, .black.opacity(0.12)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                )
                .frame(width: size, height: size)

            PatifonLogoMark(color: theme.iconGlyphColor, size: size * 0.70)
        }
    }
}

struct PatifonSplashView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @State private var pulse = false

    var body: some View {
        ZStack {
            theme.backgroundPreset.canvasColor.ignoresSafeArea()

            RadialGradient(
                colors: [
                    theme.accentColor.opacity(pulse ? 0.34 : 0.22),
                    theme.backgroundPreset.glowSecondary.opacity(0.10),
                    .clear
                ],
                center: .center,
                startRadius: 20,
                endRadius: 340
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: pulse)

            VStack(spacing: 18) {
                PatifonAppBadge(size: 104, cornerRadius: 26)
                    .shadow(color: theme.accentColor.opacity(0.38), radius: 28, y: 10)
                    .scaleEffect(pulse ? 1.03 : 0.98)
                    .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: pulse)

                VStack(spacing: 6) {
                    Text(PatifonBrand.name)
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Яндекс Музыка")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                }

                ProgressView()
                    .controlSize(.small)
                    .tint(theme.accentColor)
                    .padding(.top, 8)
            }

            VStack {
                Spacer()
                Text(PatifonBrand.company)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(.bottom, 22)
            }
        }
        .onAppear { pulse = true }
    }
}

struct AboutPatifonView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            theme.backgroundPreset.canvasColor.ignoresSafeArea()

            RadialGradient(
                colors: [theme.accentColor.opacity(0.35), .clear],
                center: UnitPoint(x: 0.5, y: 0.0),
                startRadius: 10,
                endRadius: 240
            )
            .allowsHitTesting(false)

            VStack(spacing: 16) {
                PatifonAppBadge(size: 80, cornerRadius: 20)
                    .shadow(color: theme.accentColor.opacity(0.35), radius: 18, y: 6)

                VStack(spacing: 6) {
                    Text(PatifonBrand.name)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(.white)
                    Text(PatifonBrand.tagline)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.62))
                        .multilineTextAlignment(.center)
                }

                Divider().overlay(Color.white.opacity(0.10))

                VStack(spacing: 8) {
                    Text(PatifonBrand.company)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.88))

                    Link(destination: PatifonBrand.githubURL) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up.right.square")
                            Text("github.com/\(PatifonBrand.githubSlug)")
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(theme.accentColor)
                    }
                }

                Button("Закрыть") {
                    dismiss()
                }
                .buttonStyle(.plain)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.12), in: Capsule())
                .padding(.top, 4)
            }
            .padding(28)
            .frame(width: 370)
        }
        .preferredColorScheme(.dark)
    }
}

struct WindowChromeConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            configure(window: view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            configure(window: nsView.window)
        }
    }

    private func configure(window: NSWindow?) {
        guard let window else { return }
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask.insert(.fullSizeContentView)
        window.isOpaque = true
        window.backgroundColor = NSColor(red: 0.045, green: 0.045, blue: 0.052, alpha: 1.0)
        window.isMovableByWindowBackground = true

        for type: NSWindow.ButtonType in [.closeButton, .miniaturizeButton, .zoomButton] {
            window.standardWindowButton(type)?.isHidden = true
        }
    }
}

struct PatifonWindowButtons: View {
    @EnvironmentObject private var theme: ThemeSettings
    var onOpenFullPlayer: (() -> Void)? = nil

    @State private var isHoveringGroup = false
    @State private var isHoveringFourth = false

    private let dotSize: CGFloat = 13

    var body: some View {
        HStack(spacing: 8) {

            windowDot(
                color: Color(hex: "#FF5F57"),
                symbol: "xmark",
                showSymbol: isHoveringGroup,
                tooltip: "Закрыть"
            ) {
                NSApp.keyWindow?.performClose(nil)
            }

            windowDot(
                color: Color(hex: "#FEBC2E"),
                symbol: "minus",
                showSymbol: isHoveringGroup,
                tooltip: "Свернуть"
            ) {
                NSApp.keyWindow?.miniaturize(nil)
            }

            windowDot(
                color: Color(hex: "#28C840"),
                symbol: "plus",
                showSymbol: isHoveringGroup,
                tooltip: "На весь экран"
            ) {
                NSApp.keyWindow?.toggleFullScreen(nil)
            }

            if let onOpenFullPlayer {
                windowDot(
                    color: Color(hex: "#0A84FF"),
                    symbol: "arrow.up.left.and.arrow.down.right",
                    showSymbol: isHoveringGroup || isHoveringFourth,
                    tooltip: "Открыть полноэкранный плеер",
                    action: onOpenFullPlayer
                )
                .onHover { isHoveringFourth = $0 }
            }
        }
        .onHover { isHoveringGroup = $0 }
    }

    private func windowDot(
        color: Color,
        symbol: String,
        showSymbol: Bool,
        tooltip: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(color)
                    .frame(width: dotSize, height: dotSize)
                    .overlay(
                        Circle().stroke(Color.black.opacity(0.18), lineWidth: 0.5)
                    )
                if showSymbol {
                    Image(systemName: symbol)
                        .font(.system(size: 7, weight: .black))
                        .foregroundStyle(Color.black.opacity(0.62))
                }
            }
        }
        .buttonStyle(.plain)
        .help(tooltip)
    }
}
