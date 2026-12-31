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

struct ProfileView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @ObservedObject var player: AudioPlayerManager
    let profile: UserProfile
    let likedCount: Int
    let playlistsCount: Int
    @ObservedObject var stats: ListeningStatsStore
    let onOpenSettings: () -> Void
    let onOpenActivity: () -> Void
    let onSignOut: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Профиль")
                .font(.system(size: 32, weight: .bold))
                .tracking(-0.5)
                .foregroundStyle(.white)

            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: profile.hasPlus
                                    ? [Color(hex: "#8B5CF6"), Color(hex: "#EC4899"), Color(hex: "#FED42B")]
                                    : [.white.opacity(0.22), .white.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 3.5
                        )
                        .frame(width: 92, height: 92)

                    UserAvatarImage(profile: profile, size: 82)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Text(profile.displayName)
                            .font(.system(size: 24, weight: .bold))
                            .tracking(-0.3)
                            .foregroundStyle(.white)

                        if profile.hasPlus {
                            Text("ЯНДЕКС ПЛЮС")
                                .font(.system(size: 10.5, weight: .black))
                                .tracking(0.5)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(
                                    LinearGradient(
                                        colors: [Color(hex: "#8B5CF6"), Color(hex: "#EC4899"), Color(hex: "#FF8A00")],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    in: Capsule()
                                )
                        }
                    }

                    Text("@\(profile.login)" + (profile.email.map { " · \($0)" } ?? ""))
                        .font(.system(size: 13.5))
                        .foregroundStyle(.white.opacity(0.60))

                    HStack(spacing: 10) {
                        profileStatPill(value: "\(likedCount)", label: "Любимых")
                        profileStatPill(value: "\(playlistsCount)", label: "Плейлистов")
                        Button(action: onOpenActivity) {
                            profileStatPill(value: formatHoursOrMins(stats.totalSeconds), label: "Прослушано")
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    Button(action: onOpenSettings) {
                        Label("Настройки", systemImage: "gearshape")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(.white.opacity(0.11), in: Capsule())
                    }
                    .buttonStyle(ApplePressableStyle())

                    Button(role: .destructive, action: onSignOut) {
                        Label("Выйти", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.red.opacity(0.92))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.red.opacity(0.14), in: Capsule())
                    }
                    .buttonStyle(ApplePressableStyle())
                }
            }
            .padding(22)
            .background(theme.backgroundPreset.sidebarColor.opacity(0.9), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(.white.opacity(0.10), lineWidth: 1))

            EqualizerPanelView(player: player)
        }
    }

    private func profileStatPill(value: String, label: String) -> some View {
        HStack(spacing: 5) {
            Text(value)
                .font(.system(size: 13, weight: .bold).monospacedDigit())
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.55))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.white.opacity(0.07), in: Capsule())
    }

    private func formatHoursOrMins(_ seconds: Double) -> String {
        let mins = Int(seconds / 60)
        if mins >= 60 { return "\(mins / 60) ч \(mins % 60) м" }
        return "\(mins) мин"
    }
}

struct UserAvatarImage: View {
    @EnvironmentObject private var theme: ThemeSettings
    let profile: UserProfile
    let size: CGFloat

    var body: some View {
        if let url = profile.avatarURL {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                initialsFallback
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
        } else {
            initialsFallback
        }
    }

    private var initialsFallback: some View {
        ZStack {
            Circle()
                .fill(theme.accentColor.opacity(0.24))
            Text(initials(from: profile.displayName))
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(theme.accentColor)
        }
        .frame(width: size, height: size)
    }

    private func initials(from name: String) -> String {
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            return String(parts[0].prefix(1) + parts[1].prefix(1)).uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }
}
