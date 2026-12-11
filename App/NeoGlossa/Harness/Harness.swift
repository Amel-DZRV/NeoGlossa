#if DEBUG
import SwiftUI
import UIKit

/// The state harness: launch with `-harness <key>` and the app skips the
/// store and draws one screen state, full screen, from a fixture. It exists
/// so a state can be captured (design review, screenshot diffs) without a
/// database, a clock or a network.
///
/// A key is `<screen>--<state>`, optionally ending in `-ipad` (the device
/// decides the layout, so the suffix is dropped). The registry below picks
/// the screen's fixtures by prefix and hands them the state; each screen
/// track adds states in its own `<Screen>Fixtures` file, so this file does
/// not change after the shell. Keys are listed in the track packet:
/// home--default, review--noun-front, widgets--small-risk, ...
///
/// Rules for fixtures: no timers, no animation, no focused text field, and
/// time comes from `Harness.now`.
enum Harness {

    /// The launch argument's value, or nil for a normal launch.
    static var key: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let flag = args.firstIndex(of: "-harness"), flag + 1 < args.count else { return nil }
        return args[flag + 1]
    }

    /// The frozen "now": 2026-12-09 09:41 local. Pass this into every
    /// fixture that needs a date.
    static let now: Date = {
        var parts = DateComponents()
        parts.year = 2026; parts.month = 12; parts.day = 9; parts.hour = 9; parts.minute = 41
        return Calendar.current.date(from: parts) ?? Date(timeIntervalSince1970: 1_796_809_260)
    }()

    /// The key without a `-ipad` suffix.
    static func normalised(_ key: String) -> String {
        key.hasSuffix("-ipad") ? String(key.dropLast("-ipad".count)) : key
    }

    /// The view for a key, or nil when no fixture claims it.
    @MainActor static func view(for rawKey: String) -> AnyView? {
        let key = normalised(rawKey)
        if key == "component-sheet" { return AnyView(ComponentSheet()) }

        let parts = key.components(separatedBy: "--")
        guard parts.count == 2 else { return nil }
        let (screen, state) = (parts[0], parts[1])

        switch screen {
        case "home": return HomeFixtures.view(state: state)
        case "settings": return SettingsFixtures.view(state: state)
        case "session-start": return SessionStartFixtures.view(state: state)
        case "review": return ReviewFixtures.view(state: state)
        case "summary": return SummaryFixtures.view(state: state)
        case "grammar": return GrammarFixtures.view(state: state)
        case "widgets": return widget(state: state)
        default: return nil
        }
    }

    /// A widget at its exact Home Screen size, centred on a neutral ground.
    @MainActor private static func widget(state: String) -> AnyView? {
        guard let content = WidgetsFixtures.view(state: state) else { return nil }
        let size = state.hasPrefix("medium") ? WidgetMetrics.medium : WidgetMetrics.small
        return AnyView(
            ZStack {
                Color(hex: 0xD9D9DE).ignoresSafeArea()
                content
                    .frame(width: size.width, height: size.height)
                    .clipShape(RoundedRectangle(cornerRadius: WidgetMetrics.cornerRadius))
            }
        )
    }
}

/// Root of a harness launch.
struct HarnessRootView: View {
    let key: String

    init(key: String) {
        self.key = key
        // Nothing in a harness state may move on its own.
        UIView.setAnimationsEnabled(false)
    }

    var body: some View {
        Group {
            if let content = Harness.view(for: key) {
                content
            } else {
                ZStack {
                    Color.red.ignoresSafeArea()
                    Text("UNKNOWN HARNESS KEY \(key)")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding(24)
                }
            }
        }
        .transaction { $0.animation = nil }
    }
}
#endif
