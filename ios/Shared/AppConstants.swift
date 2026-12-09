import Foundation

enum AppConstants {
    /// App Group — 主 App 与 Widget 扩展须在 Xcode 中勾选同一 ID。
    static let appGroupID = "group.ai.oraculo.shared"

    static let sharedTodayPhraseKey = "todayPhraseText"
    static let sharedTodayPhraseTextEnKey = "todayPhraseTextEn"
    static let sharedTodayPhraseIDKey = "todayPhraseID"
    static let sharedTodayDayKeyKey = "todayDayKey"
    static let sharedTodayColorHexKey = "todayColorHex"
    static let sharedTodayColorCnameKey = "todayColorCname"
    static let sharedTodayColorNameKey = "todayColorName"
    static let sharedTodayColorForegroundKey = "todayColorForeground"
    static let sharedTodayColorFamilyKey = "todayColorFamily"
    static let sharedTodayColorTextModeKey = "todayColorTextMode"

    static let sharedWeatherTagKey = "contextWeatherTag"
    static let sharedTempBandKey = "contextTempBand"
    static let sharedWeatherUpdatedKey = "contextWeatherUpdated"
    static let sharedWeatherWindyKey = "contextWeatherWindy"
    static let sharedWeatherForecastKey = "contextWeatherForecast"
    /// 稀有天气当天已经自动换过一次应景句。
    static let sharedWeatherSceneSwapDayKey = "contextWeatherSceneSwapDay"
    static let sharedGeoRegionKey = "contextGeoRegion"
    static let sharedAltitudeBandKey = "contextAltitudeBand"
    static let sharedWeatherLatitudeKey = "contextWeatherLatitude"
    static let sharedWeatherLongitudeKey = "contextWeatherLongitude"

    static let sharedLocationLatitudeKey = "contextLocationLatitude"
    static let sharedLocationLongitudeKey = "contextLocationLongitude"
    static let sharedLocationAccuracyKey = "contextLocationAccuracy"
    static let sharedLocationAltitudeKey = "contextLocationAltitude"
    static let sharedLocationUpdatedKey = "contextLocationUpdated"
    static let sharedLocationSourceKey = "contextLocationSource"
    static let sharedGeoCellKey = "contextGeoCell"
    static let sharedCorpusVersionKey = "corpusAppliedVersion"
    static let sharedPhraseExposureHistoryKey = "phraseExposureHistory.v1"
    static let sharedCurrentMomentKey = "currentOracleMoment.v1"
    static let sharedScheduledMomentsKey = "scheduledOracleMoments.v1"
    static let sharedLocationContextEnabledKey = "locationContextEnabled.v1"

    /// 首次安装的长按引导仅在主 App 本地使用，不与 Widget 同步。
    static let interactionHintCompletedKey = "interactionHintCompleted.v1"
    static let interactionHintHighlightShownKey = "interactionHintHighlightShown.v1"
    static let hasLaunchedAppKey = "hasLaunchedApp.v1"

    /// 安装级唯一 ID：让「同地、同日、同情境」的不同用户随机到不同句/色。
    /// 一次性写入 App Group，主 App + Widget 共用；卸载重装会变。
    static let sharedInstallIDKey = "installID"

    /// 静态热更新 manifest URL。留空则关闭。见 docs/CORPUS_REMOTE.md
    /// 语料 CDN：Vercel Production https://oraculo-corpus.vercel.app
    static let corpusManifestURLString = "https://oraculo-corpus.vercel.app/oraculo/manifest.json"

    static var corpusManifestURL: URL? {
        let trimmed = corpusManifestURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return URL(string: trimmed)
    }

    static let festivalsResourceName = "festivals_cn"
    static let solarTermsResourceName = "solar_terms_cn"
    static let phrasesResourceName = "phrases"
    static let nipponColorsResourceName = "nippon_colors"
}
