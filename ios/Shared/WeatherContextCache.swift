import Foundation

/// 某一天的预报。日期键与 `PhraseStore.dayKey` 相同，形如 `2026-12-08`。
struct WeatherDaySample: Codable, Equatable {
    var weatherTag: String
    var tempBand: String
    var isWindy: Bool
}

/// App / Widget 共用的天气情境缓存（主 App 拉取 Open-Meteo 后写入 App Group）。
struct WeatherContextCache: Equatable {
    var weatherTag: String?
    var tempBand: String?
    var isWindy: Bool = false
    var forecastByDay: [String: WeatherDaySample] = [:]
    var updatedAt: Date?

    /// 超过这个时间就不再拿来抽句。刷新本身仍按 1 小时判断。
    static let usableInterval: TimeInterval = 6 * 60 * 60

    func isUsable(at now: Date = Date()) -> Bool {
        guard let updatedAt else { return false }
        return now.timeIntervalSince(updatedAt) <= Self.usableInterval
    }

    /// 过期后不再把昨天的雪套到今天或未来几天。
    func usable(at now: Date = Date()) -> WeatherContextCache {
        guard isUsable(at: now) else { return WeatherContextCache() }
        return self
    }

    /// 今天用实况。其他日期只用当天预报，不用今天的天气去填。
    func sample(forDayKey dayKey: String, todayKey: String, now: Date = Date()) -> WeatherDaySample? {
        guard isUsable(at: now) else { return nil }
        if dayKey == todayKey, let weatherTag, let tempBand {
            return WeatherDaySample(weatherTag: weatherTag, tempBand: tempBand, isWindy: isWindy)
        }
        return forecastByDay[dayKey]
    }

    static func load(
        defaults: UserDefaults? = UserDefaults(suiteName: AppConstants.appGroupID)
    ) -> WeatherContextCache {
        guard let defaults else {
            return WeatherContextCache()
        }
        let tag = defaults.string(forKey: AppConstants.sharedWeatherTagKey)
        let temp = defaults.string(forKey: AppConstants.sharedTempBandKey)
        let updated = defaults.object(forKey: AppConstants.sharedWeatherUpdatedKey) as? Date
        let windy = defaults.bool(forKey: AppConstants.sharedWeatherWindyKey)
        let forecast = Self.loadForecast(defaults: defaults)
        return WeatherContextCache(
            weatherTag: tag,
            tempBand: temp,
            isWindy: windy,
            forecastByDay: forecast,
            updatedAt: updated
        )
    }

    private static func loadForecast(defaults: UserDefaults) -> [String: WeatherDaySample] {
        guard let data = defaults.data(forKey: AppConstants.sharedWeatherForecastKey),
              let decoded = try? JSONDecoder().decode([String: WeatherDaySample].self, from: data)
        else { return [:] }
        return decoded
    }

    func save(
        defaults: UserDefaults? = UserDefaults(suiteName: AppConstants.appGroupID)
    ) {
        guard let defaults else { return }
        if let weatherTag {
            defaults.set(weatherTag, forKey: AppConstants.sharedWeatherTagKey)
        } else {
            defaults.removeObject(forKey: AppConstants.sharedWeatherTagKey)
        }
        if let tempBand {
            defaults.set(tempBand, forKey: AppConstants.sharedTempBandKey)
        } else {
            defaults.removeObject(forKey: AppConstants.sharedTempBandKey)
        }
        if let updatedAt {
            defaults.set(updatedAt, forKey: AppConstants.sharedWeatherUpdatedKey)
        }
        defaults.set(isWindy, forKey: AppConstants.sharedWeatherWindyKey)
        if forecastByDay.isEmpty {
            defaults.removeObject(forKey: AppConstants.sharedWeatherForecastKey)
        } else if let data = try? JSONEncoder().encode(forecastByDay) {
            defaults.set(data, forKey: AppConstants.sharedWeatherForecastKey)
        }
    }

    var isStale: Bool {
        guard let updatedAt else { return true }
        return Date().timeIntervalSince(updatedAt) > 60 * 60
    }
}
