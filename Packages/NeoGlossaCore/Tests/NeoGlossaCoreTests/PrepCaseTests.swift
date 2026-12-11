import Foundation
import Testing
@testable import NeoGlossaCore

@Suite("Preposition cards are answered by tapping a case")
struct PrepCaseTests {

    let grader = Grader()

    @Test("Tapping Dativ on mit passes; Akkusativ and Two-way fail")
    func dativPreposition() {
        #expect(grader.gradePrepCase(tapped: .dativ, governedCase: "dativ").isCorrect)
        #expect(grader.gradePrepCase(tapped: .akkusativ, governedCase: "dativ").isCorrect == false)
        #expect(grader.gradePrepCase(tapped: .twoWay, governedCase: "dativ").isCorrect == false)
    }

    @Test("Wechsel maps to Two-way")
    func wechselIsTwoWay() {
        #expect(PrepCase(governedCase: "wechsel") == .twoWay)
        #expect(PrepCase.twoWay.label == "Two-way")
        #expect(PrepCase.twoWay.governedCase == "wechsel")
        #expect(grader.gradePrepCase(tapped: .twoWay, governedCase: "wechsel").isCorrect)
        #expect(grader.gradePrepCase(tapped: .dativ, governedCase: "wechsel").isCorrect == false)
    }

    @Test("A wrong tap is graded again automatically with no rating buttons")
    func wrongTap() {
        let wrong = grader.gradePrepCase(tapped: .akkusativ, governedCase: "dativ")
        #expect(wrong.automaticRating == .again)
        #expect(wrong.offeredRatings.isEmpty)
        #expect(wrong.expected == ["Dativ"])
        let right = grader.gradePrepCase(tapped: .dativ, governedCase: "dativ")
        #expect(right.offeredRatings == [.hard, .good, .easy])
    }

    @Test("Genitiv has no tappable case, so nothing can match it")
    func genitivUnanswerable() {
        #expect(PrepCase(governedCase: "genitiv") == nil)
        for tapped in PrepCase.allCases {
            #expect(grader.gradePrepCase(tapped: tapped, governedCase: "genitiv").isCorrect == false)
        }
    }

    @Test("The introducer skips genitiv prepositions however far down they sit")
    func genitivNeverIntroduced() {
        let catalogue = [
            makeLexeme(1, pos: "preposition", lemma: "wegen", governedCase: "genitiv"),
            makeLexeme(2, pos: "preposition", lemma: "mit", governedCase: "dativ"),
            makeLexeme(3, pos: "preposition", lemma: "außerhalb", governedCase: "genitiv"),
            makeLexeme(4, pos: "preposition", lemma: "in", governedCase: "wechsel"),
        ]
        let cards = Introducer().introduce(
            from: catalogue, alreadyIntroduced: [], count: 10, on: monday,
            calendar: Calendar(identifier: .gregorian)
        )
        #expect(Set(cards.map(\.lexemeId)) == [2, 4])
        #expect(cards.allSatisfy { $0.type == .prepCase })
    }

    @Test("Skipped genitiv words do not use up the daily count")
    func genitivDoesNotConsumeCount() {
        let catalogue = [
            makeLexeme(1, pos: "preposition", governedCase: "genitiv"),
            makeLexeme(2, pos: "preposition", governedCase: "dativ"),
        ]
        let cards = Introducer().introduce(
            from: catalogue, alreadyIntroduced: [], count: 1, on: monday,
            calendar: Calendar(identifier: .gregorian)
        )
        #expect(cards.map(\.lexemeId) == [2])
    }
}
