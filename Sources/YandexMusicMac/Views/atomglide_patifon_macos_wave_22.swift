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

struct MyWaveView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @EnvironmentObject private var routeMonitor: AudioRouteMonitor
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var player: AudioPlayerManager
    let likedTracks: [YandexTrack]
    let chartTracks: [YandexTrack]

    enum WaveMood: String, CaseIterable, Identifiable {
        case any = "Любое"
        case energetic = "Бодрое"
        case calm = "Спокойное"
        case happy = "Весёлое"
        case melancholic = "Грустное"

        var id: String { rawValue }

        var palette: (Color, Color, Color) {
            switch self {
            case .any:
                return (Color(hex: "#FED42B"), Color(hex: "#FF6B00"), Color(hex: "#A855F7"))
            case .energetic:
                return (Color(hex: "#FF453A"), Color(hex: "#FF9F0A"), Color(hex: "#FED42B"))
            case .calm:
                return (Color(hex: "#38BDF8"), Color(hex: "#6366F1"), Color(hex: "#2DD4BF"))
            case .happy:
                return (Color(hex: "#FDE047"), Color(hex: "#4ADE80"), Color(hex: "#FB923C"))
            case .melancholic:
                return (Color(hex: "#818CF8"), Color(hex: "#C084FC"), Color(hex: "#3B82F6"))
            }
        }
    }

    enum WaveCharacter: String, CaseIterable, Identifiable {
        case favorite = "Любимое"
        case mixed = "Смешанное"
        case chart = "Популярное"

        var id: String { rawValue }
    }

    @State private var mood: WaveMood = .any
    @State private var character: WaveCharacter = .mixed
    @State private var isWaveActive: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {

            ZStack {

                TimelineView(.animation(minimumInterval: reduceMotion ? 1.0 : (1.0 / 60.0))) { timeline in
                    let t = reduceMotion ? 0.0 : timeline.date.timeIntervalSinceReferenceDate
                    let speed = (player.isPlaying && isWaveActive) ? 1.15 : 0.45
                    let colors = mood.palette

                    ZStack {
                        Color.black.opacity(0.65)

                        Circle()
                            .fill(colors.0.opacity(0.55))
                            .frame(width: 340, height: 340)
                            .blur(radius: 90)
                            .offset(
                                x: CGFloat(cos(t * 0.7 * speed) * 110),
                                y: CGFloat(sin(t * 0.55 * speed) * 55)
                            )

                        Circle()
                            .fill(colors.1.opacity(0.50))
                            .frame(width: 310, height: 310)
                            .blur(radius: 95)
                            .offset(
                                x: CGFloat(sin(t * 0.62 * speed + 1.4) * 130),
                                y: CGFloat(cos(t * 0.8 * speed) * 65)
                            )

                        Circle()
                            .fill(colors.2.opacity(0.48))
                            .frame(width: 300, height: 300)
                            .blur(radius: 100)
                            .offset(
                                x: CGFloat(cos(t * 0.5 * speed + 2.8) * 100),
                                y: CGFloat(sin(t * 0.75 * speed + 1.0) * 70)
                            )

                        ForEach(0..<3, id: \.self) { ring in
                            let phase = (t * (player.isPlaying ? 0.65 : 0.25) + Double(ring) * 0.33).truncatingRemainder(dividingBy: 1.0)
                            Circle()
                                .stroke(
                                    LinearGradient(
                                        colors: [colors.0.opacity(0.55), colors.2.opacity(0.4)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1.5
                                )
                                .frame(
                                    width: 116 + CGFloat(phase) * 190,
                                    height: 116 + CGFloat(phase) * 190
                                )
                                .opacity(reduceMotion ? 0.18 : (1.0 - phase) * 0.55)
                        }
                    }
                }
                .animation(.spring(response: 0.65, dampingFraction: 1.0), value: mood)

                VStack(spacing: 18) {
                    Text("МОЯ ВОЛНА")
                        .font(.system(size: 11.5, weight: .black))
                        .tracking(1.6)
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(.ultraThinMaterial, in: Capsule())

                    Button {
                        toggleOrStartWave()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 108, height: 108)
                                .overlay(
                                    Circle()
                                        .stroke(
                                            LinearGradient(
                                                colors: [.white.opacity(0.55), .white.opacity(0.12)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 1.5
                                        )
                                )
                                .shadow(color: mood.palette.0.opacity(0.45), radius: 28, y: 10)

                            Image(systemName: (player.isPlaying && isWaveActive) ? "pause.fill" : "play.fill")
                                .font(.system(size: 38, weight: .bold))
                                .foregroundStyle(.white)
                                .offset(x: (player.isPlaying && isWaveActive) ? 0 : 3)
                        }
                    }
                    .buttonStyle(ApplePressableStyle())

                    VStack(spacing: 6) {
                        Text(isWaveActive && player.currentTrack != nil ? (player.currentTrack?.fullTitle ?? "Моя волна") : "Бесконечный поток музыки")
                            .font(.system(size: 26, weight: .bold))
                            .tracking(-0.4)
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(
                            isWaveActive && player.currentTrack != nil
                                ? (player.currentTrack?.artistsText ?? "")
                                : "Настроение: \(mood.rawValue.lowercased()) · \(character.rawValue.lowercased())"
                        )
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.76))
                        .lineLimit(1)
                    }

                    HStack(spacing: 8) {
                        if theme.isLosslessEnabled {
                            Label("Lossless", systemImage: "waveform")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(.white.opacity(0.14), in: Capsule())
                        }
                        let isSystemSpatial = routeMonitor.isAirPodsConnected && theme.systemSpatialOnAirPods
                        if isSystemSpatial || theme.spatialAudioMode == .dolbyAtmos {
                            DolbyAtmosLogoView(height: 11, color: .white.opacity(0.92))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(.white.opacity(0.14), in: Capsule())
                        } else if let spatial = theme.spatialAudioMode.shortBadge {
                            Label(spatial, systemImage: "hifispeaker.2.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(.white.opacity(0.14), in: Capsule())
                        }
                    }
                }
                .padding(32)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 390)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(.white.opacity(0.16), lineWidth: 1)
            )

            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Настроение волны")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)

                    HStack(spacing: 10) {
                        ForEach(WaveMood.allCases) { item in
                            let selected = mood == item
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 1.0)) {
                                    mood = item
                                }
                                startFreshWave()
                            } label: {
                                HStack(spacing: 7) {
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [item.palette.0, item.palette.2],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 10, height: 10)
                                    Text(item.rawValue)
                                        .font(.system(size: 13.5, weight: selected ? .bold : .medium))
                                }
                                .foregroundStyle(selected ? .black : .white.opacity(0.88))
                                .padding(.horizontal, 15)
                                .padding(.vertical, 9)
                                .background(
                                    Capsule().fill(selected ? Color.white : Color.white.opacity(0.08))
                                )
                                .overlay(
                                    Capsule().stroke(.white.opacity(selected ? 0 : 0.12), lineWidth: 1)
                                )
                            }
                            .buttonStyle(ApplePressableStyle())
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Характер подборки")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)

                    HStack(spacing: 10) {
                        ForEach(WaveCharacter.allCases) { item in
                            let selected = character == item
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 1.0)) {
                                    character = item
                                }
                                startFreshWave()
                            } label: {
                                Text(item.rawValue)
                                    .font(.system(size: 13.5, weight: selected ? .bold : .medium))
                                    .foregroundStyle(selected ? theme.onAccentColor : .white.opacity(0.85))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 9)
                                    .background(
                                        Capsule().fill(selected ? theme.accentColor : Color.white.opacity(0.08))
                                    )
                            }
                            .buttonStyle(ApplePressableStyle())
                        }
                    }
                }
            }
            .padding(22)
            .background(theme.backgroundPreset.sidebarColor.opacity(0.85), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(.white.opacity(0.09), lineWidth: 1))
        }
    }

    private func toggleOrStartWave() {
        if isWaveActive && player.currentTrack != nil {
            player.togglePlayPause()
        } else {
            startFreshWave()
        }
    }

    private func startFreshWave() {
        let pool: [YandexTrack]
        switch character {
        case .favorite:
            pool = (likedTracks.isEmpty ? chartTracks : likedTracks).shuffled()
        case .chart:
            pool = (chartTracks.isEmpty ? likedTracks : chartTracks).shuffled()
        case .mixed:
            pool = (likedTracks + chartTracks).shuffled()
        }
        guard let first = pool.first else { return }
        isWaveActive = true
        player.isShuffled = true
        player.play(track: first, in: pool)
    }
}
