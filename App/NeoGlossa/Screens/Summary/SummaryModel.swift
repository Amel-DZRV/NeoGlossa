/// Everything the Summary screen draws.
struct SummaryModel: Equatable {
    /// "3 words missed", "Nothing missed".
    var headline = ""
    /// "12 cards seen".
    var subline = ""
    /// The user closed the session before answering a single card. Distinct
    /// from "nothing due", which is an empty plan.
    var quitEarly = false
    /// No misses: the clean layout (check, headline, subline, Back to home).
    var misses: [Miss] = []

    struct Miss: Equatable, Identifiable {
        var id: Int
        /// The English side, small above the word ("appointment").
        var prompt: String
        /// The article tile, only for a noun-production miss. Nil for a verb,
        /// preposition, recognition or plural miss, whose row shows `iconName`
        /// in place of the tile.
        var article: String?
        var iconName = Icon.verbs
        var word: String
        /// "you said “die Termin”".
        var givenLine: String
        /// Right on the second pass: draws the green pill.
        var correctedLater = false
    }
}

/// What the Summary screen can ask for.
struct SummaryActions {
    /// The misses as markdown, to the pasteboard.
    var copyList: () -> Void = {}
    var backToHome: () -> Void = {}

    static var none: SummaryActions { SummaryActions() }
}
