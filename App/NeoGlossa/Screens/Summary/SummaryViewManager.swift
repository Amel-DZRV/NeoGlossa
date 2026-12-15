import SwiftUI
import UIKit
import Observation

@Observable
@MainActor
final class SummaryViewManager {
    /// Where Summary can go. Wired once, in `RootView`.
    struct Navigation {
        var backToHome: () -> Void = {}
    }

    private let store: StudyStore
    private let navigation: Navigation

    init(store: StudyStore, navigation: Navigation) {
        self.store = store
        self.navigation = navigation
        self.model = Self.makeModel(store: store)
    }

    /// Built once and on appear, never inside `body`.
    private(set) var model: SummaryModel

    func refresh() {
        let fresh = Self.makeModel(store: store)
        if fresh != model { model = fresh }
    }

    private static func makeModel(store: StudyStore) -> SummaryModel {
        let misses = store.uniqueMisses
        let seen = store.cardsSeen
        let headline: String
        let subline: String
        if seen == 0 {
            headline = "Nothing due"
            subline = "No cards are due today, and the daily budget is already spent."
        } else if misses.isEmpty {
            headline = "Nothing missed"
            subline = "\(seen) card\(seen == 1 ? "" : "s") seen"
        } else {
            headline = "\(misses.count) word\(misses.count == 1 ? "" : "s") missed"
            subline = "\(seen) card\(seen == 1 ? "" : "s") seen"
        }
        return SummaryModel(
            headline: headline, subline: subline,
            misses: misses.map { miss in
                .init(
                    id: miss.lexemeId, prompt: miss.prompt, article: miss.article,
                    // A miss does not carry its card type. Verb prompts are the
                    // English "to call"; a preposition's prompt is the German word.
                    iconName: miss.prompt.hasPrefix("to ") ? Icon.verbs : Icon.preps,
                    word: miss.word, givenLine: "you said “\(miss.given)”",
                    correctedLater: miss.correctedLater
                )
            }
        )
    }

    var actions: SummaryActions {
        SummaryActions(
            copyList: { [store] in
                UIPasteboard.general.string = ErrorLogExport.markdown(for: store.uniqueMisses)
            },
            backToHome: navigation.backToHome
        )
    }
}

/// Owns the ViewManager for as long as Summary is on screen.
struct SummaryScreen: View {
    @State private var manager: SummaryViewManager

    init(store: StudyStore, navigation: SummaryViewManager.Navigation) {
        _manager = State(initialValue: SummaryViewManager(store: store, navigation: navigation))
    }

    var body: some View {
        SummaryView(model: manager.model, actions: manager.actions)
            .onAppear { manager.refresh() }
    }
}
