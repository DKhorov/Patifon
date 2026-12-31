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

enum SidebarDestination: Hashable {
    case search
    case home
    case newMusic
    case radio
    case activity
    case recentlyAdded
    case artists
    case albums
    case favorites
    case allPlaylists
    case profile
    case settings
    case playlist(YandexPlaylist)
    case artistDetail(ArtistNavRef)
}

private struct TopArtistSummary: Identifiable {
    let id: String
    let artistID: String?
    let name: String
    let photoURL: URL?
    let trackCount: Int
    let totalMinutes: Int
    let tracks: [YandexTrack]
}

private struct AlbumSummary: Identifiable {
    let id: String
    let title: String
    let artist: String
    let coverURL: URL?
    let tracks: [YandexTrack]
}

struct MainView: View {
    @EnvironmentObject private var theme: ThemeSettings
    @EnvironmentObject private var routeMonitor: AudioRouteMonitor
    @ObservedObject var auth: AuthSessionStore
    @ObservedObject var player: AudioPlayerManager
    @ObservedObject var stats: ListeningStatsStore
    @Binding var openSettingsTrigger: Bool
    @Binding var openFullPlayerTrigger: Bool
    let profile: UserProfile

    @State private var selection: SidebarDestination = .home
    @State private var navHistory: [SidebarDestination] = []
    @State private var isSidebarVisible: Bool = true
    @State private var isLibraryExpanded: Bool = true
    @State private var isPlaylistsExpanded: Bool = true

    @State private var homeTab: Int = 0
    @State private var searchQuery: String = ""
    @State private var searchResults: [YandexTrack] = []
    @State private var likedTracks: [YandexTrack] = []
    @State private var chartTracks: [YandexTrack] = []
    @State private var likedIDs: Set<String> = []
    @State private var playlists: [YandexPlaylist] = []
    @State private var playlistTracks: [String: [YandexTrack]] = [:]
    @State private var artistPhotos: [String: URL] = [:]

    @State private var isLoadingContent: Bool = false
    @State private var contentError: String?
    @State private var toastMessage: String?

    @State private var showFullPlayer: Bool = false
    @State private var showVolumePopover: Bool = false
    @State private var showQueuePopover: Bool = false
    @State private var showAccountPopover: Bool = false

    @State private var showCreatePlaylistSheet: Bool = false
    @State private var pendingTrackForNewPlaylist: YandexTrack?
    @State private var editingPlaylist: YandexPlaylist?

    private let hairline = Color.white.opacity(0.10)
    private let activePill = Color.white.opacity(0.11)
    private let mutedText = Color.white.opacity(0.55)

    var body: some View {
        ZStack {
            theme.backgroundPreset.canvasColor
                .ignoresSafeArea()

            HStack(spacing: 0) {
                if isSidebarVisible {
                    floatingSidebar
                        .transition(.move(edge: .leading).combined(with: .opacity))
                }

                ZStack(alignment: .bottom) {
                    mainCanvas

                    VStack(spacing: 8) {
                        if let toast = toastMessage {
                            Text(toast)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(theme.onAccentColor)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(theme.accentColor, in: Capsule())
                                .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }

                        floatingPlayerPill
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .ignoresSafeArea(.container, edges: .top)

            if showFullPlayer {
                FullPlayerView(
                    player: player,
                    api: auth.api,
                    playlists: playlists,
                    isLiked: player.currentTrack.map { likedIDs.contains($0.idString) } ?? false,
                    onToggleLike: {
                        if let current = player.currentTrack {
                            Task { await toggleLike(current) }
                        }
                    },
                    onAddToPlaylist: { track, playlist in
                        Task { await addTrack(track, to: playlist) }
                    },
                    onCreatePlaylistWithTrack: { track in
                        pendingTrackForNewPlaylist = track
                        showCreatePlaylistSheet = true
                    },
                    onOpenArtist: { artistRef in
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                            showFullPlayer = false
                        }
                        selection = .artistDetail(artistRef)
                    },
                    onClose: {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                            showFullPlayer = false
                        }
                    }
                )
                .ignoresSafeArea()
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(10)
            }
        }
        .preferredColorScheme(.dark)
        .frame(minWidth: 980, minHeight: 640)
        .sheet(isPresented: $showCreatePlaylistSheet) {
            CreatePlaylistSheet { title, visibility in
                try await createPlaylist(title: title, visibility: visibility)
            }
            .environmentObject(theme)
        }
        .sheet(item: $editingPlaylist) { playlist in
            EditPlaylistSheet(
                playlist: playlist,
                onSave: { newTitle, newVisibility in
                    try await updatePlaylist(playlist, title: newTitle, visibility: newVisibility)
                },
                onDelete: {
                    try await deletePlaylist(playlist)
                }
            )
            .environmentObject(theme)
        }
        .task {
            player.attachAPI(auth.api)
            player.attachStatsStore(stats)
            player.syncAudioSettings(
                lossless: theme.isLosslessEnabled,
                spatial: theme.spatialAudioMode,
                systemSpatialActive: routeMonitor.isAirPodsConnected && theme.systemSpatialOnAirPods,
                eqEnabled: theme.isEQEnabled,
                eqGains: theme.eqGains
            )
            await loadInitialData()
        }
        .onChange(of: routeMonitor.isAirPodsConnected) { _, isAirPods in
            player.syncAudioSettings(
                lossless: theme.isLosslessEnabled,
                spatial: theme.spatialAudioMode,
                systemSpatialActive: isAirPods && theme.systemSpatialOnAirPods,
                eqEnabled: theme.isEQEnabled,
                eqGains: theme.eqGains
            )
        }
        .onChange(of: openSettingsTrigger) { _, shouldOpen in
            if shouldOpen {
                selection = .settings
                openSettingsTrigger = false
            }
        }
        .onChange(of: openFullPlayerTrigger) { _, shouldOpen in
            if shouldOpen {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                    showFullPlayer = true
                }
                openFullPlayerTrigger = false
            }
        }
        .onChange(of: selection) { oldValue, newValue in
            if oldValue != newValue, navHistory.last != oldValue {
                navHistory.append(oldValue)
                if navHistory.count > 20 { navHistory.removeFirst() }
            }
            if case let .playlist(playlist) = newValue, playlistTracks[playlist.id] == nil {
                Task { await loadPlaylistTracks(playlist) }
            }
        }
    }

    private var floatingSidebar: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 0) {
                PatifonWindowButtons {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                        showFullPlayer = true
                    }
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 1.0)) {
                        isSidebarVisible.toggle()
                    }
                } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(.plain)
                .help("Скрыть боковую панель")
            }
            .padding(.leading, 18)
            .padding(.trailing, 12)
            .padding(.top, 18)
            .padding(.bottom, 10)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 2) {
                    sidebarRow(.search, title: "Поиск", icon: "magnifyingglass")
                    sidebarRow(.home, title: "Главная", icon: "house")
                    sidebarRow(.newMusic, title: "Новое", icon: "square.grid.2x2")
                    sidebarRow(.radio, title: "Моя волна", icon: "dot.radiowaves.left.and.right")
                    sidebarRow(.activity, title: "Активность", icon: "chart.bar.fill")

                    sectionHeader("Медиатека", isExpanded: $isLibraryExpanded)
                        .padding(.top, 14)

                    if isLibraryExpanded {
                        sidebarRow(.recentlyAdded, title: "Недавние", icon: "clock")
                        sidebarRow(.artists, title: "Артисты", icon: "music.mic")
                        sidebarRow(.albums, title: "Альбомы", icon: "square.stack")
                        sidebarRow(.favorites, title: "Любимые", icon: "heart.circle")
                    }

                    HStack(spacing: 4) {
                        sectionHeader("Плейлисты", isExpanded: $isPlaylistsExpanded)
                        Button {
                            pendingTrackForNewPlaylist = nil
                            showCreatePlaylistSheet = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(theme.accentColor)
                                .frame(width: 22, height: 22)
                                .background(theme.accentColor.opacity(0.14), in: Circle())
                        }
                        .buttonStyle(ApplePressableStyle())
                        .help("Создать плейлист")
                        .padding(.trailing, 6)
                    }
                    .padding(.top, 14)

                    if isPlaylistsExpanded {
                        sidebarRow(.allPlaylists, title: "Все плейлисты", icon: "square.grid.3x3")
                        ForEach(playlists) { playlist in
                            sidebarRow(
                                .playlist(playlist),
                                title: playlist.title,
                                icon: "music.note.list",
                                badge: playlist.trackCount.map { "\($0)" }
                            )
                            .contextMenu {
                                Button("Редактировать плейлист") {
                                    editingPlaylist = playlist
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.top, 10)
                .padding(.bottom, 10)
            }
            .frame(maxHeight: .infinity)

            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: .white, location: 0.045),
                        .init(color: .white, location: 1.0),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            Divider().overlay(Color.white.opacity(0.08))

            VStack(spacing: 2) {
                sidebarRow(.settings, title: "Настройки", icon: "gearshape")
                    .padding(.horizontal, 10)
                    .padding(.top, 6)

                sidebarAccountFooter
            }
        }
        .frame(width: 248)
        .background(theme.backgroundPreset.sidebarColor)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 1)
        }
    }

    private func sectionHeader(_ title: String, isExpanded: Binding<Bool>) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 1.0)) {
                isExpanded.wrappedValue.toggle()
            }
        } label: {
            HStack {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(mutedText)
                Spacer()
                Image(systemName: isExpanded.wrappedValue ? "chevron.down" : "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(mutedText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func sidebarRow(
        _ dest: SidebarDestination,
        title: String,
        icon: String,
        badge: String? = nil
    ) -> some View {
        let isActive = selection == dest
        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 1.0)) {
                selection = dest
            }
        } label: {
            HStack(spacing: 11) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? theme.accentColor : .white.opacity(0.88))
                    .frame(width: 20, alignment: .center)

                Text(title)
                    .font(.system(size: 14, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? theme.accentColor : .white.opacity(0.92))
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let badge {
                    Text(badge)
                        .font(.system(size: 11))
                        .foregroundStyle(mutedText)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7.5)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? activePill : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var sidebarAccountFooter: some View {
        let isProfileSelected = selection == .profile
        return HStack(spacing: 8) {
            Button {
                selection = .profile
            } label: {
                HStack(spacing: 10) {
                    UserAvatarImage(profile: profile, size: 32)
                        .overlay(
                            Circle()
                                .stroke(isProfileSelected ? theme.accentColor : .white.opacity(0.14), lineWidth: isProfileSelected ? 1.5 : 0.8)
                        )

                    VStack(alignment: .leading, spacing: 1) {
                        Text(profile.displayName)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(isProfileSelected ? theme.accentColor : .white.opacity(0.95))
                            .lineLimit(1)
                        Text(profile.hasPlus ? "Яндекс Плюс" : "@\(profile.login)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(profile.hasPlus ? theme.accentColor : mutedText)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 2)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                showAccountPopover.toggle()
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(mutedText)
                    .frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showAccountPopover, arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        UserAvatarImage(profile: profile, size: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(profile.displayName)
                                .font(.system(size: 13.5, weight: .bold))
                            Text("@\(profile.login)" + (profile.hasPlus ? " · Плюс" : ""))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Divider()
                    Button {
                        showAccountPopover = false
                        selection = .profile
                    } label: {
                        Label("Профиль и Яндекс Плюс", systemImage: "person.crop.circle")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)

                    Button {
                        showAccountPopover = false
                        selection = .activity
                    } label: {
                        Label("Активность", systemImage: "chart.bar.fill")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)

                    Button {
                        showAccountPopover = false
                        selection = .settings
                    } label: {
                        Label("Настройки", systemImage: "gearshape")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)

                    Divider()

                    Button(role: .destructive) {
                        showAccountPopover = false
                        player.stop()
                        auth.signOut()
                    } label: {
                        Label("Выйти из аккаунта", systemImage: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
                .padding(14)
                .frame(width: 230)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var mainCanvas: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                RadialGradient(
                    colors: [
                        theme.backgroundPreset.glowPrimary.opacity(0.42),
                        theme.backgroundPreset.glowSecondary.opacity(0.18),
                        .clear
                    ],
                    center: UnitPoint(x: 0.94, y: 0.04),
                    startRadius: 10,
                    endRadius: 360
                )
                RadialGradient(
                    colors: [
                        theme.accentColor.opacity(0.22),
                        .clear
                    ],
                    center: UnitPoint(x: 0.65, y: 0.0),
                    startRadius: 10,
                    endRadius: 280
                )
            }
            .frame(height: 340)
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                topNavigationBar

                if let error = contentError ?? player.playbackError {
                    errorBanner(error)
                }

                if isLoadingContent && likedTracks.isEmpty && chartTracks.isEmpty && searchResults.isEmpty {
                    Spacer()
                    ProgressView()
                        .controlSize(.large)
                        .tint(theme.accentColor)
                    Spacer()
                } else {
                    ScrollView(.vertical, showsIndicators: true) {
                        VStack(alignment: .leading, spacing: 24) {
                            contentForSelection
                        }
                        .padding(.horizontal, 26)
                        .padding(.top, 4)
                        .padding(.bottom, 108)
                    }
                }
            }
        }
    }

    private var topNavigationBar: some View {
        HStack(spacing: 12) {
            if !isSidebarVisible {
                PatifonWindowButtons {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                        showFullPlayer = true
                    }
                }
                .padding(.trailing, 6)

                circleGlassButton(icon: "sidebar.left") {
                    withAnimation(.spring(response: 0.32, dampingFraction: 1.0)) {
                        isSidebarVisible = true
                    }
                }
            }

            circleGlassButton(icon: "chevron.left", disabled: navHistory.isEmpty) {
                if let prev = navHistory.popLast() {
                    selection = prev
                }
            }

            if selection == .search {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(mutedText)
                    TextField("Артисты, треки, альбомы...", text: $searchQuery)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14))
                        .onSubmit {
                            Task { await performSearch() }
                        }
                    if !searchQuery.isEmpty {
                        Button {
                            searchQuery = ""
                            searchResults = []
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(mutedText)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.10), in: Capsule())
                .overlay(Capsule().stroke(hairline, lineWidth: 1))
                .frame(maxWidth: 420)
            }

            Spacer()

            circleGlassButton(icon: "gearshape") {
                selection = .settings
            }
            .help("Настройки")

            circleGlassButton(icon: "arrow.clockwise") {
                Task { await refreshCurrentView() }
            }
            .help("Обновить")
        }
        .padding(.horizontal, 24)
        .padding(.top, 14)
        .padding(.bottom, 10)
    }

    private func circleGlassButton(
        icon: String,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(disabled ? .white.opacity(0.28) : .white.opacity(0.92))
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.10), in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
        }
        .buttonStyle(ApplePressableStyle())
        .disabled(disabled)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(theme.accentColor)
            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(.white)
            Spacer()
            Button("Скрыть") {
                contentError = nil
                player.playbackError = nil
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(theme.accentColor)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(theme.accentColor.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 26)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var contentForSelection: some View {
        switch selection {
        case .home:
            homeView
        case .search:
            searchView
        case .newMusic:
            trackListSection(
                title: "Новое и Чарт",
                subtitle: "Популярные треки в Яндекс Музыке прямо сейчас",
                tracks: chartTracks
            )
        case .radio:
            MyWaveView(
                player: player,
                likedTracks: likedTracks,
                chartTracks: chartTracks
            )
        case .activity:
            ActivityView(
                stats: stats,
                profile: profile,
                likedTracks: likedTracks,
                artistPhotos: artistPhotos,
                onPlayTrackByID: { tid in
                    Task { await playTrackByID(tid) }
                },
                onSelectArtist: { ref in
                    selection = .artistDetail(ref)
                },
                onOpenProfile: {
                    selection = .profile
                }
            )
        case .profile:
            ProfileView(
                player: player,
                profile: profile,
                likedCount: likedTracks.count,
                playlistsCount: playlists.count,
                stats: stats,
                onOpenSettings: {
                    selection = .settings
                },
                onOpenActivity: {
                    selection = .activity
                },
                onSignOut: {
                    player.stop()
                    auth.signOut()
                }
            )
        case .recentlyAdded:
            VStack(alignment: .leading, spacing: 18) {
                recentlyAddedActivityBanner
                trackListSection(
                    title: "Недавно добавленные",
                    subtitle: "Последние треки из вашей медиатеки",
                    tracks: likedTracks
                )
            }
        case .artists:
            artistsGridView
        case .albums:
            albumsGridView
        case .favorites:
            trackListSection(
                title: "Любимые треки",
                subtitle: "\(likedTracks.count) треков в вашей медиатеке",
                tracks: likedTracks
            )
        case .allPlaylists:
            playlistsGridView
        case .settings:
            SettingsView(
                player: player,
                profile: profile,
                onOpenProfile: {
                    selection = .profile
                },
                onSignOut: {
                    player.stop()
                    auth.signOut()
                }
            )
        case let .playlist(playlist):
            let currentPlaylist = playlists.first(where: { $0.id == playlist.id }) ?? playlist
            trackListSection(
                title: currentPlaylist.title,
                subtitle: "Плейлист · \((playlistTracks[currentPlaylist.id] ?? []).count) треков",
                tracks: playlistTracks[currentPlaylist.id] ?? [],
                playlistContext: currentPlaylist
            )
        case let .artistDetail(artistRef):
            ArtistDetailView(
                artistRef: artistRef,
                api: auth.api,
                player: player,
                likedIDs: likedIDs,
                playlists: playlists,
                onToggleLike: { track in Task { await toggleLike(track) } },
                onPlayNext: { track in
                    player.playNext(track)
                    showToast("Включено следующим: \(track.title)")
                },
                onAddToQueue: { track in
                    player.addToQueue(track)
                    showToast("Добавлено в очередь: \(track.title)")
                },
                onAddToPlaylist: { track, pl in Task { await addTrack(track, to: pl) } },
                onCreatePlaylistWithTrack: { track in
                    pendingTrackForNewPlaylist = track
                    showCreatePlaylistSheet = true
                },
                onSelectArtist: { nextRef in
                    selection = .artistDetail(nextRef)
                }
            )
        }
    }

    private var recentlyAddedActivityBanner: some View {
        let todayMins = Int(stats.todaySeconds / 60)
        let totalMins = Int(stats.totalSeconds / 60)
        let subtitleText = stats.totalPlays > 0
            ? "Сегодня \(todayMins) мин · Всего \(totalMins) мин · Посмотрите любимый трек и график за 7 дней"
            : "Посмотрите статистику прослушиваний, любимый трек и топ исполнителей"

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 1.0)) {
                selection = .activity
            }
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(theme.accentColor.opacity(0.20))
                        .frame(width: 44, height: 44)
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(theme.accentColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Загляните в Активность")
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundStyle(.white)
                    Text(subtitleText)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(1)
                }

                Spacer()

                HStack(spacing: 5) {
                    Text("Открыть")
                        .font(.system(size: 12.5, weight: .bold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(theme.onAccentColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(theme.accentColor, in: Capsule())
            }
            .padding(16)
            .background {
                ZStack {
                    theme.backgroundPreset.sidebarColor.opacity(0.88)
                    LinearGradient(
                        colors: [theme.accentColor.opacity(0.16), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(.white.opacity(0.11), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(ApplePressableStyle())
    }

    private var homeView: some View {
        let sourceTracks = homeTab == 1 ? chartTracks : likedTracks
        let topArtists = computeTopArtists(from: sourceTracks.isEmpty ? chartTracks : sourceTracks)
        let topSongs = Array((sourceTracks.isEmpty ? chartTracks : sourceTracks).prefix(12))
        let totalMins = max(1, Int(sourceTracks.reduce(0.0) { $0 + $1.durationSeconds } / 60.0))

        return VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 12) {
                PatifonAppBadge(size: 36, cornerRadius: 9)
                Text(PatifonBrand.name)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(.white)
                    .tracking(-0.5)
            }

            HStack(spacing: 22) {
                homeTabButton("Медиатека", index: 0)
                homeTabButton("Чарт", index: 1)
                homeTabButton("Плейлисты", index: 2)
            }

            Group {
                if homeTab == 1 {
                    Text("Топ ")
                        .foregroundStyle(.white.opacity(0.60))
                    + Text("\(chartTracks.count) треков")
                        .foregroundStyle(.white)
                        .bold()
                    + Text(" в чарте Яндекс Музыки.")
                        .foregroundStyle(.white.opacity(0.60))
                } else if homeTab == 2 {
                    Text("У вас ")
                        .foregroundStyle(.white.opacity(0.60))
                    + Text("\(playlists.count) плейлистов")
                        .foregroundStyle(.white)
                        .bold()
                    + Text(" в аккаунте.")
                        .foregroundStyle(.white.opacity(0.60))
                } else {
                    Text("В вашей медиатеке ")
                        .foregroundStyle(.white.opacity(0.60))
                    + Text("\(totalMins) минут")
                        .foregroundStyle(.white)
                        .bold()
                    + Text(" любимой музыки.")
                        .foregroundStyle(.white.opacity(0.60))
                }
            }
            .font(.system(size: 28, weight: .semibold))
            .tracking(-0.4)

            if homeTab == 2 {
                playlistsGridCards
            } else {
                if !topArtists.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Button {
                            selection = .artists
                        } label: {
                            HStack(spacing: 5) {
                                Text("Ваши топ-артисты")
                                    .font(.system(size: 19, weight: .bold))
                                    .foregroundStyle(.white)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                        }
                        .buttonStyle(.plain)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(Array(topArtists.prefix(10).enumerated()), id: \.element.id) { idx, artist in
                                    TopArtistCard(
                                        rank: idx + 1,
                                        artist: artist,
                                        accent: theme.accentColor,
                                        onOpenArtist: { openArtist(artist) },
                                        onPlayArtist: {
                                            if let first = artist.tracks.first {
                                                player.play(track: first, in: artist.tracks)
                                            }
                                        }
                                    )
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Button {
                        selection = homeTab == 1 ? .newMusic : .favorites
                    } label: {
                        HStack(spacing: 5) {
                            Text(homeTab == 1 ? "Топ-треки чарта" : "Ваши топ-треки")
                                .font(.system(size: 19, weight: .bold))
                                .foregroundStyle(.white)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .buttonStyle(.plain)

                    if topSongs.isEmpty {
                        Text("Здесь появятся ваши треки после загрузки медиатеки.")
                            .font(.callout)
                            .foregroundStyle(mutedText)
                    } else {
                        trackRows(topSongs)
                    }
                }
            }
        }
    }

    private func homeTabButton(_ title: String, index: Int) -> some View {
        let active = homeTab == index
        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 1.0)) {
                homeTab = index
            }
        } label: {
            Text(title)
                .font(.system(size: 16, weight: active ? .bold : .medium))
                .foregroundStyle(active ? .white : mutedText)
        }
        .buttonStyle(.plain)
    }

    private var searchView: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Поиск")
                .font(.system(size: 30, weight: .bold))
                .tracking(-0.4)
                .foregroundStyle(.white)

            if searchResults.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Text(searchQuery.isEmpty ? "Введите название трека или артиста в строке поиска выше" : "Ничего не найдено по запросу «\(searchQuery)»")
                        .font(.callout)
                        .foregroundStyle(mutedText)

                    if !chartTracks.isEmpty && searchQuery.isEmpty {
                        Text("Популярно сейчас")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.top, 8)
                        trackRows(Array(chartTracks.prefix(10)))
                    }
                }
            } else {
                trackRows(searchResults)
            }
        }
    }

    private var artistsGridView: some View {
        let artists = computeTopArtists(from: likedTracks.isEmpty ? chartTracks : likedTracks)
        return VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Исполнители")
                    .font(.system(size: 32, weight: .bold))
                    .tracking(-0.5)
                    .foregroundStyle(.white)
                Text("Нажмите на артиста, чтобы открыть релизы, популярные треки и похожих")
                    .font(.system(size: 13))
                    .foregroundStyle(mutedText)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 144, maximum: 170), spacing: 22)], spacing: 24) {
                ForEach(artists) { artist in
                    CircularArtistTile(
                        artist: artist,
                        accent: theme.accentColor,
                        onOpenArtist: { openArtist(artist) },
                        onPlayArtist: {
                            if let first = artist.tracks.first {
                                player.play(track: first, in: artist.tracks)
                            }
                        }
                    )
                }
            }
        }
    }

    private func openArtist(_ artist: TopArtistSummary) {
        if let aid = artist.artistID {
            selection = .artistDetail(ArtistNavRef(id: aid, name: artist.name, fallbackPhotoURL: artist.photoURL))
        } else if let first = artist.tracks.first {
            player.play(track: first, in: artist.tracks)
        }
    }

    private func openArtist(from track: YandexTrack) {
        guard let artist = track.artists?.first else { return }
        if showFullPlayer {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.9)) {
                showFullPlayer = false
            }
        }
        selection = .artistDetail(
            ArtistNavRef(
                id: artist.idString,
                name: artist.name,
                fallbackPhotoURL: artist.photoURL(size: "400x400")
            )
        )
    }

    private var albumsGridView: some View {
        let albums = computeAlbums(from: likedTracks.isEmpty ? chartTracks : likedTracks)
        return VStack(alignment: .leading, spacing: 18) {
            Text("Альбомы")
                .font(.system(size: 32, weight: .bold))
                .tracking(-0.5)
                .foregroundStyle(.white)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 18)], spacing: 20) {
                ForEach(albums) { album in
                    Button {
                        if let first = album.tracks.first {
                            player.play(track: first, in: album.tracks)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            coverImage(url: album.coverURL, size: 168, cornerRadius: 12)
                            Text(album.title)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(album.artist)
                                .font(.system(size: 12))
                                .foregroundStyle(mutedText)
                                .lineLimit(1)
                        }
                    }
                    .buttonStyle(ApplePressableStyle())
                }
            }
        }
    }

    private var playlistsGridView: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Все плейлисты")
                    .font(.system(size: 32, weight: .bold))
                    .tracking(-0.5)
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    pendingTrackForNewPlaylist = nil
                    showCreatePlaylistSheet = true
                } label: {
                    Label("Создать плейлист", systemImage: "plus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.onAccentColor)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(theme.accentColor, in: Capsule())
                }
                .buttonStyle(ApplePressableStyle())
            }
            playlistsGridCards
        }
    }

    private var playlistsGridCards: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 165, maximum: 200), spacing: 18)], spacing: 20) {
            ForEach(playlists) { playlist in
                Button {
                    selection = .playlist(playlist)
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        coverImage(url: playlist.cover?.coverURL(size: "400x400"), size: 168, cornerRadius: 14)
                        Text(playlist.title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("\(playlist.trackCount ?? 0) треков")
                            .font(.system(size: 12))
                            .foregroundStyle(mutedText)
                    }
                }
                .buttonStyle(ApplePressableStyle())
                .contextMenu {
                    Button("Редактировать плейлист") {
                        editingPlaylist = playlist
                    }
                }
            }
        }
    }

    private func trackListSection(
        title: String,
        subtitle: String,
        tracks: [YandexTrack],
        playlistContext: YandexPlaylist? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .bottom, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 32, weight: .bold))
                        .tracking(-0.5)
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(mutedText)
                }
                Spacer()

                if let playlistContext {
                    Button {
                        editingPlaylist = playlistContext
                    } label: {
                        Label("Редактировать", systemImage: "pencil")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(.white.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(ApplePressableStyle())
                }

                if let first = tracks.first {
                    Button {
                        player.play(track: first, in: tracks)
                    } label: {
                        Label("Слушать", systemImage: "play.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.onAccentColor)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 8)
                            .background(theme.accentColor, in: Capsule())
                    }
                    .buttonStyle(ApplePressableStyle())
                }
            }

            if tracks.isEmpty {
                Text("Треков пока нет")
                    .font(.callout)
                    .foregroundStyle(mutedText)
                    .padding(.top, 20)
            } else {
                trackRows(tracks, playlistContext: playlistContext)
            }
        }
    }

    private func trackRows(_ tracks: [YandexTrack], playlistContext: YandexPlaylist? = nil) -> some View {
        LazyVStack(spacing: 4) {
            ForEach(Array(tracks.enumerated()), id: \.offset) { idx, track in
                AMTrackRow(
                    index: idx + 1,
                    track: track,
                    accent: theme.accentColor,
                    isCurrent: player.currentTrack?.id == track.id,
                    isPlaying: player.isPlaying && player.currentTrack?.id == track.id,
                    isLiked: likedIDs.contains(track.idString),
                    playlists: playlists,
                    canRemoveFromPlaylist: playlistContext != nil,
                    onPlay: { toggleOrPlay(track, in: tracks) },
                    onToggleLike: { Task { await toggleLike(track) } },
                    onOpenArtist: {
                        if let firstArtist = track.artists?.first {
                            selection = .artistDetail(
                                ArtistNavRef(
                                    id: firstArtist.idString,
                                    name: firstArtist.name,
                                    fallbackPhotoURL: artistPhotos[firstArtist.idString] ?? firstArtist.photoURL()
                                )
                            )
                        }
                    },
                    onPlayNext: {
                        player.playNext(track)
                        showToast("Включено следующим: \(track.title)")
                    },
                    onAddToQueue: {
                        player.addToQueue(track)
                        showToast("Добавлено в очередь: \(track.title)")
                    },
                    onAddToPlaylist: { pl in
                        Task { await addTrack(track, to: pl) }
                    },
                    onCreatePlaylistWithTrack: {
                        pendingTrackForNewPlaylist = track
                        showCreatePlaylistSheet = true
                    },
                    onRemoveFromPlaylist: {
                        if let playlistContext {
                            Task { await removeTrack(at: idx, from: playlistContext) }
                        }
                    }
                )
            }
        }
    }

    private var floatingPlayerPill: some View {
        let progress = player.duration > 0 ? min(1, max(0, player.currentTime / player.duration)) : 0

        return VStack(spacing: 0) {
            HStack(spacing: 14) {
                HStack(spacing: 15) {
                    Button {
                        player.isShuffled.toggle()
                    } label: {
                        Image(systemName: "shuffle")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(player.isShuffled ? theme.accentColor : mutedText)
                    }
                    .buttonStyle(.plain)

                    Button { player.previousTrack() } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(player.currentTrack == nil ? .white.opacity(0.3) : .white)
                    }
                    .buttonStyle(ApplePressableStyle())
                    .disabled(player.currentTrack == nil)

                    Button { player.togglePlayPause() } label: {
                        if player.isLoadingTrack {
                            ProgressView()
                                .controlSize(.small)
                                .tint(theme.accentColor)
                                .frame(width: 22, height: 22)
                        } else {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(player.currentTrack == nil ? .white.opacity(0.3) : .white)
                                .frame(width: 22, height: 22)
                        }
                    }
                    .buttonStyle(ApplePressableStyle())
                    .disabled(player.currentTrack == nil)

                    Button { player.nextTrack() } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(player.currentTrack == nil ? .white.opacity(0.3) : .white)
                    }
                    .buttonStyle(ApplePressableStyle())
                    .disabled(player.currentTrack == nil)

                    Button {
                        player.isRepeatOne.toggle()
                    } label: {
                        Image(systemName: player.isRepeatOne ? "repeat.1" : "repeat")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(player.isRepeatOne ? theme.accentColor : mutedText)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 10) {
                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                            showFullPlayer = true
                        }
                    } label: {
                        coverImage(url: player.currentTrack?.coverURL(size: "100x100"), size: 36, cornerRadius: 7)
                    }
                    .buttonStyle(.plain)
                    .help("Открыть полноэкранный плеер")

                    VStack(alignment: .leading, spacing: 1) {
                        Button {
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                                showFullPlayer = true
                            }
                        } label: {
                            Text(player.currentTrack?.fullTitle ?? PatifonBrand.name)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        .buttonStyle(.plain)
                        .help("Открыть полноэкранный плеер")

                        if let track = player.currentTrack, track.artists?.first != nil {
                            Button {
                                openArtist(from: track)
                            } label: {
                                Text(track.artistsText)
                                    .font(.system(size: 12))
                                    .foregroundStyle(mutedText)
                                    .lineLimit(1)
                            }
                            .buttonStyle(.plain)
                            .onHover { hovering in
                                if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
                            }
                            .help("Открыть страницу исполнителя")
                        } else {
                            Text(player.currentTrack?.artistsText ?? "Выберите трек")
                                .font(.system(size: 12))
                                .foregroundStyle(mutedText)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 4)
                }
                .frame(minWidth: 190, maxWidth: 250)

                HStack(spacing: 13) {
                    if let current = player.currentTrack {
                        Button {
                            Task { await toggleLike(current) }
                        } label: {
                            Image(systemName: likedIDs.contains(current.idString) ? "heart.fill" : "heart")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(likedIDs.contains(current.idString) ? theme.accentColor : .white.opacity(0.85))
                        }
                        .buttonStyle(.plain)
                        .help("Нравится")
                    }

                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                            showFullPlayer = true
                        }
                    } label: {
                        Image(systemName: "quote.bubble")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                    .help("Полноэкранный плеер и текст песни")

                    Button {
                        showVolumePopover.toggle()
                    } label: {
                        Image(systemName: player.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                    .help("Звук, Lossless и 3D Effect")
                    .popover(isPresented: $showVolumePopover, arrowEdge: .top) {
                        playerDetailPopover
                    }

                    Button {
                        showQueuePopover.toggle()
                    } label: {
                        Image(systemName: "list.bullet")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(showQueuePopover ? theme.accentColor : .white.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                    .help("Управление очередью")
                    .popover(isPresented: $showQueuePopover, arrowEdge: .top) {
                        queuePopover
                    }
                }
            }
            .padding(.horizontal, 20)
            .frame(height: 54)
        }
        .background {
            ZStack(alignment: .bottomLeading) {
                Capsule(style: .continuous)
                    .fill(.ultraThinMaterial)
                Capsule(style: .continuous)
                    .fill(theme.backgroundPreset.sidebarColor.opacity(0.80))

                GeometryReader { geo in
                    Rectangle()
                        .fill(theme.accentColor)
                        .frame(width: geo.size.width * progress, height: 2.5)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
                .clipShape(Capsule(style: .continuous))
            }
        }
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.55), radius: 22, x: 0, y: 10)
        .padding(.bottom, 14)
        .padding(.horizontal, 24)
    }

    private var playerDetailPopover: some View {
        VStack(spacing: 14) {
            if let track = player.currentTrack {
                HStack(spacing: 12) {
                    coverImage(url: track.coverURL(size: "200x200"), size: 46, cornerRadius: 8)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.fullTitle)
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(1)
                        Text(track.artistsText)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(player.activeQualityLabel)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(theme.accentColor)
                    }
                    Spacer()
                }
            }

            VStack(spacing: 4) {
                Slider(
                    value: Binding(
                        get: { player.currentTime },
                        set: { player.seek(to: $0) }
                    ),
                    in: 0...max(player.duration, 1)
                )
                .tint(theme.accentColor)
                .disabled(player.currentTrack == nil)

                HStack {
                    Text(formatTime(player.currentTime))
                    Spacer()
                    Text(formatTime(player.duration))
                }
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                Image(systemName: "speaker.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: $player.volume, in: 0...1)
                    .tint(.white)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            let controlledByPanel = routeMonitor.isAirPodsConnected && theme.systemSpatialOnAirPods
            VStack(spacing: 8) {
                if routeMonitor.isAirPodsConnected {
                    HStack(spacing: 6) {
                        Label(
                            controlledByPanel ? "AirPods · Панель macOS" : "AirPods · Ручной режим",
                            systemImage: "airpodspro"
                        )
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(controlledByPanel ? theme.accentColor : .secondary)
                        Spacer()
                        Toggle("", isOn: $theme.systemSpatialOnAirPods)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.mini)
                            .tint(theme.accentColor)
                            .onChange(of: theme.systemSpatialOnAirPods) { _, newValue in
                                player.syncAudioSettings(
                                    lossless: theme.isLosslessEnabled,
                                    spatial: theme.spatialAudioMode,
                                    systemSpatialActive: routeMonitor.isAirPodsConnected && newValue,
                                    eqEnabled: theme.isEQEnabled,
                                    eqGains: theme.eqGains
                                )
                            }
                    }
                }
                HStack(spacing: 6) {
                    ForEach(SpatialAudioMode.allCases) { mode in
                        let active = !controlledByPanel && theme.spatialAudioMode == mode
                        Button {
                            theme.spatialAudioMode = mode
                            player.syncAudioSettings(
                                lossless: theme.isLosslessEnabled,
                                spatial: mode,
                                systemSpatialActive: controlledByPanel,
                                eqEnabled: theme.isEQEnabled,
                                eqGains: theme.eqGains
                            )
                        } label: {
                            Text(mode.title)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(active ? theme.onAccentColor : .white.opacity(0.75))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(active ? theme.accentColor : Color.white.opacity(0.10), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(controlledByPanel)
                    }
                }
                .opacity(controlledByPanel ? 0.38 : 1.0)
            }
        }
        .padding(16)
        .frame(width: 310)
    }

    private var queuePopover: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Очередь (\(player.queue.count))")
                    .font(.headline)
                Spacer()
                if player.queue.count > 1 {
                    Button("Очистить") {
                        player.clearUpcomingQueue()
                    }
                    .buttonStyle(.plain)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.accentColor)
                }
            }
            if player.queue.isEmpty {
                Text("Очередь пуста")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 12)
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(player.queue.prefix(40).enumerated()), id: \.offset) { idx, track in
                            HStack(spacing: 8) {
                                Button {
                                    player.playQueueIndex(idx)
                                } label: {
                                    HStack(spacing: 8) {
                                        coverImage(url: track.coverURL(size: "100x100"), size: 32, cornerRadius: 5)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(track.fullTitle)
                                                .font(.system(size: 12.5, weight: idx == player.currentIndex ? .bold : .regular))
                                                .foregroundStyle(idx == player.currentIndex ? theme.accentColor : .primary)
                                                .lineLimit(1)
                                            Text(track.artistsText)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        Spacer(minLength: 2)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                HStack(spacing: 2) {
                                    Button {
                                        player.moveQueueItem(from: idx, offset: -1)
                                    } label: {
                                        Image(systemName: "chevron.up")
                                            .font(.system(size: 9, weight: .bold))
                                            .frame(width: 18, height: 18)
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(idx == 0)

                                    Button {
                                        player.moveQueueItem(from: idx, offset: 1)
                                    } label: {
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 9, weight: .bold))
                                            .frame(width: 18, height: 18)
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(idx >= player.queue.count - 1)

                                    Button {
                                        player.removeFromQueue(at: idx)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(.secondary)
                                            .frame(width: 18, height: 18)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
                .frame(maxHeight: 320)
            }
        }
        .padding(14)
        .frame(width: 320)
    }

    private func showToast(_ text: String) {
        withAnimation(.spring(response: 0.28, dampingFraction: 1.0)) {
            toastMessage = text
        }
        Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            await MainActor.run {
                if toastMessage == text {
                    withAnimation(.easeIn(duration: 0.2)) {
                        toastMessage = nil
                    }
                }
            }
        }
    }

    private func coverImage(url: URL?, size: CGFloat, cornerRadius: CGFloat) -> some View {
        Group {
            if let url {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                }
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .overlay {
                        Image(systemName: "music.note")
                            .foregroundStyle(.white.opacity(0.35))
                    }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private func toggleOrPlay(_ track: YandexTrack, in list: [YandexTrack]) {
        if player.currentTrack?.id == track.id {
            player.togglePlayPause()
        } else {
            player.play(track: track, in: list)
        }
    }

    private func playTrackByID(_ trackID: String) async {
        let allKnown = likedTracks + chartTracks + searchResults
        if let found = allKnown.first(where: { $0.idString == trackID }) {
            player.play(track: found, in: allKnown)
            return
        }
        guard let api = auth.api else { return }
        if let fetched = try? await api.fetchTracks(ids: [trackID]), let first = fetched.first {
            player.play(track: first, in: [first])
        }
    }

    private func loadInitialData() async {
        guard let api = auth.api else { return }
        isLoadingContent = true
        contentError = nil
        defer { isLoadingContent = false }

        async let likesTask = try? api.fetchLikedTracks(uid: profile.uid, limit: 100)
        async let playlistsTask = try? api.fetchPlaylists(uid: profile.uid)
        async let chartTask = try? api.fetchChartTracks()

        let (likes, userPlaylists, chart) = await (likesTask, playlistsTask, chartTask)
        if let likes {
            likedTracks = likes
            likedIDs = Set(likes.map(\.idString))
        }
        if let userPlaylists {
            playlists = userPlaylists
        }
        if let chart {
            chartTracks = chart
        }

        let combined = (likes ?? []) + (chart ?? [])
        await loadArtistPhotos(for: combined)
    }

    private func loadArtistPhotos(for tracks: [YandexTrack]) async {
        guard let api = auth.api else { return }
        var missingIDs: [String] = []
        for track in tracks {
            for artist in track.artists ?? [] {
                let aid = artist.idString
                if let direct = artist.photoURL(size: "400x400") {
                    artistPhotos[aid] = direct
                } else if artistPhotos[aid] == nil {
                    missingIDs.append(aid)
                }
            }
        }
        for stat in stats.topArtists {
            if let aid = stat.artistID, artistPhotos[aid] == nil {
                missingIDs.append(aid)
            }
        }
        let uniqueMissing = Array(Set(missingIDs))
        guard !uniqueMissing.isEmpty else { return }
        if let fetched = try? await api.fetchArtists(ids: uniqueMissing) {
            for artist in fetched {
                if let url = artist.photoURL(size: "400x400") {
                    artistPhotos[artist.idString] = url
                }
            }
        }
    }

    private func refreshCurrentView() async {
        switch selection {
        case .search:
            await performSearch()
        case let .playlist(playlist):
            await loadPlaylistTracks(playlist)
        default:
            await loadInitialData()
        }
    }

    private func loadPlaylistTracks(_ playlist: YandexPlaylist) async {
        guard let api = auth.api else { return }
        isLoadingContent = true
        contentError = nil
        defer { isLoadingContent = false }
        do {
            let tracks = try await api.fetchPlaylistTracks(uid: playlist.uid, kind: playlist.kind)
            playlistTracks[playlist.id] = tracks
            await loadArtistPhotos(for: tracks)
        } catch {
            contentError = error.localizedDescription
        }
    }

    private func createPlaylist(title: String, visibility: String) async throws {
        guard let api = auth.api else { return }
        let created = try await api.createPlaylist(uid: profile.uid, title: title, visibility: visibility)
        playlists.insert(created, at: 0)
        if let track = pendingTrackForNewPlaylist {
            pendingTrackForNewPlaylist = nil
            _ = try? await api.addTrackToPlaylist(uid: profile.uid, kind: created.kind, track: track)
            if let updated = try? await api.fetchPlaylists(uid: profile.uid) {
                playlists = updated
            }
            showToast("Плейлист «\(title)» создан и трек добавлен")
        } else {
            showToast("Плейлист «\(title)» создан")
            selection = .playlist(created)
        }
    }

    private func updatePlaylist(_ playlist: YandexPlaylist, title: String, visibility: String) async throws {
        guard let api = auth.api else { return }
        var updated = playlist
        if title != playlist.title {
            updated = try await api.renamePlaylist(uid: profile.uid, kind: playlist.kind, title: title)
        }
        if visibility != (playlist.visibility ?? "public") {
            updated = try await api.setPlaylistVisibility(uid: profile.uid, kind: playlist.kind, visibility: visibility)
        }
        if let idx = playlists.firstIndex(where: { $0.id == playlist.id }) {
            playlists[idx] = updated
        }
        if case let .playlist(selectedPl) = selection, selectedPl.id == playlist.id {
            selection = .playlist(updated)
        }
        showToast("Плейлист обновлён")
    }

    private func deletePlaylist(_ playlist: YandexPlaylist) async throws {
        guard let api = auth.api else { return }
        try await api.deletePlaylist(uid: profile.uid, kind: playlist.kind)
        playlists.removeAll { $0.id == playlist.id }
        playlistTracks.removeValue(forKey: playlist.id)
        if case let .playlist(selectedPl) = selection, selectedPl.id == playlist.id {
            selection = .allPlaylists
        }
        showToast("Плейлист «\(playlist.title)» удалён")
    }

    private func addTrack(_ track: YandexTrack, to playlist: YandexPlaylist) async {
        guard let api = auth.api else { return }
        do {
            let updated = try await api.addTrackToPlaylist(uid: profile.uid, kind: playlist.kind, track: track)
            if let idx = playlists.firstIndex(where: { $0.id == playlist.id }) {
                playlists[idx] = updated
            }
            if playlistTracks[playlist.id] != nil {
                playlistTracks[playlist.id]?.insert(track, at: 0)
            }
            showToast("Добавлено в «\(playlist.title)»")
        } catch {
            contentError = error.localizedDescription
        }
    }

    private func removeTrack(at index: Int, from playlist: YandexPlaylist) async {
        guard let api = auth.api else { return }
        do {
            let updated = try await api.removeTrackFromPlaylist(uid: profile.uid, kind: playlist.kind, atIndex: index)
            if let idx = playlists.firstIndex(where: { $0.id == playlist.id }) {
                playlists[idx] = updated
            }
            if var list = playlistTracks[playlist.id], list.indices.contains(index) {
                list.remove(at: index)
                playlistTracks[playlist.id] = list
            }
            showToast("Трек удалён из плейлиста")
        } catch {
            contentError = error.localizedDescription
        }
    }

    private func performSearch() async {
        guard let api = auth.api else { return }
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isLoadingContent = true
        contentError = nil
        defer { isLoadingContent = false }
        do {
            searchResults = try await api.searchTracks(query: trimmed)
            await loadArtistPhotos(for: searchResults)
        } catch {
            contentError = error.localizedDescription
        }
    }

    private func toggleLike(_ track: YandexTrack) async {
        guard let api = auth.api else { return }
        let id = track.idString
        let wasLiked = likedIDs.contains(id)
        if wasLiked { likedIDs.remove(id) } else { likedIDs.insert(id) }

        do {
            if wasLiked {
                try await api.unlikeTrack(uid: profile.uid, trackId: id)
                likedTracks.removeAll { $0.idString == id }
            } else {
                try await api.likeTrack(uid: profile.uid, trackId: id)
                if !likedTracks.contains(where: { $0.idString == id }) {
                    likedTracks.insert(track, at: 0)
                }
            }
        } catch {
            if wasLiked { likedIDs.insert(id) } else { likedIDs.remove(id) }
            contentError = error.localizedDescription
        }
    }

    private func computeTopArtists(from tracks: [YandexTrack]) -> [TopArtistSummary] {
        var grouped: [String: [YandexTrack]] = [:]
        var artistRefs: [String: YandexArtist] = [:]
        var order: [String] = []
        for track in tracks {
            let firstArtist = track.artists?.first
            let name = firstArtist?.name ?? track.artistsText
            if grouped[name] == nil { order.append(name) }
            if let firstArtist, artistRefs[name] == nil {
                artistRefs[name] = firstArtist
            }
            grouped[name, default: []].append(track)
        }
        return order.map { name in
            let list = grouped[name] ?? []
            let artistObj = artistRefs[name]
            let aid = artistObj?.idString
            let officialPhoto: URL? = {
                if let aid, let cached = artistPhotos[aid] { return cached }
                return artistObj?.photoURL(size: "400x400")
            }()
            let mins = max(1, Int(list.reduce(0.0) { $0 + $1.durationSeconds } / 60.0))
            return TopArtistSummary(
                id: name,
                artistID: aid,
                name: name,
                photoURL: officialPhoto,
                trackCount: list.count,
                totalMinutes: mins,
                tracks: list
            )
        }
        .sorted { $0.trackCount > $1.trackCount }
    }

    private func computeAlbums(from tracks: [YandexTrack]) -> [AlbumSummary] {
        var grouped: [String: [YandexTrack]] = [:]
        var order: [String] = []
        for track in tracks {
            let albumName = track.albumTitle.isEmpty ? track.title : track.albumTitle
            if grouped[albumName] == nil { order.append(albumName) }
            grouped[albumName, default: []].append(track)
        }
        return order.map { title in
            let list = grouped[title] ?? []
            return AlbumSummary(
                id: title,
                title: title,
                artist: list.first?.artistsText ?? "",
                coverURL: list.first?.coverURL(size: "400x400"),
                tracks: list
            )
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

private struct CircularArtistTile: View {
    let artist: TopArtistSummary
    let accent: Color
    let onOpenArtist: () -> Void
    let onPlayArtist: () -> Void

    @State private var isHovered = false

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                Button(action: onOpenArtist) {
                    Group {
                        if let url = artist.photoURL {
                            AsyncImage(url: url) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                placeholderCircle
                            }
                        } else {
                            placeholderCircle
                        }
                    }
                    .frame(width: 136, height: 136)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(isHovered ? 0.35 : 0.14), lineWidth: isHovered ? 1.5 : 1)
                    )
                    .shadow(color: .black.opacity(isHovered ? 0.48 : 0.25), radius: isHovered ? 18 : 10, y: 6)
                }
                .buttonStyle(ApplePressableStyle())

                if isHovered {
                    Button(action: onPlayArtist) {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(accent)
                            .background(Circle().fill(.black.opacity(0.65)).padding(4))
                    }
                    .buttonStyle(ApplePressableStyle())
                    .offset(x: -4, y: -4)
                    .transition(.scale.combined(with: .opacity))
                }
            }

            Button(action: onOpenArtist) {
                VStack(spacing: 2) {
                    Text(artist.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("\(artist.trackCount) треков")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            .buttonStyle(.plain)
        }
        .scaleEffect(isHovered ? 1.03 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.85), value: isHovered)
        .onHover { isHovered = $0 }
    }

    private var placeholderCircle: some View {
        Circle()
            .fill(
                LinearGradient(
                    colors: [.white.opacity(0.14), .white.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay {
                Image(systemName: "person.fill")
                    .font(.system(size: 42))
                    .foregroundStyle(.white.opacity(0.28))
            }
    }
}

private struct TopArtistCard: View {
    let rank: Int
    let artist: TopArtistSummary
    let accent: Color
    let onOpenArtist: () -> Void
    let onPlayArtist: () -> Void

    @State private var isHovered = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Button(action: onOpenArtist) {
                ZStack(alignment: .bottom) {
                    if let url = artist.photoURL {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            artistPlaceholder
                        }
                        .frame(width: 196, height: 236)
                        .clipped()
                    } else {
                        artistPlaceholder
                    }

                    LinearGradient(
                        colors: [.clear, .black.opacity(0.30), .black.opacity(0.88)],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    VStack(spacing: 3) {
                        Text(artist.name)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("\(artist.totalMinutes) мин · \(artist.trackCount) тр.")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 16)
                }
            }
            .buttonStyle(.plain)

            VStack {
                HStack {
                    Text("\(rank)")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 6, x: 0, y: 2)
                    Spacer()
                    if isHovered {
                        Button(action: onPlayArtist) {
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(accent)
                        }
                        .buttonStyle(ApplePressableStyle())
                        .transition(.opacity)
                    }
                }
                .padding(14)
                Spacer()
            }
        }
        .frame(width: 196, height: 236)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(isHovered ? 0.28 : 0.12), lineWidth: 1)
        )
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.85), value: isHovered)
        .onHover { isHovered = $0 }
    }

    private var artistPlaceholder: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color.white.opacity(0.14), Color.white.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 196, height: 236)
            .overlay {
                Image(systemName: "person.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.white.opacity(0.25))
            }
    }
}

private struct AMTrackRow: View {
    let index: Int
    let track: YandexTrack
    let accent: Color
    let isCurrent: Bool
    let isPlaying: Bool
    let isLiked: Bool
    let playlists: [YandexPlaylist]
    let canRemoveFromPlaylist: Bool
    let onPlay: () -> Void
    let onToggleLike: () -> Void
    let onOpenArtist: () -> Void
    let onPlayNext: () -> Void
    let onAddToQueue: () -> Void
    let onAddToPlaylist: (YandexPlaylist) -> Void
    let onCreatePlaylistWithTrack: () -> Void
    let onRemoveFromPlaylist: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 12) {
            Text("\(index)")
                .font(.system(size: 13, weight: .medium).monospacedDigit())
                .foregroundStyle(isCurrent ? accent : Color.white.opacity(0.55))
                .frame(width: 22, alignment: .leading)

            ZStack {
                if let url = track.coverURL(size: "100x100") {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.white.opacity(0.08))
                    }
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 44, height: 44)
                        .overlay {
                            Image(systemName: "music.note").foregroundStyle(.white.opacity(0.35))
                        }
                }

                if isHovered || isCurrent {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(.black.opacity(0.48))
                        .frame(width: 44, height: 44)
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(isCurrent ? accent : .white)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(track.fullTitle)
                        .font(.system(size: 14, weight: isCurrent ? .semibold : .medium))
                        .foregroundStyle(isCurrent ? accent : .white)
                        .lineLimit(1)
                    if track.isExplicit {
                        Text("E")
                            .font(.system(size: 9, weight: .black))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(.white.opacity(0.62), in: RoundedRectangle(cornerRadius: 3))
                    }
                }
                Text(track.artistsText + (track.releaseYear.map { " · \($0)" } ?? ""))
                    .font(.system(size: 12))
                    .foregroundStyle(Color.white.opacity(0.55))
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onToggleLike) {
                Image(systemName: isLiked ? "heart.fill" : "heart")
                    .font(.system(size: 13))
                    .foregroundStyle(isLiked ? accent : .white.opacity(isHovered ? 0.75 : 0.25))
            }
            .buttonStyle(.plain)

            Menu {
                trackMenuItems
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(isHovered ? 0.85 : 0.35))
                    .frame(width: 24, height: 24)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 24, height: 24)

            Text(track.formattedDuration)
                .font(.system(size: 12).monospacedDigit())
                .foregroundStyle(Color.white.opacity(0.55))
                .frame(width: 38, alignment: .trailing)
        }
        .padding(.vertical, 7)
        .background {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(isCurrent ? Color.white.opacity(0.10) : (isHovered ? Color.white.opacity(0.06) : .clear))
                .padding(.horizontal, -10)
        }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .onTapGesture(perform: onPlay)
        .contextMenu {
            trackMenuItems
        }
    }

    @ViewBuilder
    private var trackMenuItems: some View {
        Button {
            onPlayNext()
        } label: {
            Label("Включить следующим", systemImage: "text.insert")
        }

        Button {
            onAddToQueue()
        } label: {
            Label("Добавить в очередь", systemImage: "text.append")
        }

        Button {
            onOpenArtist()
        } label: {
            Label("Перейти к артисту", systemImage: "music.mic")
        }

        Divider()

        Menu {
            Button {
                onCreatePlaylistWithTrack()
            } label: {
                Label("Новый плейлист…", systemImage: "plus")
            }
            if !playlists.isEmpty { Divider() }
            ForEach(playlists) { pl in
                Button(pl.title) {
                    onAddToPlaylist(pl)
                }
            }
        } label: {
            Label("Добавить в плейлист", systemImage: "music.note.list")
        }

        if canRemoveFromPlaylist {
            Divider()
            Button(role: .destructive) {
                onRemoveFromPlaylist()
            } label: {
                Label("Удалить из плейлиста", systemImage: "trash")
            }
        }
    }
}
