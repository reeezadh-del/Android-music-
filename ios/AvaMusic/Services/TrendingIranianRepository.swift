import Foundation

public struct IranianMusicSite {
    public let id: String
    public let baseUrl: String
}

public actor TrendingIranianRepository {
    public static let iranianSites: [IranianMusicSite] = [
        IranianMusicSite(id: "musicsweb", baseUrl: "https://musicsweb.ir"),
        IranianMusicSite(id: "remixgram", baseUrl: "https://remixgram.com"),
        IranianMusicSite(id: "upmusics", baseUrl: "https://upmusics.com"),
        IranianMusicSite(id: "rozmusic", baseUrl: "https://rozmusic.com"),
        IranianMusicSite(id: "musicsfa", baseUrl: "https://musics-fa.com"),
        IranianMusicSite(id: "musicdel", baseUrl: "https://musicdel.ir"),
        IranianMusicSite(id: "nicmusic", baseUrl: "https://nicmusic.net")
    ]

    private let session: URLSession

    public init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 10
            config.timeoutIntervalForResource = 15
            self.session = URLSession(configuration: config)
        }
    }

    public func fetchTrendingTracks(
        preset: TrendingPreset,
        category: TrendingCategory,
        customQuery: String = "",
        favoriteIds: Set<String> = []
    ) async throws -> [MusicTrack] {
        let queries = buildQueries(preset: preset, category: category, customQuery: customQuery)
        let collected = await withTaskGroup(of: [MusicTrack].self) { group in
            for site in Self.iranianSites {
                group.addTask {
                    await self.fetchFromSite(site: site, queries: queries, favoriteIds: favoriteIds)
                }
            }
            var all: [MusicTrack] = []
            for await batch in group {
                all.append(contentsOf: batch)
            }
            return all
        }

        let filtered = filterByCategory(collected, category: category)
        let deduped = deduplicate(filtered)
        if deduped.isEmpty {
            throw NSError(
                domain: "AvaMusic",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "خطا در دریافت لیست از سرورهای موسیقی"]
            )
        }
        return Array(deduped.prefix(40))
    }

    public func fetchDiscoverTracks(
        style: OnlineDiscoverStyle,
        customQuery: String = "",
        favoriteIds: Set<String> = []
    ) async throws -> [MusicTrack] {
        let trimmed = customQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let queries = trimmed.isEmpty ? style.searchKeywords : [trimmed, "\(trimmed) آهنگ جدید"]
        let collected = await withTaskGroup(of: [MusicTrack].self) { group in
            for site in Self.iranianSites {
                group.addTask {
                    await self.fetchFromSite(site: site, queries: queries, favoriteIds: favoriteIds)
                }
            }
            var all: [MusicTrack] = []
            for await batch in group {
                all.append(contentsOf: batch)
            }
            return all
        }

        let deduped = deduplicate(collected)
        if deduped.isEmpty {
            throw NSError(
                domain: "AvaMusic",
                code: -2,
                userInfo: [NSLocalizedDescriptionKey: "خطا در دریافت تازه‌های آنلاین"]
            )
        }
        return Array(deduped.prefix(40))
    }

    private func buildQueries(
        preset: TrendingPreset,
        category: TrendingCategory,
        customQuery: String
    ) -> [String] {
        let trimmed = customQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            return [trimmed]
        }
        switch preset {
        case .hot:
            switch category {
            case .all: return ["ترند اینستاگرام", "ریمیکس اینستاگرام"]
            case .songs: return ["آهنگ ترند اینستاگرام", "آهنگ اینستاگرام"]
            case .remixes: return ["ریمیکس ترند اینستاگرام", "ریمیکس اینستاگرام"]
            }
        case .reelsChallenge: return ["ریلز اینستاگرام", "چالش اینستاگرام"]
        case .clubRemix: return ["ریمیکس اینستاگرام", "ریمیکس بیس دار"]
        case .sadSlow: return ["اسلو ریمیکس", "ریمیکس غمگین"]
        case .rapGang: return ["رپ اینستاگرام", "ریمیکس رپی"]
        }
    }

    private func fetchFromSite(
        site: IranianMusicSite,
        queries: [String],
        favoriteIds: Set<String>
    ) async -> [MusicTrack] {
        for query in queries.prefix(2) {
            guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
                  let url = URL(string: "\(site.baseUrl)/wp-json/wp/v2/posts?search=\(encoded)&per_page=10&_embed=1") else {
                continue
            }
            var request = URLRequest(url: url)
            request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")

            guard let (data, response) = try? await session.data(for: request),
                  let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode) else {
                continue
            }
            let parsed = parseWordPressJson(data: data, site: site, favoriteIds: favoriteIds)
            if !parsed.isEmpty {
                return parsed
            }
        }
        return []
    }

    private func parseWordPressJson(
        data: Data,
        site: IranianMusicSite,
        favoriteIds: Set<String>
    ) -> [MusicTrack] {
        guard let arr = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else {
            return []
        }
        return arr.compactMap { obj in
            let postId: String
            if let num = obj["id"] as? Int {
                postId = String(num)
            } else if let str = obj["id"] as? String {
                postId = str
            } else {
                return nil
            }
            let rawTitle = (obj["title"] as? [String: Any])?["rendered"] as? String ?? ""
            let contentHtml = (obj["content"] as? [String: Any])?["rendered"] as? String ?? ""
            let postUrl = obj["link"] as? String ?? ""

            guard let mp3Url = extractFirstMatch(
                in: contentHtml,
                pattern: #"https?://[^\s"'<>\\]+\.(?:mp3|m4a)(?:\?[^\s"'<>\\]*)?"#
            ) else {
                return nil
            }

            var artwork = ""
            if let embedded = obj["_embedded"] as? [String: Any],
               let mediaArr = embedded["wp:featuredmedia"] as? [[String: Any]],
               let src = mediaArr.first?["source_url"] as? String {
                artwork = src
            } else if let imgMatch = extractFirstMatch(
                in: contentHtml,
                pattern: #"https?://[^\s"'<>\\]+\.(?:jpg|jpeg|png|webp)(?:\?[^\s"'<>\\]*)?"#
            ) {
                artwork = imgMatch
            }

            let cleanTitle = Self.stripHtml(rawTitle)
            let isRemix = Self.detectIsRemix(cleanTitle)
            let parsed = Self.parseTitleAndArtist(cleanTitle)
            let trackId = "ir_\(site.id)_\(postId)"

            return MusicTrack(
                id: trackId,
                title: parsed.title,
                artist: parsed.artist,
                album: isRemix ? "ریمیکس ترند اینستا" : "ترند اینستا",
                durationMs: 0,
                mediaUri: mp3Url,
                artworkUri: artwork,
                isFavorite: favoriteIds.contains(trackId),
                isImported: false,
                isOnline: true,
                isRemix: isRemix,
                isInstaTrend: true,
                sourceLabel: "",
                playCount: 0,
                trendScore: isRemix ? 25_000 : 18_000,
                pageUrl: postUrl
            )
        }
    }

    private func filterByCategory(_ tracks: [MusicTrack], category: TrendingCategory) -> [MusicTrack] {
        let filtered: [MusicTrack]
        switch category {
        case .all: filtered = tracks
        case .songs: filtered = tracks.filter { !$0.isRemix }
        case .remixes: filtered = tracks.filter { $0.isRemix }
        }
        return filtered.isEmpty ? tracks : filtered
    }

    private func deduplicate(_ tracks: [MusicTrack]) -> [MusicTrack] {
        var seen = Set<String>()
        var result: [MusicTrack] = []
        for track in tracks {
            let key = "\(track.title.lowercased())|\(track.artist.lowercased())"
            if seen.insert(key).inserted {
                result.append(track)
            }
        }
        return result
    }

    private func extractFirstMatch(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              let swiftRange = Range(match.range, in: text) else {
            return nil
        }
        return String(text[swiftRange])
    }

    public static func detectIsRemix(_ raw: String) -> Bool {
        let lower = raw.lowercased()
        return lower.contains("ریمیکس") || lower.contains("میکس") ||
            lower.contains("remix") || lower.contains("rmx") ||
            lower.contains("slowed") || lower.contains("اسلو")
    }

    private static func stripHtml(_ raw: String) -> String {
        raw.replacingOccurrences(of: #"<[^>]+>"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&#8204;", with: "\u{200C}")
            .replacingOccurrences(of: "&zwnj;", with: "\u{200C}")
            .replacingOccurrences(of: "&ndash;", with: "-")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func parseTitleAndArtist(_ raw: String) -> (title: String, artist: String) {
        var cleaned = raw
            .replacingOccurrences(of: "دانلود آهنگ جدید", with: "")
            .replacingOccurrences(of: "دانلود آهنگ", with: "")
            .replacingOccurrences(of: "دانلود ریمیکس", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let separators = [" - ", " – ", " — "]
        for sep in separators {
            if let range = cleaned.range(of: sep) {
                let left = String(cleaned[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                let right = String(cleaned[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !left.isEmpty && !right.isEmpty {
                    return (right, left)
                }
            }
        }
        return (cleaned.isEmpty ? "قطعه آنلاین" : cleaned, "هنرمند ایرانی")
    }
}
