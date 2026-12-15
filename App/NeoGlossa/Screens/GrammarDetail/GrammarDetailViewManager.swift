import SwiftUI
import Observation

@Observable
@MainActor
final class GrammarDetailViewManager {
    /// Where a topic page can go. Wired once, in `RootView`.
    struct Navigation {
        var back: () -> Void = {}
    }

    private let navigation: Navigation
    private let topicID: String
    /// Nil means the bundled file, read in `start()`.
    private let providedContent: GrammarContent?
    private var isStarted = false

    /// Built once from the grammar file in `start()`; the page has no state
    /// to refresh.
    private(set) var model: GrammarDetailModel

    /// Cheap: `RootView` builds the manager on every evaluation, so the page
    /// is built in `start()`, not here.
    init(topicID: String, navigation: Navigation, content: GrammarContent? = nil) {
        self.navigation = navigation
        self.topicID = topicID
        providedContent = content
        model = GrammarDetailModel(topicID: topicID)
    }

    /// Build the page for the topic. Called on appear.
    func start() {
        guard !isStarted else { return }
        isStarted = true
        model = GrammarDetailModel.make(content: providedContent ?? .bundled, topicID: topicID)
    }

    var actions: GrammarDetailActions {
        GrammarDetailActions(back: navigation.back)
    }
}

/// Owns the ViewManager for as long as the topic page is on screen.
struct GrammarDetailScreen: View {
    @State private var manager: GrammarDetailViewManager

    init(topicID: String, navigation: GrammarDetailViewManager.Navigation) {
        _manager = State(initialValue: GrammarDetailViewManager(topicID: topicID, navigation: navigation))
    }

    var body: some View {
        GrammarDetailView(model: manager.model, actions: manager.actions)
            .onAppear { manager.start() }
    }
}
