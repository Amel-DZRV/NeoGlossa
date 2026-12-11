import SwiftUI
import Observation

@Observable
@MainActor
final class GrammarListViewManager {
    /// Where the Grammar list can go. Wired once, in `RootView`.
    struct Navigation {
        var openTopic: (_ topicID: String) -> Void = { _ in }
        var back: () -> Void = {}
    }

    private let navigation: Navigation

    init(navigation: Navigation) {
        self.navigation = navigation
    }

    /// Grammar content is not in the domain layer yet, so there is one
    /// stand-in topic to make the list -> page -> back path walkable.
    var model: GrammarListModel {
        GrammarListModel(topics: [.init(id: "placeholder", title: "Placeholder topic")])
    }

    var actions: GrammarListActions {
        GrammarListActions(openTopic: navigation.openTopic, back: navigation.back)
    }
}

/// Owns the ViewManager for as long as the Grammar list is on screen.
struct GrammarListScreen: View {
    @State private var manager: GrammarListViewManager

    init(navigation: GrammarListViewManager.Navigation) {
        _manager = State(initialValue: GrammarListViewManager(navigation: navigation))
    }

    var body: some View {
        GrammarListView(model: manager.model, actions: manager.actions)
    }
}
