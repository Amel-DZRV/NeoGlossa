import SwiftUI
import Observation
import NeoGlossaCore

/// Builds `HomeModel` from the store and turns taps into navigation.
@Observable
@MainActor
final class HomeViewManager {
    /// Where Home can go. Wired once, in `RootView`.
    struct Navigation {
        /// Called with the mode picked on Home, so Session start opens on it.
        var start: (StudyMode) -> Void = { _ in }
        var openSettings: () -> Void = {}
        var openGrammar: () -> Void = {}
    }

    private let store: StudyStore
    private let navigation: Navigation
    private let now: () -> Date

    /// What Home draws. Held, not computed: building it reads the whole card
    /// table several times, which `body` must not do on every redraw. It is
    /// rebuilt by `refresh()` when Home appears and after an action.
    private(set) var model = HomeModel()

    init(store: StudyStore, navigation: Navigation, now: @escaping () -> Date = { Date() }) {
        self.store = store
        self.navigation = navigation
        self.now = now
    }

    /// Re-read the store. Call on appear, when the app returns to the
    /// foreground (a new day may have begun) and after an action.
    func refresh() {
        let date = now()
        let stats = store.homeStats(now: date)
        let counts = store.modeCounts(now: date)
        model = HomeModel(
            a1Learned: stats.a1.learned, a1Total: stats.a1.total,
            a2Learned: stats.a2.learned, a2Total: stats.a2.total,
            monthName: stats.month.name, dayCount: stats.month.dayCount,
            studiedDays: stats.month.studiedDays, today: stats.month.today,
            todayStudied: stats.month.todayStudied,
            streak: stats.streak, isFirstRun: stats.isFirstRun,
            modes: StudyMode.allCases.map { mode in
                .init(mode: mode, due: counts[mode]?.due ?? 0, new: counts[mode]?.new ?? 0)
            },
            selectedMode: model.selectedMode
        )
    }

    /// The picked mode lives in the model, so a refresh keeps it. Picking
    /// changes no figure, so this does not re-read the store.
    private func select(_ mode: StudyMode) {
        model.selectedMode = mode
    }

    var actions: HomeActions {
        HomeActions(
            start: { [weak self] in
                guard let self else { return }
                navigation.start(model.selectedMode)
            },
            selectMode: { [weak self] in self?.select($0) },
            openSettings: navigation.openSettings,
            openGrammar: navigation.openGrammar
        )
    }
}

/// Owns the ViewManager for as long as Home is on screen.
struct HomeScreen: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var manager: HomeViewManager

    init(store: StudyStore, navigation: HomeViewManager.Navigation) {
        _manager = State(initialValue: HomeViewManager(store: store, navigation: navigation))
    }

    var body: some View {
        HomeView(model: manager.model, actions: manager.actions)
            .onAppear { manager.refresh() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { manager.refresh() }
            }
    }
}
