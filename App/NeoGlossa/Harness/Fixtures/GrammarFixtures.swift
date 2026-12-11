#if DEBUG
import SwiftUI

/// States for the `grammar` harness keys (list and topic page). Owned by the
/// grammar track.
@MainActor
enum GrammarFixtures {
    static func view(state: String) -> AnyView? {
        switch state {
        case "list":
            return AnyView(GrammarListView(model: GrammarListModel(topics: [
                .init(id: "akkusativ", title: "Akkusativ"),
                .init(id: "dativ", title: "Dativ"),
                .init(id: "perfekt", title: "Perfekt"),
            ])))
        case "empty":
            return AnyView(GrammarListView(model: GrammarListModel(topics: [])))
        case "detail":
            return AnyView(GrammarDetailView(model: GrammarDetailModel(
                topicID: "akkusativ", title: "Akkusativ"
            )))
        case "detail-placeholder":
            return AnyView(GrammarDetailView(model: GrammarDetailModel(
                topicID: "placeholder", title: "Placeholder topic"
            )))
        default: return nil
        }
    }
}
#endif
