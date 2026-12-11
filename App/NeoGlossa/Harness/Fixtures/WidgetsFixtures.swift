#if DEBUG
import SwiftUI
import NeoGlossaCore

/// States for the `widgets` harness keys. Owned by the widgets track.
///
/// Return the bare widget view: the harness frames it at the family's exact
/// size (small 170x170, medium 364x170) with the Home Screen corner radius.
@MainActor
enum WidgetsFixtures {
    /// Wednesday 9 December: Monday and Tuesday studied, today not yet.
    private static let risk = WidgetSnapshot(
        streakDays: 8, todayDone: false, dueToday: 46, dueTomorrow: 31,
        studiedWeekdays: [true, true, false, false, false, false, false],
        generatedAt: Harness.now
    )
    /// Same day once today is studied.
    private static let done = WidgetSnapshot(
        streakDays: 9, todayDone: true, dueToday: 0, dueTomorrow: 38,
        studiedWeekdays: [true, true, true, false, false, false, false],
        generatedAt: Harness.now
    )

    static func view(state: String) -> AnyView? {
        switch state {
        case "small-risk": return AnyView(SmallWidgetView(snapshot: risk))
        case "small-done": return AnyView(SmallWidgetView(snapshot: done))
        case "medium-risk": return AnyView(MediumWidgetView(snapshot: risk))
        case "medium-done": return AnyView(MediumWidgetView(snapshot: done))
        default: return nil
        }
    }
}
#endif
