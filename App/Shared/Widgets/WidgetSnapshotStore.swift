import Foundation
import WidgetKit
import NeoGlossaCore

/// The hand-off between the app and its widgets: the app writes the latest
/// `WidgetSnapshot` as JSON into the App Group container, the widget reads
/// it. Compiled into both targets.
enum WidgetSnapshotStore {
    static let appGroup = "group.com.amelior.neoglossa"
    static let fileName = "widget-snapshot.json"

    private static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appendingPathComponent(fileName)
    }

    /// Write the snapshot and ask WidgetKit to redraw. Silent when the App
    /// Group is unavailable (an unsigned build): the widget then shows its
    /// placeholder instead of the app failing.
    static func write(_ snapshot: WidgetSnapshot) {
        guard let url = fileURL, let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: url, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func read() -> WidgetSnapshot? {
        guard let url = fileURL, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
