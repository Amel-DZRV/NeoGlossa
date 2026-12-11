/// Everything a Grammar topic page draws. Minimal for now; the grammar
/// track fills it (title, level, sections, examples).
struct GrammarDetailModel: Equatable {
    var topicID = ""
    var title = ""
}

/// What a Grammar topic page can ask for.
struct GrammarDetailActions {
    var back: () -> Void = {}

    static var none: GrammarDetailActions { GrammarDetailActions() }
}
