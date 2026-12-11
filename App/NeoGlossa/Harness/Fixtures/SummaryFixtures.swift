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
                subline: "Only the misses are listed. 12 cards seen.",
                misses: [
                    .init(id: 1, prompt: "the appointment", article: "der", word: "Termin",
                          givenLine: "you said “die Termin”"),
                    .init(id: 2, prompt: "the window", article: "das", word: "Fenster",
                          givenLine: "you said “der Fenster” · second pass correct"),
                    .init(id: 3, prompt: "the station", article: "der", word: "Bahnhof",
                          givenLine: "you said “nothing”"),
                ]
            )))
        case "clean":
            return AnyView(SummaryView(model: SummaryModel(
                headline: "Nothing missed", subline: "All 12 answered on the first try."
            )))
        default: return nil
        }
    }
}
#endif
