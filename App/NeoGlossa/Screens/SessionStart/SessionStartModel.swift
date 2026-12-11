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
}

/// What the Session start screen can ask for.
struct SessionStartActions {
    var selectMode: (StudyMode) -> Void = { _ in }
    var begin: () -> Void = {}
    var back: () -> Void = {}

    static var none: SessionStartActions { SessionStartActions() }
}
