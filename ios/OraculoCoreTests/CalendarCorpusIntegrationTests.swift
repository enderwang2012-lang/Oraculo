import Foundation
import XCTest
@testable import OraculoCore

final class CalendarCorpusIntegrationTests: XCTestCase {
    private var resources: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Shared/Resources")
    }

    func testApprovedCorpusMatchesFestivalDatesAcrossManySeeds() throws {
        let config = try JSONDecoder().decode(CalendarConfig.self, from: Data(contentsOf: resources.appendingPathComponent("calendar.json")))
        let phrases = try XCTUnwrap(PhraseCorpusStorage.decodePhrases(from: Data(contentsOf: resources.appendingPathComponent("phrases.json"))))
        let festivals = FestivalCalendar(config: config)
        let calendar = ContextCalendar.calendar()
        let cases: [(Int, Int, Set<String>)] = [
            (10, 18, ["sb_2084", "sb_2085", "sb_2086", "sb_2101", "sb_2102"]),
            (10, 31, ["sb_2087", "sb_2088"]),
            (11, 26, ["sb_2089", "sb_2090", "sb_2091"]),
            (12, 24, ["sb_2094", "sb_2095"]),
            (12, 25, ["sb_2096", "sb_2097", "sb_2112", "sb_2113"]),
            (12, 31, ["sb_2098", "sb_2099", "sb_2100", "sb_2115"])
        ]
        for (month, day, ids) in cases {
            let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12)))
            let dayKey = String(format: "2026-%02d-%02d", month, day)
            let context = ContextSnapshot(
                dayKey: dayKey, season: month < 12 ? "autumn" : "winter", month: month,
                weekday: calendar.component(.weekday, from: date), dayPart: "noon",
                festivals: festivals.activeFestivals(on: date), weather: nil, tempBand: nil,
                solarTerm: SolarTermCalendar(config: config).activeTermID(on: date),
                geoRegion: "", altitudeBand: "", geoCell: nil, locationSource: "", localeID: ""
            )
            for seed in 0..<100 {
                let phrase = PhrasePicker.pick(from: phrases, context: context, seed: "\(seed)", excluding: nil, now: date)
                XCTAssertTrue(ids.contains(phrase.id), "\(dayKey): \(phrase.id)")
            }
        }
    }

    func testShanghaiDateIgnoresDeviceTimezoneAndCalendarIdentifier() throws {
        let data = try Data(contentsOf: resources.appendingPathComponent("calendar.json"))
        let config = try JSONDecoder().decode(CalendarConfig.self, from: data)
        var device = Calendar(identifier: .buddhist)
        device.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Los_Angeles"))
        let formatter = ISO8601DateFormatter()
        let before = try XCTUnwrap(formatter.date(from: "2026-10-30T15:59:59Z"))
        let after = try XCTUnwrap(formatter.date(from: "2026-10-30T16:00:00Z"))
        XCTAssertFalse(FestivalCalendar(config: config).activeFestivals(on: before, calendar: device).contains("halloween"))
        XCTAssertTrue(FestivalCalendar(config: config).activeFestivals(on: after, calendar: device).contains("halloween"))
    }

    func testReviewedQuarterFestivalPoolsUseTheirActualDates() throws {
        let config = try JSONDecoder().decode(CalendarConfig.self, from: Data(contentsOf: resources.appendingPathComponent("calendar.json")))
        let phrases = try XCTUnwrap(PhraseCorpusStorage.decodePhrases(from: Data(contentsOf: resources.appendingPathComponent("phrases.json"))))
        let cases: [(Int, Int, Set<String>)] = [
            (1, 1, ["sb_2144", "sb_2145", "sb_2146", "sb_2188", "sb_2114"]),
            (1, 15, ["sb_2147"]),
            (1, 30, ["sb_2149"]),
            (1, 31, ["sb_2149"]),
            (2, 5, ["sb_2150", "sb_2151", "sb_2152", "sb_2174"]),
            (2, 6, ["sb_2151", "sb_2152", "sb_2153", "sb_2154", "sb_2155", "sb_2173"]),
            (2, 10, ["sb_2151", "sb_2152", "sb_2153", "sb_2154", "sb_2155", "sb_2156"]),
            (2, 14, ["sb_2157", "sb_2158", "sb_2159"]),
            (2, 20, ["sb_2160", "sb_2161", "sb_2162", "sb_2175", "sb_2176"]),
            (3, 8, ["sb_2165", "sb_2166"]),
            (3, 9, ["sb_2163", "sb_2164"]),
            (3, 12, ["sb_2167"]),
            (3, 21, ["sb_2189"]),
        ]
        for (month, day, expected) in cases {
            let context = try quarterContext(2027, month, day, config: config)
            let pool = PhraseDateBindingSelector.candidatePool(from: phrases, activeTags: context.activeTags)
            XCTAssertEqual(Set(pool.map(\.id)), expected, context.dayKey)
            for seed in 0..<100 {
                let picked = PhrasePicker.pick(from: phrases, context: context, seed: "\(seed)", excluding: nil)
                XCTAssertTrue(expected.contains(picked.id), "\(context.dayKey): \(picked.id)")
            }
        }
    }

    func testReviewedLunarAndMarchWindowsDoNotLeakIntoOtherDatesOrYears() throws {
        let config = try JSONDecoder().decode(CalendarConfig.self, from: Data(contentsOf: resources.appendingPathComponent("calendar.json")))
        let phrases = try XCTUnwrap(PhraseCorpusStorage.decodePhrases(from: Data(contentsOf: resources.appendingPathComponent("phrases.json"))))
        let byID = Dictionary(uniqueKeysWithValues: phrases.map { ($0.id, $0) })
        let cases: [(String, Int, Int, Int, Bool)] = [
            ("sb_2150", 2027, 2, 4, false),
            ("sb_2150", 2027, 2, 5, true),
            ("sb_2150", 2027, 2, 6, false),
            ("sb_2150", 2028, 2, 5, false),
            ("sb_2173", 2027, 2, 5, false),
            ("sb_2173", 2027, 2, 6, true),
            ("sb_2173", 2027, 2, 7, false),
            ("sb_2185", 2027, 2, 8, false),
            ("sb_2185", 2027, 3, 7, false),
            ("sb_2185", 2027, 3, 8, true),
            ("sb_2185", 2027, 3, 31, true),
            ("sb_2185", 2027, 4, 1, false),
            ("sb_2185", 2028, 3, 8, false),
            ("sb_2192", 2027, 3, 1, true),
            ("sb_2192", 2027, 3, 7, true),
            ("sb_2192", 2027, 3, 8, false),
            ("sb_2190", 2027, 3, 1, true),
            ("sb_2190", 2027, 3, 2, false),
        ]
        for (id, year, month, day, eligible) in cases {
            let phrase = try XCTUnwrap(byID[id])
            let context = try quarterContext(year, month, day, config: config)
            XCTAssertEqual(PhraseDispatchScorer.score(phrase: phrase, context: context) > 0,
                           eligible, "\(id) \(context.dayKey)")
        }
        let ordinaryDay = try quarterContext(2027, 1, 20, config: config)
        let pool = PhraseDateBindingSelector.candidatePool(from: phrases, activeTags: ordinaryDay.activeTags)
        XCTAssertTrue(pool.contains { $0.id == "sb_2148" })
        XCTAssertGreaterThan(pool.count, 1)
    }

    private func quarterContext(_ year: Int, _ month: Int, _ day: Int, config: CalendarConfig) throws -> ContextSnapshot {
        let calendar = ContextCalendar.calendar()
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
        return ContextSnapshot(
            dayKey: String(format: "%04d-%02d-%02d", year, month, day),
            season: month < 3 ? "winter" : "spring", month: month,
            weekday: calendar.component(.weekday, from: date), dayPart: "noon",
            festivals: FestivalCalendar(config: config).activeFestivals(on: date),
            weather: nil, tempBand: nil,
            solarTerm: SolarTermCalendar(config: config).activeTermID(on: date),
            geoRegion: "", altitudeBand: "", geoCell: nil, locationSource: "", localeID: ""
        )
    }
}
