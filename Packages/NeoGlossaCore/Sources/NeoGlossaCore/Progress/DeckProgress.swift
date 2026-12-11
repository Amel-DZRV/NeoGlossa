import Foundation

/// Words learned out of words in the deck, for one CEFR level.
public struct LevelProgress: Sendable, Equatable {
    public let learned: Int
    public let total: Int

    public init(learned: Int, total: Int) {
        self.learned = learned
        self.total = total
    }
}

extension Lexeme {
    /// The card whose maturity decides whether the word counts as learned.
    /// A word is learned when this one card is, not when every card is, so a
    /// noun is not held back by a plural that is still locked.
    public var primaryCardType: CardType? {
        switch pos {
        case "noun": .nounProduction
        case "verb": .verbPartizip
        case "preposition": .prepCase
        default: nil
        }
    }
}

public enum DeckProgress {

    /// Per level, counted per lexeme: `total` is the card-bearing lexemes in
    /// `catalogue` (so after the genitiv exclusion), `learned` those whose
    /// primary card has stability past three weeks.
    public static func levels(
        catalogue: [Lexeme], cards: [Card]
    ) -> [String: LevelProgress] {
        var learnedIds = Set<Int>()
        let primaryByLexeme = Dictionary(
            catalogue.compactMap { lexeme in lexeme.primaryCardType.map { (lexeme.id, $0) } },
            uniquingKeysWith: { first, _ in first }
        )
        for card in cards where primaryByLexeme[card.lexemeId] == card.type && card.scheduler.isLearned {
            learnedIds.insert(card.lexemeId)
        }

        var totals: [String: Int] = [:]
        var learned: [String: Int] = [:]
        for lexeme in catalogue where lexeme.primaryCardType != nil {
            totals[lexeme.cefr, default: 0] += 1
            if learnedIds.contains(lexeme.id) { learned[lexeme.cefr, default: 0] += 1 }
        }
        return Dictionary(uniqueKeysWithValues: totals.map { level, total in
            (level, LevelProgress(learned: learned[level] ?? 0, total: total))
        })
    }
}

/// Everything Home shows that is not a per-mode count.
public struct HomeStats: Sendable, Equatable {
    public let a1: LevelProgress
    public let a2: LevelProgress
    public let month: MonthSummary
    public let streak: Int
    /// No card has ever been answered.
    public let isFirstRun: Bool

    public init(
        a1: LevelProgress, a2: LevelProgress, month: MonthSummary, streak: Int, isFirstRun: Bool
    ) {
        self.a1 = a1
        self.a2 = a2
        self.month = month
        self.streak = streak
        self.isFirstRun = isFirstRun
    }
}

/// What the home-screen widget shows. Computed by `StudyStore.widgetSnapshot`
/// and written to the shared container by `WidgetSnapshotStore`.
public struct WidgetSnapshot: Codable, Sendable, Equatable {
    public let streakDays: Int
    public let todayDone: Bool
    public let dueToday: Int
    public let dueTomorrow: Int
    /// Monday through Sunday of the current week.
    public let studiedWeekdays: [Bool]
    public let generatedAt: Date

    public init(
        streakDays: Int, todayDone: Bool, dueToday: Int, dueTomorrow: Int,
        studiedWeekdays: [Bool], generatedAt: Date
    ) {
        self.streakDays = streakDays
        self.todayDone = todayDone
        self.dueToday = dueToday
        self.dueTomorrow = dueTomorrow
        self.studiedWeekdays = studiedWeekdays
        self.generatedAt = generatedAt
    }

    /// Cards that will be due on the day after `now`'s day, among `cards`.
    public static func dueTomorrow(
        cards: [Card], now: Date, calendar: Calendar = .current
    ) -> Int {
        let today = calendar.startOfDay(for: now)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today),
              let dayAfter = calendar.date(byAdding: .day, value: 2, to: today)
        else { return 0 }
        return cards.filter {
            $0.availability == .active && $0.scheduler.due >= tomorrow && $0.scheduler.due < dayAfter
        }.count
    }
}
