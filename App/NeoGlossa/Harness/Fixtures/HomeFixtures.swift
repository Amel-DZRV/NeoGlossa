#if DEBUG
import SwiftUI
import NeoGlossaCore

/// States for the `home` harness keys. Owned by the home track.
@MainActor
enum HomeFixtures {
    static func view(state: String) -> AnyView? {
        guard let model = model(state: state) else { return nil }
        return AnyView(HomeView(model: model))
    }

    static func model(state: String) -> HomeModel? {
        switch state {
        case "default":
            // Day 9 of December, 8 days studied, today still to do.
            return HomeModel(
                a1Learned: 238, a1Total: 510, a2Learned: 0, a2Total: 338,
                monthName: "December", dayCount: 31, studiedDays: Set(1...8), today: 9,
                todayStudied: false, streak: 8, isFirstRun: false,
                modes: modes(due: (46, 38, 6, 2), new: (8, 6, 1, 1))
            )
        case "first-run":
            // Nothing answered yet: "Day 1", the tiles show what is new.
            return HomeModel(
                a1Learned: 0, a1Total: 510, a2Learned: 0, a2Total: 338,
                monthName: "December", dayCount: 31, studiedDays: [], today: 9,
                todayStudied: false, streak: 0, isFirstRun: true,
                modes: modes(due: (0, 0, 0, 0), new: (8, 6, 1, 1))
            )
        case "done":
            return HomeModel(
                a1Learned: 238, a1Total: 510, a2Learned: 0, a2Total: 338,
                monthName: "December", dayCount: 31, studiedDays: Set(1...9), today: 9,
                todayStudied: true, streak: 9, isFirstRun: false,
                modes: modes(due: (0, 0, 0, 0), new: (0, 0, 0, 0))
            )
        default:
            return nil
        }
    }

    /// Mixed, nouns, verbs, preps.
    private static func modes(
        due: (Int, Int, Int, Int), new: (Int, Int, Int, Int)
    ) -> [HomeModel.ModeFigures] {
        [
            .init(mode: .mixed, due: due.0, new: new.0),
            .init(mode: .nouns, due: due.1, new: new.1),
            .init(mode: .verbs, due: due.2, new: new.2),
            .init(mode: .preps, due: due.3, new: new.3),
        ]
    }
}
#endif
