#if DEBUG
import SwiftUI
import NeoGlossaCore

/// States for the `home` harness keys. Owned by the home track.
enum HomeFixtures {
    static func view(state: String) -> AnyView? {
        switch state {
        case "default": return AnyView(HomeView(model: HomeModel()))
        default: return nil
        }
    }
}
#endif
