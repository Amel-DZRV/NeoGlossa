#if DEBUG
import SwiftUI

/// States for the `grammar` harness keys (list and topic page). Owned by the
/// grammar track.
@MainActor
enum GrammarFixtures {
    static func view(state: String) -> AnyView? {
        switch state {
        case "list":
            return AnyView(GrammarListView(model: listModel(query: "")))
        case "empty":
            return AnyView(GrammarListView(model: listModel(query: "gerund")))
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

    private static func listModel(query: String) -> GrammarListModel {
        GrammarListModel.make(content: .bundled, query: query, filter: .all)
    }
}
#endif
