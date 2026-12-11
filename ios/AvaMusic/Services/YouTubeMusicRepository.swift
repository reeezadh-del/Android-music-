import Foundation

public struct ResolvedAudioStream {
    public let url: String
    public let mimeType: String
}

public actor YouTubeMusicRepository {
    public static let pipedMirrors: [String] = [
        "https://api.piped.private.coffee",
        "https://pipedapi.kavin.rocks",
        "https://pipedapi.adminforge.de",
        "https://pipedapi.tokhmi.xyz",
        "https://pipedapi.in.projectsegfau.lt",
        "https://pipedapi.r4fo.com",
        "https://api.piped.yt"
    ]

    public static let invidiousMirrors: [String] = [
        "https://inv.nadeko.net",
        "https://yewtu.be",
        "https://invidious.nerdvpn.de",
        "https://invidious.privacyredirect.com",
        "https://inv.tux.pizza",
        "https://invidious.perennialte.ch",
        "https://iv.datura.network",
        "https://invidious.fdn.fr"
    ]

    private let session: URLSession
    private let trendingRepository: TrendingIranianRepository

    public init(
        session: URLSession? = nil,
        trendingRepository: TrendingIranianRepository = TrendingIranianRepository()
    ) {
        self.trendingRepository = trendingRepository
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 7
            config.timeoutIntervalForResource = 10
            self.session = URLSession(configuration: config)
        }
    }

    public func fetchTracks(
        category: YouTubeMusicCategory,
        customQuery: String = "",
        favoriteIds: Set<String> = []
    ) async throws -> [MusicTrack] {
        let trimmed = customQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let query = trimmed.isEmpty ? category.searchQuery : trimmed

        var results = await searchViaMirrors(query: query, favoriteIds: favoriteIds)

        if results.isEmpty {
            let fallbackQuery = trimmed.isEmpty ? category.labelFa : trimmed
            results = (try? await trendingRepository.fetchTrendingTracks(
                preset: .hot,
                category: .all,
                customQuery: fallbackQuery,
                favoriteIds: favoriteIds
            )) ?? []
        }

        if results.isEmpty {
            throw NSError(
                domain: "AvaMusic",
                code: -3,
                userInfo: [NSLocalizedDescriptionKey: "خطا در دریافت لیست یوتیوب موزیک؛ اتصال اینترنت را بررسی کنید."]
            )
        }

        var seen = Set<String>()
        return results.filter { track in
            let key = track.youtubeVideoId.isEmpty ? track.id : track.youtubeVideoId
            return seen.insert(key).inserted
        }
    }

    public func resolveAudioStream(videoId: String) async -> ResolvedAudioStream? {
        let cleanId = videoId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanId.isEmpty else { return nil }

        // Try Piped + Invidious mirrors in parallel and prioritize proxied audio streams
        return await withTaskGroup(of: ResolvedAudioStream?.self) { group in
            for base in Self.pipedMirrors.prefix(4) {
                group.addTask {
                    await self.resolveFromPiped(base: base, videoId: cleanId)
                }
            }
            for base in Self.invidiousMirrors.prefix(4) {
                group.addTask {
                    await self.resolveFromInvidious(base: base, videoId: cleanId)
                }
            }
            for await candidate in group {
                if let candidate {
                    group.cancelAll()
                    return candidate
                }
            }
            return nil
        }
    }

    private func searchViaMirrors(query: String, favoriteIds: Set<String>) async -> [MusicTrack] {
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            return []
        }
        return await withTaskGroup(of: [MusicTrack].self) { group in
            for base in Self.invidiousMirrors.prefix(4) {
                group.addTask {
                    await self.searchInvidious(base: base, encodedQuery: encoded, favoriteIds: favoriteIds)
                }
            }
            for base in Self.pipedMirrors.prefix(4) {
                group.addTask {
                    await self.searchPiped(base: base, encodedQuery: encoded, favoriteIds: favoriteIds)
                }
            }
            for await batch in group {
                if !batch.isEmpty {
                    group.cancelAll()
                    return batch
                }
            }
            return []
        }
    }

    private func searchInvidious(base: String, encodedQuery: String, favoriteIds: Set<String>) async -> [MusicTrack] {
        guard let url = URL(string: "\(base)/api/v1/search?q=\(encodedQuery)&type=video&page=1"),
              let (data, resp) = try? await session.data(from: url),
              let http = resp as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let arr = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else {
            return []
        }

        return arr.compactMap { obj in
            guard let videoId = obj["videoId"] as? String, !videoId.isEmpty,
                  let title = obj["title"] as? String, !title.isEmpty else {
                return nil
            }
            let artist = (obj["author"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "YouTube Music"
            let lengthSec = Int64(obj["lengthSeconds"] as? Int ?? 0)
            let views = Int64(obj["viewCount"] as? Int ?? 0)
            var thumbUrl = "\(base)/vi/\(videoId)/mqdefault.jpg"
            if let thumbs = obj["videoThumbnails"] as? [[String: Any]],
               let rawThumb = thumbs.first?["url"] as? String, !rawThumb.isEmpty {
                thumbUrl = rawThumb.hasPrefix("/") ? "\(base)\(rawThumb)" : rawThumb
            }
            let trackId = "ytm_\(videoId)"
            let watchUrl = "https://music.youtube.com/watch?v=\(videoId)"
            return MusicTrack(
                id: trackId,
                title: title,
                artist: artist.isEmpty ? "YouTube Music" : artist,
                album: "YouTube Music",
                durationMs: max(0, lengthSec * 1000),
                mediaUri: watchUrl,
                artworkUri: thumbUrl,
                isFavorite: favoriteIds.contains(trackId),
                isOnline: true,
                isRemix: TrendingIranianRepository.detectIsRemix(title),
                sourceLabel: "YouTube Music",
                playCount: views,
                trendScore: views,
                pageUrl: watchUrl,
                youtubeVideoId: videoId
            )
        }
    }

    private func searchPiped(base: String, encodedQuery: String, favoriteIds: Set<String>) async -> [MusicTrack] {
        guard let url = URL(string: "\(base)/search?q=\(encodedQuery)&filter=music_songs"),
              let (data, resp) = try? await session.data(from: url),
              let http = resp as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let items = root["items"] as? [[String: Any]] else {
            return []
        }

        return items.compactMap { obj in
            let urlField = obj["url"] as? String ?? ""
            guard let videoId = extractVideoId(from: urlField),
                  let title = obj["title"] as? String, !title.isEmpty else {
                return nil
            }
            let artist = (obj["uploaderName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "YouTube Music"
            let durationSec = Int64(obj["duration"] as? Int ?? 0)
            let views = Int64(obj["views"] as? Int ?? 0)
            let rawThumb = obj["thumbnail"] as? String ?? ""
            let thumbUrl = rawThumb.hasPrefix("/") ? "\(base)\(rawThumb)" : (rawThumb.isEmpty ? "\(Self.invidiousMirrors[0])/vi/\(videoId)/mqdefault.jpg" : rawThumb)
            let trackId = "ytm_\(videoId)"
            let watchUrl = "https://music.youtube.com/watch?v=\(videoId)"
            return MusicTrack(
                id: trackId,
                title: title,
                artist: artist.isEmpty ? "YouTube Music" : artist,
                album: "YouTube Music",
                durationMs: max(0, durationSec * 1000),
                mediaUri: watchUrl,
                artworkUri: thumbUrl,
                isFavorite: favoriteIds.contains(trackId),
                isOnline: true,
                isRemix: TrendingIranianRepository.detectIsRemix(title),
                sourceLabel: "YouTube Music",
                playCount: views,
                trendScore: views,
                pageUrl: watchUrl,
                youtubeVideoId: videoId
            )
        }
    }

    private func resolveFromPiped(base: String, videoId: String) async -> ResolvedAudioStream? {
        guard let url = URL(string: "\(base)/streams/\(videoId)"),
              let (data, resp) = try? await session.data(from: url),
              let http = resp as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let audioStreams = root["audioStreams"] as? [[String: Any]] else {
            return nil
        }

        // Prefer m4a / audio/mp4 for AVPlayer compatibility
        let candidates = audioStreams.compactMap { obj -> (mime: String, bitrate: Int, url: String)? in
            guard let rawUrl = obj["url"] as? String, !rawUrl.isEmpty else { return nil }
            let resolved = rawUrl.hasPrefix("/") ? "\(base)\(rawUrl)" : rawUrl
            let mime = obj["mimeType"] as? String ?? "audio/mp4"
            let bitrate = obj["bitrate"] as? Int ?? 0
            return (mime, bitrate, resolved)
        }.sorted { lhs, rhs in
            let lMp4 = lhs.mime.lowercased().contains("mp4")
            let rMp4 = rhs.mime.lowercased().contains("mp4")
            if lMp4 != rMp4 { return lMp4 }
            return lhs.bitrate > rhs.bitrate
        }

        guard let best = candidates.first else { return nil }
        return ResolvedAudioStream(url: best.url, mimeType: best.mime)
    }

    private func resolveFromInvidious(base: String, videoId: String) async -> ResolvedAudioStream? {
        guard let url = URL(string: "\(base)/api/v1/videos/\(videoId)?local=true"),
              let (data, resp) = try? await session.data(from: url),
              let http = resp as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return nil
        }

        let adaptive = root["adaptiveFormats"] as? [[String: Any]] ?? []
        let muxed = root["formatStreams"] as? [[String: Any]] ?? []
        let candidates = (adaptive + muxed).compactMap { obj -> (mime: String, url: String)? in
            let type = obj["type"] as? String ?? ""
            guard type.lowercased().hasPrefix("audio/") || type.lowercased().hasPrefix("video/mp4"),
                  let rawUrl = obj["url"] as? String, !rawUrl.isEmpty else {
                return nil
            }
            let resolved = rawUrl.hasPrefix("/") ? "\(base)\(rawUrl)" : rawUrl
            return (type, resolved)
        }
        guard let best = candidates.first(where: { $0.mime.lowercased().contains("audio/mp4") }) ?? candidates.first else {
            return nil
        }
        return ResolvedAudioStream(url: best.url, mimeType: best.mime)
    }

    private func extractVideoId(from raw: String) -> String? {
        if let comps = URLComponents(string: raw),
           let v = comps.queryItems?.first(where: { $0.name == "v" })?.value,
           !v.isEmpty {
            return v
        }
        if raw.contains("youtu.be/"),
           let last = raw.split(separator: "/").last {
            return String(last).components(separatedBy: "?").first
        }
        return nil
    }
}
