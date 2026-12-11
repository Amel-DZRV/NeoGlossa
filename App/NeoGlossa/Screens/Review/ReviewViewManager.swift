import SwiftUI
import Observation

@Observable
@MainActor
final class ReviewViewManager {
    /// Where Review can go. Wired once, in `RootView`.
    struct Navigation {
        /// The last card was answered, or the user closed the session.
        var finish: () -> Void = {}
    }

    private let store: StudyStore
    private let navigation: Navigation

    init(store: StudyStore, navigation: Navigation) {
        self.store = store
        self.navigation = navigation
    }

    var model: ReviewModel {
        ReviewModel(total: store.queue.count, completed: store.position, inProgress: true)
    }

    var actions: ReviewActions {
        ReviewActions(close: { [self] in
            store.endSession()
            navigation.finish()
        })
    }

    /// The last card was answered.
    func finish() { navigation.finish() }
}

/// Owns the ViewManager for as long as Review is on screen.
struct ReviewScreen: View {
    private let store: StudyStore
    @State private var manager: ReviewViewManager

    init(store: StudyStore, navigation: ReviewViewManager.Navigation) {
        self.store = store
        _manager = State(initialValue: ReviewViewManager(store: store, navigation: navigation))
    }

    var body: some View {
        // The current implementation still reads the store directly. The
        // review track replaces it with `ReviewView(model:actions:)`.
        ReviewLegacyView(store: store, onFinished: manager.finish)
    }
}
