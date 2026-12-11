import Foundation
@testable import NeoGlossaCore

/// Deterministic generator so queue tests do not flake.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64 = 0x2545F491_4F6CDD1D) { state = seed }
    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}

/// A fixed Monday, so date arithmetic in tests is easy to read.
let monday: Date = {
    var components = DateComponents()
    components.year = 2026
    components.month = 8
    components.day = 24  // a Monday
    components.hour = 9
    return Calendar(identifier: .gregorian).date(from: components)!
}()

func makeCard(_ lexemeId: Int, _ type: CardType, due: Date = monday) -> Card {
    var card = Card(lexemeId: lexemeId, type: type)
    card.scheduler.due = due
    return card
}

func makeLexeme(
    _ id: Int, pos: String, cefr: String = "A1", lemma: String? = nil,
    gender: String? = nil, governedCase: String? = nil, isIrregular: Bool = false
) -> Lexeme {
    Lexeme(
        id: id, lemma: lemma ?? "word\(id)", word: lemma ?? "word\(id)", pos: pos, cefr: cefr,
        glosses: ["gloss"], exampleDE: "", exampleEN: "",
        gender: gender, plural: pos == "noun" ? "Words" : nil, pluralOnly: false,
        partizipII: nil, auxiliary: nil, isIrregular: isIrregular, governedCase: governedCase
    )
}
