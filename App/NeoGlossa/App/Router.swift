import SwiftUI
import Observation
import NeoGlossaCore

/// Every screen the app can show. Adding a screen means adding a case here
/// and a branch in `RootView`; nothing else is shared.
enum Route: Hashable {
    case home
    case settings
    /// Session start, seeded with the mode picked on Home.
    case sessionStart(StudyMode)
    case review
    case summary
    case grammarList
    /// A grammar topic page, by topic id.
    case grammarDetail(topicID: String)
}

/// The navigation stack as plain data. `RootView` draws the top route; each
/// screen draws its own back button and calls the closure its ViewManager
/// was given, so a screen never knows where it came from.
///
/// Why not `NavigationStack`: the design draws every header itself, and the
/// system bar and swipe-back would fight it. An array is also trivial to
/// set to any state.
@Observable
@MainActor
final class Router {
    private(set) var stack: [Route] = [.home]

    var current: Route { stack.last ?? .home }

    func push(_ route: Route) { stack.append(route) }

    /// Back one screen. Home is the root and never pops.
    func pop() {
        if stack.count > 1 { stack.removeLast() }
    }

    /// Swap the top screen, so the one left behind is not reachable by back
    /// (Session start -> Review -> Summary).
    func replaceTop(with route: Route) {
        if stack.isEmpty { stack = [route] } else { stack[stack.count - 1] = route }
    }

    func popToHome() { stack = [.home] }
}
