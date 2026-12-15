import SwiftUI
import WidgetKit
import NeoGlossaCore

/// The study widget: systemSmall and systemMedium, both drawn by the shared
/// views in `App/Shared/Widgets`. Tapping a widget opens the app.
@main
struct NeoGlossaWidgetBundle: WidgetBundle {
    init() {
        // The extension has its own Bundle.main; register the fonts in it.
        FontRegistry.register()
    }

    var body: some Widget {
        StudyWidget()
    }
}

struct StudyEntry: TimelineEntry {
    let date: Date
    let presentation: WidgetPresentation
}

struct StudyProvider: TimelineProvider {
    /// Shown in the gallery and as the placeholder only.
    private static func sample(at date: Date) -> WidgetSnapshot {
        WidgetSnapshot(
            streakDays: 8, todayDone: false, dueToday: 46, dueTomorrow: 31,
            studiedWeekdays: [true, true, true, true, false, false, false], generatedAt: date
        )
    }

    /// What the widget shows until the app has written a snapshot: the risk
    /// face with a 0 streak and 0 cards due, not made-up numbers.
    private static func empty(at date: Date) -> WidgetSnapshot {
        WidgetSnapshot(
            streakDays: 0, todayDone: false, dueToday: 0, dueTomorrow: 0,
            studiedWeekdays: Array(repeating: false, count: 7), generatedAt: date
        )
    }

    private static func snapshot(at date: Date) -> WidgetSnapshot {
        WidgetSnapshotStore.read() ?? empty(at: date)
    }

    func placeholder(in context: Context) -> StudyEntry {
        let now = Date()
        return StudyEntry(date: now, presentation: WidgetPresentation(snapshot: Self.sample(at: now), date: now))
    }

    func getSnapshot(in context: Context, completion: @escaping (StudyEntry) -> Void) {
        let now = Date()
        let snapshot = context.isPreview ? Self.sample(at: now) : Self.snapshot(at: now)
        completion(StudyEntry(date: now, presentation: WidgetPresentation(snapshot: snapshot, date: now)))
    }

    /// One entry now, one at every whole hour until local midnight while
    /// today is not studied (so "N h left" counts down), and one at midnight
    /// itself so the day rolls over even if the reload comes late. The app
    /// reloads the timeline after every answer; the reload at midnight is the
    /// fallback for a new day with the app closed.
    func getTimeline(in context: Context, completion: @escaping (Timeline<StudyEntry>) -> Void) {
        let now = Date()
        let calendar = Calendar.current
        let snapshot = Self.snapshot(at: now)
        let first = WidgetPresentation(snapshot: snapshot, date: now, calendar: calendar)
        var entries = [StudyEntry(date: now, presentation: first)]
        guard let midnight = WidgetPresentation.midnight(after: now, calendar: calendar) else {
            completion(Timeline(entries: entries, policy: .atEnd))
            return
        }
        if !first.todayDone {
            for hour in stride(from: first.hoursLeft - 1, through: 1, by: -1) {
                let date = midnight.addingTimeInterval(-Double(hour) * 3600)
                guard date > now else { continue }
                entries.append(StudyEntry(
                    date: date, presentation: WidgetPresentation(snapshot: snapshot, date: date, calendar: calendar)
                ))
            }
        }
        entries.append(StudyEntry(
            date: midnight, presentation: WidgetPresentation(snapshot: snapshot, date: midnight, calendar: calendar)
        ))
        completion(Timeline(entries: entries, policy: .after(midnight)))
    }
}

struct StudyWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StudyEntry

    var body: some View {
        Group {
            switch family {
            case .systemMedium: MediumWidgetView(presentation: entry.presentation)
            default: SmallWidgetView(presentation: entry.presentation)
            }
        }
        .containerBackground(for: .widget) { WidgetStyle.background(entry.presentation) }
    }
}

struct StudyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NeoGlossaStudy", provider: StudyProvider()) { entry in
            StudyWidgetView(entry: entry)
        }
        .configurationDisplayName("NeoGlossa")
        .description("Your streak and what is due today.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
