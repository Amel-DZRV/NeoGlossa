import Foundation

/// A noun with its article, as an example or exception chip.
public struct ArticleChip: Sendable, Equatable {
    public let article: String
    public let word: String

    public init(article: String, word: String) {
        self.article = article
        self.word = word
    }
}

/// The "Why?" content for one noun.
public struct GenderExplanation: Sendable, Equatable {
    public let ruleId: String
    public let gender: String
    /// One sentence.
    public let pattern: String
    /// Up to four other nouns the rule explains, then the word itself.
    public let examples: [ArticleChip]
    /// Up to three nouns that fit the pattern but have another gender.
    public let exceptions: [ArticleChip]
}

/// Finds a rule for a noun and fills in example and exception chips.
///
/// The lexicon is passed in as plain (word, gender) pairs so this stays pure
/// and testable. Every article shown on a chip is the one in those pairs,
/// never the rule's: a listed word that is not in the lexicon is not shown,
/// and one with a different gender there appears as an exception.
public struct GenderExplainer: Sendable {

    public static let maxOtherExamples = 4
    public static let maxExceptions = 3

    public let nouns: [(word: String, gender: String)]

    public init(nouns: [(word: String, gender: String)]) {
        self.nouns = nouns
    }

    public func explanation(word: String, gender: String) -> GenderExplanation? {
        guard let rule = GenderRules.rule(forWord: word, gender: gender) else { return nil }

        let matching = nouns.filter { rule.matches($0.word) }
        let sameGender = ordered(matching.filter { $0.gender == rule.gender }, for: rule)
        let others = sameGender
            .filter { !($0.word == word && $0.gender == gender) }
            .prefix(Self.maxOtherExamples)

        let examples = others.map(chip) + [ArticleChip(article: gender, word: word)]

        let exceptions: [ArticleChip]
        switch rule.matcher {
        case let .group(_, listed):
            exceptions = listed.compactMap { lemma in
                nouns.first { $0.word == lemma && $0.gender != rule.gender }.map(chip)
            }
        case .ending:
            exceptions = ordered(matching.filter { $0.gender != rule.gender }, for: rule).map(chip)
        }

        return GenderExplanation(
            ruleId: rule.id, gender: rule.gender, pattern: rule.pattern,
            examples: examples, exceptions: Array(exceptions.prefix(Self.maxExceptions))
        )
    }

    private func chip(_ noun: (word: String, gender: String)) -> ArticleChip {
        ArticleChip(article: noun.gender, word: noun.word)
    }

    /// Word groups keep their curated order (best-known words first); endings
    /// prefer short words, which are the common ones, then alphabetical.
    private func ordered(
        _ list: [(word: String, gender: String)], for rule: GenderRule
    ) -> [(word: String, gender: String)] {
        switch rule.matcher {
        case let .group(members, _):
            return list.sorted {
                (members.firstIndex(of: $0.word) ?? .max) < (members.firstIndex(of: $1.word) ?? .max)
            }
        case .ending:
            return list.sorted {
                $0.word.count != $1.word.count ? $0.word.count < $1.word.count : $0.word < $1.word
            }
        }
    }
}
