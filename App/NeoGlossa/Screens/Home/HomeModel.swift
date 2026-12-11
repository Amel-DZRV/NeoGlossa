import NeoGlossaCore

/// Everything the Home screen draws, as plain values. The harness builds one
/// of these directly; the ViewManager builds one from the store.
struct HomeModel: Equatable {
    /// Words learned out of words in the deck, per level.
    var a1Learned = 0, a1Total = 0
    var a2Learned = 0, a2Total = 0

    /// The month calendar: "December", its length, the days studied and
    /// today's number.
    var monthName = ""
    var dayCount = 30
    var studiedDays: Set<Int> = []
    var today = 1
    var todayStudied = false

    var streak = 0
    var isFirstRun = false

    /// Per mode: reviews due and new cards that would be introduced today.
    var modes: [ModeFigures] = []

    struct ModeFigures: Equatable {
        var mode: StudyMode
        var due: Int
        var new: Int
    }
}

/// What the Home screen can ask for.
struct HomeActions {
    var start: () -> Void = {}
    var openSettings: () -> Void = {}
    var openGrammar: () -> Void = {}

    static var none: HomeActions { HomeActions() }
}
