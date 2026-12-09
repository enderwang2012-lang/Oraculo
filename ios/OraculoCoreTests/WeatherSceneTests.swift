import XCTest
@testable import OraculoCore

final class WeatherSceneTests: XCTestCase {
    func testWeatherCodesDistinguishFogCloudAndSnow() {
        XCTAssertEqual(OpenMeteoWeatherService.mapWeatherCode(0), "clear")
        XCTAssertEqual(OpenMeteoWeatherService.mapWeatherCode(1), "clear")
        XCTAssertEqual(OpenMeteoWeatherService.mapWeatherCode(2), "cloudy")
        XCTAssertEqual(OpenMeteoWeatherService.mapWeatherCode(3), "overcast")
        XCTAssertEqual(OpenMeteoWeatherService.mapWeatherCode(45), "fog")
        XCTAssertEqual(OpenMeteoWeatherService.mapWeatherCode(48), "fog")
        XCTAssertEqual(OpenMeteoWeatherService.mapWeatherCode(71), "snow")
        XCTAssertEqual(OpenMeteoWeatherService.mapWeatherCode(61), "rain")
    }

    func testFreezingIsSeparateFromColdAndStillCountsAsCold() {
        XCTAssertEqual(OpenMeteoWeatherService.mapTempBand(-6), "freezing")
        XCTAssertEqual(OpenMeteoWeatherService.mapTempBand(2), "cold")
        XCTAssertEqual(OpenMeteoWeatherService.mapTempBand(16), "mild")
        let context = ContextSnapshot(
            dayKey: "2026-12-08", season: "winter", month: 12, weekday: 3,
            dayPart: "noon", festivals: [], weather: "clear", tempBand: "freezing",
            solarTerm: nil, geoRegion: "", altitudeBand: "", geoCell: nil,
            locationSource: "", localeID: ""
        )
        XCTAssertTrue(context.activeTags.contains("temp:freezing"))
        XCTAssertTrue(context.activeTags.contains("temp:cold"))
    }

    func testAnyWeatherUsesTheSameSceneAndTheMoreSpecificOneWins() {
        XCTAssertFalse(OpenMeteoWeatherService.isWindy(speedKmh: 38))
        XCTAssertTrue(OpenMeteoWeatherService.isWindy(speedKmh: 39))
        let rain = scenePhrase("rain", tag: "weather:rain")
        let snow = scenePhrase("snow", tag: "weather:snow")
        let wind = scenePhrase("wind", tag: "weather:windy")
        let overcast = scenePhrase("overcast", tag: "weather:overcast")
        let cloudy = scenePhrase("cloudy", tag: "weather:cloudy")
        let hot = scenePhrase("hot", tag: "temp:hot")
        let clear = scenePhrase("clear", tag: "weather:clear")
        let all = [rain, snow, wind, overcast, cloudy, hot, clear]

        XCTAssertEqual(
            WeatherScenePolicy.sceneTag(in: ["weather:snow", "weather:windy", "season:winter"], phrases: all),
            "weather:snow"
        )
        XCTAssertEqual(
            WeatherScenePolicy.sceneTag(in: ["weather:rain", "weather:windy"], phrases: all),
            "weather:rain"
        )
        XCTAssertEqual(
            WeatherScenePolicy.sceneTag(in: ["weather:fog"], phrases: [scenePhrase("fog", tag: "weather:fog")]),
            "weather:fog"
        )
        XCTAssertEqual(
            WeatherScenePolicy.sceneTag(in: ["weather:snow", "weather:rain"], phrases: [rain]),
            "weather:rain"
        )
        XCTAssertNil(WeatherScenePolicy.sceneTag(in: ["weather:overcast"], phrases: all))
        XCTAssertNil(WeatherScenePolicy.sceneTag(in: ["weather:cloudy"], phrases: all))
        XCTAssertNil(WeatherScenePolicy.sceneTag(in: ["temp:hot", "weather:clear"], phrases: all))
        XCTAssertNil(WeatherScenePolicy.sceneTag(in: ["weather:clear", "temp:mild", "temp:cold"], phrases: all))
    }

    func testExclusiveDayKeepsWeatherSwapInsideThatPool() {
        let snow = scenePhrase("snow", tag: "weather:snow")
        let christmas = Phrase(
            id: "christmas", text: "圣诞快乐", layer: "active", emotionTheme: "lyric_image",
            dispatch: PhraseDispatch(
                universal: false,
                onlyWhen: ["festival:christmas"],
                boost: [],
                dateBinding: PhraseDateBinding(mode: .exclusive, rules: ["month_day:12-25"], priority: 100)
            )
        )
        let christmasSnow = Phrase(
            id: "christmas-snow", text: "Let it snow", layer: "active", emotionTheme: "lyric_image",
            dispatch: PhraseDispatch(
                universal: false,
                onlyWhen: ["festival:christmas"],
                boost: [PhraseTagBoost(tag: "weather:snow", weight: 2)],
                dateBinding: PhraseDateBinding(mode: .exclusive, rules: ["month_day:12-25"], priority: 100)
            )
        )
        let context = ContextSnapshot(
            dayKey: "2026-12-25", season: "winter", month: 12, weekday: 6,
            dayPart: "evening", festivals: ["christmas"], weather: "snow", tempBand: "cold",
            solarTerm: nil, geoRegion: "", altitudeBand: "", geoCell: nil,
            locationSource: "gps", localeID: ""
        )
        XCTAssertTrue(WeatherScenePolicy.scenePool(from: [snow, christmas], context: context).isEmpty)
        XCTAssertEqual(
            WeatherScenePolicy.scenePool(from: [snow, christmas, christmasSnow], context: context).map(\.id),
            ["christmas-snow"]
        )
    }

    func testForecastUsesThatDayAndDropsStaleOrForeignDays() {
        let now = Date()
        var cache = WeatherContextCache(
            weatherTag: "snow",
            tempBand: "freezing",
            isWindy: true,
            forecastByDay: [
                "2026-12-09": WeatherDaySample(weatherTag: "clear", tempBand: "cold", isWindy: false)
            ],
            updatedAt: now
        )
        XCTAssertEqual(cache.sample(forDayKey: "2026-12-08", todayKey: "2026-12-08", now: now)?.weatherTag, "snow")
        XCTAssertEqual(cache.sample(forDayKey: "2026-12-09", todayKey: "2026-12-08", now: now)?.weatherTag, "clear")
        XCTAssertNil(cache.sample(forDayKey: "2026-12-10", todayKey: "2026-12-08", now: now))

        cache.updatedAt = now.addingTimeInterval(-(WeatherContextCache.usableInterval + 60))
        XCTAssertNil(cache.sample(forDayKey: "2026-12-08", todayKey: "2026-12-08", now: now))
        XCTAssertNil(cache.usable(at: now).weatherTag)
    }

    func testColdMorningSurvivesAMilderAfternoonInTheDailySample() {
        XCTAssertEqual(
            OpenMeteoWeatherService.representativeTemperature(minimum: -3, maximum: 4),
            -3
        )
        let daily = OpenMeteoWeatherService.Response.Daily(
            time: ["2026-12-09"],
            weatherCode: [71],
            temperatureMax: [4],
            temperatureMin: [-3],
            windSpeedMax: [50]
        )
        let forecast = OpenMeteoWeatherService.forecastByDay(daily)
        XCTAssertEqual(forecast["2026-12-09"]?.weatherTag, "snow")
        XCTAssertEqual(forecast["2026-12-09"]?.tempBand, "freezing")
        XCTAssertEqual(forecast["2026-12-09"]?.isWindy, true)
    }

    func testSnowDayKeepsSnowLinesInTheWeightedMix() {
        let snow = Phrase(
            id: "snow", text: "下雪了么", layer: "active", emotionTheme: "lyric_image",
            dispatch: PhraseDispatch(
                universal: true,
                onlyWhen: ["weather:snow"],
                boost: [PhraseTagBoost(tag: "weather:snow", weight: 3)]
            )
        )
        let ordinary = Phrase(
            id: "ordinary", text: "随便一句", layer: "active", emotionTheme: "lyric_image",
            dispatch: PhraseDispatch(
                universal: true,
                onlyWhen: [],
                boost: [PhraseTagBoost(tag: "season:winter", weight: 100)]
            )
        )
        let context = ContextSnapshot(
            dayKey: "2026-12-08", season: "winter", month: 12, weekday: 3,
            dayPart: "afternoon", festivals: [], weather: "snow", tempBand: "cold",
            solarTerm: "daxue", geoRegion: "", altitudeBand: "", geoCell: nil,
            locationSource: "gps", localeID: ""
        )
        var snowHits = 0
        let draws = 200
        for index in 0 ..< draws {
            let picked = PhrasePicker.pick(
                from: [snow, ordinary],
                context: context,
                seed: "snow-day-\(index)",
                excluding: nil
            )
            if picked.id == "snow" { snowHits += 1 }
        }
        XCTAssertGreaterThan(snowHits, 0)
        XCTAssertLessThan(snowHits, 40)
    }

    func testRainDayStaysInTheWeightedMix() {
        let rain = scenePhrase("rain", tag: "weather:rain")
        let ordinary = Phrase(
            id: "ordinary", text: "随便一句", layer: "active", emotionTheme: "lyric_image",
            dispatch: PhraseDispatch(
                universal: true,
                onlyWhen: [],
                boost: [PhraseTagBoost(tag: "season:spring", weight: 100)]
            )
        )
        let context = ContextSnapshot(
            dayKey: "2026-04-08", season: "spring", month: 4, weekday: 4,
            dayPart: "afternoon", festivals: [], weather: "rain", tempBand: "mild",
            solarTerm: nil, geoRegion: "", altitudeBand: "", geoCell: nil,
            locationSource: "gps", localeID: ""
        )
        var rainHits = 0
        let draws = 200
        for index in 0 ..< draws {
            let picked = PhrasePicker.pick(
                from: [rain, ordinary],
                context: context,
                seed: "rain-day-\(index)",
                excluding: nil
            )
            if picked.id == "rain" { rainHits += 1 }
        }
        XCTAssertLessThan(rainHits, 40)
    }

    private func scenePhrase(_ id: String, tag: String) -> Phrase {
        Phrase(
            id: id, text: id, layer: "active", emotionTheme: "lyric_image",
            dispatch: PhraseDispatch(
                universal: true,
                onlyWhen: [],
                boost: [PhraseTagBoost(tag: tag, weight: 2)]
            )
        )
    }
}
