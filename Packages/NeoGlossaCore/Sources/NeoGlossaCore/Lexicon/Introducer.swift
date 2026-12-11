import Foundation

/// Chooses which lexemes enter the rotation next, and builds their cards.
///
/// Ordering is A1 before A2, as a hard gate rather than a setting: no A2 word
/// is introduced while an A1 word remains unseen.
public struct Introducer: Sendable {

    public init() {}

    /// Introduce the next `count` words of `mode` in catalogue order.
    ///
    /// Words outside the mode are skipped without spending any of `count`, so
    /// a nouns-only user is never starved by verbs and prepositions sitting
    /// ahead of the next noun. The A1-before-A2 gate therefore holds within a
    /// mode: an A2 noun waits for the A1 nouns, not for A1 verbs. In `mixed`
    /// nothing is skipped.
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
            guard mode.includes(pos: lexeme.pos),
                  let created = self.cards(for: lexeme, on: day, calendar: calendar)
            else { continue }
            introduced += 1
            cards.append(contentsOf: created)
        }
        return cards
    }

    /// Study ahead: the next `count` unintroduced words of `mode`. The same
    /// walk as `introduce`; the caller decides how many to allow.
    public func introduceAhead(
        from catalogue: [Lexeme],
        alreadyIntroduced: Set<Int>,
        count: Int,
        mode: StudyMode,
        on day: Date,
        calendar: Calendar = .current
    ) -> [Card] {
        introduce(
            from: catalogue, alreadyIntroduced: alreadyIntroduced, count: count,
            on: day, calendar: calendar, mode: mode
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
