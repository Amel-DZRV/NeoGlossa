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
    }

    var model: SummaryModel {
        let misses = store.uniqueMisses
        let headline: String
        let subline: String
        if store.cardsSeen == 0 {
            headline = "Nothing due"
            subline = "No cards are due today, and the daily budget is already spent."
        } else if misses.isEmpty {
            headline = "Nothing missed"
            subline = "All \(store.cardsSeen) answered on the first try."
        } else {
            headline = "\(misses.count) word\(misses.count == 1 ? "" : "s") missed"
            subline = "Only the misses are listed. \(store.cardsSeen) cards seen."
        }
        return SummaryModel(
            headline: headline, subline: subline,
            misses: misses.map { miss in
                let base = "you said “\(miss.given)”"
                return .init(
                    id: miss.lexemeId, prompt: miss.prompt, article: miss.article, word: miss.word,
                    givenLine: miss.correctedLater ? base + " · second pass correct" : base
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
    }
}
