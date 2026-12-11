import SwiftUI

/// Every colour in the app. Nothing outside the design system names a hex
/// value. "Forest & Cream": light mode only, so nothing here takes a
/// ColorScheme and the app pins itself to `.light` at the root.
public enum Theme {

    // MARK: - Ground and ink

    /// Screen background (cream).
    public static let bg = Color(hex: 0xF4F0E6)
    /// Cards, tiles, inputs.
    public static let surface = Color(hex: 0xFFFFFF)
    /// Primary text.
    public static let ink = Color(hex: 0x26231F)
    /// Secondary text and captions.
    public static let secondary = Color(hex: 0x5E5850)
    /// Input placeholders and tertiary captions.
    public static let placeholder = Color(hex: 0x6B655C)
    /// Progress tracks, empty rail segments, the "A2" tag.
    public static let track = Color(hex: 0xE4DDCB)
    /// 1px card and tile borders (ink at 9%).
    public static let border = Color(hex: 0x26231F, opacity: 0.09)

    // MARK: - Forest green

    public static let primary = Color(hex: 0x1F5E45)
    /// The rail segment for the card in progress.
    public static let primaryCurrent = Color(hex: 0x1F5E45, opacity: 0.45)
    /// Soft green: chips, icon tiles, the "A1" tag.
    public static let chip = Color(hex: 0xE3EDE6)
    /// Text on a primary fill.
    public static let onPrimary = Color.white
    /// Secondary text on a primary fill.
    public static let onPrimarySecondary = Color(hex: 0xFFFFFF, opacity: 0.86)
    /// Icon chip on a selected (green) tile.
    public static let onPrimaryChip = Color(hex: 0xFFFFFF, opacity: 0.18)

    // MARK: - Stars, sheets

    /// Unfilled star stroke, 1.6pt.
    public static let starOutline = Color(hex: 0x8A8377)
    /// Chevrons on list rows share the star outline's tone.
    public static let chevron = starOutline
    /// Dim behind the Why? sheet.
    public static let overlay = Color(hex: 0x26231F, opacity: 0.5)
    public static let sheetHandle = Color(hex: 0xCFC8B6)
    /// Widget-only: "Ends tonight" text and today's star on green.
    public static let amber = Color(hex: 0xFFD66B)
    /// Widget-only: unfilled star on the white "done" widget.
    public static let widgetDoneStar = Color(hex: 0xB9B09A)

    // MARK: - Wrong

    /// Red means exactly one thing: wrong. The Again button...
    public static let wrong = Color(hex: 0xC62F1B)
    /// ...and the Incorrect pill's text on its tint.
    public static let wrongText = Color(hex: 0xB3261E)
    public static let wrongBg = Color(hex: 0xFBE1DD)

    // MARK: - Level tags (Grammar)

    public enum Level: String, CaseIterable, Sendable {
        case a1 = "A1", a2 = "A2"

        public var bg: Color { self == .a1 ? Theme.chip : Theme.track }
        public var text: Color { self == .a1 ? Theme.primary : Theme.ink }
    }

    // MARK: - Radii

    public enum Radius {
        /// Pills, chips, rail segments.
        public static let pill: CGFloat = 999
        /// Hero cards, bottom sheet top corners.
        public static let hero: CGFloat = 32
        /// Cards and tiles.
        public static let card: CGFloat = 24
        /// Buttons.
        public static let button: CGFloat = 20
        /// Answer field.
        public static let input: CGFloat = 22
        /// Search field, summary article tile.
        public static let field: CGFloat = 18
        /// Mic button, 16.
        public static let mic: CGFloat = 16
        /// Icon buttons, icon chips, Why? example chips.
        public static let icon: CGFloat = 14
        /// Icon chip inside a mode tile.
        public static let chipIcon: CGFloat = 12
    }

    // MARK: - Spacing

    /// iPhone reference values. Components multiply by `Layout.scale` on iPad.
    public enum Space {
        public static let xs: CGFloat = 8
        public static let s: CGFloat = 16
        public static let m: CGFloat = 24
        public static let l: CGFloat = 40
        /// Side padding. 24 on iPhone, 48 on iPad (see `Layout.pageSide`).
        public static let gutter: CGFloat = 24
        /// Legacy extra padding on top of the safe area, used only by the old
        /// review view. Pages use `Layout.pageTop` / `pageBottom`, which are
        /// measured from the screen edge.
        public static let safeTop: CGFloat = 16
        public static let safeBottom: CGFloat = 16
        public static let primaryActionHeight: CGFloat = 58
        public static let gradeHeight: CGFloat = 64
        public static let inputHeight: CGFloat = 64
        public static let touchTarget: CGFloat = 44
        public static let hairline: CGFloat = 1
    }
}

/// The three genders: colours and the non-colour line cue.
///
/// Blue / pink / yellow, each with a line cue (solid / double / dashed) so an
/// article never relies on colour alone. None is red or green, so none can be
/// misread as right or wrong.
public enum Gender: String, CaseIterable, Sendable {
    case der, die, das

    /// Plain-language label for VoiceOver and the "masculine · der" caption.
    public var label: String {
        switch self {
        case .der: "masculine"
        case .die: "feminine"
        case .das: "neuter"
        }
    }

    /// Article text and line colour.
    public var text: Color {
        switch self {
        case .der: Color(hex: 0x174FA8)
        case .die: Color(hex: 0xA3264F)
        case .das: Color(hex: 0x6B5600)
        }
    }

    /// Pill, tile and card background.
    public var bg: Color {
        switch self {
        case .der: Color(hex: 0xD3E4FF)
        case .die: Color(hex: 0xF9CFE0)
        case .das: Color(hex: 0xFFE680)
        }
    }

    /// Lighter tint for slots. The design only defines it for der.
    public var tint: Color? {
        self == .der ? Color(hex: 0xEAF1FF) : nil
    }

    public enum Cue: Sendable { case solid, double, dashed }

    public var cue: Cue {
        switch self {
        case .der: .solid
        case .die: .double
        case .das: .dashed
        }
    }

    public init?(article: String?) {
        guard let article else { return nil }
        self.init(rawValue: article.lowercased())
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
