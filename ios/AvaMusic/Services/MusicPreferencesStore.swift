import Foundation

public final class MusicPreferencesStore {
    private enum Keys {
        static let themeMode = "ava_theme_mode"
        static let favoriteTracks = "ava_favorite_tracks"
        static let downloadedTracks = "ava_downloaded_tracks"
        static let importedTracks = "ava_imported_tracks"
        static let lastPlayedTrack = "ava_last_played_track"
        static let lastPositionMs = "ava_last_position_ms"
    }

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func loadThemeMode() -> AppThemeMode {
        guard let raw = defaults.string(forKey: Keys.themeMode),
              let mode = AppThemeMode(rawValue: raw) else {
            return .dark
        }
        return mode
    }

    public func saveThemeMode(_ mode: AppThemeMode) {
        defaults.set(mode.rawValue, forKey: Keys.themeMode)
    }

    public func loadFavorites() -> [MusicTrack] {
        loadTrackList(forKey: Keys.favoriteTracks)
    }

    public func saveFavorites(_ tracks: [MusicTrack]) {
        saveTrackList(tracks, forKey: Keys.favoriteTracks)
    }

    public func loadDownloadedTracks() -> [MusicTrack] {
        let baseDir = downloadsDirectory()
        return loadTrackList(forKey: Keys.downloadedTracks).compactMap { track in
            guard let filename = track.localFilename else { return nil }
            let fileUrl = baseDir.appendingPathComponent(filename)
            guard FileManager.default.fileExists(atPath: fileUrl.path) else { return nil }
            var copy = track
            copy.mediaUri = fileUrl.absoluteString
            copy.isDownloaded = true
            copy.isOnline = false
            return copy
        }
    }

    public func saveDownloadedTracks(_ tracks: [MusicTrack]) {
        saveTrackList(tracks, forKey: Keys.downloadedTracks)
    }

    public func loadImportedTracks() -> [MusicTrack] {
        let baseDir = importsDirectory()
        return loadTrackList(forKey: Keys.importedTracks).compactMap { track in
            guard let filename = track.localFilename else { return nil }
            let fileUrl = baseDir.appendingPathComponent(filename)
            guard FileManager.default.fileExists(atPath: fileUrl.path) else { return nil }
            var copy = track
            copy.mediaUri = fileUrl.absoluteString
            copy.isImported = true
            return copy
        }
    }

    public func saveImportedTracks(_ tracks: [MusicTrack]) {
        saveTrackList(tracks, forKey: Keys.importedTracks)
    }

    public func loadLastPlayedTrack() -> (track: MusicTrack?, positionMs: Int64) {
        let pos = max(0, Int64(defaults.double(forKey: Keys.lastPositionMs)))
        guard let data = defaults.data(forKey: Keys.lastPlayedTrack),
              let track = try? decoder.decode(MusicTrack.self, from: data) else {
            return (nil, 0)
        }
        return (track, pos)
    }

    public func saveLastPlayedTrack(_ track: MusicTrack, positionMs: Int64) {
        if let data = try? encoder.encode(track) {
            defaults.set(data, forKey: Keys.lastPlayedTrack)
        }
        defaults.set(Double(max(0, positionMs)), forKey: Keys.lastPositionMs)
    }

    public func downloadsDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("AvaDownloads", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public func importsDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("AvaImports", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public func artworksDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("AvaArtworks", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private func loadTrackList(forKey key: String) -> [MusicTrack] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? decoder.decode([MusicTrack].self, from: data)) ?? []
    }

    private func saveTrackList(_ tracks: [MusicTrack], forKey key: String) {
        if let data = try? encoder.encode(tracks) {
            defaults.set(data, forKey: key)
        }
    }
}
