#if DEBUG
import SwiftUI

/// States for the `settings` harness keys. Owned by the settings track.
@MainActor
enum SettingsFixtures {
    static func view(state: String) -> AnyView? {
        switch state {
        case "default":
            return AnyView(SettingsView(model: SettingsModel(dailyMinutes: 45, newWordsPerDay: 8)))
        default: return nil
        }
    }
}
#endif
