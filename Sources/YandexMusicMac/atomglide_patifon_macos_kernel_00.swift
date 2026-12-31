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

final class atomglide_app_delegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ atomglide_note: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ atomglide_sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ atomglide_sender: NSApplication, hasVisibleWindows atomglide_flag: Bool) -> Bool {
        if !atomglide_flag {
            for atomglide_win in NSApp.windows {
                atomglide_win.makeKeyAndOrderFront(nil)
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        return true
    }
}

@main
struct atomglide_patifon_kernel: App {
    @NSApplicationDelegateAdaptor(atomglide_app_delegate.self) private var atomglide_delegate
    @StateObject private var atomglide_gate = CompanyServerGate()
    @StateObject private var atomglide_auth = AuthSessionStore()
    @StateObject private var atomglide_player = AudioPlayerManager()
    @StateObject private var atomglide_theme = ThemeSettings()
    @StateObject private var atomglide_stats = ListeningStatsStore()
    @StateObject private var atomglide_route = AudioRouteMonitor()
    @State private var atomglide_show_about = false
    @State private var atomglide_open_settings = false
    @State private var atomglide_open_stage = false

    var body: some Scene {
        WindowGroup(PatifonBrand.name, id: "main") {
            ZStack {
                switch atomglide_gate.state {
                case .checking:
                    PatifonSplashView()
                        .transition(.opacity)

                case let .offline(atomglide_msg):
                    ServerUnavailableView(
                        message: atomglide_msg,
                        isChecking: atomglide_gate.isChecking,
                        onRetry: {
                            Task { await atomglide_gate.checkServerNow() }
                        }
                    )
                    .transition(.opacity)

                case .online:
                    switch atomglide_auth.state {
                    case .splash:
                        PatifonSplashView()
                            .transition(.opacity)

                    case .signedOut:
                        LoginView(auth: atomglide_auth)
                            .transition(.opacity)

                    case let .signedIn(atomglide_profile):
                        MainView(
                            auth: atomglide_auth,
                            player: atomglide_player,
                            stats: atomglide_stats,
                            openSettingsTrigger: $atomglide_open_settings,
                            openFullPlayerTrigger: $atomglide_open_stage,
                            profile: atomglide_profile
                        )
                        .transition(.opacity)
                    }
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 1.0), value: atomglide_gate.state)
            .animation(.spring(response: 0.35, dampingFraction: 1.0), value: atomglide_auth.state)
            .onChange(of: atomglide_gate.state) { _, atomglide_next in
                switch atomglide_next {
                case .online:
                    Task { await atomglide_auth.restoreSession() }
                case .offline:
                    atomglide_player.stop()
                case .checking:
                    break
                }
            }
            .background(WindowChromeConfigurator())
            .environmentObject(atomglide_theme)
            .environmentObject(atomglide_route)
            .preferredColorScheme(.dark)
            .onAppear {
                atomglide_theme.applyDockIcon(persistBundleIcon: !atomglide_theme.isDefaultIcon)
                atomglide_player.attachStatsStore(atomglide_stats)
                atomglide_player.syncAudioSettings(
                    lossless: atomglide_theme.isLosslessEnabled,
                    spatial: atomglide_theme.spatialAudioMode,
                    systemSpatialActive: atomglide_route.isAirPodsConnected && atomglide_theme.systemSpatialOnAirPods,
                    eqEnabled: atomglide_theme.isEQEnabled,
                    eqGains: atomglide_theme.eqGains
                )
            }
            .sheet(isPresented: $atomglide_show_about) {
                AboutPatifonView()
                    .environmentObject(atomglide_theme)
            }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1140, height: 730)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("О программе \(PatifonBrand.name)") {
                    atomglide_show_about = true
                }
            }
            CommandGroup(replacing: .appSettings) {
                Button("Настройки...") {
                    atomglide_open_settings = true
                }
                .keyboardShortcut(",", modifiers: [.command])
            }
            CommandMenu("Воспроизведение") {
                Button(atomglide_player.isPlaying ? "Пауза" : "Воспроизвести") {
                    atomglide_player.togglePlayPause()
                }
                .keyboardShortcut(.space, modifiers: [.command])

                Button("Следующий трек") {
                    atomglide_player.nextTrack()
                }
                .keyboardShortcut(.rightArrow, modifiers: [.command])

                Button("Предыдущий трек") {
                    atomglide_player.previousTrack()
                }
                .keyboardShortcut(.leftArrow, modifiers: [.command])
            }
        }

        MenuBarExtra {
            MenuBarPlayerView(
                player: atomglide_player,
                onOpenMainWindow: {
                    atomglide_focus_main_window()
                },
                onOpenFullPlayer: {
                    atomglide_focus_main_window()
                    atomglide_open_stage = true
                }
            )
            .environmentObject(atomglide_theme)
            .environmentObject(atomglide_route)
        } label: {
            Image(systemName: atomglide_player.isPlaying ? "waveform" : "music.note")
        }
        .menuBarExtraStyle(.window)
    }

    @MainActor
    private func atomglide_focus_main_window() {
        NSApp.activate(ignoringOtherApps: true)
        for atomglide_win in NSApp.windows where atomglide_win.canBecomeMain {
            atomglide_win.makeKeyAndOrderFront(nil)
            return
        }
    }
}
