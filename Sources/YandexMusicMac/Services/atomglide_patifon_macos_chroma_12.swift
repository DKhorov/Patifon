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

enum AppBackgroundPreset: String, CaseIterable, Identifiable, Codable {
    case yandexDark = "yandex_dark"
    case obsidian = "obsidian"
    case midnight = "midnight"
    case warmVibe = "warm_vibe"
    case violetWave = "violet_wave"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .yandexDark: return "Яндекс Тёмная"
        case .obsidian: return "Чистый чёрный"
        case .midnight: return "Ночной синий"
        case .warmVibe: return "Янтарная волна"
        case .violetWave: return "Моя волна"
        }
    }

    var canvasColor: Color {
        switch self {
        case .yandexDark: return Color(red: 0.045, green: 0.045, blue: 0.052)
        case .obsidian: return .black
        case .midnight: return Color(red: 0.035, green: 0.05, blue: 0.095)
        case .warmVibe: return Color(red: 0.06, green: 0.045, blue: 0.03)
        case .violetWave: return Color(red: 0.055, green: 0.035, blue: 0.08)
        }
    }

    var sidebarColor: Color {
        switch self {
        case .yandexDark: return Color(red: 0.095, green: 0.095, blue: 0.105)
        case .obsidian: return Color(red: 0.08, green: 0.08, blue: 0.09)
        case .midnight: return Color(red: 0.075, green: 0.095, blue: 0.15)
        case .warmVibe: return Color(red: 0.11, green: 0.09, blue: 0.07)
        case .violetWave: return Color(red: 0.105, green: 0.075, blue: 0.145)
        }
    }

    var glowPrimary: Color {
        switch self {
        case .yandexDark: return Color(red: 1.0, green: 0.80, blue: 0.0)
        case .obsidian: return Color(red: 1.0, green: 0.78, blue: 0.0)
        case .midnight: return Color(red: 0.20, green: 0.52, blue: 1.0)
        case .warmVibe: return Color(red: 1.0, green: 0.52, blue: 0.08)
        case .violetWave: return Color(red: 0.68, green: 0.25, blue: 1.0)
        }
    }

    var glowSecondary: Color {
        switch self {
        case .yandexDark: return Color(red: 1.0, green: 0.45, blue: 0.05)
        case .obsidian: return Color(red: 0.98, green: 0.22, blue: 0.30)
        case .midnight: return Color(red: 0.45, green: 0.25, blue: 0.95)
        case .warmVibe: return Color(red: 1.0, green: 0.82, blue: 0.12)
        case .violetWave: return Color(red: 1.0, green: 0.22, blue: 0.55)
        }
    }
}

enum SpatialAudioMode: String, CaseIterable, Identifiable, Codable {
    case off = "off"
    case spatialStereo = "spatial_stereo"
    case dolbyAtmos = "dolby_atmos"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "Стерео"
        case .spatialStereo: return "Spatial Stereo"
        case .dolbyAtmos: return "3D Effect"
        }
    }

    var shortBadge: String? {
        switch self {
        case .off: return nil
        case .spatialStereo: return "Spatial Stereo"
        case .dolbyAtmos: return "3D Effect"
        }
    }

    var subtitle: String {
        switch self {
        case .off: return "Прямой студийный стереопоток без пространственной обработки"
        case .spatialStereo: return "Расширенная стереосцена с мягким объёмом"
        case .dolbyAtmos: return "Объёмный 3D-эффект с глубиной сцены, шириной и акцентом на вокал"
        }
    }
}

enum EQPreset: String, CaseIterable, Identifiable, Codable {
    case flat = "flat"
    case bassBoost = "bass_boost"
    case vocal = "vocal"
    case electronic = "electronic"
    case rock = "rock"
    case pop = "pop"
    case acoustic = "acoustic"
    case custom = "custom"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .flat: return "Ровный"
        case .bassBoost: return "Бас+"
        case .vocal: return "Вокал"
        case .electronic: return "Электроника"
        case .rock: return "Рок"
        case .pop: return "Поп"
        case .acoustic: return "Акустика"
        case .custom: return "Свой"
        }
    }

    var gains: [Float] {
        switch self {
        case .flat:       return [0, 0, 0, 0, 0, 0]
        case .bassBoost:  return [6.5, 4.5, 1.0, 0.0, 1.0, 1.5]
        case .vocal:      return [-1.5, -0.5, 1.5, 4.0, 3.5, 1.0]
        case .electronic: return [5.5, 3.0, -1.0, 0.5, 3.0, 4.5]
        case .rock:       return [4.0, 2.0, -1.5, 1.5, 3.5, 4.0]
        case .pop:        return [2.5, 1.5, 0.5, 2.0, 3.0, 2.0]
        case .acoustic:   return [2.0, 1.0, 1.5, 2.0, 2.5, 3.0]
        case .custom:     return [0, 0, 0, 0, 0, 0]
        }
    }
}

struct ColorChoice: Identifiable, Hashable {
    let id: String
    let name: String
    let hex: String

    var color: Color { Color(hex: hex) }
    var nsColor: NSColor { NSColor(hex: hex) }
}

private struct PersistedThemePreferences: Codable {
    var backgroundPreset: AppBackgroundPreset
    var accentHex: String
    var iconBackgroundHex: String
    var iconGlyphHex: String
    var isLosslessEnabled: Bool
    var spatialAudioMode: SpatialAudioMode
    var systemSpatialOnAirPods: Bool?
    var isEQEnabled: Bool
    var eqPreset: EQPreset
    var eqGains: [Float]
}

@MainActor
final class ThemeSettings: ObservableObject {
    static let accentPresets: [ColorChoice] = [
        ColorChoice(id: "yandex", name: "Яндекс Жёлтый", hex: "#FED42B"),
        ColorChoice(id: "orange", name: "Оранжевый", hex: "#FF8A00"),
        ColorChoice(id: "apple", name: "Apple Красный", hex: "#FA2D48"),
        ColorChoice(id: "violet", name: "Моя волна", hex: "#A855F7"),
        ColorChoice(id: "cyan", name: "Неон Голубой", hex: "#38BDF8"),
        ColorChoice(id: "mint", name: "Изумрудный", hex: "#22C55E"),
    ]

    static let iconBackgroundPresets: [ColorChoice] = [
        ColorChoice(id: "yandex", name: "Яндекс Жёлтый", hex: "#FED42B"),
        ColorChoice(id: "carbon", name: "Чёрный карбон", hex: "#141416"),
        ColorChoice(id: "apple", name: "Apple Красный", hex: "#FA2D48"),
        ColorChoice(id: "violet", name: "Фиолетовый", hex: "#7C3AED"),
        ColorChoice(id: "orange", name: "Оранжевый", hex: "#FF6B00"),
        ColorChoice(id: "blue", name: "Синий", hex: "#2563EB"),
        ColorChoice(id: "white", name: "Белый", hex: "#F5F5F7"),
    ]

    static let iconGlyphPresets: [ColorChoice] = [
        ColorChoice(id: "black", name: "Чёрный", hex: "#000000"),
        ColorChoice(id: "white", name: "Белый", hex: "#FFFFFF"),
        ColorChoice(id: "yandex", name: "Яндекс Жёлтый", hex: "#FED42B"),
        ColorChoice(id: "red", name: "Красный", hex: "#FA2D48"),
        ColorChoice(id: "violet", name: "Фиолетовый", hex: "#A855F7"),
    ]

    static let eqBandLabels: [String] = ["60 Гц", "150 Гц", "400 Гц", "1 кГц", "3.5 кГц", "12 кГц"]
    static let eqBandFrequencies: [Float] = [60, 150, 400, 1000, 3500, 12000]

    private var isBootstrapping = true
    private var iconPersistTask: Task<Void, Never>?

    @Published var backgroundPreset: AppBackgroundPreset {
        didSet { persistAll() }
    }

    @Published var accentHex: String {
        didSet { persistAll() }
    }

    @Published var iconBackgroundHex: String {
        didSet {
            persistAll()
            applyDockIcon(persistBundleIcon: true)
        }
    }

    @Published var iconGlyphHex: String {
        didSet {
            persistAll()
            applyDockIcon(persistBundleIcon: true)
        }
    }

    @Published var isLosslessEnabled: Bool {
        didSet { persistAll() }
    }

    @Published var spatialAudioMode: SpatialAudioMode {
        didSet { persistAll() }
    }

    @Published var systemSpatialOnAirPods: Bool {
        didSet { persistAll() }
    }

    @Published var isEQEnabled: Bool {
        didSet { persistAll() }
    }

    @Published var eqPreset: EQPreset {
        didSet { persistAll() }
    }

    @Published var eqGains: [Float] {
        didSet { persistAll() }
    }

    private enum Keys {
        static let bgPreset = "patifon.bgPreset"
        static let accentHex = "patifon.accentHex"
        static let iconBgHex = "patifon.iconBgHex"
        static let iconGlyphHex = "patifon.iconGlyphHex"
        static let lossless = "patifon.audio.lossless"
        static let spatialMode = "patifon.audio.spatialMode"
        static let systemSpatial = "patifon.audio.systemSpatialOnAirPods"
        static let eqEnabled = "patifon.audio.eqEnabled"
        static let eqPreset = "patifon.audio.eqPreset"
        static let eqGains = "patifon.audio.eqGains"
    }

    private static var prefsFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        let dir = base.appendingPathComponent("Patifon", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("preferences.json")
    }

    private static var customIconPNGURL: URL {
        prefsFileURL.deletingLastPathComponent().appendingPathComponent("custom_app_icon.png")
    }

    var accentColor: Color { Color(hex: accentHex) }
    var iconBackgroundColor: Color { Color(hex: iconBackgroundHex) }
    var iconGlyphColor: Color { Color(hex: iconGlyphHex) }

    var isDefaultIcon: Bool {
        iconBackgroundHex.caseInsensitiveCompare("#FED42B") == .orderedSame
            && iconGlyphHex.caseInsensitiveCompare("#000000") == .orderedSame
    }

    var onAccentColor: Color {
        NSColor(hex: accentHex).isLightColor ? .black : .white
    }

    init() {

        if let data = try? Data(contentsOf: Self.prefsFileURL),
           let saved = try? JSONDecoder().decode(PersistedThemePreferences.self, from: data) {
            self.backgroundPreset = saved.backgroundPreset
            self.accentHex = saved.accentHex
            self.iconBackgroundHex = saved.iconBackgroundHex
            self.iconGlyphHex = saved.iconGlyphHex
            self.isLosslessEnabled = saved.isLosslessEnabled
            self.spatialAudioMode = saved.spatialAudioMode
            self.systemSpatialOnAirPods = saved.systemSpatialOnAirPods ?? true
            self.isEQEnabled = saved.isEQEnabled
            self.eqPreset = saved.eqPreset
            self.eqGains = saved.eqGains.count == 6 ? saved.eqGains : EQPreset.flat.gains
        } else {

            let defaults = UserDefaults.standard
            let savedBg = defaults.string(forKey: Keys.bgPreset).flatMap(AppBackgroundPreset.init(rawValue:))
            self.backgroundPreset = savedBg ?? .yandexDark
            self.accentHex = defaults.string(forKey: Keys.accentHex) ?? "#FED42B"
            self.iconBackgroundHex = defaults.string(forKey: Keys.iconBgHex) ?? "#FED42B"
            self.iconGlyphHex = defaults.string(forKey: Keys.iconGlyphHex) ?? "#000000"
            self.isLosslessEnabled = defaults.object(forKey: Keys.lossless) == nil ? true : defaults.bool(forKey: Keys.lossless)
            let savedSpatial = defaults.string(forKey: Keys.spatialMode).flatMap(SpatialAudioMode.init(rawValue:))
            self.spatialAudioMode = savedSpatial ?? .dolbyAtmos
            self.systemSpatialOnAirPods = defaults.object(forKey: Keys.systemSpatial) == nil ? true : defaults.bool(forKey: Keys.systemSpatial)
            self.isEQEnabled = defaults.object(forKey: Keys.eqEnabled) == nil ? true : defaults.bool(forKey: Keys.eqEnabled)
            let savedPreset = defaults.string(forKey: Keys.eqPreset).flatMap(EQPreset.init(rawValue:))
            self.eqPreset = savedPreset ?? .flat
            if let savedDoubles = defaults.array(forKey: Keys.eqGains) as? [Double], savedDoubles.count == 6 {
                self.eqGains = savedDoubles.map(Float.init)
            } else {
                self.eqGains = EQPreset.flat.gains
            }
        }
        self.isBootstrapping = false
    }

    private func persistAll() {
        guard !isBootstrapping else { return }

        let payload = PersistedThemePreferences(
            backgroundPreset: backgroundPreset,
            accentHex: accentHex,
            iconBackgroundHex: iconBackgroundHex,
            iconGlyphHex: iconGlyphHex,
            isLosslessEnabled: isLosslessEnabled,
            spatialAudioMode: spatialAudioMode,
            systemSpatialOnAirPods: systemSpatialOnAirPods,
            isEQEnabled: isEQEnabled,
            eqPreset: eqPreset,
            eqGains: eqGains
        )
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: Self.prefsFileURL, options: [.atomic])
        }

        let defaults = UserDefaults.standard
        defaults.set(backgroundPreset.rawValue, forKey: Keys.bgPreset)
        defaults.set(accentHex, forKey: Keys.accentHex)
        defaults.set(iconBackgroundHex, forKey: Keys.iconBgHex)
        defaults.set(iconGlyphHex, forKey: Keys.iconGlyphHex)
        defaults.set(isLosslessEnabled, forKey: Keys.lossless)
        defaults.set(spatialAudioMode.rawValue, forKey: Keys.spatialMode)
        defaults.set(systemSpatialOnAirPods, forKey: Keys.systemSpatial)
        defaults.set(isEQEnabled, forKey: Keys.eqEnabled)
        defaults.set(eqPreset.rawValue, forKey: Keys.eqPreset)
        defaults.set(eqGains.map(Double.init), forKey: Keys.eqGains)
    }

    func selectEQPreset(_ preset: EQPreset) {
        eqPreset = preset
        if preset != .custom {
            eqGains = preset.gains
        }
    }

    func setEQBand(_ index: Int, gain: Float) {
        guard eqGains.indices.contains(index) else { return }
        let clamped = max(-12, min(12, gain))
        eqGains[index] = clamped
        eqPreset = .custom
    }

    func resetEQ() {
        eqPreset = .flat
        eqGains = EQPreset.flat.gains
    }

    func resetToYandexDefault() {
        backgroundPreset = .yandexDark
        accentHex = "#FED42B"
        iconBackgroundHex = "#FED42B"
        iconGlyphHex = "#000000"
    }

    func applyDockIcon(persistBundleIcon: Bool = true) {
        let image = renderCustomIcon(size: 512)
        NSApp.applicationIconImage = image

        guard persistBundleIcon, !isBootstrapping else { return }

        iconPersistTask?.cancel()
        iconPersistTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            if Task.isCancelled { return }
            guard let self else { return }
            let hiResIcon = self.renderCustomIcon(size: 512)

            if let tiff = hiResIcon.tiffRepresentation,
               let rep = NSBitmapImageRep(data: tiff),
               let pngData = rep.representation(using: .png, properties: [:]) {
                try? pngData.write(to: Self.customIconPNGURL, options: [.atomic])
            }
        }
    }

    func renderCustomIcon(size: CGFloat) -> NSImage {
        let nsSize = NSSize(width: size, height: size)
        let image = NSImage(size: nsSize)
        image.lockFocus()
        defer { image.unlockFocus() }

        guard let ctx = NSGraphicsContext.current?.cgContext else { return image }

        let pad = size * 0.09
        let rect = CGRect(x: pad, y: pad, width: size - pad * 2, height: size - pad * 2)
        let radius = rect.width * 0.225
        let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()

        let bgNS = NSColor(hex: iconBackgroundHex)
        ctx.setFillColor(bgNS.cgColor)
        ctx.fill(rect)

        let glossColors = [
            NSColor.white.withAlphaComponent(0.14).cgColor,
            NSColor.clear.cgColor,
            NSColor.black.withAlphaComponent(0.12).cgColor,
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glossColors, locations: [0, 0.45, 1]) {
            ctx.drawLinearGradient(
                gradient,
                start: CGPoint(x: rect.midX, y: rect.maxY),
                end: CGPoint(x: rect.midX, y: rect.minY),
                options: []
            )
        }

        if let maskSource = PatifonBrand.logoNSImage(white: true),
           let cgMask = maskSource.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            let maxLogoDim = rect.width * 0.72
            let aspect = CGFloat(cgMask.width) / max(1, CGFloat(cgMask.height))
            let logoW = aspect >= 1 ? maxLogoDim : maxLogoDim * aspect
            let logoH = aspect >= 1 ? maxLogoDim / aspect : maxLogoDim
            let logoRect = CGRect(
                x: rect.midX - logoW / 2,
                y: rect.midY - logoH / 2,
                width: logoW,
                height: logoH
            )
            ctx.saveGState()
            ctx.clip(to: logoRect, mask: cgMask)
            ctx.setFillColor(NSColor(hex: iconGlyphHex).cgColor)
            ctx.fill(logoRect)
            ctx.restoreGState()
        }

        ctx.restoreGState()
        return image
    }
}

extension Color {
    init(hex: String) {
        let ns = NSColor(hex: hex)
        self.init(nsColor: ns)
    }

    func toHex() -> String? {
        NSColor(self).toHex()
    }
}

extension NSColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: CGFloat
        if cleaned.count == 6 {
            r = CGFloat((int >> 16) & 0xFF) / 255.0
            g = CGFloat((int >> 8) & 0xFF) / 255.0
            b = CGFloat(int & 0xFF) / 255.0
        } else {
            r = 1.0; g = 0.83; b = 0.17
        }
        self.init(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }

    func toHex() -> String? {
        guard let rgb = usingColorSpace(.sRGB) else { return nil }
        let r = Int(round(rgb.redComponent * 255))
        let g = Int(round(rgb.greenComponent * 255))
        let b = Int(round(rgb.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }

    var isLightColor: Bool {
        guard let rgb = usingColorSpace(.sRGB) else { return false }
        let lum = 0.299 * rgb.redComponent + 0.587 * rgb.greenComponent + 0.114 * rgb.blueComponent
        return lum > 0.62
    }
}
