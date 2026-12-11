import SwiftUI

struct OnlineView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var store: MusicPlayerStore

    private var activeTracks: [MusicTrack] {
        switch store.onlineSubSection {
        case .trending: return store.trendingTracks
        case .discover: return store.discoverTracks
        case .youtubeMusic: return store.youtubeTracks
        }
    }

    private var isLoading: Bool {
        switch store.onlineSubSection {
        case .trending: return store.isLoadingTrending
        case .discover: return store.isLoadingDiscover
        case .youtubeMusic: return store.isLoadingYoutube
        }
    }

    private var errorText: String? {
        switch store.onlineSubSection {
        case .trending: return store.trendingError
        case .discover: return store.discoverError
        case .youtubeMusic: return store.youtubeError
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            CenteredPageHeader(
                title: "موسیقی آنلاین",
                subtitle: store.onlineSubSection.labelFa,
                leading: {
                    Button { store.toggleTheme() } label: {
                        Image(systemName: colorScheme == .dark ? "sun.max.fill" : "moon.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(LiquidGlassPalette.elevatedCard(for: colorScheme)))
                    }
                },
                trailing: {
                    Button {
                        refreshCurrentSection()
                    } label: {
                        Group {
                            if isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(LiquidGlassPalette.accentBlue(for: colorScheme)))
                    }
                }
            )

            Picker("بخش آنلاین", selection: Binding(
                get: { store.onlineSubSection },
                set: { store.selectOnlineSubSection($0) }
            )) {
                ForEach(OnlineSubSection.allCases) { sub in
                    Text(sub.labelFa).tag(sub)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)

            if store.onlineSubSection == .youtubeMusic {
                searchBar(
                    text: $store.youtubeSearchQuery,
                    placeholder: "جستجو در یوتیوب موزیک (بدون فیلترشکن)..."
                ) {
                    Task { await store.loadYoutubeTracks() }
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(YouTubeMusicCategory.allCases) { cat in
                            chipButton(title: cat.labelFa, selected: store.youtubeCategory == cat) {
                                store.youtubeCategory = cat
                                Task { await store.loadYoutubeTracks() }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            } else if store.onlineSubSection == .trending {
                searchBar(
                    text: $store.trendingSearchQuery,
                    placeholder: "جستجو در ترندهای اینستاگرام..."
                ) {
                    Task { await store.loadTrendingTracks() }
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(TrendingPreset.allCases) { preset in
                            chipButton(title: preset.labelFa, selected: store.trendingPreset == preset) {
                                store.trendingPreset = preset
                                Task { await store.loadTrendingTracks() }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            } else {
                searchBar(
                    text: $store.discoverSearchQuery,
                    placeholder: "جستجو در تازه‌های موسیقی..."
                ) {
                    Task { await store.loadDiscoverTracks() }
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(OnlineDiscoverStyle.allCases) { style in
                            chipButton(title: style.labelFa, selected: store.discoverStyle == style) {
                                store.discoverStyle = style
                                Task { await store.loadDiscoverTracks() }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }

            if isLoading && activeTracks.isEmpty {
                Spacer()
                ProgressView("در حال دریافت آهنگ‌ها...")
                Spacer()
            } else if let errorText, activeTracks.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Text("خطا در اتصال")
                        .font(.title3.weight(.bold))
                    Text(errorText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Button("تلاش مجدد") { refreshCurrentSection() }
                        .buttonStyle(.borderedProminent)
                        .tint(LiquidGlassPalette.accentBlue(for: colorScheme))
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(activeTracks) { track in
                            TrackRowView(
                                track: track,
                                isCurrent: store.playback.currentTrack?.id == track.id,
                                isResolving: store.resolvingYoutubeTrackId == track.id,
                                downloadStatus: store.downloadStates[track.id],
                                onPlay: { store.playOnlineTrack(track) },
                                onToggleFavorite: { store.toggleFavorite(track) },
                                onDownload: { store.downloadTrack(track) }
                            )
                            .padding(.horizontal, 12)
                        }
                    }
                    .padding(.bottom, 150)
                }
            }
        }
    }

    private func searchBar(text: Binding<String>, placeholder: String, onSubmit: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(placeholder, text: text)
                .submitLabel(.search)
                .onSubmit(onSubmit)
            if !text.wrappedValue.isEmpty {
                Button {
                    text.wrappedValue = ""
                    onSubmit()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .background(RoundedRectangle(cornerRadius: 14).fill(LiquidGlassPalette.elevatedCard(for: colorScheme)))
        .padding(.horizontal, 16)
    }

    private func chipButton(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .foregroundStyle(selected ? .white : .primary)
                .background(
                    Capsule().fill(
                        selected
                            ? LiquidGlassPalette.accentBlue(for: colorScheme)
                            : LiquidGlassPalette.elevatedCard(for: colorScheme)
                    )
                )
        }
        .buttonStyle(.plain)
    }

    private func refreshCurrentSection() {
        switch store.onlineSubSection {
        case .trending: Task { await store.loadTrendingTracks() }
        case .discover: Task { await store.loadDiscoverTracks() }
        case .youtubeMusic: Task { await store.loadYoutubeTracks() }
        }
    }
}
