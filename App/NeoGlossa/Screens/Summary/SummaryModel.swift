/// Everything the Summary screen draws.
struct SummaryModel: Equatable {
    var headline = ""
    var subline = ""
    var misses: [Miss] = []

    struct Miss: Equatable, Identifiable {
        var id: Int
        var prompt: String
        var article: String?
        var word: String
        var givenLine: String
    }
}

/// What the Summary screen can ask for.
struct SummaryActions {
    /// The misses as markdown, to the pasteboard.
    var copyList: () -> Void = {}
    var backToHome: () -> Void = {}

    static var none: SummaryActions { SummaryActions() }
}
