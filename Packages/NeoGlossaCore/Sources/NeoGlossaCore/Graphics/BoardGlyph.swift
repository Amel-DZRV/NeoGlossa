import CoreGraphics

/// An icon drawn from the board's SVG path data.
public enum BoardGlyph: CaseIterable, Sendable {
    case chevronLeft, chevronRight, arrowRight, arrowUpRight
    case check, cross, plus, minus
    case shuffle, cube, activity, copy
    case magnifier, mic

    /// The glyph that stands in for an SF Symbol name, if one is drawn.
    public init?(symbol: String) {
        switch symbol {
        case "chevron.left": self = .chevronLeft
        case "chevron.right": self = .chevronRight
        case "arrow.right": self = .arrowRight
        case "arrow.up.right": self = .arrowUpRight
        case "checkmark": self = .check
        case "xmark": self = .cross
        case "plus": self = .plus
        case "minus": self = .minus
        case "shuffle": self = .shuffle
        case "cube": self = .cube
        case "waveform.path.ecg": self = .activity
        case "square.on.square": self = .copy
        case "magnifyingglass": self = .magnifier
        case "mic": self = .mic
        default: return nil
        }
    }

    /// Whether `symbol` is drawn from path data rather than as an SF Symbol.
    public static func isDrawn(_ symbol: String) -> Bool { BoardGlyph(symbol: symbol) != nil }

    /// The stroke, in 24-unit grid units, the boards use most for this glyph.
    public var defaultStroke: CGFloat {
        switch self {
        case .chevronLeft, .copy, .magnifier, .mic: 2.2
        case .chevronRight, .plus, .minus: 2.4
        case .check, .cross: 2.8
        case .arrowRight, .arrowUpRight, .shuffle, .cube, .activity: 2
        }
    }

    /// SVG path data on the 24-unit grid.
    public var data: String {
        switch self {
        case .chevronLeft: "M15 18l-6-6 6-6"
        case .chevronRight: "M9 18l6-6-6-6"
        case .arrowRight: "M5 12h14M12 5l7 7-7 7"
        case .arrowUpRight: "M7 17L17 7M7 7h10v10"
        case .check: "M20 6L9 17l-5-5"
        case .cross: "M18 6L6 18M6 6l12 12"
        case .plus: "M12 5v14M5 12h14"
        case .minus: "M5 12h14"
        case .shuffle: "M16 3h5v5M4 20L21 3M21 16v5h-5M15 15l6 6M4 4l5 5"
        case .cube:
            "M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"
            + "M3.27 6.96L12 12.01l8.73-5.05M12 22.08V12"
        case .activity: "M22 12h-4l-3 9L9 3l-3 9H2"
        case .copy:
            "M11 9h9a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2h-9a2 2 0 0 1-2-2v-9a2 2 0 0 1 2-2z"
            + "M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"
        case .magnifier: "M3 11a8 8 0 1 0 16 0a8 8 0 1 0-16 0M21 21l-4.35-4.35"
        case .mic:
            "M12 1a3 3 0 0 0-3 3v8a3 3 0 0 0 6 0V4a3 3 0 0 0-3-3z"
            + "M19 10v2a7 7 0 0 1-14 0v-2M12 19v4M8 23h8"
        }
    }
}
