import SwiftUI



@MainActor

final class OracleSessionModel: ObservableObject {

    @Published private(set) var moment: OracleMoment

    @Published private(set) var momentShownAt: Date

    @Published private(set) var baseColor: NipponColor

    @Published private(set) var overlayColor: NipponColor?

    @Published private(set) var colorBlend: Double = 0

    /// 中文消失：opacity 渐隐（`h2-fadeOut` 1.5s ease-in）

    @Published var phraseFadeOpacity: Double = 1

    /// 中文出现：横向扫字（`h2-fadeIn` 2.5s ease-out，自左向右）

    @Published var phraseAppearReveal: CGFloat = 0

    /// 英文 paraphrase（对齐 `#colorRuby`）

    @Published var subtitleOpacity: Double = 0



    private let session = SessionOracleService()

    private let dailyOracle = DailyOracleService()

    private var isTransitioning = false

    private var hasPresentedOnce = false

    private var chargeRefreshTask: Task<Void, Never>?
    private var displayedCorpusVersion = PhraseStore.shared.activeCorpusVersion
    private var isSharingScreenshot = false
    private var transitionID = UUID()
    private var weatherUpdateObserver: NSObjectProtocol?
    /// 换句赶上动画或截图时先记下，这段结束后再换。
    private var weatherSceneDeferred = false



    init() {

        let defaults = UserDefaults.standard
        let existingSharedMoment = SharedOracleMomentStore.shared.load()
        let shouldShowGreeting = AppLaunchPolicy.shouldShowFirstInstallGreeting(
            hasRecordedAppLaunch: defaults.bool(forKey: AppConstants.hasLaunchedAppKey),
            hasExistingInstallID: InstallID.hasPersistedValue,
            hasExistingSharedMoment: existingSharedMoment != nil
        )
        let baseline = dailyOracle.loadDisplayedMoment() ?? session.todayBaseline()
        let initialMoment = shouldShowGreeting
            ? OracleMoment(
                phrase: .firstInstallGreeting,
                nipponColor: baseline.nipponColor,
                dayKey: baseline.dayKey
            )
            : baseline

        moment = initialMoment

        momentShownAt = Date()

        baseColor = initialMoment.nipponColor

        dailyOracle.syncDisplayedMoment(
            initialMoment,
            source: shouldShowGreeting ? .fallback : .appInteraction,
            recordExposure: false
        )
        defaults.set(true, forKey: AppConstants.hasLaunchedAppKey)
        weatherUpdateObserver = NotificationCenter.default.addObserver(
            forName: OpenMeteoWeatherService.weatherDidUpdate,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.applyWeatherSceneIfNeeded()
            }
        }
    }

    deinit {
        if let weatherUpdateObserver {
            NotificationCenter.default.removeObserver(weatherUpdateObserver)
        }
    }

    /// 下雨、下雪、起雾或大风时，当天自动换成一句对得上的话，并同步小组件。一天只换一次。
    /// 摇一摇不走这里，仍按季节、节日和加权抽取。节日独占的日子不换出那个池子。
    func applyWeatherSceneIfNeeded() {
        guard !isTransitioning, !isSharingScreenshot else {
            weatherSceneDeferred = true
            return
        }
        weatherSceneDeferred = false
        let defaults = UserDefaults(suiteName: AppConstants.appGroupID)
        let now = Date()
        let dayKey = PhraseStore.dayKey(for: now)
        if defaults?.string(forKey: AppConstants.sharedWeatherSceneSwapDayKey) == dayKey {
            return
        }
        let context = ContextSnapshotBuilder.snapshot(for: now)
        let scene = WeatherScenePolicy.scenePool(from: PhraseStore.shared.phrases, context: context)
        guard let sceneTag = WeatherScenePolicy.sceneTag(in: context.activeTags, phrases: scene) else {
            return
        }
        if WeatherScenePolicy.matches(moment.phrase, sceneTag: sceneTag) {
            defaults?.set(dayKey, forKey: AppConstants.sharedWeatherSceneSwapDayKey)
            return
        }
        let history = PhraseExposureHistory.shared.load(now: now)
        let corpusVersion = PhraseStore.shared.activeCorpusVersion
        let freshScene = scene.filter {
            PhraseFreshnessScorer.score(
                phrase: $0,
                history: history,
                source: .dailyAuto,
                now: now,
                corpusVersion: corpusVersion
            ) > 0
        }
        guard !freshScene.isEmpty else { return }

        let picked = PhrasePicker.pick(
            from: freshScene,
            context: context,
            seed: "\(dayKey)|weather-scene|\(InstallID.value)",
            excluding: moment.phrase,
            source: .dailyAuto,
            history: history,
            now: now,
            corpusVersion: corpusVersion
        )
        let color = NipponColorStore.shared.color(for: now, phrase: picked, context: context)
        let next = OracleMoment(phrase: picked, nipponColor: color, dayKey: dayKey)
        if hasPresentedOnce {
            weatherSceneDeferred = true
            transition(to: next) { [weak self] in
                defaults?.set(dayKey, forKey: AppConstants.sharedWeatherSceneSwapDayKey)
                self?.weatherSceneDeferred = false
            }
        } else {
            moment = next
            baseColor = next.nipponColor
            momentShownAt = now
            dailyOracle.syncDisplayedMoment(next, source: .dailyAuto, recordExposure: true)
            defaults?.set(dayKey, forKey: AppConstants.sharedWeatherSceneSwapDayKey)
        }
    }



    /// 从后台回前台（含 Widget 点开）：采用 Widget 当前句，并重播同一句的入场动画。
    func refreshOnResumeFromBackground() {
        guard !isTransitioning, !isSharingScreenshot else { return }

        if !hasPresentedOnce {
            refreshOnOpen()
            return
        }

        let needsNewBaseline = moment.dayKey != PhraseStore.dayKey(for: Date())
            || displayedCorpusVersion != PhraseStore.shared.activeCorpusVersion
        let widgetMoment = dailyOracle.loadDisplayedMoment()
            ?? (needsNewBaseline ? session.todayBaseline() : nil)
        let widgetMomentDiffers = widgetMoment.map { $0 != moment } ?? false
        switch AppLaunchPolicy.resumeAction(widgetMomentDiffers: widgetMomentDiffers) {
        case .replayCurrent:
            break
        case .adoptWidgetMomentAndReplay:
            if let widgetMoment {
                restoreDisplayedMoment(widgetMoment)
                dailyOracle.syncDisplayedMoment(widgetMoment, recordExposure: false)
            }
        }
        replayCurrentMomentAppearance()
    }

    func refreshOnOpen() {
        guard !isTransitioning, !isSharingScreenshot else { return }

        if !hasPresentedOnce {

            hasPresentedOnce = true

            presentInitialOpen(to: moment)

            return

        }



        let next = session.randomMoment(excluding: moment)
        transition(to: next)

    }



    /// 长按蓄力：与再次进入前台相同的全套 crossfade（需已完成首屏呈现）。
    /// `onPhraseReplaced` 只在新文字真正替换到界面后调用。
    func refreshOnCharge(onPhraseReplaced: @escaping () -> Void = {}) {
        guard !isSharingScreenshot else { return }
        chargeRefreshTask?.cancel()

        if isTransitioning {
            chargeRefreshTask = Task { @MainActor in
                while isTransitioning, !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 50_000_000)
                }
                guard !Task.isCancelled else { return }
                performChargeRefresh(onPhraseReplaced: onPhraseReplaced)
            }
            return
        }

        performChargeRefresh(onPhraseReplaced: onPhraseReplaced)
    }

    private func performChargeRefresh(onPhraseReplaced: @escaping () -> Void) {
        guard let next = drawDistinctMoment() else { return }
        if !hasPresentedOnce {
            hasPresentedOnce = true
            presentInitialOpen(to: next)
            onPhraseReplaced()
            return
        }
        transition(to: next, onPhraseReplaced: onPhraseReplaced)
    }

    /// 抽与当前不同的句+色；语料未打进包时仅 fallback，返回 nil 避免空播动画。
    private func drawDistinctMoment() -> OracleMoment? {
        guard PhraseStore.shared.phraseCount > 1, NipponColorStore.shared.colorCount > 1 else {
            return nil
        }
        for _ in 0 ..< 8 {
            let candidate = session.randomMoment(excluding: moment)
            if candidate != moment { return candidate }
        }
        return session.randomMoment(excluding: nil)
    }



    private func presentInitialOpen(to next: OracleMoment) {

        let currentTransitionID = UUID()
        transitionID = currentTransitionID
        isTransitioning = true

        overlayColor = next.nipponColor

        applyMoment(next)

        momentShownAt = Date()

        phraseFadeOpacity = 1

        phraseAppearReveal = 0



        withAnimation(OraculoMotion.backgroundAnimation) {

            colorBlend = 1

        }

        withAnimation(OraculoMotion.phraseAppearAnimation) {

            phraseAppearReveal = 1

        }

        withAnimation(OraculoMotion.subtitleFadeInAnimation) {

            subtitleOpacity = 1

        }



        DispatchQueue.main.asyncAfter(deadline: .now() + OraculoMotion.backgroundCrossfade) { [weak self] in

            guard let self, self.transitionID == currentTransitionID else { return }

            self.baseColor = next.nipponColor

            self.overlayColor = nil

            self.colorBlend = 0

        }



        DispatchQueue.main.asyncAfter(deadline: .now() + OraculoMotion.transitionLock) { [weak self] in

            guard let self, self.transitionID == currentTransitionID else { return }
            self.endTransitionLock()

        }

    }

    private func endTransitionLock() {
        isTransitioning = false
        if weatherSceneDeferred {
            applyWeatherSceneIfNeeded()
        }
    }



    private func transition(
        to next: OracleMoment,
        onPhraseReplaced: @escaping () -> Void = {}
    ) {
        guard next != moment else { return }
        let currentTransitionID = UUID()
        transitionID = currentTransitionID
        isTransitioning = true
        overlayColor = next.nipponColor



        withAnimation(OraculoMotion.phraseFadeOutAnimation) {

            phraseFadeOpacity = 0

        }

        withAnimation(OraculoMotion.subtitleFadeOutAnimation) {

            subtitleOpacity = 0

        }

        withAnimation(OraculoMotion.backgroundAnimation) {

            colorBlend = 1

        }



        DispatchQueue.main.asyncAfter(deadline: .now() + OraculoMotion.phraseSwapDelay) { [weak self] in

            guard let self, self.transitionID == currentTransitionID else { return }

            self.applyMoment(next)
            onPhraseReplaced()

            self.momentShownAt = Date()

            self.phraseFadeOpacity = 1

            self.phraseAppearReveal = 0

            withAnimation(OraculoMotion.phraseAppearAnimation) {

                self.phraseAppearReveal = 1

            }

            withAnimation(OraculoMotion.subtitleFadeInAnimation) {

                self.subtitleOpacity = 1

            }

        }



        DispatchQueue.main.asyncAfter(deadline: .now() + OraculoMotion.backgroundCrossfade) { [weak self] in

            guard let self, self.transitionID == currentTransitionID else { return }

            self.baseColor = next.nipponColor

            self.overlayColor = nil

            self.colorBlend = 0

        }



        DispatchQueue.main.asyncAfter(deadline: .now() + OraculoMotion.transitionLock) { [weak self] in

            guard let self, self.transitionID == currentTransitionID else { return }
            self.endTransitionLock()

        }

    }



    private func applyMoment(_ next: OracleMoment) {
        moment = next
        displayedCorpusVersion = PhraseStore.shared.activeCorpusVersion
        dailyOracle.syncDisplayedMoment(next, recordExposure: true)
    }

    func beginScreenshotShare() {
        guard !isSharingScreenshot else { return }
        isSharingScreenshot = true
        transitionID = UUID()
        chargeRefreshTask?.cancel()
        chargeRefreshTask = nil
        isTransitioning = false
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            ensureCurrentMomentFullyVisible()
        }
    }

    func endScreenshotShare() {
        isSharingScreenshot = false
        if weatherSceneDeferred {
            applyWeatherSceneIfNeeded()
        }
    }

    private func restoreDisplayedMoment(_ restored: OracleMoment) {
        moment = restored
        displayedCorpusVersion = PhraseStore.shared.activeCorpusVersion
        momentShownAt = Date()
        baseColor = restored.nipponColor
        overlayColor = nil
        colorBlend = 0
    }

    private func replayCurrentMomentAppearance() {
        ensureCurrentMomentFullyVisible()
        phraseAppearReveal = 0
        subtitleOpacity = 0
        momentShownAt = Date()

        withAnimation(OraculoMotion.phraseAppearAnimation) {
            phraseAppearReveal = 1
        }
        if !moment.phrase.textEn.isEmpty {
            withAnimation(OraculoMotion.subtitleFadeInAnimation) {
                subtitleOpacity = 1
            }
        }
    }

    /// 回前台首帧：确保离开前那句完整可见（避免上次动画半途被挂起）。
    private func ensureCurrentMomentFullyVisible() {
        baseColor = moment.nipponColor
        overlayColor = nil
        colorBlend = 0
        phraseFadeOpacity = 1
        phraseAppearReveal = 1
        subtitleOpacity = moment.phrase.textEn.isEmpty ? 0 : 1
    }

    /// 退到后台时再推一次 Widget，避免系统节流 reload 后锁屏仍停在旧句。
    func syncWidgetDisplay() {
        guard displayedCorpusVersion == PhraseStore.shared.activeCorpusVersion,
              moment.dayKey == PhraseStore.dayKey(for: Date())
        else { return }
        dailyOracle.syncDisplayedMoment(moment, recordExposure: false)
    }

    var usesLightText: Bool {

        let overlayActive = (overlayColor != nil) && colorBlend > 0.35

        if overlayActive, let overlayColor {

            return overlayColor.usesLightText

        }

        return moment.nipponColor.usesLightText

    }

}

