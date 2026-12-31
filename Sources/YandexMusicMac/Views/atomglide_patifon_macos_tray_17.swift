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

struct MenuBarPlayerView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @EnvironmentObject private var routeMonitor: AudioRouteMonitor
    @ObservedObject var player: AudioPlayerManager
    let onOpenMainWindow: () -> Void
    let onOpenFullPlayer: () -> Void

    var body: some View {
        VStack(spacing: 14) {

            HStack(spacing: 12) {
                if let url = player.currentTrack?.coverURL(size: "200x200") {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.1))
                    }
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                } else {
                    PatifonAppBadge(size: 52, cornerRadius: 11)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(player.currentTrack?.fullTitle ?? PatifonBrand.name)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(player.currentTrack?.artistsText ?? "Ничего не играет")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(1)

                    if player.currentTrack != nil {
                        HStack(spacing: 6) {
                            Text(player.activeQualityLabel)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(player.isPlayingLossless ? theme.onAccentColor : .white.opacity(0.8))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    player.isPlayingLossless ? theme.accentColor : Color.white.opacity(0.14),
                                    in: Capsule()
                                )

                            let isSystemSpatial = routeMonitor.isAirPodsConnected && theme.systemSpatialOnAirPods
                            if isSystemSpatial || theme.spatialAudioMode == .dolbyAtmos {
                                DolbyAtmosLogoView(height: 9, color: .white.opacity(0.9))
                                    .padding(.horizontal, 6.5)
                                    .padding(.vertical, 3)
                                    .background(Color.white.opacity(0.14), in: Capsule())
                            } else if let spatial = theme.spatialAudioMode.shortBadge {
                                Text(spatial)
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.85))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.white.opacity(0.14), in: Capsule())
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
            }

            VStack(spacing: 4) {
                Slider(
                    value: Binding(
                        get: { player.currentTime },
                        set: { player.seek(to: $0) }
                    ),
                    in: 0...max(player.duration, 1)
                )
                .controlSize(.small)
                .tint(theme.accentColor)
                .disabled(player.currentTrack == nil)

                HStack {
                    Text(formatTime(player.currentTime))
                    Spacer()
                    Text("-\(formatTime(max(0, player.duration - player.currentTime)))")
                }
                .font(.system(size: 10).monospacedDigit())
                .foregroundStyle(.white.opacity(0.5))
            }

            HStack(spacing: 24) {
                Button { player.isShuffled.toggle() } label: {
                    Image(systemName: "shuffle")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(player.isShuffled ? theme.accentColor : .white.opacity(0.55))
                }
                .buttonStyle(.plain)

                Button { player.previousTrack() } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.white)
                }
                .buttonStyle(ApplePressableStyle())
                .disabled(player.currentTrack == nil)

                Button { player.togglePlayPause() } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(theme.accentColor)
                }
                .buttonStyle(ApplePressableStyle())
                .disabled(player.currentTrack == nil)

                Button { player.nextTrack() } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.white)
                }
                .buttonStyle(ApplePressableStyle())
                .disabled(player.currentTrack == nil)

                Button { player.isRepeatOne.toggle() } label: {
                    Image(systemName: player.isRepeatOne ? "repeat.1" : "repeat")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(player.isRepeatOne ? theme.accentColor : .white.opacity(0.55))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Image(systemName: player.volume == 0 ? "speaker.slash.fill" : "speaker.wave.1.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.55))
                Slider(value: $player.volume, in: 0...1)
                    .controlSize(.small)
                    .tint(.white)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.55))
            }

            Divider().overlay(.white.opacity(0.10))

            HStack(spacing: 8) {
                Button {
                    onOpenMainWindow()
                } label: {
                    Label("Открыть", systemImage: "macwindow")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(ApplePressableStyle())

                Button {
                    onOpenFullPlayer()
                } label: {
                    Label("Фулл-плеер", systemImage: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(theme.accentColor.opacity(0.22), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .foregroundStyle(theme.accentColor)
                }
                .buttonStyle(ApplePressableStyle())
            }
        }
        .padding(16)
        .frame(width: 310)
        .background(Color(red: 0.09, green: 0.09, blue: 0.10))
        .preferredColorScheme(.dark)
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
