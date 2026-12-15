import SwiftUI
import UIKit
import Observation
import NeoGlossaCore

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

    /// Built on appear, never inside `body` and never in `init` (RootView
    /// builds the manager on every evaluation).
    private(set) var model = SummaryModel()

    func refresh() {
        let fresh = Self.makeModel(store: store)
        if fresh != model { model = fresh }
    }

    private static func makeModel(store: StudyStore) -> SummaryModel {
        let misses = store.uniqueMisses
        let seen = store.cardsSeen
        // Nothing answered: either nothing was due, or the user left at once.
        let quitEarly = seen == 0 && store.plannedCount > 0
        let headline: String
        let subline: String
        if quitEarly {
            headline = "Session ended"
            subline = "You left before answering a card."
        } else if seen == 0 {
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
            headline: headline, subline: subline, quitEarly: quitEarly,
            misses: misses.map(row)
        )
    }

    /// One missed word as the row draws it. Only a noun-production miss gets
    /// the article tile, and its word is shown without the article (the tile
    /// carries it). A recognition miss shows the English meaning and a plural
    /// miss the plural with its article, both under the nouns icon.
    private static func row(_ miss: StudyStore.Miss) -> SummaryModel.Miss {
        let article: String?
        let word: String
        let icon: String
        switch miss.cardType {
        case .nounProduction:
            article = miss.article
            word = withoutArticle(miss.word)
            icon = Icon.nouns
        case .nounRecognition, .nounPlural:
            article = nil
            word = miss.word
            icon = Icon.nouns
        case .verbPartizip:
            article = nil
            word = miss.word
            icon = Icon.verbs
        case .prepCase:
            article = nil
            word = miss.word
            icon = Icon.preps
        }
        return .init(
            id: miss.lexemeId, prompt: miss.prompt, article: article, iconName: icon,
            word: word, givenLine: "you said “\(miss.given)”",
            correctedLater: miss.correctedLater
        )
    }

    /// "der Termin" -> "Termin". Anything without a leading der/die/das is kept.
    static func withoutArticle(_ text: String) -> String {
        for article in ["der ", "die ", "das "] where text.hasPrefix(article) {
            return String(text.dropFirst(article.count))
        }
        return text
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
