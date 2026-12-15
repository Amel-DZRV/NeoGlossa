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

    /// Built once from the grammar file; the page has no state to refresh.
    let model: GrammarDetailModel

    init(topicID: String, navigation: Navigation, content: GrammarContent = .bundled) {
        self.navigation = navigation
        model = GrammarDetailModel.make(content: content, topicID: topicID)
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
    }
}
