import AVFoundation
import Foundation
import Observation

@Observable
@MainActor
public final class MusicPlayerStore {
    public var activeTab: AppTab = .library
    public var themeMode: AppThemeMode = .dark
    public var activeFilter: TrackFilter = .all
    public var searchQuery: String = ""

    public private(set) var importedTracks: [MusicTrack] = []
    public private(set) var downloadedTracks: [MusicTrack] = []
    public private(set) var favoriteTracks: [MusicTrack] = []

    public var onlineSubSection: OnlineSubSection = .trending
    public var trendingPreset: TrendingPreset = .hot
    public var trendingCategory: TrendingCategory = .all
    public var trendingSearchQuery: String = ""
    public private(set) var trendingTracks: [MusicTrack] = []
    public private(set) var isLoadingTrending: Bool = false
    public private(set) var trendingError: String?

    public var discoverStyle: OnlineDiscoverStyle = .newHits
    public var discoverSearchQuery: String = ""
    public private(set) var discoverTracks: [MusicTrack] = []
    public private(set) var isLoadingDiscover: Bool = false
    public private(set) var discoverError: String?

    public var youtubeCategory: YouTubeMusicCategory = .iranianTop
    public var youtubeSearchQuery: String = ""
    public private(set) var youtubeTracks: [MusicTrack] = []
    public private(set) var isLoadingYoutube: Bool = false
    public private(set) var youtubeError: String?
    public private(set) var resolvingYoutubeTrackId: String?

    public private(set) var downloadStates: [String: TrackDownloadStatus] = [:]
    public var statusMessage: String?

    public let playback: AudioPlaybackManager
    private let preferences: MusicPreferencesStore
    private let trendingRepository: TrendingIranianRepository
    private let youtubeRepository: YouTubeMusicRepository
    private let downloadManager: TrackDownloadManager

    public init() {
        let prefs = MusicPreferencesStore()
        self.playback = AudioPlaybackManager()
        self.preferences = prefs
        self.trendingRepository = TrendingIranianRepository()
        self.youtubeRepository = YouTubeMusicRepository()
        self.downloadManager = TrackDownloadManager(preferences: prefs)
        self.themeMode = prefs.loadThemeMode()
        self.favoriteTracks = prefs.loadFavorites()
        self.downloadedTracks = prefs.loadDownloadedTracks()
        self.importedTracks = prefs.loadImportedTracks()
        refreshDownloadBadges()
    }

    public var allLibraryTracks: [MusicTrack] {
        let favIds = Set(favoriteTracks.map(\.id))
        let combined = downloadedTracks + importedTracks
        var seen = Set<String>()
        return combined.compactMap { track in
            guard seen.insert(track.id).inserted else { return nil }
            var copy = track
            copy.isFavorite = favIds.contains(track.id)
            return copy
        }
    }

    public var filteredLibraryTracks: [MusicTrack] {
        let base: [MusicTrack]
        switch activeFilter {
        case .all: base = allLibraryTracks
        case .favorites: base = favoriteTracks
        case .downloaded: base = downloadedTracks
        }
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return base }
        return base.filter {
            $0.title.localizedCaseInsensitiveContains(q) ||
            $0.artist.localizedCaseInsensitiveContains(q)
        }
    }

    public func toggleTheme() {
        switch themeMode {
        case .dark: themeMode = .light
        case .light, .system: themeMode = .dark
        }
        preferences.saveThemeMode(themeMode)
    }

    public func selectTab(_ tab: AppTab) {
        activeTab = tab
        if tab == .online {
            loadActiveOnlineSectionIfNeeded()
        }
    }

    public func selectOnlineSubSection(_ section: OnlineSubSection) {
        onlineSubSection = section
        loadActiveOnlineSectionIfNeeded()
    }

    public func loadActiveOnlineSectionIfNeeded() {
        switch onlineSubSection {
        case .trending:
            if trendingTracks.isEmpty && !isLoadingTrending {
                Task { await loadTrendingTracks() }
            }
        case .discover:
            if discoverTracks.isEmpty && !isLoadingDiscover {
                Task { await loadDiscoverTracks() }
            }
        case .youtubeMusic:
            if youtubeTracks.isEmpty && !isLoadingYoutube {
                Task { await loadYoutubeTracks() }
            }
        }
    }

    public func loadTrendingTracks() async {
        isLoadingTrending = true
        trendingError = nil
        let favIds = Set(favoriteTracks.map(\.id))
        do {
            let list = try await trendingRepository.fetchTrendingTracks(
                preset: trendingPreset,
                category: trendingCategory,
                customQuery: trendingSearchQuery,
                favoriteIds: favIds
            )
            trendingTracks = list
        } catch {
            trendingError = error.localizedDescription
        }
        isLoadingTrending = false
    }

    public func loadDiscoverTracks() async {
        isLoadingDiscover = true
        discoverError = nil
        let favIds = Set(favoriteTracks.map(\.id))
        do {
            let list = try await trendingRepository.fetchDiscoverTracks(
                style: discoverStyle,
                customQuery: discoverSearchQuery,
                favoriteIds: favIds
            )
            discoverTracks = list
        } catch {
            discoverError = error.localizedDescription
        }
        isLoadingDiscover = false
    }

    public func loadYoutubeTracks() async {
        isLoadingYoutube = true
        youtubeError = nil
        let favIds = Set(favoriteTracks.map(\.id))
        do {
            let list = try await youtubeRepository.fetchTracks(
                category: youtubeCategory,
                customQuery: youtubeSearchQuery,
                favoriteIds: favIds
            )
            youtubeTracks = list
        } catch {
            youtubeError = error.localizedDescription
        }
        isLoadingYoutube = false
    }

    public func playLibraryTrack(_ track: MusicTrack) {
        playback.play(track: track, queue: filteredLibraryTracks)
    }

    public func playAllLibrary(shuffle: Bool) {
        let list = filteredLibraryTracks
        guard !list.isEmpty else {
            statusMessage = "آهنگی در کتابخانه برای پخش وجود ندارد."
            return
        }
        playback.shuffleEnabled = shuffle
        let first = shuffle ? (list.randomElement() ?? list[0]) : list[0]
        playback.play(track: first, queue: list)
    }

    public func playOnlineTrack(_ track: MusicTrack) {
        if let offline = downloadedTracks.first(where: { $0.id == track.id }) {
            playback.play(track: offline, queue: [offline])
            return
        }
        if !track.youtubeVideoId.isEmpty || track.id.hasPrefix("ytm_") {
            Task { await playYoutubeTrack(track) }
        } else {
            let queue = onlineSubSection == .discover ? discoverTracks : trendingTracks
            playback.play(track: track, queue: queue)
        }
    }

    public func playYoutubeTrack(_ track: MusicTrack) async {
        let videoId = track.youtubeVideoId.isEmpty
            ? track.id.replacingOccurrences(of: "ytm_", with: "")
            : track.youtubeVideoId
        guard !videoId.isEmpty else { return }

        resolvingYoutubeTrackId = track.id
        if let stream = await youtubeRepository.resolveAudioStream(videoId: videoId) {
            var resolved = track
            resolved.mediaUri = stream.url
            resolvingYoutubeTrackId = nil
            playback.play(track: resolved, queue: [resolved])
            return
        }
        resolvingYoutubeTrackId = nil
        statusMessage = "پخش مستقیم این قطعه موقتاً برقرار نشد؛ اتصال اینترنت را بررسی کنید."
    }

    public func downloadTrack(_ track: MusicTrack) {
        if downloadedTracks.contains(where: { $0.id == track.id }) {
            statusMessage = "این آهنگ قبلاً دانلود شده است."
            return
        }
        downloadStates[track.id] = .downloading(progress: 0.25)
        Task {
            do {
                var streamUrl = track.mediaUri
                var mime = "audio/mpeg"
                if !track.youtubeVideoId.isEmpty || track.id.hasPrefix("ytm_") {
                    let videoId = track.youtubeVideoId.isEmpty
                        ? track.id.replacingOccurrences(of: "ytm_", with: "")
                        : track.youtubeVideoId
                    guard let resolved = await youtubeRepository.resolveAudioStream(videoId: videoId) else {
                        throw NSError(
                            domain: "AvaMusic",
                            code: -20,
                            userInfo: [NSLocalizedDescriptionKey: "لینک دانلود مستقیم پیدا نشد"]
                        )
                    }
                    streamUrl = resolved.url
                    mime = resolved.mimeType
                }
                let offlineTrack = try await downloadManager.downloadTrack(track, streamUrl: streamUrl, mimeType: mime)
                downloadedTracks.insert(offlineTrack, at: 0)
                preferences.saveDownloadedTracks(downloadedTracks)
                downloadStates[track.id] = .downloaded
                statusMessage = "«\(track.title)» برای پخش آفلاین ذخیره شد."
            } catch {
                downloadStates[track.id] = .failed(message: error.localizedDescription)
                statusMessage = error.localizedDescription
            }
        }
    }

    public func toggleFavorite(_ track: MusicTrack) {
        if let idx = favoriteTracks.firstIndex(where: { $0.id == track.id }) {
            favoriteTracks.remove(at: idx)
        } else {
            var copy = track
            copy.isFavorite = true
            favoriteTracks.insert(copy, at: 0)
        }
        preferences.saveFavorites(favoriteTracks)
        let favIds = Set(favoriteTracks.map(\.id))
        trendingTracks = trendingTracks.map { var t = $0; t.isFavorite = favIds.contains(t.id); return t }
        discoverTracks = discoverTracks.map { var t = $0; t.isFavorite = favIds.contains(t.id); return t }
        youtubeTracks = youtubeTracks.map { var t = $0; t.isFavorite = favIds.contains(t.id); return t }
    }

    public func importAudioFiles(urls: [URL]) async {
        let destDir = preferences.importsDirectory()
        var added: [MusicTrack] = []
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let ext = url.pathExtension.isEmpty ? "mp3" : url.pathExtension
            let id = "imp_\(UUID().uuidString.prefix(8))"
            let filename = "\(id).\(ext)"
            let destUrl = destDir.appendingPathComponent(filename)
            do {
                if FileManager.default.fileExists(atPath: destUrl.path) {
                    try FileManager.default.removeItem(at: destUrl)
                }
                try FileManager.default.copyItem(at: url, to: destUrl)
                let asset = AVURLAsset(url: destUrl)
                let dur = try? await asset.load(.duration)
                let durMs = dur.map { CMTimeGetSeconds($0) }.flatMap { $0.isFinite ? Int64($0 * 1000) : nil } ?? 0
                let rawName = url.deletingPathExtension().lastPathComponent
                added.append(
                    MusicTrack(
                        id: id,
                        title: rawName.isEmpty ? "قطعه محلی" : rawName,
                        artist: "حافظه دستگاه",
                        album: "وارد شده",
                        durationMs: durMs,
                        mediaUri: destUrl.absoluteString,
                        isImported: true,
                        localFilename: filename
                    )
                )
            } catch {
                continue
            }
        }
        if !added.isEmpty {
            importedTracks.insert(contentsOf: added, at: 0)
            preferences.saveImportedTracks(importedTracks)
            statusMessage = "\(added.count) آهنگ به کتابخانه اضافه شد."
        }
    }

    private func refreshDownloadBadges() {
        for track in downloadedTracks {
            downloadStates[track.id] = .downloaded
        }
    }
}
