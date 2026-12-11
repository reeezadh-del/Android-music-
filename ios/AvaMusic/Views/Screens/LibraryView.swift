import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var store: MusicPlayerStore
    @State private var isImporterPresented = false

    var body: some View {
        VStack(spacing: 12) {
            CenteredPageHeader(
                title: "موزیک",
                subtitle: "\(store.allLibraryTracks.count) آهنگ",
                leading: {
                    Button {
                        store.toggleTheme()
                    } label: {
                        Image(systemName: colorScheme == .dark ? "sun.max.fill" : "moon.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(LiquidGlassPalette.elevatedCard(for: colorScheme)))
                    }
                },
                trailing: {
                    Button {
                        isImporterPresented = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(LiquidGlassPalette.accentBlue(for: colorScheme)))
                    }
                }
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(TrackFilter.allCases) { filter in
                        let selected = store.activeFilter == filter
                        Button {
                            store.activeFilter = filter
                        } label: {
                            Text(filter.labelFa)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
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
                }
                .padding(.horizontal, 16)
            }

            if store.filteredLibraryTracks.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Text("هنوز آهنگی در کتابخانه نیست")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)
                    Text("فایل صوتی اضافه کنید یا از بخش آنلاین آهنگ‌ها را برای پخش آفلاین دانلود نمایید.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)

                    if store.activeFilter == .all {
                        Button {
                            isImporterPresented = true
                        } label: {
                            Label("افزودن فایل صوتی", systemImage: "plus")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 22)
                                .padding(.vertical, 12)
                                .foregroundStyle(.white)
                                .background(Capsule().fill(LiquidGlassPalette.accentBlue(for: colorScheme)))
                        }
                        .padding(.top, 8)
                    }
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        HStack(spacing: 10) {
                            Button {
                                store.playAllLibrary(shuffle: false)
                            } label: {
                                Label("پخش همه", systemImage: "play.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 44)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(LiquidGlassPalette.elevatedCard(for: colorScheme)))
                            }
                            Button {
                                store.playAllLibrary(shuffle: true)
                            } label: {
                                Label("پخش تصادفی", systemImage: "shuffle")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 44)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(LiquidGlassPalette.elevatedCard(for: colorScheme)))
                            }
                        }
                        .foregroundStyle(LiquidGlassPalette.accentRed(for: colorScheme))
                        .padding(.horizontal, 16)
                        .padding(.bottom, 4)

                        ForEach(store.filteredLibraryTracks) { track in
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
                    .padding(.bottom, 150)
                }
            }
        }
        .fileImporter(
            isPresented: $isImporterPresented,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                Task { await store.importAudioFiles(urls: urls) }
            }
        }
    }
}
