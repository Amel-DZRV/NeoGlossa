import Foundation

/// The three answers a preposition card offers as buttons.
///
/// Genitiv is not here on purpose: the two genitive prepositions are not in
/// the deck, so there is nothing to answer with it.
public enum PrepCase: String, CaseIterable, Sendable, Codable {
    case akkusativ
    case dativ
    /// "Wechsel" in the lexicon: takes Akkusativ for motion, Dativ for place.
    case twoWay

    /// Maps a lexicon `governedCase` value onto a tappable case. nil for
    /// `genitiv` (and anything unknown), which marks the preposition as out
    /// of the deck.
    public init?(governedCase: String?) {
        switch governedCase?.lowercased() {
        case "akkusativ": self = .akkusativ
        case "dativ": self = .dativ
        case "wechsel": self = .twoWay
        default: return nil
        }
    }

    /// The lexicon spelling, for round-tripping to `prep_data`.
    public var governedCase: String {
        switch self {
        case .akkusativ: "akkusativ"
        case .dativ: "dativ"
        case .twoWay: "wechsel"
        }
    }

    /// What the button and the answer line show.
    public var label: String {
        switch self {
        case .akkusativ: "Akkusativ"
        case .dativ: "Dativ"
        case .twoWay: "Two-way"
        }
    }
}
