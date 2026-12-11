#if DEBUG
import SwiftUI

/// States for the `session-start` harness keys. Owned by the session-start
/// track.
@MainActor
enum SessionStartFixtures {
    static func view(state: String) -> AnyView? {
        switch state {
        case "default":
            // Mixed: 12 cards, 5 new and 7 due, about 6 minutes.
            return AnyView(SessionStartView(model: SessionStartModel(
                mode: .mixed, total: 12, newCount: 5, dueCount: 7,
                nouns: 7, verbs: 3, prepositions: 2, estimatedMinutes: 6
            )))
        default: return nil
        }
    }
}
#endif
