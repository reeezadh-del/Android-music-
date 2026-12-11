import Foundation

public final class TrackDownloadManager {
    private let preferences: MusicPreferencesStore
    private let session: URLSession

    public init(preferences: MusicPreferencesStore, session: URLSession = .shared) {
        self.preferences = preferences
        self.session = session
    }

    public func downloadTrack(
        _ track: MusicTrack,
        streamUrl: String,
        mimeType: String = "audio/mpeg"
    ) async throws -> MusicTrack {
        guard let url = URL(string: streamUrl) else {
            throw NSError(domain: "AvaMusic", code: -10, userInfo: [NSLocalizedDescriptionKey: "آدرس فایل نامعتبر است"])
        }

        let (tempUrl, response) = try await session.download(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "AvaMusic", code: -11, userInfo: [NSLocalizedDescriptionKey: "خطا در دانلود فایل صوتی"])
        }

        let ext = resolveExtension(url: url, mimeType: mimeType)
        let safeId = track.id.replacingOccurrences(of: #"[^A-Za-z0-9_-]"#, with: "_", options: .regularExpression)
        let filename = "\(safeId).\(ext)"
        let destUrl = preferences.downloadsDirectory().appendingPathComponent(filename)

        if FileManager.default.fileExists(atPath: destUrl.path) {
            try FileManager.default.removeItem(at: destUrl)
        }
        try FileManager.default.moveItem(at: tempUrl, to: destUrl)

        var offlineTrack = track
        offlineTrack.mediaUri = destUrl.absoluteString
        offlineTrack.isDownloaded = true
        offlineTrack.isOnline = false
        offlineTrack.localFilename = filename
        return offlineTrack
    }

    private func resolveExtension(url: URL, mimeType: String) -> String {
        let pathExt = url.pathExtension.lowercased()
        if ["mp3", "m4a", "aac", "mp4", "wav"].contains(pathExt) {
            return pathExt
        }
        if mimeType.lowercased().contains("mp4") || mimeType.lowercased().contains("m4a") {
            return "m4a"
        }
        return "mp3"
    }
}
