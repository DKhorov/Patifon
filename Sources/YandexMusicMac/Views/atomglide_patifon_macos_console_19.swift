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

struct SettingsView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @EnvironmentObject private var routeMonitor: AudioRouteMonitor
    @ObservedObject var player: AudioPlayerManager
    let profile: UserProfile
    let onOpenProfile: () -> Void
    let onSignOut: () -> Void

    private var isControlledBySystemPanel: Bool {
        routeMonitor.isAirPodsConnected && theme.systemSpatialOnAirPods
    }

    enum SettingsTab: String, CaseIterable, Identifiable {
        case appearance = "Оформление"
        case audio = "Звук"

        var id: String { rawValue }
    }

    @State private var activeTab: SettingsTab = .appearance

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Настройки")
                        .font(.system(size: 32, weight: .bold))
                        .tracking(-0.5)
                        .foregroundStyle(.white)
                    Text("Оформление, Lossless и Spatial Audio / 3D Effect")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()

                if activeTab == .appearance {
                    Button {
                        theme.resetToYandexDefault()
                    } label: {
                        Text("Сбросить на Яндекс")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(.white.opacity(0.10), in: Capsule())
                    }
                    .buttonStyle(ApplePressableStyle())
                }
            }

            HStack(spacing: 6) {
                ForEach(SettingsTab.allCases) { tab in
                    let selected = activeTab == tab
                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 1.0)) {
                            activeTab = tab
                        }
                    } label: {
                        Text(tab.rawValue)
                            .font(.system(size: 13.5, weight: selected ? .bold : .medium))
                            .foregroundStyle(selected ? theme.onAccentColor : .white.opacity(0.75))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(selected ? theme.accentColor : Color.white.opacity(0.08))
                            )
                    }
                    .buttonStyle(ApplePressableStyle())
                }
            }

            switch activeTab {
            case .appearance:
                appearanceTab
            case .audio:
                audioTab
            }

            HStack {
                Spacer()
                Text(PatifonBrand.copyright)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.38))
                Spacer()
            }
            .padding(.top, 10)
            .padding(.bottom, 6)
        }
    }

    private var appearanceTab: some View {
        VStack(alignment: .leading, spacing: 22) {
            settingsCard(title: "Значок приложения (Dock и интерфейс)", icon: "app.badge") {
                HStack(alignment: .top, spacing: 28) {
                    VStack(spacing: 10) {
                        PatifonAppBadge(size: 104, cornerRadius: 24)
                            .shadow(color: theme.iconBackgroundColor.opacity(0.45), radius: 22, y: 8)
                        Text("Предпросмотр")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .padding(.top, 4)

                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Фон значка")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.88))
                                Spacer()
                                ColorPicker(
                                    "",
                                    selection: Binding(
                                        get: { theme.iconBackgroundColor },
                                        set: { if let hex = $0.toHex() { theme.iconBackgroundHex = hex } }
                                    ),
                                    supportsOpacity: false
                                )
                                .labelsHidden()
                            }

                            HStack(spacing: 10) {
                                ForEach(ThemeSettings.iconBackgroundPresets) { choice in
                                    colorSwatch(
                                        color: choice.color,
                                        selected: theme.iconBackgroundHex.caseInsensitiveCompare(choice.hex) == .orderedSame,
                                        tooltip: choice.name
                                    ) {
                                        theme.iconBackgroundHex = choice.hex
                                    }
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Цвет логотипа на значке")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.88))
                                Spacer()
                                ColorPicker(
                                    "",
                                    selection: Binding(
                                        get: { theme.iconGlyphColor },
                                        set: { if let hex = $0.toHex() { theme.iconGlyphHex = hex } }
                                    ),
                                    supportsOpacity: false
                                )
                                .labelsHidden()
                            }

                            HStack(spacing: 10) {
                                ForEach(ThemeSettings.iconGlyphPresets) { choice in
                                    colorSwatch(
                                        color: choice.color,
                                        selected: theme.iconGlyphHex.caseInsensitiveCompare(choice.hex) == .orderedSame,
                                        tooltip: choice.name
                                    ) {
                                        theme.iconGlyphHex = choice.hex
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            settingsCard(title: "Фон и цветовая тема", icon: "paintpalette.fill") {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Фон приложения")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.88))

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 12)], spacing: 12) {
                            ForEach(AppBackgroundPreset.allCases) { preset in
                                let selected = theme.backgroundPreset == preset
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 1.0)) {
                                        theme.backgroundPreset = preset
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        ZStack(alignment: .topTrailing) {
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(preset.canvasColor)
                                            RadialGradient(
                                                colors: [preset.glowPrimary.opacity(0.65), preset.glowSecondary.opacity(0.25), .clear],
                                                center: UnitPoint(x: 0.9, y: 0.1),
                                                startRadius: 2,
                                                endRadius: 80
                                            )
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        }
                                        .frame(height: 54)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .stroke(selected ? theme.accentColor : .white.opacity(0.14), lineWidth: selected ? 2 : 1)
                                        )

                                        Text(preset.title)
                                            .font(.system(size: 12, weight: selected ? .bold : .medium))
                                            .foregroundStyle(selected ? theme.accentColor : .white.opacity(0.85))
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider().overlay(.white.opacity(0.08))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Акцентный цвет интерфейса")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.88))
                            Spacer()
                            ColorPicker(
                                "",
                                selection: Binding(
                                    get: { theme.accentColor },
                                    set: { if let hex = $0.toHex() { theme.accentHex = hex } }
                                ),
                                supportsOpacity: false
                            )
                            .labelsHidden()
                        }

                        HStack(spacing: 12) {
                            ForEach(ThemeSettings.accentPresets) { choice in
                                colorSwatch(
                                    color: choice.color,
                                    selected: theme.accentHex.caseInsensitiveCompare(choice.hex) == .orderedSame,
                                    tooltip: choice.name
                                ) {
                                    theme.accentHex = choice.hex
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var audioTab: some View {
        VStack(alignment: .leading, spacing: 22) {
            EqualizerPanelView(player: player)

            settingsCard(title: "Качество звука Lossless", icon: "waveform") {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(isOn: $theme.isLosslessEnabled) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text("Аудио Lossless (FLAC)")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(.white)
                                Text("LOSSLESS")
                                    .font(.system(size: 9.5, weight: .black))
                                    .tracking(0.6)
                                    .foregroundStyle(theme.onAccentColor)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(theme.accentColor, in: Capsule())
                            }
                            Text("Запрашивает поток без сжатия FLAC от Яндекс Музыки (при недоступности автоматически использует максимальный битрейт 320 кбит/с). Применяется со следующего трека.")
                                .font(.system(size: 12.5))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }
                    .tint(theme.accentColor)
                    .onChange(of: theme.isLosslessEnabled) { _, newValue in
                        player.syncAudioSettings(
                            lossless: newValue,
                            spatial: theme.spatialAudioMode,
                            systemSpatialActive: isControlledBySystemPanel,
                            eqEnabled: theme.isEQEnabled,
                            eqGains: theme.eqGains
                        )
                    }

                    if player.currentTrack != nil {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(theme.accentColor)
                            Text("Текущий поток: \(player.activeQualityLabel)")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }

            settingsCard(
                title: "Пространственное звучание и 3D Effect",
                icon: "hifispeaker.2.fill",
                trailing: {
                    DolbyAtmosLogoView(height: 13, color: .white.opacity(0.84))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.07), in: Capsule())
                }
            ) {
                VStack(alignment: .leading, spacing: 12) {
                    if routeMonitor.isAirPodsConnected {
                        Toggle(isOn: $theme.systemSpatialOnAirPods) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Пространственное аудио через Пункт управления macOS (AirPods)")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(.white)
                                Text("Устройство: \(routeMonitor.outputDeviceName). Когда включено — ручные режимы ниже отключены.")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.white.opacity(0.58))
                            }
                        }
                        .tint(theme.accentColor)
                        .onChange(of: theme.systemSpatialOnAirPods) { _, _ in
                            player.syncAudioSettings(
                                lossless: theme.isLosslessEnabled,
                                spatial: theme.spatialAudioMode,
                                systemSpatialActive: isControlledBySystemPanel,
                                eqEnabled: theme.isEQEnabled,
                                eqGains: theme.eqGains
                            )
                        }
                    } else {
                        Text("Устройство: \(routeMonitor.outputDeviceName) — доступны встроенные пространственные режимы и 3D Effect.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.white.opacity(0.6))
                    }

                    VStack(spacing: 10) {
                        ForEach(SpatialAudioMode.allCases) { mode in
                            let selected = !isControlledBySystemPanel && theme.spatialAudioMode == mode
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) {
                                    theme.spatialAudioMode = mode
                                    player.syncAudioSettings(
                                        lossless: theme.isLosslessEnabled,
                                        spatial: mode,
                                        systemSpatialActive: isControlledBySystemPanel,
                                        eqEnabled: theme.isEQEnabled,
                                        eqGains: theme.eqGains
                                    )
                                }
                            } label: {
                                HStack(spacing: 14) {
                                    ZStack {
                                        Circle()
                                            .fill(selected ? theme.accentColor : .white.opacity(0.08))
                                            .frame(width: 36, height: 36)
                                        Image(systemName: mode == .dolbyAtmos ? "dot.radiowaves.left.and.right" : (mode == .spatialStereo ? "speaker.wave.3.fill" : "headphones"))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(selected ? theme.onAccentColor : .white.opacity(0.75))
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 8) {
                                            Text(mode.title)
                                                .font(.system(size: 14.5, weight: .bold))
                                                .foregroundStyle(.white)
                                            if mode == .dolbyAtmos {
                                                Text("3D")
                                                    .font(.system(size: 9, weight: .black))
                                                    .foregroundStyle(.white)
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(Color(hex: "#0A84FF"), in: Capsule())
                                            }
                                        }
                                        Text(mode.subtitle)
                                            .font(.system(size: 12))
                                            .foregroundStyle(.white.opacity(0.58))
                                    }

                                    Spacer()

                                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 18))
                                        .foregroundStyle(selected ? theme.accentColor : .white.opacity(0.25))
                                }
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(selected ? theme.accentColor.opacity(0.12) : .white.opacity(0.04))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(selected ? theme.accentColor.opacity(0.6) : .white.opacity(0.08), lineWidth: 1)
                                )
                            }
                            .buttonStyle(ApplePressableStyle())
                            .disabled(isControlledBySystemPanel)
                        }
                    }
                    .opacity(isControlledBySystemPanel ? 0.42 : 1.0)
                }
            }
        }
    }

    private func settingsCard<Content: View>(
        title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        settingsCard(title: title, icon: icon, trailing: { EmptyView() }, content: content)
    }

    private func settingsCard<Trailing: View, Content: View>(
        title: String,
        icon: String,
        @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.accentColor)
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                Spacer(minLength: 8)
                trailing()
            }
            content()
        }
        .padding(20)
        .background(theme.backgroundPreset.sidebarColor.opacity(0.88), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.09), lineWidth: 1)
        )
    }

    private func colorSwatch(
        color: Color,
        selected: Bool,
        tooltip: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(color)
                    .frame(width: 28, height: 28)
                    .overlay(Circle().stroke(.white.opacity(0.22), lineWidth: 1))
                if selected {
                    Circle()
                        .stroke(.white, lineWidth: 2.5)
                        .frame(width: 35, height: 35)
                }
            }
        }
        .buttonStyle(.plain)
        .help(tooltip)
    }
}
