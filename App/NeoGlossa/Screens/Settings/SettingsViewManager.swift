import SwiftUI
import Observation

@Observable
@MainActor
final class SettingsViewManager {
    /// Where Settings can go. Wired once, in `RootView`.
    struct Navigation {
        var done: () -> Void = {}
    }

    private let store: StudyStore
    private let navigation: Navigation

    /// Read from the store on appear and after each change, never per redraw.
    private(set) var model = SettingsModel()

    init(store: StudyStore, navigation: Navigation) {
        self.store = store
        self.navigation = navigation
    }

    /// Read the stored settings. Called on appear, not from `init` (RootView
    /// builds the manager on every evaluation).
    func refresh() {
        model = Self.read(store)
    }

    private static func read(_ store: StudyStore) -> SettingsModel {
        SettingsModel(dailyMinutes: store.dailyMinutes, newWordsPerDay: store.newWordsPerDay)
    }

    var actions: SettingsActions {
        SettingsActions(
            setMinutes: { [weak self] minutes in
                guard let self else { return }
                store.dailyMinutes = minutes
                model = Self.read(store)
            },
            done: navigation.done
        )
    }
}

/// Owns the ViewManager for as long as Settings is on screen.
struct SettingsScreen: View {
    @State private var manager: SettingsViewManager

    init(store: StudyStore, navigation: SettingsViewManager.Navigation) {
        _manager = State(initialValue: SettingsViewManager(store: store, navigation: navigation))
    }

    var body: some View {
        SettingsView(model: manager.model, actions: manager.actions)
            .onAppear { manager.refresh() }
    }
}
