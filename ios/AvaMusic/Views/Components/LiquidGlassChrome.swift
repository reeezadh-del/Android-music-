import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct CenteredPageHeader<Leading: View, Trailing: View>: View {
    let title: String
    let subtitle: String?
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing

    init(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.leading = leading
        self.trailing = trailing
    }

    var body: some View {
        HStack {
            leading()
            Spacer()
            VStack(spacing: 1) {
                Text(title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.primary)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
}

struct AlbumArtworkView: View {
    let uri: String
    let size: CGFloat
    let cornerRadius: CGFloat
    var title: String = ""

    private static let palettes: [(Color, Color)] = [
        (Color(red: 0.98, green: 0.18, blue: 0.28), Color(red: 0.55, green: 0.12, blue: 0.31)),
        (Color(red: 0.37, green: 0.36, blue: 0.90), Color(red: 0.17, green: 0.14, blue: 0.43)),
        (Color(red: 0.04, green: 0.52, blue: 1.00), Color(red: 0.06, green: 0.25, blue: 0.54)),
        (Color(red: 1.00, green: 0.42, blue: 0.21), Color(red: 0.71, green: 0.17, blue: 0.35)),
        (Color(red: 0.00, green: 0.72, blue: 0.58), Color(red: 0.04, green: 0.36, blue: 0.39)),
        (Color(red: 0.75, green: 0.35, blue: 0.95), Color(red: 0.29, green: 0.11, blue: 0.43)),
        (Color(red: 0.19, green: 0.69, blue: 0.78), Color(red: 0.09, green: 0.30, blue: 0.42)),
        (Color(red: 1.00, green: 0.62, blue: 0.04), Color(red: 0.72, green: 0.23, blue: 0.16))
    ]

    private var palette: (Color, Color) {
        let seed = title.isEmpty ? (uri.isEmpty ? "ava_music" : uri) : title
        var hash: UInt64 = 5381
        for scalar in seed.unicodeScalars {
            hash = ((hash << 5) &+ hash) &+ UInt64(scalar.value)
        }
        let idx = Int(hash % UInt64(Self.palettes.count))
        return Self.palettes[idx]
    }

    var body: some View {
        Group {
            if let url = URL(string: uri), !uri.isEmpty {
                if url.isFileURL {
                    #if canImport(UIKit)
                    if let uiImage = UIImage(contentsOfFile: url.path) {
                        Image(uiImage: uiImage).resizable().scaledToFill()
                    } else {
                        placeholder
                    }
                    #else
                    placeholder
                    #endif
                } else if uri.hasPrefix("http") {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            placeholder
                        }
                    }
                } else {
                    placeholder
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private var placeholder: some View {
        let colors = palette
        return ZStack {
            LinearGradient(
                colors: [colors.0, colors.1],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .stroke(Color.white.opacity(0.14), lineWidth: max(1, size * 0.02))
                .frame(width: size * 0.80, height: size * 0.80)
            Circle()
                .stroke(Color.white.opacity(0.10), lineWidth: max(0.8, size * 0.015))
                .frame(width: size * 0.62, height: size * 0.62)
            Circle()
                .fill(Color.white.opacity(0.20))
                .overlay(
                    Circle().stroke(Color.white.opacity(0.32), lineWidth: 0.75)
                )
                .frame(width: size * 0.56, height: size * 0.56)
            Image(systemName: "music.note")
                .font(.system(size: max(12, size * 0.30), weight: .bold))
                .foregroundStyle(.white)
        }
    }
}

struct LiquidGlassMiniPlayer: View {
    @Environment(\.colorScheme) private var colorScheme
    let track: MusicTrack?
    let isPlaying: Bool
    let progress: Double
    let onTapBar: () -> Void
    let onPlayPause: () -> Void
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                AlbumArtworkView(
                    uri: track?.artworkUri ?? "",
                    size: 36,
                    cornerRadius: 9,
                    title: track?.title ?? ""
                )

                VStack(alignment: .leading, spacing: 1) {
                    Text(track?.title ?? "در حال پخش نیست")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if let artist = track?.artist {
                        Text(artist)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Button(action: onPlayPause) {
                    Image(systemName: (track != nil && isPlaying) ? "pause.fill" : "play.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 44, height: 44)
                }

                Button(action: onNext) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(track == nil ? Color.secondary.opacity(0.45) : Color.primary)
                        .frame(width: 44, height: 44)
                }
                .disabled(track == nil)
            }
            .padding(.horizontal, 12)
            .frame(height: 54)

            if track != nil {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.secondary.opacity(0.18))
                        Capsule()
                            .fill(LiquidGlassPalette.accentBlue(for: colorScheme))
                            .frame(width: max(0, geo.size.width * min(max(progress, 0), 1)))
                    }
                }
                .frame(height: 2)
                .padding(.horizontal, 22)
                .padding(.bottom, 3)
            }
        }
        .contentShape(Capsule())
        .onTapGesture { onTapBar() }
        .liquidGlassCapsule()
        .padding(.horizontal, 14)
    }
}

struct LiquidGlassTabBar: View {
    @Environment(\.colorScheme) private var colorScheme
    let activeTab: AppTab
    let onSelectTab: (AppTab) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                let selected = activeTab == tab
                let accent = LiquidGlassPalette.accentBlue(for: colorScheme)
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        onSelectTab(tab)
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.sfSymbol)
                            .font(.system(size: 19, weight: .semibold))
                        Text(tab.labelFa)
                            .font(.system(size: 10, weight: selected ? .bold : .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(selected ? accent : Color.primary.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
                    .background(
                        Capsule()
                            .fill(selected ? LiquidGlassPalette.activeTabPill(for: colorScheme) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .liquidGlassCapsule()
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}

struct TrackRowView: View {
    @Environment(\.colorScheme) private var colorScheme
    let track: MusicTrack
    let isCurrent: Bool
    let isResolving: Bool
    let downloadStatus: TrackDownloadStatus?
    let onPlay: () -> Void
    let onToggleFavorite: () -> Void
    let onDownload: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            AlbumArtworkView(uri: track.artworkUri, size: 50, cornerRadius: 10, title: track.title)

            VStack(alignment: .leading, spacing: 3) {
                Text(track.title)
                    .font(.subheadline.weight(isCurrent ? .bold : .semibold))
                    .foregroundStyle(isCurrent ? LiquidGlassPalette.accentRed(for: colorScheme) : .primary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(track.artist)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    if track.durationMs > 0 {
                        Text("• \(DurationFormatter.format(track.durationMs))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if isResolving {
                ProgressView()
                    .frame(width: 40, height: 40)
            }

            if let onDownload {
                Button(action: onDownload) {
                    switch downloadStatus {
                    case .downloading:
                        ProgressView()
                            .frame(width: 40, height: 40)
                    case .downloaded:
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundStyle(LiquidGlassPalette.accentBlue(for: colorScheme))
                            .frame(width: 40, height: 40)
                    default:
                        Image(systemName: "arrow.down.circle")
                            .foregroundStyle(.secondary)
                            .frame(width: 40, height: 40)
                    }
                }
                .buttonStyle(.plain)
            }

            Button(action: onToggleFavorite) {
                Image(systemName: track.isFavorite ? "heart.fill" : "heart")
                    .foregroundStyle(track.isFavorite ? LiquidGlassPalette.accentRed(for: colorScheme) : .secondary)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isCurrent ? LiquidGlassPalette.elevatedCard(for: colorScheme) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture { onPlay() }
    }
}

struct NowPlayingSheetView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    let store: MusicPlayerStore

    var body: some View {
        let track = store.playback.currentTrack
        let duration = max(1, Double(store.playback.durationMs))
        let position = Double(store.playback.positionMs)

        VStack(spacing: 22) {
            Capsule()
                .fill(Color.secondary.opacity(0.4))
                .frame(width: 42, height: 5)
                .padding(.top, 12)

            Spacer()

            AlbumArtworkView(
                uri: track?.artworkUri ?? "",
                size: 270,
                cornerRadius: 22,
                title: track?.title ?? ""
            )
            .shadow(radius: 20)

            VStack(spacing: 6) {
                Text(track?.title ?? "در حال پخش نیست")
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                Text(track?.artist ?? "")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 24)

            if let track {
                VStack(spacing: 4) {
                    Slider(
                        value: Binding(
                            get: { min(max(position / duration, 0), 1) },
                            set: { store.playback.seek(toMs: Int64($0 * duration)) }
                        )
                    )
                    .tint(LiquidGlassPalette.accentBlue(for: colorScheme))

                    HStack {
                        Text(DurationFormatter.format(store.playback.positionMs))
                        Spacer()
                        Text(DurationFormatter.format(store.playback.durationMs))
                    }
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 24)

                HStack(spacing: 28) {
                    Button { store.playback.shuffleEnabled.toggle() } label: {
                        Image(systemName: "shuffle")
                            .font(.title3)
                            .foregroundStyle(store.playback.shuffleEnabled ? LiquidGlassPalette.accentBlue(for: colorScheme) : .secondary)
                    }
                    Button { store.playback.skipPrevious() } label: {
                        Image(systemName: "backward.fill")
                            .font(.title)
                    }
                    Button { store.playback.togglePlayPause() } label: {
                        Image(systemName: store.playback.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 64))
                    }
                    Button { store.playback.skipNext() } label: {
                        Image(systemName: "forward.fill")
                            .font(.title)
                    }
                    Button { store.playback.cycleRepeatMode() } label: {
                        Image(systemName: store.playback.repeatMode == .one ? "repeat.1" : "repeat")
                            .font(.title3)
                            .foregroundStyle(store.playback.repeatMode == .off ? .secondary : LiquidGlassPalette.accentBlue(for: colorScheme))
                    }
                }
                .foregroundStyle(.primary)

                HStack(spacing: 24) {
                    Button { store.toggleFavorite(track) } label: {
                        Label(
                            track.isFavorite ? "حذف از علاقه‌مندی" : "افزودن به علاقه‌مندی",
                            systemImage: track.isFavorite ? "heart.fill" : "heart"
                        )
                        .font(.subheadline.weight(.medium))
                    }
                    if track.isOnline && !track.isDownloaded {
                        Button { store.downloadTrack(track) } label: {
                            Label("دانلود آفلاین", systemImage: "arrow.down.circle")
                                .font(.subheadline.weight(.medium))
                        }
                    }
                }
                .tint(LiquidGlassPalette.accentBlue(for: colorScheme))
            }

            Spacer()

            Button("بستن") { dismiss() }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LiquidGlassPalette.canvasBackground(for: colorScheme))
    }
}
