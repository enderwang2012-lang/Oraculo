import Foundation

#if !APPLICATION_EXTENSION_API_ONLY

/// 免费天气 API，无需密钥：https://open-meteo.com
enum OpenMeteoWeatherService {
    struct Response: Decodable {
        struct Current: Decodable {
            let weatherCode: Int
            let temperature: Double
            let windspeed: Double?

            enum CodingKeys: String, CodingKey {
                case weatherCode = "weathercode"
                case temperature
                case windspeed
            }
        }

        struct Daily: Decodable {
            let time: [String]
            let weatherCode: [Int]
            let temperatureMax: [Double]
            let temperatureMin: [Double]
            let windSpeedMax: [Double]

            enum CodingKeys: String, CodingKey {
                case time
                case weatherCode = "weather_code"
                case temperatureMax = "temperature_2m_max"
                case temperatureMin = "temperature_2m_min"
                case windSpeedMax = "wind_speed_10m_max"
            }
        }

        let currentWeather: Current
        let daily: Daily?

        enum CodingKeys: String, CodingKey {
            case currentWeather = "current_weather"
            case daily
        }
    }

    /// 达到这一风速才算大风。Open-Meteo 的风速单位是 km/h，约等于 10.8 m/s。
    static let windySpeedKmh = 39.0

    static let weatherDidUpdate = Notification.Name("oraculo.weatherContextDidUpdate")

    private static func fetch(
        latitude: Double,
        longitude: Double,
        session: URLSession = .shared
    ) async throws -> WeatherContextCache {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current_weather", value: "true"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,wind_speed_10m_max"),
            URLQueryItem(name: "forecast_days", value: "14"),
            URLQueryItem(name: "timezone", value: "Asia/Shanghai"),
        ]
        guard let url = components.url else { throw URLError(.badURL) }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(Response.self, from: data)
        let current = decoded.currentWeather
        return WeatherContextCache(
            weatherTag: mapWeatherCode(current.weatherCode),
            tempBand: mapTempBand(current.temperature),
            isWindy: isWindy(speedKmh: current.windspeed ?? 0),
            forecastByDay: forecastByDay(decoded.daily),
            updatedAt: Date()
        )
    }

    static func forecastByDay(_ daily: Response.Daily?) -> [String: WeatherDaySample] {
        guard let daily else { return [:] }
        var forecast: [String: WeatherDaySample] = [:]
        for index in daily.time.indices {
            guard daily.weatherCode.indices.contains(index),
                  daily.temperatureMin.indices.contains(index),
                  daily.temperatureMax.indices.contains(index),
                  daily.windSpeedMax.indices.contains(index)
            else { continue }
            let temperature = representativeTemperature(
                minimum: daily.temperatureMin[index],
                maximum: daily.temperatureMax[index]
            )
            forecast[daily.time[index]] = WeatherDaySample(
                weatherTag: mapWeatherCode(daily.weatherCode[index]),
                tempBand: mapTempBand(temperature),
                isWindy: isWindy(speedKmh: daily.windSpeedMax[index])
            )
        }
        return forecast
    }

    /// 离 16℃ 更远的那一端代表这一天的体感，零下的早晨不会被午后的回暖盖掉。
    static func representativeTemperature(minimum: Double, maximum: Double) -> Double {
        let comfort = 16.0
        return abs(minimum - comfort) >= abs(maximum - comfort) ? minimum : maximum
    }

    static func isWindy(speedKmh: Double) -> Bool {
        speedKmh >= windySpeedKmh
    }

    struct ElevationResponse: Decodable {
        let elevation: [Double]
    }

    static func fetchElevationMeters(
        latitude: Double,
        longitude: Double,
        session: URLSession = .shared,
        defaults: UserDefaults? = UserDefaults(suiteName: AppConstants.appGroupID)
    ) async -> Double? {
        guard LocationContextSettings.isEnabled(in: defaults) else { return nil }
        var components = URLComponents(string: "https://api.open-meteo.com/v1/elevation")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
        ]
        guard let url = components.url else { return nil }
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
                return nil
            }
            guard LocationContextSettings.isEnabled(in: defaults) else { return nil }
            let decoded = try JSONDecoder().decode(ElevationResponse.self, from: data)
            return decoded.elevation.first
        } catch {
            return nil
        }
    }

    static func refreshSharedCacheIfNeeded(
        latitude: Double,
        longitude: Double,
        force: Bool = false,
        defaults: UserDefaults? = UserDefaults(suiteName: AppConstants.appGroupID),
        session: URLSession = .shared
    ) async {
        guard LocationContextSettings.isEnabled(in: defaults) else { return }
        if !force {
            let existing = WeatherContextCache.load(defaults: defaults)
            guard existing.isStale else { return }
        }
        do {
            let fresh = try await fetch(
                latitude: latitude,
                longitude: longitude,
                session: session
            )
            guard LocationContextSettings.isEnabled(in: defaults) else { return }
            fresh.save(defaults: defaults)
            NotificationCenter.default.post(name: weatherDidUpdate, object: nil)
        } catch {
            // 保留旧缓存；无网络时情境下发仍可用季节/节日维度。
        }
    }

    static func refreshSharedCacheIfPossible(
        force: Bool = false,
        defaults: UserDefaults? = UserDefaults(suiteName: AppConstants.appGroupID),
        session: URLSession = .shared
    ) async {
        guard LocationContextSettings.isEnabled(in: defaults),
              let coordinate = defaultCoordinate(defaults: defaults)
        else { return }
        await refreshSharedCacheIfNeeded(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            force: force,
            defaults: defaults,
            session: session
        )
    }

    static func defaultCoordinate(
        defaults: UserDefaults? = UserDefaults(suiteName: AppConstants.appGroupID)
    ) -> (latitude: Double, longitude: Double)? {
        guard LocationContextSettings.isEnabled(in: defaults) else { return nil }
        if let gps = LocationContextCache.load(defaults: defaults), gps.isValid {
            return (gps.latitude, gps.longitude)
        }
        if let defaults,
           defaults.object(forKey: AppConstants.sharedWeatherLatitudeKey) != nil,
           defaults.object(forKey: AppConstants.sharedWeatherLongitudeKey) != nil {
            return (
                defaults.double(forKey: AppConstants.sharedWeatherLatitudeKey),
                defaults.double(forKey: AppConstants.sharedWeatherLongitudeKey)
            )
        }
        return nil
    }

    /// WMO weather code → 内部标签
    static func mapWeatherCode(_ code: Int) -> String {
        switch code {
        case 0, 1:
            return "clear"
        case 2:
            return "cloudy"
        case 3:
            return "overcast"
        case 45, 48:
            return "fog"
        case 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82:
            return "rain"
        case 71, 73, 75, 77, 85, 86:
            return "snow"
        case 95, 96, 99:
            return "rain"
        default:
            return "overcast"
        }
    }

    static func mapTempBand(_ celsius: Double) -> String {
        switch celsius {
        case ..<0:
            return "freezing"
        case 0 ..< 5:
            return "cold"
        case 5 ..< 28:
            return "mild"
        default:
            return "hot"
        }
    }
}

#endif
