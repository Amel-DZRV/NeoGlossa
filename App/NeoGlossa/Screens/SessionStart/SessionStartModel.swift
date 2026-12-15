import NeoGlossaCore

/// Everything the Session start screen draws.
struct SessionStartModel: Equatable {
    var mode: StudyMode = .mixed
    var total = 0
    var newCount = 0
    var dueCount = 0
    var nouns = 0
    var verbs = 0
    var prepositions = 0
    var estimatedMinutes = 0
    /// Nothing is due, so Begin studies ahead.
    var isStudyAhead = false

    /// The chip above the count. Only Mixed is drawn on the board; the others
    /// follow the Home tiles' sublines.
    var modeLabel: String {
        switch mode {
        case .mixed: "Mixed · random order"
        case .nouns: "Nouns"
        case .verbs: "Verbs · irregular only"
        case .preps: "Prepositions · which case"
        }
    }
}

/// What the Session start screen can ask for.
struct SessionStartActions {
    var selectMode: (StudyMode) -> Void = { _ in }
    var begin: () -> Void = {}
    var back: () -> Void = {}

    static var none: SessionStartActions { SessionStartActions() }
}
