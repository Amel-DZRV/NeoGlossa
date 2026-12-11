import SwiftUI
import WidgetKit
import NeoGlossaCore

/// Placeholder widget configuration: systemSmall and systemMedium, both
/// drawn by the shared views in `App/Shared/Widgets`. The widgets track
/// builds the real timeline and design on top of this.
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
    let snapshot: WidgetSnapshot
}

struct StudyProvider: TimelineProvider {
    /// Shown in the gallery and until the app has written a snapshot.
    private static let sample = WidgetSnapshot(
        streakDays: 8, todayDone: false, dueToday: 46, dueTomorrow: 31,
        studiedWeekdays: [true, true, true, true, false, false, false], generatedAt: Date()
    )

    func placeholder(in context: Context) -> StudyEntry {
        StudyEntry(date: Date(), snapshot: Self.sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (StudyEntry) -> Void) {
        completion(StudyEntry(date: Date(), snapshot: WidgetSnapshotStore.read() ?? Self.sample))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StudyEntry>) -> Void) {
        let now = Date()
        let entry = StudyEntry(date: now, snapshot: WidgetSnapshotStore.read() ?? Self.sample)
        // The app reloads timelines after every answer; this refresh is the
        // fallback for a new day with the app closed.
        let tomorrow = Calendar.current.startOfDay(
            for: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now
        )
        completion(Timeline(entries: [entry], policy: .after(tomorrow)))
    }
}

struct StudyWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StudyEntry

    var body: some View {
        Group {
            switch family {
            case .systemMedium: MediumWidgetView(snapshot: entry.snapshot)
            default: SmallWidgetView(snapshot: entry.snapshot)
            }
        }
        .containerBackground(for: .widget) { WidgetStyle.background(entry.snapshot) }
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
    }
}
