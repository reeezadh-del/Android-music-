import Foundation

public enum AppThemeMode: String, Codable, CaseIterable, Identifiable {
    case dark = "DARK"
    case light = "LIGHT"
    case system = "SYSTEM"

    public var id: String { rawValue }

    public var labelFa: String {
        switch self {
        case .dark: return "شب"
        case .light: return "روز"
        case .system: return "سیستم"
        }
    }
}

public enum RepeatModeOption: String, Codable, CaseIterable {
    case off
    case all
    case one
}

public enum TrackFilter: String, CaseIterable, Identifiable {
    case all = "همه آهنگ‌ها"
    case favorites = "علاقه‌مندی‌ها"
    case downloaded = "دانلود شده"

    public var id: String { rawValue }
    public var labelFa: String { rawValue }
}

public enum AppTab: String, CaseIterable, Identifiable {
    case library = "کتابخانه"
    case online = "آنلاین"
    case favorites = "علاقه‌مندی"
    case search = "جستجو"

    public var id: String { rawValue }
    public var labelFa: String { rawValue }

    public var sfSymbol: String {
        switch self {
        case .library: return "music.note.house.fill"
        case .online: return "dot.radiowaves.left.and.right"
        case .favorites: return "heart.fill"
        case .search: return "magnifyingglass"
        }
    }
}

public enum OnlineSubSection: String, CaseIterable, Identifiable {
    case trending = "ترند اینستا"
    case discover = "تازه‌های آنلاین"
    case youtubeMusic = "یوتیوب موزیک"

    public var id: String { rawValue }
    public var labelFa: String { rawValue }
}

public enum YouTubeMusicCategory: String, CaseIterable, Identifiable {
    case iranianTop = "برترین‌های ایران"
    case globalHits = "هیت‌های جهانی"
    case persianPop = "پاپ فارسی"
    case persianRap = "رپ و هیپ‌هاپ"
    case chillLofi = "آرام و شبانه"
    case workoutClub = "ریمیکس و کلاب"

    public var id: String { rawValue }
    public var labelFa: String { rawValue }

    public var searchQuery: String {
        switch self {
        case .iranianTop: return "Persian Top Hits New Song"
        case .globalHits: return "Top Global Songs Official Audio"
        case .persianPop: return "پاپ فارسی آهنگ جدید"
        case .persianRap: return "Persian Rap Hip Hop Official Audio"
        case .chillLofi: return "Chill Acoustic LoFi Music"
        case .workoutClub: return "Club Dance Remix Bass Boosted"
        }
    }
}

public enum OnlineDiscoverStyle: String, CaseIterable, Identifiable {
    case newHits = "جدیدترین‌ها"
    case pop = "پاپ ایرانی"
    case happyDance = "شاد و ریتمیک"
    case chillEmotional = "احساسی و آرام"
    case persianRap = "رپ و هیپ‌هاپ"

    public var id: String { rawValue }
    public var labelFa: String { rawValue }

    public var searchKeywords: [String] {
        switch self {
        case .newHits: return ["آهنگ جدید", "دانلود آهنگ جدید"]
        case .pop: return ["آهنگ پاپ جدید", "پاپ ایرانی"]
        case .happyDance: return ["آهنگ شاد جدید", "آهنگ رقصی"]
        case .chillEmotional: return ["آهنگ غمگین جدید", "آهنگ احساسی"]
        case .persianRap: return ["آهنگ رپ فارسی", "هیپ هاپ"]
        }
    }
}

public enum TrendingCategory: String, CaseIterable, Identifiable {
    case all = "همه ترندهای اینستا"
    case songs = "آهنگ‌های ترند"
    case remixes = "ریمیکس‌های ترند"

    public var id: String { rawValue }
    public var labelFa: String { rawValue }
}

public enum TrendingPreset: String, CaseIterable, Identifiable {
    case hot = "ترند روز اینستا"
    case reelsChallenge = "ریلز و چالش"
    case clubRemix = "ریمیکس کلاب و ماشین"
    case sadSlow = "اسلو و دپ اینستا"
    case rapGang = "رپ و گنگ اینستا"

    public var id: String { rawValue }
    public var labelFa: String { rawValue }
}

public struct MusicTrack: Codable, Identifiable, Hashable {
    public let id: String
    public var title: String
    public var artist: String
    public var album: String
    public var durationMs: Int64
    public var mediaUri: String
    public var artworkUri: String
    public var isFavorite: Bool
    public var isImported: Bool
    public var isOnline: Bool
    public var isRemix: Bool
    public var isInstaTrend: Bool
    public var sourceLabel: String
    public var playCount: Int64
    public var trendScore: Int64
    public var pageUrl: String
    public var youtubeVideoId: String
    public var isDownloaded: Bool
    public var localFilename: String?

    public init(
        id: String,
        title: String,
        artist: String,
        album: String = "Ava Music",
        durationMs: Int64 = 0,
        mediaUri: String,
        artworkUri: String = "",
        isFavorite: Bool = false,
        isImported: Bool = false,
        isOnline: Bool = false,
        isRemix: Bool = false,
        isInstaTrend: Bool = false,
        sourceLabel: String = "",
        playCount: Int64 = 0,
        trendScore: Int64 = 0,
        pageUrl: String = "",
        youtubeVideoId: String = "",
        isDownloaded: Bool = false,
        localFilename: String? = nil
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.durationMs = durationMs
        self.mediaUri = mediaUri
        self.artworkUri = artworkUri
        self.isFavorite = isFavorite
        self.isImported = isImported
        self.isOnline = isOnline
        self.isRemix = isRemix
        self.isInstaTrend = isInstaTrend
        self.sourceLabel = sourceLabel
        self.playCount = playCount
        self.trendScore = trendScore
        self.pageUrl = pageUrl
        self.youtubeVideoId = youtubeVideoId
        self.isDownloaded = isDownloaded
        self.localFilename = localFilename
    }
}

public enum TrackDownloadStatus: Equatable {
    case downloading(progress: Double)
    case downloaded
    case failed(message: String)
}

public enum DurationFormatter {
    public static func format(_ durationMs: Int64) -> String {
        let totalSec = max(0, Int(durationMs / 1000))
        let mins = totalSec / 60
        let secs = totalSec % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
