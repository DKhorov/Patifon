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

struct ActivityView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @ObservedObject var stats: ListeningStatsStore
    let profile: UserProfile
    let likedTracks: [YandexTrack]
    let artistPhotos: [String: URL]
    let onPlayTrackByID: (String) -> Void
    let onSelectArtist: (ArtistNavRef) -> Void
    let onOpenProfile: () -> Void

    @State private var showResetConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            headerSection
            headlineText

            HStack(alignment: .top, spacing: 16) {
                favoriteTrackCard
                    .frame(maxWidth: .infinity, minHeight: 142, maxHeight: 142)
                plusPaymentBannerCard
                    .frame(width: 280, height: 142)
            }

            metricsGrid
            weeklyChartCard
            topArtistsSection
            topTracksSection
        }
    }

    private var headerSection: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Активность")
                    .font(.system(size: 32, weight: .bold))
                    .tracking(-0.5)
                    .foregroundStyle(.white)
                Text("Ваша статистика прослушиваний и любимые треки")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
            if stats.totalPlays > 0 {
                Button {
                    showResetConfirm = true
                } label: {
                    Text("Сбросить статистику")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.08), in: Capsule())
                }
                .buttonStyle(ApplePressableStyle())
                .confirmationDialog("Сбросить всю статистику прослушиваний?", isPresented: $showResetConfirm) {
                    Button("Сбросить", role: .destructive) { stats.resetStats() }
                    Button("Отмена", role: .cancel) {}
                }
            }
        }
    }

    private var headlineText: some View {
        let part1 = Text("Сегодня вы слушали ").foregroundStyle(.white.opacity(0.62))
        let part2 = Text(formatDurationVerbose(stats.todaySeconds)).foregroundStyle(.white).bold()
        let part3 = Text(", а всего — ").foregroundStyle(.white.opacity(0.62))
        let part4 = Text(formatDurationVerbose(stats.totalSeconds)).foregroundStyle(theme.accentColor).bold()
        let part5 = Text(".").foregroundStyle(.white.opacity(0.62))
        return (part1 + part2 + part3 + part4 + part5)
            .font(.system(size: 25, weight: .semibold))
            .tracking(-0.3)
    }

    private var metricsGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 14)], spacing: 14) {
            metricCard(
                title: "Сегодня",
                value: formatDurationShort(stats.todaySeconds),
                icon: "clock.fill",
                accent: theme.accentColor
            )
            metricCard(
                title: "За 7 дней",
                value: formatDurationShort(stats.weekSeconds),
                icon: "calendar",
                accent: Color(hex: "#0A84FF")
            )
            metricCard(
                title: "Всего прослушано",
                value: formatDurationShort(stats.totalSeconds),
                icon: "waveform",
                accent: Color(hex: "#A855F7")
            )
            metricCard(
                title: "Треков / Артистов",
                value: "\(stats.totalPlays) / \(stats.uniqueArtistsCount)",
                icon: "music.note.list",
                accent: Color(hex: "#22C55E")
            )
        }
    }

    private var weeklyChartCard: some View {
        let days = stats.last7Days
        let maxMins = max(1.0, days.map(\.minutes).max() ?? 1.0)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Прослушивание за последние 7 дней")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("в минутах")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.45))
            }

            HStack(alignment: .bottom, spacing: 14) {
                ForEach(days) { day in
                    dayBarColumn(day: day, maxMins: maxMins)
                }
            }
        }
        .padding(20)
        .background(theme.backgroundPreset.sidebarColor.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    private func dayBarColumn(day: DayListeningStat, maxMins: Double) -> some View {
        let labelText = day.minutes >= 1 ? "\(Int(round(day.minutes)))" : (day.minutes > 0 ? "<1" : "0")
        let barColor = day.isToday ? theme.accentColor : theme.accentColor.opacity(day.minutes > 0 ? 0.45 : 0.12)

        return VStack(spacing: 8) {
            Text(labelText)
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                .foregroundStyle(day.isToday ? theme.accentColor : .white.opacity(0.55))

            GeometryReader { geo in
                let barH = max(6, geo.size.height * CGFloat(day.minutes / maxMins))
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(barColor)
                    .frame(height: barH)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: 118)

            Text(day.shortLabel)
                .font(.system(size: 12, weight: day.isToday ? .bold : .medium))
                .foregroundStyle(day.isToday ? .white : .white.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var topArtistsSection: some View {
        if !stats.topArtists.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Ваши любимые артисты")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(.white)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(Array(stats.topArtists.prefix(10).enumerated()), id: \.element.id) { idx, artist in
                            topArtistTile(rank: idx + 1, artist: artist)
                        }
                    }
                }
            }
        }
    }

    private func topArtistTile(rank: Int, artist: ArtistPlayStat) -> some View {
        let photoURL: URL? = {
            if let id = artist.artistID, let fetched = artistPhotos[id] {
                return fetched
            }
            return artist.photoURLString.flatMap(URL.init(string:))
        }()

        return Button {
            if let aid = artist.artistID {
                onSelectArtist(ArtistNavRef(id: aid, name: artist.name, fallbackPhotoURL: photoURL))
            }
        } label: {
            VStack(spacing: 8) {
                ZStack(alignment: .topLeading) {
                    if let photoURL {
                        AsyncImage(url: photoURL) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Circle().fill(.white.opacity(0.08))
                        }
                        .frame(width: 110, height: 110)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
                    } else {
                        Circle()
                            .fill(.white.opacity(0.08))
                            .frame(width: 110, height: 110)
                            .overlay {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 34))
                                    .foregroundStyle(.white.opacity(0.35))
                            }
                    }

                    Text("#\(rank)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.onAccentColor)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(theme.accentColor, in: Capsule())
                }

                Text(artist.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(max(1, Int(round(artist.listenedSeconds / 60)))) мин · \(artist.playCount) просл.")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .frame(width: 120)
        }
        .buttonStyle(ApplePressableStyle())
    }

    @ViewBuilder
    private var topTracksSection: some View {
        if !stats.topTracks.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Чаще всего слушаете")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(.white)

                LazyVStack(spacing: 4) {
                    ForEach(Array(stats.topTracks.prefix(10).enumerated()), id: \.element.id) { idx, item in
                        topTrackRow(rank: idx + 1, item: item)
                    }
                }
            }
        }
    }

    private func topTrackRow(rank: Int, item: TrackPlayStat) -> some View {
        Button {
            onPlayTrackByID(item.trackID)
        } label: {
            HStack(spacing: 12) {
                Text("\(rank)")
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .foregroundStyle(rank <= 3 ? theme.accentColor : .white.opacity(0.5))
                    .frame(width: 24, alignment: .trailing)

                if let urlStr = item.coverURLString, let url = URL(string: urlStr) {
                    AsyncImage(url: url) { img in
                        img.resizable().scaledToFill()
                    } placeholder: {
                        RoundedRectangle(cornerRadius: 6).fill(.white.opacity(0.08))
                    }
                    .frame(width: 40, height: 40)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(.white.opacity(0.08))
                        .frame(width: 40, height: 40)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(item.artist)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }

                Spacer()

                Text("\(item.playCount) раз · \(formatDurationShort(item.listenedSeconds))")
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.55))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(ApplePressableStyle())
    }

    private var favoriteTrackCard: some View {
        let topPlayed = stats.topTracks.first
        let fallbackLiked = likedTracks.first
        let trackID = topPlayed?.trackID ?? fallbackLiked?.idString
        let title = topPlayed?.title ?? fallbackLiked?.fullTitle ?? "Пока нет любимого трека"
        let artist = topPlayed?.artist ?? fallbackLiked?.artistsText ?? "Включите музыку — мы определим ваш хит №1"
        let coverURL = topPlayed?.coverURLString.flatMap(URL.init(string:)) ?? fallbackLiked?.coverURL(size: "400x400")
        let detailBadge = topPlayed.map { "Прослушан \($0.playCount) раз · \(formatDurationShort($0.listenedSeconds))" } ?? "Из вашей медиатеки"

        return HStack(spacing: 16) {
            if let coverURL {
                AsyncImage(url: coverURL) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.08))
                }
                .frame(width: 100, height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 12, y: 5)
            } else {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white.opacity(0.08))
                    .frame(width: 100, height: 100)
                    .overlay {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(theme.accentColor.opacity(0.7))
                    }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10.5))
                    Text("ЛЮБИМЫЙ ТРЕК")
                        .font(.system(size: 10.5, weight: .black))
                        .tracking(0.7)
                }
                .foregroundStyle(theme.accentColor)

                Text(title)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text(artist)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.68))
                    .lineLimit(1)

                HStack(spacing: 10) {
                    if let trackID {
                        Button {
                            onPlayTrackByID(trackID)
                        } label: {
                            Label("Включить", systemImage: "play.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(theme.onAccentColor)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(theme.accentColor, in: Capsule())
                        }
                        .buttonStyle(ApplePressableStyle())
                    }

                    Text(detailBadge)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                }
                .padding(.top, 4)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background {
            ZStack {
                theme.backgroundPreset.sidebarColor.opacity(0.9)
                LinearGradient(
                    colors: [theme.accentColor.opacity(0.14), .clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.11), lineWidth: 1))
    }

    private var plusPaymentBannerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                Text(profile.hasPlus ? "ЯНДЕКС ПЛЮС" : "НУЖЕН ПЛЮС")
                    .font(.system(size: 10.5, weight: .black))
                    .tracking(0.7)
                    .foregroundStyle(.white.opacity(0.92))
                Spacer()
            }

            Text(profile.hasPlus ? "Продлить или проверить оплату Плюса" : "Надо оплатить Яндекс Плюс")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(2)

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Link(destination: PatifonBrand.yandexPlusURL) {
                    Text(profile.hasPlus ? "Оплатить Плюс" : "Подключить")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(.white, in: Capsule())
                }
                .buttonStyle(ApplePressableStyle())

                Button("Подробнее", action: onOpenProfile)
                    .buttonStyle(.plain)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color(hex: "#6D28D9"), Color(hex: "#DB2777"), Color(hex: "#F97316")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.20), lineWidth: 1))
    }

    private func metricCard(title: String, value: String, icon: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(accent)
            Text(value)
                .font(.system(size: 24, weight: .bold).monospacedDigit())
                .foregroundStyle(.white)
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(theme.backgroundPreset.sidebarColor.opacity(0.85), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    private func formatDurationShort(_ seconds: Double) -> String {
        let totalMins = Int(seconds / 60)
        if totalMins >= 60 {
            let h = totalMins / 60
            let m = totalMins % 60
            return m > 0 ? "\(h) ч \(m) м" : "\(h) ч"
        }
        if totalMins > 0 {
            return "\(totalMins) мин"
        }
        return "\(Int(seconds)) сек"
    }

    private func formatDurationVerbose(_ seconds: Double) -> String {
        let totalMins = Int(seconds / 60)
        if totalMins >= 60 {
            let h = totalMins / 60
            let m = totalMins % 60
            return m > 0 ? "\(h) ч \(m) мин" : "\(h) ч"
        }
        if totalMins > 0 {
            return "\(totalMins) мин"
        }
        return "\(Int(seconds)) сек"
    }
}
