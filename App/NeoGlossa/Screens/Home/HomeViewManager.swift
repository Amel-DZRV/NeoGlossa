import SwiftUI
import Observation
import NeoGlossaCore

/// Builds `HomeModel` from the store and turns taps into navigation.
@Observable
@MainActor
final class HomeViewManager {
    /// Where Home can go. Wired once, in `RootView`.
    struct Navigation {
        var start: () -> Void = {}
        var openSettings: () -> Void = {}
        var openGrammar: () -> Void = {}
    }

    private let store: StudyStore
    private let navigation: Navigation
    /// The picked mode. Held here so a re-built model keeps it.
    private var selectedMode: StudyMode = .mixed

    init(store: StudyStore, navigation: Navigation) {
        self.store = store
        self.navigation = navigation
    }

    var model: HomeModel {
        let stats = store.homeStats()
        let counts = store.modeCounts()
        return HomeModel(
            a1Learned: stats.a1.learned, a1Total: stats.a1.total,
            a2Learned: stats.a2.learned, a2Total: stats.a2.total,
            monthName: stats.month.name, dayCount: stats.month.dayCount,
            studiedDays: stats.month.studiedDays, today: stats.month.today,
            todayStudied: stats.month.todayStudied,
            streak: stats.streak, isFirstRun: stats.isFirstRun,
            modes: StudyMode.allCases.map { mode in
                .init(mode: mode, due: counts[mode]?.due ?? 0, new: counts[mode]?.new ?? 0)
            },
            selectedMode: selectedMode
        )
    }

    var actions: HomeActions {
        HomeActions(
            start: navigation.start,
            selectMode: { [weak self] in self?.selectedMode = $0 },
            openSettings: navigation.openSettings,
            openGrammar: navigation.openGrammar
        )
    }
}

/// Owns the ViewManager for as long as Home is on screen.
struct HomeScreen: View {
    @State private var manager: HomeViewManager

    init(store: StudyStore, navigation: HomeViewManager.Navigation) {
        _manager = State(initialValue: HomeViewManager(store: store, navigation: navigation))
    }

    var body: some View {
        HomeView(model: manager.model, actions: manager.actions)
    }
}
