import Foundation
import Observation
import SwiftData
import NeoGlossaCore

/// Everything the app does with the scheduler, in one place.
///
/// The one user setting, daily study minutes, is persisted in `StudyMeta`.
@Observable
@MainActor
final class StudyStore {

    static let targetRetention: Double = 0.9

    private let context: ModelContext
    private let lexicon: Lexicon
    private let fsrs: FSRS
    private let grader = Grader()
    private let queueBuilder = QueueBuilder()
    private let introducer = Introducer()
    private let calendar = Calendar.current

    /// Every card-bearing lexeme, A1 first. Read once; it never changes.
    private(set) var catalogue: [Lexeme] = []
    private var lexemesById: [Int: Lexeme] = [:]

    private(set) var queue: [CardRecord] = []
    private(set) var position: Int = 0
    /// Cards the session started with, before `endSession` cut the queue. Zero
    /// when nothing was due; above zero with `cardsSeen == 0` means the user quit.
    private(set) var plannedCount: Int = 0
    private(set) var misses: [Miss] = []
    /// Cards already sent to the end of this session for a Hard rating.
    private var hardRepeated: Set<ObjectIdentifier> = []

    struct Miss: Identifiable {
        let id = UUID()
        let lexemeId: Int
        /// Which card was missed, so a screen can tell a noun-production miss
        /// (the answer carries the article) from a plural or a verb.
        let cardType: CardType
        let prompt: String
        let article: String?
        let word: String
        let given: String
        var correctedLater: Bool = false
    }

    init(context: ModelContext, lexicon: Lexicon) {
        self.context = context
        self.lexicon = lexicon
        self.fsrs = FSRS(targetRetention: Self.targetRetention)
        catalogue = (try? lexicon.allCardBearing()) ?? []
        lexemesById = Dictionary(uniqueKeysWithValues: catalogue.map { ($0.id, $0) })
    }

    func lexeme(_ id: Int) -> Lexeme? { lexemesById[id] }

    // MARK: - Settings

    /// Daily study minutes, 10...120 in steps of 5. Setting snaps and clamps.
    var dailyMinutes: Int {
        get { StudySettings.clamp(minutes: meta().dailyMinutes) }
        set {
            meta().dailyMinutes = StudySettings.clamp(minutes: newValue)
            try? context.save()
        }
    }

    /// Words introduced per day, derived from `dailyMinutes`.
    var newWordsPerDay: Int { StudySettings.newWordsPerDay(minutes: dailyMinutes) }

    // MARK: - Why?

    /// Built once from the lexicon's nouns; the rule table itself is fixed.
    @ObservationIgnored private var cachedExplainer: GenderExplainer?

    private var genderExplainer: GenderExplainer {
        if let cachedExplainer { return cachedExplainer }
        let built = GenderExplainer(
            nouns: catalogue.compactMap { lexeme in
                lexeme.pos == "noun" ? lexeme.gender.map { (word: lexeme.word, gender: $0) } : nil
            }
        )
        cachedExplainer = built
        return built
    }

    /// The rule behind a noun's article, with example and exception chips,
    /// or nil when no rule applies (the screen then hides the Why? chip).
    /// Always from the rule table, never from a language model.
    func explanation(for lexemeId: Int) -> GenderExplanation? {
        guard let lexeme = lexemesById[lexemeId], lexeme.pos == "noun",
              let gender = lexeme.gender else { return nil }
        return genderExplainer.explanation(word: lexeme.word, gender: gender)
    }

    // MARK: - Home screen figures

    /// Everything Home shows besides the per-mode counts: level progress,
    /// the month calendar, the streak and whether this is the first run.
    func homeStats(now: Date = Date()) -> HomeStats {
        let days = meta().studiedDays
        let levels = DeckProgress.levels(catalogue: catalogue, cards: allRecords().map { $0.asCard() })
        let empty = LevelProgress(learned: 0, total: 0)
        return HomeStats(
            a1: levels["A1"] ?? empty,
            a2: levels["A2"] ?? empty,
            month: StudyCalendar.month(studiedDays: days, now: now, calendar: calendar),
            streak: StudyCalendar.streak(studiedDays: days, now: now, calendar: calendar),
            isFirstRun: ((try? context.fetchCount(FetchDescriptor<ReviewLogEntry>())) ?? 0) == 0
        )
    }

    /// The widget's figures, built from one fetch. Costly (a full day plan),
    /// so callers write it only when a widget would show something new: at
    /// launch and when a session ends.
    func widgetSnapshot(now: Date = Date()) -> WidgetSnapshot {
        let days = meta().studiedDays
        let records = allRecords()
        let counts = dayPlan(mode: .mixed, records: records, now: now).counts
        let inDeck = records.filter { lexemesById[$0.lexemeId] != nil }
        let today = calendar.startOfDay(for: now)
        return WidgetSnapshot(
            streakDays: StudyCalendar.streak(studiedDays: days, now: now, calendar: calendar),
            todayDone: days.contains { calendar.startOfDay(for: $0) == today },
            dueToday: counts.due + counts.new,
            dueTomorrow: WidgetSnapshot.dueTomorrow(
                cards: inDeck.map { $0.asCard() }, now: now, calendar: calendar
            ),
            studiedWeekdays: StudyCalendar.studiedWeekdays(
                studiedDays: days, now: now, calendar: calendar
            ),
            generatedAt: now
        )
    }

    private func meta() -> StudyMeta {
        if let existing = try? context.fetch(FetchDescriptor<StudyMeta>()).first {
            return existing
        }
        let created = StudyMeta()
        context.insert(created)
        return created
    }

    // MARK: - Session

    /// The mode of the session in progress (or the last one).
    private(set) var sessionMode: StudyMode = .mixed
    /// True when the session was built by pulling work forward.
    private(set) var isStudyAhead = false

    private let planner = DayPlanner()

    private func allRecords() -> [CardRecord] {
        (try? context.fetch(FetchDescriptor<CardRecord>())) ?? []
    }

    /// Words introduced earlier today, for the daily cap.
    private func introducedToday(now: Date) -> Int {
        let current = meta()
        return calendar.isDate(current.newWordsDay, inSameDayAs: now) ? current.newWordsToday : 0
    }

    private func dayPlan(
        mode: StudyMode, records: [CardRecord], now: Date
    ) -> DayPlanner.Result {
        planner.plan(
            mode: mode, catalogue: catalogue, cards: records.map { $0.asCard() },
            introducedToday: introducedToday(now: now),
            throttle: NewCardThrottle(targetMinutes: Double(dailyMinutes)),
            averageSecondsPerCard: rollingAverageSeconds(now: now),
            now: now, calendar: calendar
        )
    }

    /// What a session in `mode` would hold, without starting it.
    func sessionPlan(for mode: StudyMode = .mixed, now: Date = Date()) -> SessionPlan {
        dayPlan(mode: mode, records: allRecords(), now: now).plan
    }

    /// Due and new counts for every mode, for Home. A mode with nothing due
    /// and nothing new reports zeros here even though Start would study
    /// ahead; use `sessionPlan` for what Start will do.
    func modeCounts(now: Date = Date()) -> [StudyMode: ModeCounts] {
        let records = allRecords()
        return Dictionary(uniqueKeysWithValues: StudyMode.allCases.map { mode in
            (mode, dayPlan(mode: mode, records: records, now: now).counts)
        })
    }

    /// Build a session in `mode`: unlock what has matured, introduce what
    /// fits, then order it. With nothing due and nothing new in the mode, it
    /// studies ahead instead.
    func startSession(mode: StudyMode = .mixed, now: Date = Date()) {
        misses = []
        position = 0
        hardRepeated = []
        sessionMode = mode

        let records = allRecords()
        let result = dayPlan(mode: mode, records: records, now: now)
        isStudyAhead = result.plan.isStudyAhead

        var byKey: [String: CardRecord] = [:]
        for record in records { byKey[DayPlanner.key(record.asCard())] = record }

        for record in records where record.type == .nounPlural
            && result.unlockedPluralKeys.contains(DayPlanner.key(record.asCard())) {
            record.availability = .active
        }

        for card in result.created {
            let record = CardRecord(
                lexemeId: card.lexemeId, type: card.type,
                availability: card.availability, scheduler: card.scheduler
            )
            context.insert(record)
            byKey[DayPlanner.key(card)] = record
        }
        if result.introducedWordCount > 0 {
            let current = meta()
            current.newWordsToday = introducedToday(now: now) + result.introducedWordCount
            current.newWordsDay = calendar.startOfDay(for: now)
        }

        // Only cards actually due today (or pulled ahead) enter the queue. A
        // new noun's recognition sibling is deliberately seeded a day out, so
        // passing every freshly created card here would put both halves of
        // the pair in the same session and defeat the introduction-day rule.
        let inputs = result.queueInputs
        let built = queueBuilder.build(due: inputs.due, new: inputs.new)
        queue = built.queue.compactMap { byKey[DayPlanner.key($0)] }
        plannedCount = queue.count

        // Anything that could not be separated waits until tomorrow, but a
        // card pulled ahead that is already later than that stays put.
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now
        for deferred in built.deferred {
            if let record = byKey[DayPlanner.key(deferred)] {
                record.due = max(record.due, tomorrow)
            }
        }

        try? context.save()
    }

    /// Stop early. Every answer was saved as it was given, so there is
    /// nothing to write back: the queue is cut to what was seen and the
    /// caller shows the summary.
    func endSession() {
        queue = Array(queue.prefix(position))
        try? context.save()
        WidgetSnapshotStore.write(widgetSnapshot())
    }

    private func rollingAverageSeconds(now: Date) -> Double? {
        let cutoff = calendar.date(byAdding: .day, value: -14, to: now) ?? now
        let recent = (try? context.fetch(
            FetchDescriptor<ReviewLogEntry>(
                predicate: #Predicate { $0.reviewedAt > cutoff }
            )
        )) ?? []
        guard !recent.isEmpty else { return nil }
        return NewCardThrottle.rollingAverageSeconds(recent.map(\.elapsedSeconds))
    }

    // MARK: - Answering

    var currentRecord: CardRecord? {
        position < queue.count ? queue[position] : nil
    }

    var currentLexeme: Lexeme? {
        currentRecord.flatMap { lexeme($0.lexemeId) }
    }

    func grade(_ given: String) -> GradeResult? {
        guard let record = currentRecord, let lexeme = currentLexeme else { return nil }
        if record.type == .prepCase {
            // The cards are answered by tapping; this path only keeps a typed
            // answer working by matching it against the case labels. Text
            // that names no case falls through and is graded wrong.
            let tapped = PrepCase.allCases.first {
                $0.label.lowercased() == given.lowercased() || $0.governedCase == given.lowercased()
            }
            if let tapped { return gradePrepCase(tapped) }
        }
        let expected = lexeme.expectedAnswers(for: record.type)
        return record.type == .nounRecognition
            ? grader.gradeEnglish(given: given, expected: expected)
            : grader.gradeGerman(given: given, expected: expected)
    }

    /// Grade a preposition card by the case the user tapped. Nil when the
    /// current card is not a preposition card.
    func gradePrepCase(_ tapped: PrepCase) -> GradeResult? {
        guard let record = currentRecord, record.type == .prepCase,
              let lexeme = currentLexeme else { return nil }
        return grader.gradePrepCase(tapped: tapped, governedCase: lexeme.governedCase)
    }

    func intervalPreviews() -> [Rating: Double] {
        guard let record = currentRecord else { return [:] }
        return fsrs.preview(record.scheduler)
    }

    /// True when rating the card in hand Hard brings it back this session.
    var hardRepeatsCurrentCard: Bool {
        currentRecord.map { !hardRepeated.contains(ObjectIdentifier($0)) } ?? false
    }

    /// Commit a rating and advance. Returns true when the session is over.
    @discardableResult
    func commit(
        rating: Rating, result: GradeResult, elapsed: TimeInterval, now: Date = Date()
    ) -> Bool {
        guard let record = currentRecord, let lexeme = currentLexeme else { return true }

        record.apply(fsrs.review(record.scheduler, rating: rating, now: now))

        context.insert(ReviewLogEntry(
            lexemeId: record.lexemeId, type: record.type, reviewedAt: now,
            rating: rating, wasCorrect: result.isCorrect,
            given: result.given, elapsedSeconds: elapsed
        ))

        if result.isCorrect {
            markCorrectedIfPreviouslyMissed(record.lexemeId)
        } else {
            recordMiss(record: record, lexeme: lexeme, given: result.given, now: now)
        }

        // A miss or a first Hard comes back this session. The separation rule
        // does not apply — this is the same card returning, not a sibling
        // leaking its answer.
        if let index = QueueBuilder.requeueIndex(
            rating: rating, hasRepeatedHard: !hardRepeatsCurrentCard,
            position: position, count: queue.count
        ) {
            queue.insert(record, at: index)
            if rating == .hard { hardRepeated.insert(ObjectIdentifier(record)) }
            // Still owed today: if the app is killed before it comes back,
            // the next session picks it up.
            record.due = now
        }

        position += 1
        // A day earns its star when a session is finished, not when it is
        // started: quitting or killing the app half way leaves today open.
        let finished = position >= queue.count
        if finished { meta().markStudied(now, calendar: calendar) }
        try? context.save()
        // The widget shows the streak, "done today" and the due counts. The
        // snapshot is too costly per answer.
        if finished {
            WidgetSnapshotStore.write(widgetSnapshot(now: now))
        }
        return finished
    }

    private func recordMiss(record: CardRecord, lexeme: Lexeme, given: String, now: Date) {
        let expected = lexeme.expectedAnswers(for: record.type).first ?? lexeme.lemma
        misses.append(Miss(
            lexemeId: lexeme.id,
            cardType: record.type,
            prompt: lexeme.prompt(for: record.type),
            article: lexeme.gender,
            word: expected,
            given: given.isEmpty ? "nothing" : given
        ))
        context.insert(ErrorLogEntry(
            lexemeId: lexeme.id, occurredAt: now,
            prompt: lexeme.prompt(for: record.type),
            correctAnswer: expected, given: given, article: lexeme.gender
        ))
    }

    private func markCorrectedIfPreviouslyMissed(_ lexemeId: Int) {
        if let index = misses.firstIndex(where: { $0.lexemeId == lexemeId }) {
            misses[index].correctedLater = true
        }
    }

    /// Unique words missed, in the order they were first missed.
    var uniqueMisses: [Miss] {
        var seen = Set<Int>()
        return misses.filter { seen.insert($0.lexemeId).inserted }
    }

    var cardsSeen: Int { position }
}
