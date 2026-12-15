import NeoGlossaCore

/// Everything the Review screen draws. One card at a time: the rail, the card
/// kind, and either its front (prompt and input) or its back (verdict, answer
/// card, grade buttons), plus the Why? sheet when it is open. The typed text
/// itself is view state.
struct ReviewModel: Equatable {
    /// Cards in the session and cards finished so far. The front of card 3 of
    /// 6 has `completed == 2` (the third segment is in progress); its back has
    /// `completed == 3`.
    var total = 0
    var completed = 0
    var kind: Kind = .noun
    var face: Face = .front(Front())
    /// The open Why? sheet; nil when closed.
    var why: Why?

    /// The card-type chip under the rail.
    enum Kind: Equatable {
        case noun, verb, preposition

        var chip: String {
            switch self {
            case .noun: "Noun"
            case .verb: "Verb"
            case .preposition: "Preposition"
            }
        }
    }

    enum Face: Equatable {
        case front(Front)
        case back(Back)
    }

    /// The front of a card is where its next rail segment is in progress.
    var isFront: Bool {
        if case .front = face { true } else { false }
    }

    /// Changes whenever the screen should flip or fade to another face, and
    /// not when only the content of one face changes (typing, listening, a
    /// speech fallback replacing the field).
    var faceKey: String { "\(completed)-\(isFront ? "front" : "back")" }
}

// MARK: - Front

extension ReviewModel {
    /// The front of a card: what is asked, and how it is answered.
    struct Front: Equatable {
        var prompt = ""
        var hint = ""
        /// A preposition is asked in a bigger, single word (56 / 76pt).
        var isPrepPrompt = false
        var input: Input = .typed(Typed())
    }

    enum Input: Equatable {
        /// A field with a mic button, and Submit.
        case typed(Typed)
        /// Speech heard the noun but no article: tap der, die or das.
        case articleTiles(heard: String)
        /// A preposition card: tap Akkusativ, Dativ or Two-way.
        case caseTiles
    }

    /// The typed-answer field's state. The text lives in the view.
    struct Typed: Equatable {
        var placeholder = "Type the answer"
        var isListening = false
        /// A line above the field: the live transcript, or why voice did not
        /// work. The title is 17pt bold, the detail a caption under it.
        var notice: Notice?
        /// Focus the field when the card appears (never in a harness state).
        var focusesField = false
    }

    struct Notice: Equatable {
        var title: String
        var detail: String?
    }
}

// MARK: - Back

extension ReviewModel {
    /// The back of a card: the verdict, the answer, an example and the buttons
    /// that move on.
    struct Back: Equatable {
        var isCorrect = true
        /// "“der Termin”" or "you said “die Termin”".
        var verdictDetail = ""
        var card: Card = .noun(NounCard())
        var example: Example?
        var grades: Grades = .rate([])
    }

    enum Card: Equatable {
        case noun(NounCard)
        case verb(VerbCard)
        case preposition(PrepCard)
    }

    /// The answer on a noun card: the article over its line cue, the noun, the
    /// gender caption and, when a rule matches, the Why? chip.
    struct NounCard: Equatable {
        var gender: Gender = .der
        var noun = ""
        /// What the card asked for when that is not the noun itself: the
        /// English meaning (recognition) or the plural.
        var answerLine: String?
        var hasWhy = false
    }

    /// The answer on a verb card: the infinitive with its separable prefix
    /// marked, the meaning, and the forms table.
    struct VerbCard: Equatable {
        /// "an" in "anrufen"; nil for a verb that is not separable.
        var prefix: String?
        var stem = ""
        var meaning = ""
        var forms: [Form] = []

        var isSeparable: Bool { prefix != nil }
    }

    struct Form: Equatable {
        var label: String
        var value: String
    }

    /// The answer on a preposition card: the word, its case, and the group of
    /// prepositions that take the same case.
    struct PrepCard: Equatable {
        var word = ""
        /// "Dativ", shown as "+ Dativ".
        var caseTitle = ""
        /// "Dative-only".
        var summary = ""
        /// "mit, nach, bei, von, zu, aus, seit".
        var group = ""
    }

    struct Example: Equatable {
        var german: String
        var english: String
    }

    enum Grades: Equatable {
        /// A correct answer: Hard, Good and Easy with their intervals.
        case rate([Grade])
        /// A wrong answer: one Again button ("3 cards from now").
        case again(subline: String)
    }

    struct Grade: Equatable {
        var rating: Rating
        var title: String
        /// "4 D".
        var interval: String
    }
}

// MARK: - Why?

extension ReviewModel {
    /// The rule behind a noun's article, with example and exception chips.
    struct Why: Equatable {
        /// "der Termin".
        var word = ""
        var gender: Gender = .der
        var pattern = ""
        var examples: [WordChip] = []
        var exceptions: [WordChip] = []
        var tip = "Patterns help, but always learn the article together with the word."
    }

    struct WordChip: Equatable {
        var gender: Gender
        var noun: String
    }
}

/// What the Review screen can ask for.
struct ReviewActions {
    /// Leave early (the close button); the summary follows.
    var close: () -> Void = {}
    /// Submit the typed text (the Submit button or the return key).
    var submit: (String) -> Void = { _ in }
    /// The mic button: start or stop listening.
    var toggleMic: () -> Void = {}
    /// One of der / die / das on the spoken-article fallback.
    var tapArticle: (Gender) -> Void = { _ in }
    /// One of Akkusativ / Dativ / Two-way on a preposition card.
    var tapCase: (PrepCase) -> Void = { _ in }
    /// Hard, Good, Easy, or Again: commit the card and move on.
    var rate: (Rating) -> Void = { _ in }
    var openWhy: () -> Void = {}
    var closeWhy: () -> Void = {}

    static var none: ReviewActions { ReviewActions() }
}
