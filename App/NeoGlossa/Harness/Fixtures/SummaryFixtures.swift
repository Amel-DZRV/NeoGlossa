#if DEBUG
import SwiftUI

/// States for the `summary` harness keys. Owned by the summary track.
@MainActor
enum SummaryFixtures {
    static func view(state: String) -> AnyView? {
        switch state {
        case "missed":
            return AnyView(SummaryView(model: SummaryModel(
                headline: "3 words missed",
                subline: "12 cards seen",
                misses: [
                    .init(id: 1, prompt: "appointment", article: "der", word: "Termin",
                          givenLine: "you said “die Termin”", correctedLater: true),
                    .init(id: 2, prompt: "recipe", article: "das", word: "Rezept",
                          givenLine: "you said “die Rezept”"),
                    .init(id: 3, prompt: "rent", article: "die", word: "Miete",
                          givenLine: "you said “das Miete”"),
                ]
            )))
        case "clean":
            return AnyView(SummaryView(model: SummaryModel(
                headline: "Nothing missed", subline: "12 cards seen"
            )))
        case "quit":
            // Undrawn: the clean layout with a neutral icon chip.
            return AnyView(SummaryView(model: SummaryModel(
                headline: "Session ended",
                subline: "You left before answering a card.",
                quitEarly: true
            )))
        default: return nil
        }
    }
}
#endif
