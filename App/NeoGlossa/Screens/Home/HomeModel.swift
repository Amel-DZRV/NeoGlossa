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

    /// The mode Start will study. Single-select; Mixed until the user picks.
    var selectedMode: StudyMode = .mixed

    struct ModeFigures: Equatable {
        var mode: StudyMode
        var due: Int
        var new: Int
    }
}

extension HomeModel {
    /// "8 day streak".
    var streakText: String { "\(streak) day streak" }

    /// The unit beside a tile's count.
    var tileUnit: String { "due" }

    /// The pill beside "Study"; none on an ordinary day.
    var studyChip: String? { nil }

    /// The Start button's label.
    var startTitle: String { "Start" }

    /// VoiceOver text for the star calendar, which is one image to it.
    var calendarLabel: String {
        let days = studiedDays.count
        return "\(monthName): \(days) \(days == 1 ? "day" : "days") studied, today not started yet"
    }
}

/// What the Home screen can ask for.
struct HomeActions {
    var start: () -> Void = {}
    var selectMode: (StudyMode) -> Void = { _ in }
    var openSettings: () -> Void = {}
    var openGrammar: () -> Void = {}

    static var none: HomeActions { HomeActions() }
}
