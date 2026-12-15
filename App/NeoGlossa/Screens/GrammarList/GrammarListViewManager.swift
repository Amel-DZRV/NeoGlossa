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
    /// Nil means the bundled file, read in `start()`.
    private let providedContent: GrammarContent?
    private var content: GrammarContent { providedContent ?? .bundled }
    private var isStarted = false

    /// The cached list for the current query and filter; rebuilt only when
    /// one of them changes (36 topics, so a keystroke is cheap).
    private(set) var model = GrammarListModel()

    /// Cheap: `RootView` builds the manager on every evaluation, so the list
    /// is built in `start()`, not here.
    init(navigation: Navigation, content: GrammarContent? = nil) {
        self.navigation = navigation
        providedContent = content
    }

    /// Build the list for the first time. Called on appear; a later appear
    /// (coming back from a topic) keeps the query and filter.
    func start() {
        guard !isStarted else { return }
        isStarted = true
        update()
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
            .onAppear { manager.start() }
    }
}
