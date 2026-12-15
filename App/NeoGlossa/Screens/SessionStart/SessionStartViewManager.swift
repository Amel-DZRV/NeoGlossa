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
    private var mode: StudyMode
    /// Begin builds the session once; a second tap before the screen is
    /// replaced must not call `startSession` again.
    private var isBeginning = false
    /// Built by `refresh()` on appear and after a mode change, never per `body`
    /// evaluation (one `sessionPlan` fetch each time).
    private(set) var model: SessionStartModel

    /// `mode` is the one picked on Home; it is the selection until changed here.
    init(store: StudyStore, mode: StudyMode = .mixed, navigation: Navigation) {
        self.store = store
        self.mode = mode
        self.model = SessionStartModel(mode: mode)
        self.navigation = navigation
    }

    /// Rebuild the model from the store's plan for the current mode.
    func refresh() {
        let plan = store.sessionPlan(for: mode)
        model = SessionStartModel(
            mode: mode, total: plan.total, newCount: plan.newCount, dueCount: plan.dueCount,
            nouns: plan.nouns, verbs: plan.verbs, prepositions: plan.prepositions,
            estimatedMinutes: plan.estimatedMinutes, isStudyAhead: plan.isStudyAhead
        )
    }

    var actions: SessionStartActions {
        SessionStartActions(
            selectMode: { [self] in
                mode = $0
                refresh()
            },
            begin: { [self] in
                guard !isBeginning else { return }
                isBeginning = true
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

    init(store: StudyStore, mode: StudyMode = .mixed, navigation: SessionStartViewManager.Navigation) {
        _manager = State(initialValue: SessionStartViewManager(store: store, mode: mode, navigation: navigation))
    }

    var body: some View {
        SessionStartView(model: manager.model, actions: manager.actions)
            .onAppear { manager.refresh() }
    }
}
