import Foundation
import Testing
@testable import NeoGlossaCore

@Suite("Study modes, session plans and study ahead")
struct DayPlannerTests {

    let calendar = Calendar(identifier: .gregorian)
    let planner = DayPlanner()
    let throttle = NewCardThrottle(targetMinutes: 45)  // cap 8

    /// 4 nouns, 3 irregular verbs, 3 prepositions, A1 order interleaved.
    var catalogue: [Lexeme] {
        var list: [Lexeme] = []
        for id in 1...4 { list.append(makeLexeme(id, pos: "noun", gender: "der")) }
        for id in 11...13 { list.append(makeLexeme(id, pos: "verb", isIrregular: true)) }
        for id in 21...23 { list.append(makeLexeme(id, pos: "preposition", governedCase: "dativ")) }
        return list
    }

    func reviewed(_ lexemeId: Int, _ type: CardType, due: Date = monday) -> Card {
        var card = makeCard(lexemeId, type, due: due)
        card.scheduler.state = .review
        card.scheduler.stability = 5
        card.scheduler.reps = 3
        return card
    }

    func plan(
        _ mode: StudyMode, cards: [Card] = [], introducedToday: Int = 0,
        catalogue: [Lexeme]? = nil, average: Double? = nil
    ) -> DayPlanner.Result {
        planner.plan(
            mode: mode, catalogue: catalogue ?? self.catalogue, cards: cards,
            introducedToday: introducedToday, throttle: throttle,
            averageSecondsPerCard: average, now: monday, calendar: calendar
        )
    }

    // MARK: Mode filtering

    @Test("Each mode only holds cards of its own kind")
    func modeFiltering() {
        let cards = [
            reviewed(1, .nounProduction), reviewed(1, .nounRecognition),
            reviewed(11, .verbPartizip), reviewed(21, .prepCase),
        ]
        let nouns = plan(.nouns, cards: cards)
        #expect(nouns.reviews.allSatisfy { $0.type.kind == .noun })
        #expect(nouns.counts.due == 2)
        #expect(plan(.verbs, cards: cards).counts.due == 1)
        #expect(plan(.preps, cards: cards).counts.due == 1)
        #expect(plan(.mixed, cards: cards).counts.due == 4)
    }

    @Test("Mixed due is the sum of the modes; each mode's new is capped by the shared budget")
    func mixedDueIsSum() {
        let cards = [reviewed(1, .nounProduction), reviewed(11, .verbPartizip)]
        let counts = Dictionary(uniqueKeysWithValues: StudyMode.allCases.map { mode in
            (mode, plan(mode, cards: cards, introducedToday: 0).counts)
        })
        let single = StudyMode.single.compactMap { counts[$0] }
        #expect(counts[.mixed]!.due == single.map(\.due).reduce(0, +))
        // Each mode shows what it would introduce now; the modes overlap in
        // the budget, so they need not add up to mixed.
        for mode in StudyMode.allCases {
            #expect(counts[mode]!.new <= 8)
        }
    }

    @Test("The daily cap bounds every mode's new words")
    func capBoundsEachMode() {
        let mixed = plan(.mixed)
        // 10 words in the catalogue, cap 8: eight words, one card each that
        // is due today (nouns bring a sibling and a plural for later).
        #expect(mixed.introducedWordCount == 8)
        #expect(mixed.counts.new == 8)
        // A single mode skips the other modes' words without spending budget.
        #expect(plan(.nouns).counts.new == 4)
        #expect(plan(.verbs).counts.new == 3)
        #expect(plan(.preps).counts.new == 3)
        let used = plan(.nouns, introducedToday: 6)
        #expect(used.counts.new == 2)
        #expect(used.introducedWordCount == 2)
    }

    @Test("A single-mode user keeps getting new words even when other modes sit first in the catalogue")
    func singleModeDoesNotStarve() {
        // Three verbs for every noun, verbs first: the old budget was spent
        // on the verbs and the nouns never came.
        var list = (1...40).map { makeLexeme($0, pos: "verb", isIrregular: true) }
        list += (101...124).map { makeLexeme($0, pos: "noun", gender: "die") }
        var cards: [Card] = []
        var nounsLeft = 24
        for offset in 0..<5 {
            let now = calendar.date(byAdding: .day, value: offset, to: monday)!
            let result = planner.plan(
                mode: .nouns, catalogue: list, cards: cards, introducedToday: 0,
                throttle: throttle, averageSecondsPerCard: nil, now: now, calendar: calendar
            )
            let expected = min(8, nounsLeft)
            #expect(result.introducedWordCount == expected, "day \(offset)")
            #expect(result.counts.new >= expected, "day \(offset)")
            nounsLeft -= expected
            // Answer everything new and push it out of the way.
            cards += result.created.map { card in
                var done = card
                done.scheduler.state = .review
                done.scheduler.due = calendar.date(byAdding: .day, value: 60, to: now)!
                return done
            }
        }
        #expect(nounsLeft == 0)
    }

    @Test("Words already introduced today use the cap up")
    func introducedTodayLimitsNew() {
        let result = plan(.mixed, cards: [reviewed(1, .nounProduction)], introducedToday: 8)
        #expect(result.created.isEmpty)
        #expect(result.counts.new == 0)
        #expect(result.plan.isStudyAhead == false)  // a review is due
    }

    @Test("A card introduced earlier today and not answered still counts as new")
    func pendingNewCounts() {
        var pending = makeCard(1, .nounProduction)
        pending.scheduler.state = .new
        let result = plan(.nouns, cards: [pending], introducedToday: 8)
        #expect(result.plan.newCount == 1)
        #expect(result.plan.dueCount == 0)
        #expect(result.created.isEmpty)
    }

    @Test("Genitiv leftovers from an old store are ignored")
    func cardsOutsideTheDeckIgnored() {
        let stray = reviewed(999, .prepCase)
        #expect(plan(.preps, cards: [stray]).counts.due == 0)
    }

    // MARK: Plan numbers

    @Test("The breakdown counts every noun card type as nouns")
    func breakdown() {
        let cards = [
            reviewed(1, .nounProduction), reviewed(1, .nounRecognition), reviewed(1, .nounPlural),
            reviewed(11, .verbPartizip), reviewed(21, .prepCase), reviewed(22, .prepCase),
        ]
        let plan = plan(.mixed, cards: cards, introducedToday: 8).plan
        #expect(plan.total == 6)
        #expect(plan.nouns == 3)
        #expect(plan.verbs == 1)
        #expect(plan.prepositions == 2)
        #expect(plan.dueCount == 6)
        #expect(plan.newCount == 0)
    }

    @Test("Estimated minutes round up and default to 30 seconds a card")
    func estimate() {
        #expect(SessionPlan.estimatedMinutes(total: 10, averageSecondsPerCard: nil) == 5)
        #expect(SessionPlan.estimatedMinutes(total: 11, averageSecondsPerCard: nil) == 6)
        #expect(SessionPlan.estimatedMinutes(total: 10, averageSecondsPerCard: 7) == 2)
        #expect(SessionPlan.estimatedMinutes(total: 0, averageSecondsPerCard: 7) == 0)
        let result = plan(.mixed, average: 20)
        #expect(result.plan.estimatedMinutes == Int((Double(result.plan.total) * 20 / 60).rounded(.up)))
    }

    // MARK: Study ahead

    @Test("Nothing due and no new words today: pull the next unintroduced words of the mode")
    func studyAheadIntroduces() {
        // Verbs and prepositions are all introduced and not due; nouns are not.
        let cards = [
            reviewed(11, .verbPartizip, due: day(3)), reviewed(21, .prepCase, due: day(3)),
        ]
        let result = plan(.nouns, cards: cards, introducedToday: 8)
        #expect(result.plan.isStudyAhead)
        #expect(result.created.filter { $0.type == .nounProduction }.map(\.lexemeId) == [1, 2, 3, 4])
        #expect(result.plan.newCount == 4)
        #expect(result.ahead.isEmpty)
    }

    @Test("Study ahead takes at most N new words")
    func studyAheadIsCapped() {
        let big = (1...30).map { makeLexeme($0, pos: "noun", gender: "die") }
        let result = plan(.nouns, introducedToday: 8, catalogue: big)
        #expect(result.plan.isStudyAhead)
        #expect(result.introducedWordCount == 8)
        #expect(result.plan.total == 8)
    }

    @Test("Study ahead ignores the daily cap: a full N words even after the cap is used up")
    func studyAheadIgnoresCap() {
        let big = (1...30).map { makeLexeme($0, pos: "noun", gender: "die") }
        // Cap 8, already 20 introduced today: ordinary introduction is closed...
        let used = plan(.nouns, cards: [reviewed(99, .nounProduction, due: day(3))],
                        introducedToday: 20, catalogue: big + [makeLexeme(99, pos: "noun", gender: "die")])
        // ...but with nothing due, study ahead still brings the next 8.
        #expect(used.plan.isStudyAhead)
        #expect(used.introducedWordCount == 8)
        #expect(used.counts.new == 0)  // Home shows the capped figure, not study ahead
    }

    @Test("With every word of the mode introduced, the earliest upcoming cards come first")
    func studyAheadUpcoming() {
        let cards = (11...13).map { reviewed($0, .verbPartizip, due: day($0 - 9)) }  // days 2,3,4
        let small = NewCardThrottle(targetMinutes: 10)  // cap 2
        let result = planner.plan(
            mode: .verbs, catalogue: catalogue, cards: cards, introducedToday: 0,
            throttle: small, averageSecondsPerCard: nil, now: monday, calendar: calendar
        )
        #expect(result.plan.isStudyAhead)
        #expect(result.ahead.map(\.lexemeId) == [11, 12])
        #expect(result.created.isEmpty)
        #expect(result.plan.dueCount == 2)
        #expect(result.plan.total == 2)
    }

    @Test("Upcoming cards of another mode are never pulled in")
    func studyAheadStaysInMode() {
        let cards = [reviewed(1, .nounProduction, due: day(2))]
        let verbs = (11...13).map { reviewed($0, .verbPartizip, due: day(5)) }
        let result = plan(.verbs, cards: cards + verbs, introducedToday: 8)
        #expect(result.ahead.allSatisfy { $0.type == .verbPartizip })
    }

    @Test("A mode with work due does not study ahead")
    func noAheadWhenDue() {
        let result = plan(.verbs, cards: [reviewed(11, .verbPartizip)], introducedToday: 8)
        #expect(result.plan.isStudyAhead == false)
        #expect(result.ahead.isEmpty)
    }

    @Test("A mode with new words today does not study ahead")
    func noAheadWhenNew() {
        let result = plan(.mixed)
        #expect(result.plan.isStudyAhead == false)
    }

    @Test("Fully finished mode and nothing upcoming gives an empty plan")
    func nothingAtAll() {
        let cards = (11...13).map { _ in reviewed(11, .verbPartizip, due: day(2)) }
        let none = plan(.preps, cards: cards, introducedToday: 8,
                        catalogue: catalogue.filter { $0.pos != "preposition" })
        #expect(none.plan.total == 0)
        #expect(none.plan.isStudyAhead == false)
    }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: monday)!
    }
}
