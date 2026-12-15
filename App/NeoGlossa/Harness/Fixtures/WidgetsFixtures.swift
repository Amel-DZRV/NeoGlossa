#if DEBUG
import SwiftUI
import NeoGlossaCore

/// States for the `widgets` harness keys. Owned by the widgets track.
///
/// Returns the bare widget view; the harness frames it at 170x170 (small) or
/// 364x170 (medium).
@MainActor
enum WidgetsFixtures {
    /// Harness.now is Wednesday 9 December: Monday and Tuesday studied, today
    /// not yet. The board's "6 h left" replaces the hours derived from the
    /// fixed 09:41 clock.
    private static let risk = presentation(
        WidgetSnapshot(
            streakDays: 8, todayDone: false, dueToday: 46, dueTomorrow: 31,
            studiedWeekdays: [true, true, false, false, false, false, false],
            generatedAt: Harness.now
        )
    )
    /// Same day once today is studied.
    private static let done = presentation(
        WidgetSnapshot(
            streakDays: 9, todayDone: true, dueToday: 0, dueTomorrow: 38,
            studiedWeekdays: [true, true, true, false, false, false, false],
            generatedAt: Harness.now
        )
    )

    private static func presentation(_ snapshot: WidgetSnapshot) -> WidgetPresentation {
        var presentation = WidgetPresentation(snapshot: snapshot, date: Harness.now)
        presentation.hoursLeft = 6
        return presentation
    }

    static func view(state: String) -> AnyView? {
        switch state {
        case "small-risk": return AnyView(SmallWidgetView(presentation: risk))
        case "small-done": return AnyView(SmallWidgetView(presentation: done))
        case "medium-risk": return AnyView(MediumWidgetView(presentation: risk))
        case "medium-done": return AnyView(MediumWidgetView(presentation: done))
        default: return nil
        }
    }
}
#endif
