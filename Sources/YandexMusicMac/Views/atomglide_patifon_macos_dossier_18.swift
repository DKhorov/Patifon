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

struct ArtistNavRef: Hashable, Identifiable {
    let id: String
    let name: String
    let fallbackPhotoURL: URL?
}

struct ArtistDetailView: View {
    @EnvironmentObject private var theme: ThemeSettings
    let artistRef: ArtistNavRef
    let api: YandexMusicAPI?
    @ObservedObject var player: AudioPlayerManager
    let likedIDs: Set<String>
    let playlists: [YandexPlaylist]
    let onToggleLike: (YandexTrack) -> Void
    let onPlayNext: (YandexTrack) -> Void
    let onAddToQueue: (YandexTrack) -> Void
    let onAddToPlaylist: (YandexTrack, YandexPlaylist) -> Void
    let onCreatePlaylistWithTrack: (YandexTrack) -> Void
    let onSelectArtist: (ArtistNavRef) -> Void

    @State private var brief: ArtistBriefInfoResult?
    @State private var isLoading: Bool = true
    @State private var errorMessage: String?
    @State private var loadingAlbumID: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if isLoading && brief == nil {
                VStack(spacing: 14) {
                    ProgressView()
                        .controlSize(.large)
                        .tint(theme.accentColor)
                    Text("Загружаем страницу артиста...")
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.55))
                }
                .frame(maxWidth: .infinity, minHeight: 340)
            } else if let errorMessage, brief == nil {
                VStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 32))
                        .foregroundStyle(theme.accentColor)
                    Text(errorMessage)
                        .foregroundStyle(.white.opacity(0.75))
                }
                .frame(maxWidth: .infinity, minHeight: 260)
            } else {
                heroHeader
                latestReleaseSection
                popularTracksSection
                albumsSection
                similarArtistsSection
            }
        }
        .task(id: artistRef.id) {
            await loadBriefInfo()
        }
    }

    private var heroHeader: some View {
        let avatarURL = brief?.artist?.photoURL(size: "400x400")
            ?? brief?.allCovers?.first?.uri.flatMap { YandexURLNormalizer.secureImageURL(from: $0, size: "400x400") }
            ?? artistRef.fallbackPhotoURL
        let artistName = brief?.artist?.name ?? artistRef.name
        let genresText = (brief?.artist?.genres ?? []).prefix(2).map(\.capitalized).joined(separator: " · ")
        let tracksList = brief?.popularTracks ?? []

        return HStack(alignment: .center, spacing: 26) {

            Group {
                if let avatarURL {
                    AsyncImage(url: avatarURL) { phase in
                        switch phase {
                        case let .success(image):
                            image
                                .resizable()
                                .scaledToFill()
                        default:
                            artistAvatarPlaceholder(name: artistName)
                        }
                    }
                } else {
                    artistAvatarPlaceholder(name: artistName)
                }
            }
            .frame(width: 148, height: 148)
            .clipShape(Circle())
            .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.45), radius: 18, y: 8)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text("ИСПОЛНИТЕЛЬ")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.0)
                        .foregroundStyle(.white.opacity(0.55))

                    if !genresText.isEmpty {
                        Text("·")
                            .foregroundStyle(.white.opacity(0.35))
                        Text(genresText.uppercased())
                            .font(.system(size: 11, weight: .bold))
                            .tracking(0.8)
                            .foregroundStyle(theme.accentColor)
                    }
                }

                Text(artistName)
                    .font(.system(size: 40, weight: .bold))
                    .tracking(-0.8)
                    .foregroundStyle(.white)
                    .lineLimit(2)

                if let counts = brief?.artist?.counts {
                    let parts = [
                        counts.tracks.map { "\($0) треков" },
                        counts.directAlbums.map { "\($0) альбомов" },
                    ].compactMap { $0 }
                    if !parts.isEmpty {
                        Text(parts.joined(separator: " · "))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.60))
                    }
                }

                if let first = tracksList.first {
                    HStack(spacing: 10) {
                        Button {
                            player.play(track: first, in: tracksList)
                        } label: {
                            Label("Слушать", systemImage: "play.fill")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(theme.onAccentColor)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 9)
                                .background(theme.accentColor, in: Capsule())
                        }
                        .buttonStyle(ApplePressableStyle())

                        Button {
                            let shuffled = tracksList.shuffled()
                            if let pick = shuffled.first {
                                player.isShuffled = true
                                player.play(track: pick, in: shuffled)
                            }
                        } label: {
                            Label("Перемешать", systemImage: "shuffle")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.92))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 9)
                                .background(.white.opacity(0.10), in: Capsule())
                                .overlay(Capsule().stroke(.white.opacity(0.16), lineWidth: 1))
                        }
                        .buttonStyle(ApplePressableStyle())
                    }
                    .padding(.top, 6)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
    }

    private func artistAvatarPlaceholder(name: String) -> some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [theme.accentColor.opacity(0.32), theme.backgroundPreset.sidebarColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Text(String(name.prefix(1)).uppercased())
                .font(.system(size: 52, weight: .bold))
                .foregroundStyle(.white.opacity(0.85))
        }
    }

    @ViewBuilder
    private var latestReleaseSection: some View {
        if let latest = brief?.lastReleases?.first ?? brief?.albums?.first {
            VStack(alignment: .leading, spacing: 12) {
                Text("Последний релиз")
                    .font(.system(size: 20, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(.white)

                Button {
                    Task { await playAlbum(latest) }
                } label: {
                    HStack(spacing: 18) {
                        if let url = latest.coverURL(size: "400x400") {
                            AsyncImage(url: url) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.08))
                            }
                            .frame(width: 112, height: 112)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            Text(latest.year.map { "\($0) · \(latest.typeDisplay)" } ?? latest.typeDisplay)
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(theme.accentColor)

                            Text(latest.title ?? "Релиз")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(2)

                            if let trackCount = latest.trackCount {
                                Text("\(trackCount) треков" + (latest.genre.map { " · \($0.capitalized)" } ?? ""))
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.6))
                            }

                            HStack(spacing: 6) {
                                if loadingAlbumID == latest.idString {
                                    ProgressView().controlSize(.small).tint(theme.accentColor)
                                } else {
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 11, weight: .bold))
                                    Text("Включить релиз")
                                        .font(.system(size: 12.5, weight: .bold))
                                }
                            }
                            .foregroundStyle(theme.onAccentColor)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(theme.accentColor, in: Capsule())
                            .padding(.top, 4)
                        }

                        Spacer()
                    }
                    .padding(16)
                    .background(theme.backgroundPreset.sidebarColor.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.white.opacity(0.10), lineWidth: 1))
                }
                .buttonStyle(ApplePressableStyle())
            }
        }
    }

    @ViewBuilder
    private var popularTracksSection: some View {
        let tracks = brief?.popularTracks ?? []
        if !tracks.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Популярные треки")
                    .font(.system(size: 20, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(.white)

                LazyVStack(spacing: 4) {
                    ForEach(Array(tracks.prefix(12).enumerated()), id: \.offset) { idx, track in
                        let isCurrent = player.currentTrack?.id == track.id
                        let isPlaying = player.isPlaying && isCurrent
                        let isLiked = likedIDs.contains(track.idString)

                        HStack(spacing: 12) {
                            Text("\(idx + 1)")
                                .font(.system(size: 13, weight: .medium).monospacedDigit())
                                .foregroundStyle(isCurrent ? theme.accentColor : .white.opacity(0.5))
                                .frame(width: 22, alignment: .leading)

                            if let url = track.coverURL(size: "100x100") {
                                AsyncImage(url: url) { img in
                                    img.resizable().scaledToFill()
                                } placeholder: {
                                    RoundedRectangle(cornerRadius: 7).fill(.white.opacity(0.08))
                                }
                                .frame(width: 44, height: 44)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    Text(track.fullTitle)
                                        .font(.system(size: 14, weight: isCurrent ? .semibold : .medium))
                                        .foregroundStyle(isCurrent ? theme.accentColor : .white)
                                        .lineLimit(1)
                                    if track.isExplicit {
                                        Text("E")
                                            .font(.system(size: 9, weight: .black))
                                            .foregroundStyle(.black)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 1)
                                            .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 3))
                                    }
                                }
                                Text(track.albumTitle.isEmpty ? track.artistsText : "\(track.albumTitle)" + (track.releaseYear.map { " · \($0)" } ?? ""))
                                    .font(.system(size: 12))
                                    .foregroundStyle(.white.opacity(0.55))
                                    .lineLimit(1)
                            }

                            Spacer()

                            if isPlaying {
                                Image(systemName: "waveform")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(theme.accentColor)
                            }

                            Button { onToggleLike(track) } label: {
                                Image(systemName: isLiked ? "heart.fill" : "heart")
                                    .font(.system(size: 13))
                                    .foregroundStyle(isLiked ? theme.accentColor : .white.opacity(0.35))
                            }
                            .buttonStyle(.plain)

                            Menu {
                                Button("Включить следующим") { onPlayNext(track) }
                                Button("Добавить в очередь") { onAddToQueue(track) }
                                Divider()
                                Menu("Добавить в плейлист") {
                                    Button("Новый плейлист…") { onCreatePlaylistWithTrack(track) }
                                    if !playlists.isEmpty { Divider() }
                                    ForEach(playlists) { pl in
                                        Button(pl.title) { onAddToPlaylist(track, pl) }
                                    }
                                }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.55))
                                    .frame(width: 24, height: 24)
                            }
                            .menuStyle(.borderlessButton)
                            .menuIndicator(.hidden)
                            .frame(width: 24, height: 24)

                            Text(track.formattedDuration)
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.5))
                                .frame(width: 38, alignment: .trailing)
                        }
                        .padding(.vertical, 7)
                        .background {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(isCurrent ? .white.opacity(0.10) : .white.opacity(0.03))
                                .padding(.horizontal, -10)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if isCurrent {
                                player.togglePlayPause()
                            } else {
                                player.play(track: track, in: tracks)
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var albumsSection: some View {
        let albums = (brief?.albums ?? []) + (brief?.alsoAlbums ?? [])
        if !albums.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("Альбомы и релизы")
                    .font(.system(size: 20, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(.white)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(albums.prefix(20)) { album in
                            Button {
                                Task { await playAlbum(album) }
                            } label: {
                                VStack(alignment: .leading, spacing: 7) {
                                    ZStack(alignment: .bottomTrailing) {
                                        if let url = album.coverURL(size: "400x400") {
                                            AsyncImage(url: url) { img in
                                                img.resizable().scaledToFill()
                                            } placeholder: {
                                                RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.08))
                                            }
                                            .frame(width: 158, height: 158)
                                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        } else {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(.white.opacity(0.08))
                                                .frame(width: 158, height: 158)
                                        }

                                        if loadingAlbumID == album.idString {
                                            ProgressView().controlSize(.small).tint(.white)
                                                .padding(8)
                                                .background(.black.opacity(0.6), in: Circle())
                                                .padding(8)
                                        }
                                    }

                                    Text(album.title ?? "Альбом")
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)

                                    Text(album.year.map { "\($0) · \(album.typeDisplay)" } ?? album.typeDisplay)
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(.white.opacity(0.55))
                                        .lineLimit(1)
                                }
                                .frame(width: 158)
                            }
                            .buttonStyle(ApplePressableStyle())
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var similarArtistsSection: some View {
        let similar = brief?.similarArtists ?? []
        if !similar.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("Похожие исполнители")
                    .font(.system(size: 20, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(.white)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(similar.prefix(12)) { artist in
                            Button {
                                onSelectArtist(
                                    ArtistNavRef(
                                        id: artist.idString,
                                        name: artist.name,
                                        fallbackPhotoURL: artist.photoURL(size: "400x400")
                                    )
                                )
                            } label: {
                                VStack(spacing: 9) {
                                    if let url = artist.photoURL(size: "400x400") {
                                        AsyncImage(url: url) { img in
                                            img.resizable().scaledToFill()
                                        } placeholder: {
                                            Circle().fill(.white.opacity(0.08))
                                        }
                                        .frame(width: 116, height: 116)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
                                    } else {
                                        Circle()
                                            .fill(.white.opacity(0.08))
                                            .frame(width: 116, height: 116)
                                            .overlay {
                                                Image(systemName: "person.fill")
                                                    .font(.system(size: 36))
                                                    .foregroundStyle(.white.opacity(0.3))
                                            }
                                    }

                                    Text(artist.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                }
                                .frame(width: 120)
                            }
                            .buttonStyle(ApplePressableStyle())
                        }
                    }
                }
            }
        }
    }

    private func loadBriefInfo() async {
        guard let api else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            brief = try await api.fetchArtistBriefInfo(artistId: artistRef.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func playAlbum(_ album: YandexAlbum) async {
        guard let api else { return }
        loadingAlbumID = album.idString
        defer { loadingAlbumID = nil }
        if let result = try? await api.fetchAlbumWithTracks(albumId: album.idString),
           let first = result.allTracks.first {
            player.play(track: first, in: result.allTracks)
        }
    }
}
