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
    private let content: GrammarContent

    /// The cached list for the current query and filter; rebuilt only when
    /// one of them changes (36 topics, so a keystroke is cheap).
    private(set) var model: GrammarListModel

    init(navigation: Navigation, content: GrammarContent = .bundled) {
        self.navigation = navigation
        self.content = content
        model = GrammarListModel.make(content: content, query: "", filter: .all)
    }

    var actions: GrammarListActions {
        GrammarListActions(
            setQuery: { [weak self] in self?.update(query: $0) },
            setFilter: { [weak self] in self?.update(filter: $0) },
            clearSearch: { [weak self] in self?.update(query: "") },
            openTopic: navigation.openTopic,
            back: navigation.back
        )
    }

    private func update(query: String? = nil, filter: GrammarListModel.Filter? = nil) {
        model = GrammarListModel.make(
            content: content, query: query ?? model.query, filter: filter ?? model.filter
        )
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
