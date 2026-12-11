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
    /// "8 day streak"; on the first run the streak has not started: "Day 1".
    var streakText: String { isFirstRun ? "Day 1" : "\(streak) day streak" }

    /// The tiles count what is new on the first run, what is due after.
    var tileUnit: String { isFirstRun ? "new" : "due" }

    /// New cards a first session would introduce: the Mixed figure.
    var firstSessionNewWords: Int { modes.first { $0.mode == .mixed }?.new ?? 0 }

    /// The pill beside "Study": only on the first run and once today is done.
    var studyChip: String? {
        if isFirstRun { return "Day 1 · \(firstSessionNewWords) new words" }
        if todayStudied { return "All done for today" }
        return nil
    }

    /// Start becomes "Study ahead" when nothing is left to review today.
    var startTitle: String {
        if isFirstRun { return "Start your first session" }
        return todayStudied ? "Study ahead" : "Start"
    }

    /// VoiceOver text for the star calendar, which is one image to it.
    var calendarLabel: String {
        let days = studiedDays.count
        if todayStudied { return "\(monthName): \(days) \(days == 1 ? "day" : "days") studied, done for today" }
        if days == 0 { return "\(monthName): no days studied yet, today not started" }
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
