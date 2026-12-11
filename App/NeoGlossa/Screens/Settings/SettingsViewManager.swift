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

    init(store: StudyStore, navigation: Navigation) {
        self.store = store
        self.navigation = navigation
    }

    var model: SettingsModel {
        SettingsModel(dailyMinutes: store.dailyMinutes, newWordsPerDay: store.newWordsPerDay)
    }

    var actions: SettingsActions {
        SettingsActions(
            setMinutes: { [store] in store.dailyMinutes = $0 },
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
    }
}
