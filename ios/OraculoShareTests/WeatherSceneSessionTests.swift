import XCTest
@testable import Oraculo

@MainActor
final class WeatherSceneSessionTests: XCTestCase {
    func testAutomaticWeatherSwapKeepsCurrentPhraseWhenScenePoolIsSuppressed() async throws {
        try await withRainContext { session, defaults in
            let original = session.moment
            let now = Date()
            let context = ContextSnapshotBuilder.snapshot(for: now)
            let scene = WeatherScenePolicy.scenePool(from: PhraseStore.shared.phrases, context: context)
            XCTAssertFalse(scene.isEmpty)
            for phrase in scene {
                PhraseExposureHistory.shared.record(
                    phrase: phrase,
                    source: .dailyAuto,
                    dayKey: PhraseStore.dayKey(for: now),
                    corpusVersion: PhraseStore.shared.activeCorpusVersion,
                    shownAt: now.addingTimeInterval(-86400)
                )
            }

            session.applyWeatherSceneIfNeeded()

            XCTAssertEqual(session.moment, original, "Automatic weather changes must not force suppressed repeats.")
            XCTAssertNil(defaults.string(forKey: AppConstants.sharedWeatherSceneSwapDayKey))
        }
    }

    func testScreenshotInterruptionRetriesWeatherSwapAndCommitsMarkerWithPhrase() async throws {
        try await withRainContext { session, defaults in
            session.refreshOnOpen()
            try await Task.sleep(for: .seconds(OraculoMotion.transitionLock + 0.1))
            let original = session.moment

            session.applyWeatherSceneIfNeeded()
            session.beginScreenshotShare()

            XCTAssertEqual(session.moment, original)
            XCTAssertNil(
                defaults.string(forKey: AppConstants.sharedWeatherSceneSwapDayKey),
                "An interrupted transition has not displayed the weather phrase yet."
            )

            session.endScreenshotShare()
            try await Task.sleep(for: .seconds(OraculoMotion.transitionLock + 0.1))

            XCTAssertNotEqual(session.moment.phrase.id, original.phrase.id)
            XCTAssertTrue(WeatherScenePolicy.matches(session.moment.phrase, sceneTag: "weather:rain"))
            XCTAssertEqual(
                defaults.string(forKey: AppConstants.sharedWeatherSceneSwapDayKey),
                PhraseStore.dayKey(for: Date())
            )
            XCTAssertEqual(DailyOracleService().loadDisplayedMoment(), session.moment)
        }
    }

    private func withRainContext(
        _ body: (OracleSessionModel, UserDefaults) async throws -> Void
    ) async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: AppConstants.appGroupID))
        let previous = defaults.persistentDomain(forName: AppConstants.appGroupID) ?? [:]
        let launchValue = UserDefaults.standard.object(forKey: AppConstants.hasLaunchedAppKey)
        defer {
            defaults.setPersistentDomain(previous, forName: AppConstants.appGroupID)
            if let launchValue {
                UserDefaults.standard.set(launchValue, forKey: AppConstants.hasLaunchedAppKey)
            } else {
                UserDefaults.standard.removeObject(forKey: AppConstants.hasLaunchedAppKey)
            }
        }
        LocationContextSettings.clearCachedContext(in: defaults)
        LocationContextSettings.setEnabled(true, in: defaults)
        defaults.removeObject(forKey: AppConstants.sharedPhraseExposureHistoryKey)
        WeatherContextCache(weatherTag: "rain", tempBand: "mild", updatedAt: Date()).save(defaults: defaults)
        UserDefaults.standard.set(true, forKey: AppConstants.hasLaunchedAppKey)
        let ordinary = try XCTUnwrap(PhraseStore.shared.phrases.first { $0.id == "sb_289" })
        SharedOracleMomentStore.shared.save(
            moment: OracleMoment(
                phrase: ordinary,
                nipponColor: .fallback,
                dayKey: PhraseStore.dayKey(for: Date())
            ),
            source: .appInteraction,
            corpusVersion: PhraseStore.shared.activeCorpusVersion,
            reloadWidgets: false
        )
        try await body(OracleSessionModel(), defaults)
    }
}
