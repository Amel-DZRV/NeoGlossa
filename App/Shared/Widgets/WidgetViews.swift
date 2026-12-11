import SwiftUI
import NeoGlossaCore

/// The widget faces, compiled into both the app (so the harness can render
/// them at exact size) and the widget extension. They draw only from a
/// `WidgetSnapshot` and the design-system tokens: no store, no clock.
///
/// Placeholders: the widgets track draws the real design here.

/// Sizes the Home Screen gives the two families, in points. The harness
/// renders at these.
enum WidgetMetrics {
    static let small = CGSize(width: 170, height: 170)
    static let medium = CGSize(width: 364, height: 170)
    static let cornerRadius: CGFloat = 22
}

enum WidgetStyle {
    /// Green while today is not studied yet, white once it is.
    static func background(_ snapshot: WidgetSnapshot) -> Color {
        snapshot.todayDone ? Theme.surface : Theme.primary
    }

    static func foreground(_ snapshot: WidgetSnapshot) -> Color {
        snapshot.todayDone ? Theme.ink : Theme.onPrimary
    }
}

struct SmallWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(snapshot.streakDays)")
                .typeStyle(TypeScale.figure, color: WidgetStyle.foreground(snapshot))
            Text("day streak")
                .typeStyle(TypeScale.caption, color: WidgetStyle.foreground(snapshot))
            Spacer(minLength: 0)
            Text("\(snapshot.dueToday) due")
                .typeStyle(TypeScale.label, color: WidgetStyle.foreground(snapshot))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(16)
        .background(WidgetStyle.background(snapshot))
    }
}

struct MediumWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(snapshot.streakDays)")
                    .typeStyle(TypeScale.figure, color: WidgetStyle.foreground(snapshot))
                Text("day streak")
                    .typeStyle(TypeScale.caption, color: WidgetStyle.foreground(snapshot))
                Spacer(minLength: 0)
                Text("\(snapshot.dueToday) due today · \(snapshot.dueTomorrow) tomorrow")
                    .typeStyle(TypeScale.label, color: WidgetStyle.foreground(snapshot))
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(16)
        .background(WidgetStyle.background(snapshot))
    }
}
