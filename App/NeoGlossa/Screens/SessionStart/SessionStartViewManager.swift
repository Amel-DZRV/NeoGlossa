import SwiftUI
import Observation
import NeoGlossaCore

@Observable
@MainActor
final class SessionStartViewManager {
    /// Where Session start can go. Wired once, in `RootView`.
    struct Navigation {
        /// Called after the session is built; `isEmpty` when there is
        /// nothing to study (the caller then goes straight to the summary).
        var begin: (_ isEmpty: Bool) -> Void = { _ in }
        var back: () -> Void = {}
    }

    private let store: StudyStore
    private let navigation: Navigation
    private var mode: StudyMode = .mixed

    init(store: StudyStore, navigation: Navigation) {
        self.store = store
        self.navigation = navigation
    }

    var model: SessionStartModel {
        let plan = store.sessionPlan(for: mode)
        return SessionStartModel(
            mode: mode, total: plan.total, newCount: plan.newCount, dueCount: plan.dueCount,
            nouns: plan.nouns, verbs: plan.verbs, prepositions: plan.prepositions,
            estimatedMinutes: plan.estimatedMinutes, isStudyAhead: plan.isStudyAhead
        )
    }

    var actions: SessionStartActions {
        SessionStartActions(
            selectMode: { [self] in mode = $0 },
            begin: { [self] in
                store.startSession(mode: mode)
                navigation.begin(store.queue.isEmpty)
            },
            back: navigation.back
        )
    }
}

/// Owns the ViewManager for as long as Session start is on screen.
struct SessionStartScreen: View {
    @State private var manager: SessionStartViewManager

    init(store: StudyStore, navigation: SessionStartViewManager.Navigation) {
        _manager = State(initialValue: SessionStartViewManager(store: store, navigation: navigation))
    }

    var body: some View {
        SessionStartView(model: manager.model, actions: manager.actions)
    }
}
