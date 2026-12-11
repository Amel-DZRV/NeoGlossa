import Foundation

/// Chooses which lexemes enter the rotation next, and builds their cards.
///
/// Ordering is A1 before A2, as a hard gate rather than a setting: no A2 word
/// is introduced while an A1 word remains unseen.
public struct Introducer: Sendable {

    public init() {}

    /// Introduce the next `count` words in catalogue order, keeping only the
    /// cards of `mode`.
    ///
    /// The daily budget is spent on the catalogue as a whole (A1 first), then
    /// narrowed to the mode: a nouns session gets the nouns among the next
    /// words, so the per-mode counts on Home add up to the mixed one and the
    /// cap holds however the user splits their day.
    ///
    /// - Parameters:
    ///   - catalogue: every card-bearing lexeme, already A1-first.
    ///   - alreadyIntroduced: lexeme ids that have cards.
    ///   - count: how many words to introduce, from the throttle.
    public func introduce(
        from catalogue: [Lexeme],
        alreadyIntroduced: Set<Int>,
        count: Int,
        on day: Date,
        calendar: Calendar = .current,
        mode: StudyMode = .mixed
    ) -> [Card] {
        guard count > 0 else { return [] }

        var cards: [Card] = []
        var introduced = 0

        for lexeme in catalogue where !alreadyIntroduced.contains(lexeme.id) {
            if introduced >= count { break }
            guard let created = self.cards(for: lexeme, on: day, calendar: calendar) else { continue }
            introduced += 1
            if mode.includes(pos: lexeme.pos) { cards.append(contentsOf: created) }
        }
        return cards
    }

    /// Study ahead: the next `count` unintroduced words of `mode` itself,
    /// regardless of what else the catalogue holds next.
    public func introduceAhead(
        from catalogue: [Lexeme],
        alreadyIntroduced: Set<Int>,
        count: Int,
        mode: StudyMode,
        on day: Date,
        calendar: Calendar = .current
    ) -> [Card] {
        introduce(
            from: catalogue.filter { mode.includes(pos: $0.pos) },
            alreadyIntroduced: alreadyIntroduced, count: count, on: day, calendar: calendar
        )
    }

    /// The cards a lexeme starts with, or nil when it never gets any
    /// (non-card parts of speech, regular verbs, genitiv prepositions).
    private func cards(for lexeme: Lexeme, on day: Date, calendar: Calendar) -> [Card]? {
        switch lexeme.pos {
        case "noun":
            return CardFactory.cards(
                forNoun: lexeme.id,
                hasGloss: !lexeme.glosses.isEmpty,
                hasPlural: lexeme.plural != nil && !lexeme.pluralOnly,
                introducedOn: day,
                calendar: calendar
            )
        case "verb":
            guard lexeme.isIrregular else { return nil }
            return [CardFactory.card(forIrregularVerb: lexeme.id, introducedOn: day)]
        case "preposition":
            // Genitiv prepositions have no answer button, so they are never
            // introduced.
            guard PrepCase(governedCase: lexeme.governedCase) != nil else { return nil }
            return [CardFactory.card(forPreposition: lexeme.id, introducedOn: day)]
        default:
            return nil
        }
    }
}
