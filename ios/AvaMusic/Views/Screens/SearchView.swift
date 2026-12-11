import SwiftUI

struct SearchView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var store: MusicPlayerStore

    private var trimmed: String {
        store.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var matchedLocal: [MusicTrack] {
        let base = store.allLibraryTracks
        guard !trimmed.isEmpty else { return Array(base.prefix(10)) }
        return base.filter {
            $0.title.localizedCaseInsensitiveContains(trimmed) ||
            $0.artist.localizedCaseInsensitiveContains(trimmed)
        }
    }

    private var matchedOnline: [MusicTrack] {
        let combined = store.youtubeTracks + store.trendingTracks + store.discoverTracks
        guard !trimmed.isEmpty else { return Array(combined.prefix(8)) }
        return combined.filter {
            $0.title.localizedCaseInsensitiveContains(trimmed) ||
            $0.artist.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            CenteredPageHeader(
                title: "جستجو",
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
                    Color.clear.frame(width: 38, height: 38)
                }
            )

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("جستجو در آهنگ‌های گوشی و آنلاین...", text: $store.searchQuery)
                    .submitLabel(.search)
                    .onSubmit { triggerOnlineSearch() }
                if !store.searchQuery.isEmpty {
                    Button { store.searchQuery = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(RoundedRectangle(cornerRadius: 14).fill(LiquidGlassPalette.elevatedCard(for: colorScheme)))
            .padding(.horizontal, 16)

            if !trimmed.isEmpty {
                Button(action: triggerOnlineSearch) {
                    Label("جستجو در یوتیوب موزیک: «\(trimmed)»", systemImage: "dot.radiowaves.left.and.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LiquidGlassPalette.accentBlue(for: colorScheme))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 14).fill(LiquidGlassPalette.elevatedCard(for: colorScheme)))
                }
                .padding(.horizontal, 16)
            }

            if matchedLocal.isEmpty && matchedOnline.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Text(trimmed.isEmpty ? "جستجوی موسیقی" : "نتیجه‌ای پیدا نشد")
                        .font(.title3.weight(.bold))
                    Text(
                        trimmed.isEmpty
                            ? "نام آهنگ یا خواننده را بنویسید تا در گوشی و یوتیوب موزیک پیدا شود."
                            : "عبارت دیگری امتحان کنید یا جستجوی آنلاین را بزنید."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6) {
                        if !matchedLocal.isEmpty {
                            Text("کتابخانه")
                                .font(.headline)
                                .padding(.horizontal, 16)
                                .padding(.top, 4)
                            ForEach(matchedLocal) { track in
                                TrackRowView(
                                    track: track,
                                    isCurrent: store.playback.currentTrack?.id == track.id,
                                    isResolving: false,
                                    downloadStatus: store.downloadStates[track.id],
                                    onPlay: { store.playLibraryTrack(track) },
                                    onToggleFavorite: { store.toggleFavorite(track) },
                                    onDownload: nil
                                )
                                .padding(.horizontal, 12)
                            }
                        }

                        if !matchedOnline.isEmpty {
                            Text("آنلاین")
                                .font(.headline)
                                .padding(.horizontal, 16)
                                .padding(.top, 8)
                            ForEach(matchedOnline) { track in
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
                    }
                    .padding(.bottom, 150)
                }
            }
        }
    }

    private func triggerOnlineSearch() {
        guard !trimmed.isEmpty else { return }
        store.youtubeSearchQuery = trimmed
        store.onlineSubSection = .youtubeMusic
        store.activeTab = .online
        Task { await store.loadYoutubeTracks() }
    }
}
