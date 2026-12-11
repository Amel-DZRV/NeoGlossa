/// Everything the Grammar list draws. Empty for now; the grammar track
/// fills it (topics by level, search, filter).
struct GrammarListModel: Equatable {
    var topics: [Topic] = []

    struct Topic: Equatable, Identifiable {
        var id: String
        var title: String
    }
}

/// What the Grammar list can ask for.
struct GrammarListActions {
    var openTopic: (_ topicID: String) -> Void = { _ in }
    var back: () -> Void = {}

    static var none: GrammarListActions { GrammarListActions() }
}
