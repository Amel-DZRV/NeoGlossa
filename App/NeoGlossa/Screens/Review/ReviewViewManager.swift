import SwiftUI
import Observation
import NeoGlossaCore

/// Builds `ReviewModel` from the store, one card at a time, and turns taps
/// into grading, voice input and navigation. The model is stored and rebuilt
/// after each action, never recomputed per redraw.
@Observable
@MainActor
final class ReviewViewManager {
    /// Where Review can go. Wired once, in `RootView`.
    struct Navigation {
        /// The last card was answered, or the user closed the session.
        var finish: () -> Void = {}
    }

    private(set) var model = ReviewModel()
    private(set) var actions = ReviewActions.none

    private let store: StudyStore
    private let navigation: Navigation

    // The card in hand. None of this is drawn directly; `rebuild()` turns it
    // into the model.
    @ObservationIgnored private var result: GradeResult?
    @ObservationIgnored private var back: ReviewModel.Back?
    @ObservationIgnored private var why: ReviewModel.Why?
    @ObservationIgnored private var isWhyOpen = false
    @ObservationIgnored private var shownAt = Date()
    /// Counts the cards shown, so work that was started for one card (the
    /// mic permission prompt) can tell the card has since changed.
    @ObservationIgnored private var cardToken = 0
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var isClosed = false
    /// The card whose mic start is awaiting authorisation; blocks a second start.
    @ObservationIgnored private var micStartToken: Int?

    // Voice input. The recogniser is made on the first tap of the mic, so a
    // screen that is built and dropped never opens an audio engine.
    @ObservationIgnored private lazy var speech = SpeechRecognizer()
    @ObservationIgnored private var voiceStarted = false
    @ObservationIgnored private var voiceNotice: ReviewModel.Notice?
    @ObservationIgnored private var heardWithoutArticle: String?

    init(store: StudyStore, navigation: Navigation) {
        self.store = store
        self.navigation = navigation
        actions = ReviewActions(
            close: { [weak self] in self?.close() },
            submit: { [weak self] in self?.submit($0) },
            toggleMic: { [weak self] in self?.toggleMic() },
            tapArticle: { [weak self] in self?.tapArticle($0) },
            tapCase: { [weak self] in self?.tapCase($0) },
            rate: { [weak self] in self?.rate($0) },
            openWhy: { [weak self] in self?.setWhy(open: true) },
            closeWhy: { [weak self] in self?.setWhy(open: false) }
        )
    }

    /// Show the first card. Called when the screen appears, not from `init`
    /// (RootView builds the manager on every evaluation); later calls do nothing.
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        beginCard()
    }

    // MARK: - Flow

    /// Start the card at the head of the queue: its front, nothing typed.
    private func beginCard() {
        cardToken += 1
        resetVoice()
        result = nil
        back = nil
        why = nil
        isWhyOpen = false
        shownAt = Date()
        rebuild()
    }

    private func submit(_ text: String) {
        guard result == nil else { return }
        // The dictionary form on a Perfekt card means the question was
        // misread, not that the verb is unknown: ask again without grading.
        if store.currentRecord?.type == .verbPartizip,
           let lemma = store.currentLexeme?.lemma,
           Grader().normalise(text).lowercased() == lemma.lowercased() {
            voiceNotice = .init(
                title: "That’s the infinitive",
                detail: "Answer with the Perfekt: hat or ist + participle."
            )
            rebuild()
            return
        }
        guard let graded = store.grade(text) else { return }
        show(graded)
    }

    private func tapArticle(_ gender: Gender) {
        guard let heard = heardWithoutArticle else { return }
        submit("\(gender.rawValue) \(heard)")
    }

    private func tapCase(_ prepCase: PrepCase) {
        guard result == nil, let graded = store.gradePrepCase(prepCase) else { return }
        show(graded)
    }

    /// The answer is in: flip to the back.
    private func show(_ graded: GradeResult) {
        resetVoice()
        result = graded
        back = makeBack(graded)
        rebuild()
    }

    private func rate(_ rating: Rating) {
        guard let graded = result else { return }
        // A right answer is rated Hard, Good or Easy; a wrong one is Again.
        guard graded.isCorrect ? graded.offeredRatings.contains(rating) : rating == .again else { return }
        let elapsed = Date().timeIntervalSince(shownAt)
        if store.commit(rating: rating, result: graded, elapsed: elapsed) {
            isClosed = true
            navigation.finish()
        } else {
            beginCard()
        }
    }

    private func close() {
        isClosed = true
        resetVoice()
        store.endSession()
        navigation.finish()
    }

    private func setWhy(open: Bool) {
        isWhyOpen = open
        rebuild()
    }

    // MARK: - Model

    private func rebuild() {
        guard let record = store.currentRecord, let lexeme = store.currentLexeme else {
            model = ReviewModel(total: store.queue.count, completed: store.position)
            return
        }
        let kind = Self.kind(of: record.type)
        if let back {
            model = ReviewModel(
                total: store.queue.count, completed: store.position + 1, kind: kind,
                face: .back(back), why: isWhyOpen ? whyModel(for: lexeme) : nil
            )
        } else {
            model = ReviewModel(
                total: store.queue.count, completed: store.position, kind: kind,
                face: .front(makeFront(record.type, lexeme))
            )
        }
    }

    static func kind(of type: CardType) -> ReviewModel.Kind {
        switch type {
        case .nounProduction, .nounRecognition, .nounPlural: .noun
        case .verbPartizip: .verb
        case .prepCase: .preposition
        }
    }

    // MARK: Front

    private func makeFront(_ type: CardType, _ lexeme: Lexeme) -> ReviewModel.Front {
        var front = ReviewModel.Front()
        switch type {
        case .nounProduction:
            front.prompt = lexeme.prompt(for: type)
            front.hint = "article + noun"
        case .nounRecognition:
            front.prompt = lexeme.prompt(for: type)
            front.hint = "what does it mean?"
        case .nounPlural:
            front.prompt = lexeme.prompt(for: type)
            front.hint = "the plural, with its article"
        case .verbPartizip:
            front.prompt = Self.infinitiveMeaning(lexeme.prompt(for: type))
            front.hint = "Perfekt: hat / ist + participle"
        case .prepCase:
            front.prompt = lexeme.prompt(for: type)
            front.hint = "which case follows?"
            front.isPrepPrompt = true
        }

        if type == .prepCase {
            front.input = .caseTiles
        } else if let heard = heardWithoutArticle {
            front.input = .articleTiles(heard: heard)
        } else {
            front.input = .typed(.init(
                isListening: voiceStarted && speech.state == .listening,
                notice: voiceNotice,
                focusesField: true
            ))
        }
        return front
    }

    /// "call" becomes "to call"; "to get up" stays.
    static func infinitiveMeaning(_ gloss: String) -> String {
        gloss.hasPrefix("to ") ? gloss : "to \(gloss)"
    }

    // MARK: Back

    private func makeBack(_ graded: GradeResult) -> ReviewModel.Back? {
        guard let record = store.currentRecord, let lexeme = store.currentLexeme else { return nil }
        let given = graded.given.isEmpty ? "nothing" : graded.given
        var back = ReviewModel.Back()
        back.isCorrect = graded.isCorrect
        back.verdictDetail = graded.isCorrect ? "“\(given)”" : "you said “\(given)”"
        back.example = lexeme.exampleDE.isEmpty
            ? nil : .init(german: lexeme.exampleDE, english: lexeme.exampleEN)

        switch record.type {
        case .nounProduction, .nounRecognition, .nounPlural:
            back.card = .noun(nounCard(record.type, lexeme))
        case .verbPartizip:
            back.card = .verb(Self.verbCard(lexeme, perfekt: lexeme.expectedAnswers(for: .verbPartizip).first))
        case .prepCase:
            back.card = .preposition(prepCard(lexeme))
        }

        if graded.isCorrect {
            let previews = store.intervalPreviews()
            back.grades = .rate([Rating.hard, .good, .easy].map { rating -> ReviewModel.Grade in
                let repeats = rating == .hard && store.hardRepeatsCurrentCard
                return ReviewModel.Grade(
                    rating: rating, title: Self.title(rating),
                    interval: repeats
                        ? "AT END" : previews[rating].map { IntervalText.text(days: $0) } ?? ""
                )
            })
        } else {
            back.grades = .again(subline: "\(QueueBuilder.reinsertionOffset) cards from now")
        }
        return back
    }

    private func nounCard(_ type: CardType, _ lexeme: Lexeme) -> ReviewModel.NounCard {
        var card = ReviewModel.NounCard()
        // Every noun in the bundled lexicon carries a gender.
        card.gender = Gender(article: lexeme.gender) ?? .der
        card.noun = lexeme.word
        card.hasWhy = store.explanation(for: lexeme.id) != nil
        switch type {
        case .nounRecognition:
            card.answerLine = lexeme.glosses.prefix(3).joined(separator: ", ")
        case .nounPlural:
            card.answerLine = lexeme.expectedAnswers(for: type).first.map { "Plural: \($0)" }
        default:
            break
        }
        return card
    }

    /// Prefixes a separable verb can carry, longest first so "heraus" is not
    /// read as "her" + "aus".
    private static let separablePrefixes = [
        "zusammen", "zurück", "vorbei", "weiter", "heraus", "hinaus", "herein", "hinein",
        "herunter", "hinunter", "fest", "fern", "statt", "teil", "weg", "los", "her", "hin",
        "aus", "auf", "ein", "mit", "nach", "vor", "bei", "ab", "an", "um", "zu",
    ]

    /// "an" for anrufen / angerufen: the text of a separable verb's prefix,
    /// read from the lemma and the participle (which puts "ge" between the
    /// prefix and the stem). Only called once the dataset's `isSeparable` is
    /// true; it is not the test for separability. Nil if no known prefix fits.
    static func separablePrefix(lemma: String, partizipII: String?) -> String? {
        guard let partizipII else { return nil }
        return separablePrefixes.first {
            lemma.hasPrefix($0) && lemma.count > $0.count && partizipII.hasPrefix($0 + "ge")
        }
    }

    /// The simple past as the card shows it. A separable verb draws the gap:
    /// "rief an" becomes "rief … an". The dataset's text is otherwise kept.
    static func praeteritumText(_ lexeme: Lexeme, prefix: String?) -> String? {
        guard let form = lexeme.praeteritum3sg, !form.isEmpty else { return nil }
        if let prefix, form.hasSuffix(" " + prefix) {
            return String(form.dropLast(prefix.count + 1)) + " … " + prefix
        }
        return form
    }

    static func verbCard(_ lexeme: Lexeme, perfekt: String?) -> ReviewModel.VerbCard {
        // The dataset decides whether a verb is separable (it flags fernsehen
        // and umziehen as not); the heuristic only finds the prefix text.
        let prefix = lexeme.isSeparable
            ? separablePrefix(lemma: lexeme.lemma, partizipII: lexeme.partizipII) : nil
        var card = ReviewModel.VerbCard()
        card.prefix = prefix
        card.stem = prefix.map { String(lexeme.lemma.dropFirst($0.count)) } ?? lexeme.lemma
        card.meaning = infinitiveMeaning(lexeme.glosses.first ?? lexeme.lemma)
        if let praeteritum = praeteritumText(lexeme, prefix: prefix) {
            card.forms.append(.init(label: "Präteritum · er/sie/es", value: praeteritum))
        }
        if let perfekt { card.forms.append(.init(label: "Perfekt", value: perfekt)) }
        return card
    }

    private func prepCard(_ lexeme: Lexeme) -> ReviewModel.PrepCard {
        let governed = PrepCase(governedCase: lexeme.governedCase)
        // Every preposition in the deck that takes the same case, the word
        // itself first.
        let group = store.catalogue
            .filter { $0.pos == "preposition" && $0.governedCase?.lowercased() == lexeme.governedCase?.lowercased() }
            .map(\.lemma)
        let ordered = [lexeme.lemma] + group.filter { $0 != lexeme.lemma }
        return ReviewModel.PrepCard(
            word: lexeme.lemma,
            caseTitle: governed?.label ?? "",
            summary: Self.groupName(governed),
            group: ordered.joined(separator: ", ")
        )
    }

    static func groupName(_ prepCase: PrepCase?) -> String {
        switch prepCase {
        case .akkusativ: "Accusative-only"
        case .dativ: "Dative-only"
        case .twoWay: "Dative or accusative"
        case nil: ""
        }
    }

    static func title(_ rating: Rating) -> String {
        switch rating {
        case .again: "Again"
        case .hard: "Hard"
        case .good: "Good"
        case .easy: "Easy"
        }
    }

    // MARK: Why?

    private func whyModel(for lexeme: Lexeme) -> ReviewModel.Why? {
        if let why { return why }
        guard let explanation = store.explanation(for: lexeme.id),
              let gender = Gender(article: explanation.gender) else { return nil }
        let built = ReviewModel.Why(
            word: lexeme.lemma, gender: gender, pattern: explanation.pattern,
            examples: explanation.examples.compactMap { chip in
                Gender(article: chip.article).map { .init(gender: $0, noun: chip.word) }
            },
            exceptions: explanation.exceptions.compactMap { chip in
                Gender(article: chip.article).map { .init(gender: $0, noun: chip.word) }
            }
        )
        why = built
        return built
    }

    // MARK: - Voice

    /// Only noun cards that are answered in German expect a spoken article,
    /// so only they get the der / die / das fallback.
    private var expectsArticle: Bool {
        switch store.currentRecord?.type {
        case .nounProduction, .nounPlural: true
        default: false
        }
    }

    private func toggleMic() {
        guard !isClosed, result == nil, store.currentRecord?.type != .prepCase else { return }
        if voiceStarted, speech.state == .listening {
            speech.stopAndGrade(expectsArticle: expectsArticle)
            syncVoice()
            return
        }
        guard let lexeme = store.currentLexeme, let record = store.currentRecord else { return }
        let token = cardToken
        // A second tap while the permission prompt is up must not start twice.
        guard micStartToken != token, !voiceStarted else { return }
        micStartToken = token
        Task { @MainActor in
            let granted = await speech.requestAuthorisation()
            if micStartToken == token { micStartToken = nil }
            // The prompt can sit open while the user types, closes or moves on.
            guard !isClosed, result == nil, token == cardToken, !voiceStarted else { return }
            guard granted else {
                voiceNotice = .init(
                    title: "Microphone is off",
                    detail: "Turn it on in Settings, or type your answer."
                )
                rebuild()
                return
            }
            // Bias the decoder toward the answer being drilled.
            let expected = lexeme.expectedAnswers(for: record.type)
            voiceStarted = true
            voiceNotice = nil
            speech.reset()
            speech.start(
                contextualStrings: expected + expected.flatMap { $0.split(separator: " ").map(String.init) },
                expectsArticle: expectsArticle
            )
            syncVoice()
            trackVoice()
        }
    }

    /// Re-arms itself while the microphone is open: the recogniser changes
    /// its partial transcript and its outcome on its own.
    private func trackVoice() {
        guard voiceStarted else { return }
        withObservationTracking {
            _ = speech.state
            _ = speech.partial
            _ = speech.outcome
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self, self.voiceStarted else { return }
                self.syncVoice()
                self.trackVoice()
            }
        }
    }

    /// Turn what the recogniser did into the model: a live transcript, the
    /// answer, the article fallback, or a notice.
    private func syncVoice() {
        guard voiceStarted, result == nil else { return }
        switch speech.outcome {
        case .transcript(let text)?:
            finishVoice()
            if text.isEmpty { voiceNotice = Self.notCaught } else { submit(text) }
        case .articleMissing(let heard)?:
            finishVoice()
            if heard.isEmpty { voiceNotice = Self.notCaught } else { heardWithoutArticle = heard }
        case .unavailable?:
            finishVoice()
            voiceNotice = .init(
                title: "Microphone is off",
                detail: "Voice answers are not available. Type your answer."
            )
        case nil:
            voiceNotice = speech.state == .listening
                ? .init(title: speech.partial.isEmpty ? "Listening…" : speech.partial) : nil
        }
        rebuild()
    }

    private static let notCaught = ReviewModel.Notice(
        title: "Didn’t catch that",
        detail: "Tap the mic to try again, or type your answer."
    )

    private func finishVoice() {
        speech.reset()
        voiceStarted = false
        voiceNotice = nil
    }

    private func resetVoice() {
        if voiceStarted { speech.reset() }
        voiceStarted = false
        voiceNotice = nil
        heardWithoutArticle = nil
    }
}

/// Owns the ViewManager for as long as Review is on screen.
struct ReviewScreen: View {
    @State private var manager: ReviewViewManager

    init(store: StudyStore, navigation: ReviewViewManager.Navigation) {
        _manager = State(initialValue: ReviewViewManager(store: store, navigation: navigation))
    }

    var body: some View {
        ReviewView(model: manager.model, actions: manager.actions)
            .onAppear { manager.start() }
    }
}
