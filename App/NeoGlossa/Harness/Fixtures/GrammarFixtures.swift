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
            return AnyView(GrammarDetailView(model: detailModel(topicID: "modal-verbs")))
        case "detail-placeholder":
            return AnyView(GrammarDetailView(model: detailModel(topicID: "negation")))
        default: return nil
        }
    }

    private static func detailModel(topicID: String) -> GrammarDetailModel {
        GrammarDetailModel.make(content: .bundled, topicID: topicID)
    }

    private static func listModel(query: String) -> GrammarListModel {
        GrammarListModel.make(content: .bundled, query: query, filter: .all)
    }
}
#endif
