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

struct EqualizerPanelView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @EnvironmentObject private var routeMonitor: AudioRouteMonitor
    @ObservedObject var player: AudioPlayerManager

    private var isControlledBySystemPanel: Bool {
        routeMonitor.isAirPodsConnected && theme.systemSpatialOnAirPods
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {

            HStack(spacing: 12) {
                Image(systemName: "slider.vertical.3")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(theme.accentColor)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 10) {
                        Text("Эквалайзер")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                        if isControlledBySystemPanel || theme.spatialAudioMode == .dolbyAtmos {
                            DolbyAtmosLogoView(height: 11, color: .white.opacity(0.82))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.white.opacity(0.08), in: Capsule())
                        }
                    }
                    Text("6-полосный живой DSP · \(theme.eqPreset.title)")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Button("Сбросить") {
                    withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) {
                        theme.resetEQ()
                        syncPlayer()
                    }
                }
                .buttonStyle(ApplePressableStyle())
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.78))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.white.opacity(0.08), in: Capsule())

                Toggle("", isOn: $theme.isEQEnabled)
                    .labelsHidden()
                    .tint(theme.accentColor)
                    .onChange(of: theme.isEQEnabled) { _, _ in
                        syncPlayer()
                    }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(EQPreset.allCases) { preset in
                        let selected = theme.eqPreset == preset
                        Button {
                            withAnimation(.spring(response: 0.32, dampingFraction: 1.0)) {
                                theme.selectEQPreset(preset)
                                syncPlayer()
                            }
                        } label: {
                            Text(preset.title)
                                .font(.system(size: 12.5, weight: selected ? .bold : .medium))
                                .foregroundStyle(selected ? theme.onAccentColor : .white.opacity(0.8))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 6.5)
                                .background(
                                    Capsule().fill(selected ? theme.accentColor : Color.white.opacity(0.08))
                                )
                        }
                        .buttonStyle(ApplePressableStyle())
                    }
                }
            }

            HStack(spacing: 12) {

                VStack {
                    Text("+12 дБ")
                    Spacer()
                    Text("0 дБ")
                    Spacer()
                    Text("-12 дБ")
                }
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .foregroundStyle(.white.opacity(0.4))
                .frame(width: 42, height: 156, alignment: .trailing)
                .padding(.bottom, 22)
                .padding(.top, 20)

                ForEach(0..<6, id: \.self) { index in
                    let gain = theme.eqGains.indices.contains(index) ? theme.eqGains[index] : 0
                    EQBandFader(
                        label: ThemeSettings.eqBandLabels[index],
                        gain: gain,
                        accent: theme.isEQEnabled ? theme.accentColor : .white.opacity(0.35),
                        isEnabled: theme.isEQEnabled
                    ) { newGain in
                        theme.setEQBand(index, gain: newGain)
                        syncPlayer()
                    }
                }
            }
            .opacity(theme.isEQEnabled ? 1.0 : 0.48)
            .animation(.easeInOut(duration: 0.18), value: theme.isEQEnabled)

            Divider().overlay(.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 10) {
                if routeMonitor.isAirPodsConnected {
                    HStack(spacing: 10) {
                        Image(systemName: "airpodspro")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(theme.accentColor)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(
                                isControlledBySystemPanel
                                    ? "Пространственное аудио через Пункт управления macOS"
                                    : "AirPods · Ручное управление эффектами в приложении"
                            )
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.9))

                            Text(routeMonitor.outputDeviceName)
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.5))
                        }

                        Spacer()

                        Toggle(isOn: $theme.systemSpatialOnAirPods) {
                            Text("Через панель macOS")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.72))
                        }
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .tint(theme.accentColor)
                        .onChange(of: theme.systemSpatialOnAirPods) { _, _ in
                            syncPlayer()
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                }

                HStack(spacing: 12) {
                    HStack(spacing: 6) {
                        ForEach(SpatialAudioMode.allCases) { mode in
                            let selected = !isControlledBySystemPanel && theme.spatialAudioMode == mode
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) {
                                    theme.spatialAudioMode = mode
                                    syncPlayer()
                                }
                            } label: {
                                Text(mode.title)
                                    .font(.system(size: 12, weight: selected ? .bold : .medium))
                                    .foregroundStyle(selected ? theme.onAccentColor : .white.opacity(0.75))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule().fill(selected ? theme.accentColor : Color.white.opacity(0.08))
                                    )
                            }
                            .buttonStyle(ApplePressableStyle())
                            .disabled(isControlledBySystemPanel)
                        }
                    }
                    .opacity(isControlledBySystemPanel ? 0.38 : 1.0)
                    .help(
                        isControlledBySystemPanel
                            ? "Отключите системное Пространственное аудио, чтобы выбрать режим вручную"
                            : "Выбор пространственного режима звучания"
                    )

                    Spacer()

                    Toggle(isOn: $theme.isLosslessEnabled) {
                        Label("Lossless", systemImage: "waveform")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .tint(theme.accentColor)
                    .onChange(of: theme.isLosslessEnabled) { _, _ in
                        syncPlayer()
                    }
                }
            }
        }
        .padding(22)
        .background(theme.backgroundPreset.sidebarColor.opacity(0.90), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.white.opacity(0.10), lineWidth: 1)
        )
        .onChange(of: routeMonitor.isAirPodsConnected) { _, _ in
            syncPlayer()
        }
    }

    private func syncPlayer() {
        player.syncAudioSettings(
            lossless: theme.isLosslessEnabled,
            spatial: theme.spatialAudioMode,
            systemSpatialActive: isControlledBySystemPanel,
            eqEnabled: theme.isEQEnabled,
            eqGains: theme.eqGains
        )
    }
}

private struct EQBandFader: View {
    let label: String
    let gain: Float
    let accent: Color
    let isEnabled: Bool
    let onChange: (Float) -> Void

    @State private var isDragging = false

    var body: some View {
        VStack(spacing: 8) {
            Text(formattedGain)
                .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                .foregroundStyle(isDragging ? accent : .white.opacity(0.68))
                .frame(height: 14)

            GeometryReader { geo in
                let h = max(1, geo.size.height)
                let midY = h / 2.0
                let normalized = CGFloat((gain + 12.0) / 24.0)
                let thumbY = (1.0 - normalized) * h
                let fillTop = min(midY, thumbY)
                let fillHeight = max(2, abs(thumbY - midY))

                ZStack(alignment: .top) {

                    Capsule()
                        .fill(.white.opacity(0.12))
                        .frame(width: 6, height: h)

                    Rectangle()
                        .fill(.white.opacity(0.32))
                        .frame(width: 14, height: 1)
                        .offset(y: midY - 0.5)

                    Capsule()
                        .fill(accent)
                        .frame(width: 6, height: fillHeight)
                        .offset(y: fillTop)

                    Circle()
                        .fill(.white)
                        .frame(width: isDragging ? 20 : 16, height: isDragging ? 20 : 16)
                        .shadow(color: .black.opacity(0.45), radius: 5, y: 2)
                        .offset(y: max(0, min(h - (isDragging ? 20 : 16), thumbY - (isDragging ? 10 : 8))))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard isEnabled else { return }
                            isDragging = true
                            let clampedY = max(0, min(h, value.location.y))
                            let norm = 1.0 - (clampedY / h)
                            let rawGain = Float(norm * 24.0 - 12.0)

                            let snapped = abs(rawGain) < 0.45 ? 0 : (round(rawGain * 2) / 2)
                            onChange(snapped)
                        }
                        .onEnded { _ in
                            isDragging = false
                        }
                )
                .animation(.spring(response: 0.2, dampingFraction: 0.9), value: isDragging)
            }
            .frame(height: 156)

            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
    }

    private var formattedGain: String {
        if abs(gain) < 0.05 { return "0" }
        return String(format: "%+.0f", gain)
    }
}
