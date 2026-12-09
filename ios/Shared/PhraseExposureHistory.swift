import Foundation

struct PhraseExposure: Codable, Equatable, Hashable {
    let phraseId: String
    let semanticCluster: String
    let cadenceGroup: String
    let source: PhraseSelectionSource
    let dayKey: String
    let shownAt: Date
    let corpusVersion: Int

    func hasSameDisplayIdentity(as other: PhraseExposure) -> Bool {
        phraseId == other.phraseId
            && source == other.source
            && dayKey == other.dayKey
            && corpusVersion == other.corpusVersion
    }
}

final class PhraseExposureHistory {
    static let shared = PhraseExposureHistory()

    /// 高于在用语料的数量，一次把池子摇完也不会把仍在禁期内的句子挤掉。
    private let maxEntries = 500
    private let maxAge: TimeInterval = 90 * 24 * 60 * 60
    private let defaults: UserDefaults?
    private let key = AppConstants.sharedPhraseExposureHistoryKey

    init(defaults: UserDefaults? = UserDefaults(suiteName: AppConstants.appGroupID)) {
        self.defaults = defaults
    }

    func load(now: Date = Date()) -> [PhraseExposure] {
        guard let data = defaults?.data(forKey: key),
              let decoded = try? JSONDecoder().decode([PhraseExposure].self, from: data)
        else { return [] }
        return trimmed(decoded, now: now)
    }

    func record(
        phrase: Phrase,
        source: PhraseSelectionSource,
        dayKey: String,
        corpusVersion: Int,
        shownAt: Date = Date()
    ) {
        let exposure = PhraseExposure(
            phraseId: phrase.id,
            semanticCluster: phrase.freshness.semanticCluster,
            cadenceGroup: phrase.freshness.cadenceGroup,
            source: source,
            dayKey: dayKey,
            shownAt: shownAt,
            corpusVersion: corpusVersion
        )
        var entries = load(now: shownAt)
        if entries.last?.hasSameDisplayIdentity(as: exposure) == true { return }
        entries.append(exposure)
        save(trimmed(entries, now: shownAt))
    }

    func hasExposure(source: PhraseSelectionSource, dayKey: String) -> Bool {
        load().contains { $0.source == source && $0.dayKey == dayKey }
    }

    private func save(_ entries: [PhraseExposure]) {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        defaults?.set(data, forKey: key)
    }

    private func trimmed(_ entries: [PhraseExposure], now: Date) -> [PhraseExposure] {
        let cutoff = now.addingTimeInterval(-maxAge)
        let recent = entries.filter { $0.shownAt >= cutoff }
            .sorted { $0.shownAt < $1.shownAt }
        if recent.count <= maxEntries { return recent }
        let protectedAfter = now.addingTimeInterval(-PhraseFreshnessScorer.repeatSuppressionInterval)
        let protected = recent.filter { $0.shownAt >= protectedAfter }
        if protected.count >= maxEntries {
            return Array(protected.suffix(maxEntries))
        }
        let older = recent.filter { $0.shownAt < protectedAfter }
        let olderKept = older.suffix(maxEntries - protected.count)
        return Array(olderKept) + protected
    }
}
