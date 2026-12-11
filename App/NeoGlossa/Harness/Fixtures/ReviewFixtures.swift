#if DEBUG
import SwiftUI

/// States for the `review` harness keys. Owned by the review track.
///
/// The model is still only the rail, so every state draws the same
/// placeholder with its key underneath; the review track extends
/// `ReviewModel` and replaces this switch with real faces.
@MainActor
enum ReviewFixtures {
    /// Front of a card: 2 finished, the 3rd in progress ("3 / 6").
    private static let front = ReviewModel(total: 6, completed: 2, inProgress: true)
    /// Back of a card: 3 finished ("3 / 6").
    private static let back = ReviewModel(total: 6, completed: 3, inProgress: false)

    static func view(state: String) -> AnyView? {
        guard let model = model(state: state) else { return nil }
        return AnyView(ReviewView(model: model).overlay(alignment: .bottom) {
            Text("review--\(state)").typeStyle(TypeScale.caption, color: Theme.secondary).padding(.bottom, 48)
        })
    }

    private static func model(state: String) -> ReviewModel? {
        switch state {
        case "noun-front", "noun-front-speech", "verb-front", "prep-front",
             "recognition-front", "plural-front", "mic-denied", "speech-failed":
            return front
        case "noun-back-correct", "noun-back-wrong", "why-sheet", "verb-back", "prep-back",
             "verb-back-wrong", "prep-back-wrong":
            return back
        case "long-session":
            return ReviewModel(total: 25, completed: 11, inProgress: true)
        default:
            return nil
        }
    }
}
#endif
