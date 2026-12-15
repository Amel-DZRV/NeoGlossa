import Foundation

/// What a session in one mode will contain, as numbers for the start screen.
public struct SessionPlan: Sendable, Equatable {
    public let mode: StudyMode
    public let total: Int
    /// First exposures: cards whose scheduler state is still `new`.
    public let newCount: Int
    /// Everything else in the session: reviews, plus pulled-ahead cards.
    public let dueCount: Int
    /// Nouns means every noun card type.
    public let nouns: Int
    public let verbs: Int
    public let prepositions: Int
    public let estimatedMinutes: Int
    /// True when nothing was due or new and the session pulls work forward.
    public let isStudyAhead: Bool

    /// Used for the estimate until there is review history.
    public static let assumedSecondsPerCard = 30.0

    public static func estimatedMinutes(total: Int, averageSecondsPerCard: Double?) -> Int {
        let seconds = averageSecondsPerCard ?? assumedSecondsPerCard
        return Int((Double(total) * seconds / 60).rounded(.up))
    }
}

/// Due and new figures for one mode on Home, before any study-ahead.
public struct ModeCounts: Sendable, Equatable {
    /// Reviews due today.
    public let due: Int
    /// New cards that are, or would be, introduced today.
    public let new: Int
}

/// The pure part of starting a day: which cards are in play for a mode, how
/// many new words fit, and what to pull ahead when there is nothing to do.
/// The daily cap bounds ordinary introduction across sessions; study ahead is
/// the deliberate exception and ignores it (see `plan`).
///
/// It touches no storage. The store feeds it snapshots and persists what it
/// returns, so the same call answers both "what will this session hold?"
/// (Home) and "build it" (Start), and the two can never disagree.
public struct DayPlanner: Sendable {

    public struct Result: Sendable {
        public let mode: StudyMode
        /// Existing cards to review, already in the mode, first exposures
        /// excluded.
        public let reviews: [Card]
        /// First exposures in the session: cards introduced earlier that were
        /// never answered, plus those introduced now.
        public let newToday: [Card]
        /// Existing cards pulled forward because nothing else was due.
        public let ahead: [Card]
        /// Cards that do not exist yet and must be created, including the
        /// ones seeded for later days (a noun's sibling, its locked plural).
        public let created: [Card]
        /// The record set to persist: plurals unlocked by maturity.
        public let unlockedPluralKeys: Set<String>
        /// Counts before study-ahead, for Home.
        public let counts: ModeCounts
        public let plan: SessionPlan

        /// Words newly introduced, for the daily-cap counter.
        public var introducedWordCount: Int { Set(created.map(\.lexemeId)).count }

        /// Cards for the queue builder: its `due` and `new` inputs.
        public var queueInputs: (due: [Card], new: [Card]) { (reviews + ahead, newToday) }
    }

    public let introducer = Introducer()

    public init() {}

    /// Stable identity of a card across snapshots.
    public static func key(_ card: Card) -> String { "\(card.lexemeId)-\(card.type.rawValue)" }

    /// With nothing due and nothing new in the mode, the session studies ahead:
    /// it introduces up to one daily cap of the mode's next words, or failing
    /// that pulls the earliest upcoming cards. The user asked for more, so
    /// this ignores `introducedToday`; each study-ahead session may bring a
    /// full cap again.
    ///
    /// - Parameters:
    ///   - cards: every existing card.
    ///   - introducedToday: words already introduced earlier today; they use
    ///     up the cap for ordinary introduction only.
    ///   - averageSecondsPerCard: rolling mean, nil without history.
    public func plan(
        mode: StudyMode,
        catalogue: [Lexeme],
        cards existing: [Card],
        introducedToday: Int,
        throttle: NewCardThrottle,
        averageSecondsPerCard: Double?,
        now: Date,
        calendar: Calendar = .current
    ) -> Result {
        let endOfDay = calendar.startOfDay(
            for: calendar.date(byAdding: .day, value: 1, to: now) ?? now
        )

        // Only cards of words still in the deck take part.
        let inDeck = Set(catalogue.map(\.id))
        var cards = existing.filter { inDeck.contains($0.lexemeId) }
        let before = Set(cards.filter { $0.availability == .active }.map(Self.key))
        _ = CardFactory.unlockMaturedPlurals(in: &cards)
        let unlocked = Set(
            cards.filter { $0.availability == .active }.map(Self.key)
        ).subtracting(before)

        let dueNow = cards.filter { $0.availability == .active && $0.scheduler.due < endOfDay }

        // One budget for the day: every mode's reviews eat into it, and each
        // mode then introduces up to that many of its own words. A mode's
        // figure is "what this mode would introduce now", so the three need
        // not add up to mixed.
        let budget = throttle.newCardCount(
            dueReviewCount: dueNow.count,
            averageSecondsPerCard: averageSecondsPerCard ?? NewCardThrottle.assumedReviewSeconds,
            introducedToday: introducedToday
        )
        var created = introducer.introduce(
            from: catalogue, alreadyIntroduced: Set(cards.map(\.lexemeId)),
            count: budget, on: now, calendar: calendar, mode: mode
        )

        let inMode = dueNow.filter { mode.includes($0.type) }
        let reviews = inMode.filter { $0.scheduler.state != .new }
        let pendingNew = inMode.filter { $0.scheduler.state == .new }
        let createdToday = created.filter { $0.availability == .active && $0.scheduler.due < endOfDay }
        var newToday = pendingNew + createdToday
        let counts = ModeCounts(due: reviews.count, new: newToday.count)

        var ahead: [Card] = []
        let isStudyAhead = reviews.isEmpty && newToday.isEmpty
        if isStudyAhead {
            // Deliberately not reduced by `introducedToday`.
            let limit = throttle.dailyCap
            created = introducer.introduceAhead(
                from: catalogue, alreadyIntroduced: Set(cards.map(\.lexemeId)),
                count: limit, mode: mode, on: now, calendar: calendar
            )
            if created.isEmpty {
                ahead = cards
                    .filter { $0.availability == .active && mode.includes($0.type) && $0.scheduler.due >= endOfDay }
                    .sorted { $0.scheduler.due < $1.scheduler.due }
                    .prefix(limit).map { $0 }
            } else {
                newToday = created.filter { $0.availability == .active && $0.scheduler.due < endOfDay }
            }
        }

        let queued = reviews + ahead + newToday
        let summary = SessionPlan(
            mode: mode,
            total: queued.count,
            newCount: newToday.count,
            dueCount: reviews.count + ahead.count,
            nouns: queued.filter { $0.type.kind == .noun }.count,
            verbs: queued.filter { $0.type.kind == .verb }.count,
            prepositions: queued.filter { $0.type.kind == .preposition }.count,
            estimatedMinutes: SessionPlan.estimatedMinutes(
                total: queued.count, averageSecondsPerCard: averageSecondsPerCard
            ),
            isStudyAhead: isStudyAhead && !queued.isEmpty
        )

        return Result(
            mode: mode, reviews: reviews, newToday: newToday, ahead: ahead, created: created,
            unlockedPluralKeys: unlocked, counts: counts, plan: summary
        )
    }
}
