import Foundation

/// The three families of card, as the session summary and plan break them
/// down. Every noun card type (production, recognition, plural) is "noun".
public enum CardKind: String, Sendable, CaseIterable, Codable {
    case noun, verb, preposition
}

extension CardType {
    public var kind: CardKind {
        switch self {
        case .nounProduction, .nounRecognition, .nounPlural: .noun
        case .verbPartizip: .verb
        case .prepCase: .preposition
        }
    }
}

/// What the user chose to study. Single select on Home.
public enum StudyMode: String, Sendable, CaseIterable, Codable {
    case mixed, nouns, verbs, preps

    /// The concrete modes; their due counts add up to `mixed`.
    public static let single: [StudyMode] = [.nouns, .verbs, .preps]

    public func includes(_ type: CardType) -> Bool {
        switch self {
        case .mixed: true
        case .nouns: type.kind == .noun
        case .verbs: type.kind == .verb
        case .preps: type.kind == .preposition
        }
    }

    /// Lexicon part-of-speech, for choosing words to introduce.
    public func includes(pos: String) -> Bool {
        switch self {
        case .mixed: ["noun", "verb", "preposition"].contains(pos)
        case .nouns: pos == "noun"
        case .verbs: pos == "verb"
        case .preps: pos == "preposition"
        }
    }
}
