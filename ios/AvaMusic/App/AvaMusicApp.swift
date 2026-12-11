import SwiftUI

@main
struct AvaMusicApp: App {
    @State private var store: MusicPlayerStore?

    var body: some Scene {
        WindowGroup {
            Group {
                if let store {
                    RootContentView(store: store)
                        .environment(\.layoutDirection, .rightToLeft)
                        .preferredColorScheme(
                            store.themeMode == .dark ? .dark : (store.themeMode == .light ? .light : nil)
                        )
                } else {
                    Color.black
                        .ignoresSafeArea()
                        .task {
                            if store == nil {
                                store = MusicPlayerStore()
                            }
                        }
                }
            }
        }
    }
}

private struct RootContentView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var store: MusicPlayerStore
    @State private var showNowPlaying = false

    private var progress: Double {
        guard store.playback.durationMs > 0 else { return 0 }
        return Double(store.playback.positionMs) / Double(store.playback.durationMs)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            LiquidGlassPalette.canvasBackground(for: colorScheme)
                .ignoresSafeArea()

            Group {
                switch store.activeTab {
                case .library:
                    LibraryView(store: store)
                case .online:
                    OnlineView(store: store)
                case .favorites:
                    FavoritesView(store: store)
                case .search:
                    SearchView(store: store)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 8) {
                LiquidGlassMiniPlayer(
                    track: store.playback.currentTrack,
                    isPlaying: store.playback.isPlaying,
                    progress: progress,
                    onTapBar: {
                        if store.playback.currentTrack != nil {
                            showNowPlaying = true
                        } else {
                            store.playAllLibrary(shuffle: false)
                        }
                    },
                    onPlayPause: {
                        if store.playback.currentTrack != nil {
                            store.playback.togglePlayPause()
                        } else {
                            store.playAllLibrary(shuffle: false)
                        }
                    },
                    onNext: { store.playback.skipNext() }
                )

                LiquidGlassTabBar(
                    activeTab: store.activeTab,
                    onSelectTab: { store.selectTab($0) }
                )
            }
        }
        .sheet(isPresented: $showNowPlaying) {
            NowPlayingSheetView(store: store)
        }
        .alert(
            "پیام",
            isPresented: Binding(
                get: { store.statusMessage != nil },
                set: { if !$0 { store.statusMessage = nil } }
            )
        ) {
            Button("باشه", role: .cancel) { store.statusMessage = nil }
        } message: {
            Text(store.statusMessage ?? "")
        }
    }
}
