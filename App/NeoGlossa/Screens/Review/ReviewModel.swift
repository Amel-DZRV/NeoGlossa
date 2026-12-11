/// Everything the Review screen draws. Minimal for now: the review track
/// grows it to the card faces, the Why? sheet and the answer states.
struct ReviewModel: Equatable {
    /// Cards in the session and cards finished so far.
    var total = 0
    var completed = 0
    /// True on a card's front, where the next rail segment is the one in
    /// progress; false once the answer is showing.
    var inProgress = true
}

/// What the Review screen can ask for.
struct ReviewActions {
    /// Leave early (the close button); the summary follows.
    var close: () -> Void = {}

    static var none: ReviewActions { ReviewActions() }
}
