#if DEBUG
import SwiftUI

/// States for the `review` harness keys. Owned by the review track.
///
/// The nine drawn states, and the six that are not drawn, built from the
/// nearest drawn state (see `slices.md`). Nothing in a state moves on its own:
/// no focus, no listening, no flip.
@MainActor
enum ReviewFixtures {
    static func view(state: String) -> AnyView? {
        guard let model = model(state: state) else { return nil }
        return AnyView(ReviewView(model: model))
    }

    // MARK: - Pieces

    /// Front of a card: 2 finished, the 3rd in progress ("3 / 6").
    private static func front(
        kind: ReviewModel.Kind = .noun, prompt: String, hint: String,
        isPrep: Bool = false, input: ReviewModel.Input = .typed(.init()),
        total: Int = 6, completed: Int = 2
    ) -> ReviewModel {
        ReviewModel(
            total: total, completed: completed, kind: kind,
            face: .front(.init(prompt: prompt, hint: hint, isPrepPrompt: isPrep, input: input))
        )
    }

    /// Back of a card: 3 finished ("3 / 6").
    private static func back(
        kind: ReviewModel.Kind, card: ReviewModel.Card, correct: Bool, detail: String,
        example: ReviewModel.Example, why: ReviewModel.Why? = nil
    ) -> ReviewModel {
        ReviewModel(
            total: 6, completed: 3, kind: kind,
            face: .back(.init(
                isCorrect: correct, verdictDetail: detail, card: card, example: example,
                grades: correct
                    ? .rate([
                        .init(rating: .hard, title: "Hard", interval: "1 D"),
                        .init(rating: .good, title: "Good", interval: "4 D"),
                        .init(rating: .easy, title: "Easy", interval: "9 D"),
                    ])
                    : .again(subline: "3 cards from now")
            )),
            why: why
        )
    }

    private static let termin = ReviewModel.Card.noun(.init(gender: .der, noun: "Termin", hasWhy: true))
    private static let terminExample = ReviewModel.Example(
        german: "Ich habe morgen einen Termin beim Zahnarzt.",
        english: "I have an appointment at the dentist tomorrow."
    )

    private static let anrufen = ReviewModel.Card.verb(.init(
        prefix: "an", stem: "rufen", meaning: "to call",
        forms: [
            .init(label: "Präteritum · er/sie/es", value: "rief … an"),
            .init(label: "Perfekt", value: "hat angerufen"),
        ]
    ))
    private static let anrufenExample = ReviewModel.Example(
        german: "Ich rufe dich morgen an.", english: "I will call you tomorrow."
    )

    private static let mit = ReviewModel.Card.preposition(.init(
        word: "mit", caseTitle: "Dativ", summary: "Dative-only",
        group: "mit, nach, bei, von, zu, aus, seit"
    ))
    private static let mitExample = ReviewModel.Example(
        german: "Ich fahre mit dem Bus.", english: "I take the bus."
    )

    private static let whyTermin = ReviewModel.Why(
        word: "der Termin", gender: .der,
        pattern: "Words for days, months and times are mostly masculine.",
        examples: [
            .init(gender: .der, noun: "Tag"), .init(gender: .der, noun: "Monat"),
            .init(gender: .der, noun: "Montag"), .init(gender: .der, noun: "Termin"),
        ],
        exceptions: [.init(gender: .die, noun: "Zeit"), .init(gender: .das, noun: "Jahr")]
    )

    private static func typed(_ notice: ReviewModel.Notice?) -> ReviewModel.Input {
        .typed(.init(notice: notice))
    }

    // MARK: - States

    private static func model(state: String) -> ReviewModel? {
        switch state {
        // Drawn
        case "noun-front":
            return front(prompt: "appointment", hint: "article + noun")
        case "noun-front-speech":
            return front(prompt: "appointment", hint: "article + noun", input: .articleTiles(heard: "Termin"))
        case "noun-back-correct":
            return back(kind: .noun, card: termin, correct: true, detail: "“der Termin”", example: terminExample)
        case "noun-back-wrong":
            return back(kind: .noun, card: termin, correct: false, detail: "you said “die Termin”", example: terminExample)
        case "why-sheet":
            return back(
                kind: .noun, card: termin, correct: true, detail: "“der Termin”",
                example: terminExample, why: whyTermin
            )
        case "verb-front":
            return front(kind: .verb, prompt: "to call", hint: "helper + participle")
        case "verb-back":
            return back(kind: .verb, card: anrufen, correct: true, detail: "“hat angerufen”", example: anrufenExample)
        case "prep-front":
            return front(
                kind: .preposition, prompt: "mit", hint: "which case follows?",
                isPrep: true, input: .caseTiles
            )
        case "prep-back":
            return back(kind: .preposition, card: mit, correct: true, detail: "“Dativ”", example: mitExample)

        // Not drawn: built from the nearest drawn state
        case "verb-back-wrong":
            return back(kind: .verb, card: anrufen, correct: false, detail: "you said “hat gerufen”", example: anrufenExample)
        case "prep-back-wrong":
            return back(kind: .preposition, card: mit, correct: false, detail: "you said “Akkusativ”", example: mitExample)
        case "recognition-front":
            return front(prompt: "der Termin", hint: "what does it mean?")
        case "plural-front":
            return front(prompt: "der Termin", hint: "the plural, with its article")
        case "mic-denied":
            return front(
                prompt: "appointment", hint: "article + noun",
                input: typed(.init(
                    title: "Microphone is off",
                    detail: "Turn it on in Settings, or type your answer."
                ))
            )
        case "speech-failed":
            return front(
                prompt: "appointment", hint: "article + noun",
                input: typed(.init(
                    title: "Didn’t catch that",
                    detail: "Tap the mic to try again, or type your answer."
                ))
            )
        case "long-session":
            return front(prompt: "appointment", hint: "article + noun", total: 34, completed: 11)
        default:
            return nil
        }
    }
}
#endif
