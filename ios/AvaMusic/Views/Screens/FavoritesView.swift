import SwiftUI

struct FavoritesView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var store: MusicPlayerStore
    @State private var query: String = ""

    private var filteredFavorites: [MusicTrack] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return store.favoriteTracks }
        return store.favoriteTracks.filter {
            $0.title.localizedCaseInsensitiveContains(q) ||
            $0.artist.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            CenteredPageHeader(
                title: "علاقه‌مندی‌ها",
                subtitle: "\(store.favoriteTracks.count) قطعه",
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
                TextField("جستجو در علاقه‌مندی‌ها...", text: $query)
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(RoundedRectangle(cornerRadius: 14).fill(LiquidGlassPalette.elevatedCard(for: colorScheme)))
            .padding(.horizontal, 16)

            if filteredFavorites.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Text(query.isEmpty ? "هنوز آهنگی لایک نکرده‌اید" : "موردی پیدا نشد")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)
                    Text(
                        query.isEmpty
                            ? "قلب کنار هر آهنگ در کتابخانه یا موسیقی آنلاین را بزنید تا اینجا ذخیره شود."
                            : "عبارت جستجو را تغییر دهید."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(filteredFavorites) { track in
                            TrackRowView(
                                track: track,
                                isCurrent: store.playback.currentTrack?.id == track.id,
                                isResolving: store.resolvingYoutubeTrackId == track.id,
                                downloadStatus: store.downloadStates[track.id],
                                onPlay: {
                                    if track.isOnline {
                                        store.playOnlineTrack(track)
                                    } else {
                                        store.playback.play(track: track, queue: filteredFavorites)
                                    }
                                },
                                onToggleFavorite: { store.toggleFavorite(track) },
                                onDownload: track.isOnline ? { store.downloadTrack(track) } : nil
                            )
                            .padding(.horizontal, 12)
                        }
                    }
                    .padding(.bottom, 150)
                }
            }
        }
    }
}
