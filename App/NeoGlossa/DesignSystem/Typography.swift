import SwiftUI
import CoreText

/// One role in the type scale: size, weight and tracking as drawn on the
/// iPhone boards, plus the size (and tracking) the iPad boards draw it at.
///
/// The iPad boards are not a uniform scale-up of the phone: each role has its
/// own measured value. A role without an iPad value in the boards falls back
/// to 1.35x, rounded. See `design/ipad-scale.md` for the sources.
public struct TypeStyle: Sendable {
    /// Plus Jakarta Sans ships in exactly three weights.
    public enum Weight: Sendable {
        case medium, bold, extraBold

        /// PostScript names, so each weight maps to its own file exactly.
        var postScriptName: String {
            switch self {
            case .medium: "PlusJakartaSans-Medium"
            case .bold: "PlusJakartaSans-Bold"
            case .extraBold: "PlusJakartaSans-ExtraBold"
            }
        }
    }

    /// iPhone size in points.
    public let size: CGFloat
    public let weight: Weight
    /// iPhone tracking in em (the boards' letter-spacing), e.g. -0.025.
    public let tracking: CGFloat
    /// iPad size and tracking, read from the iPad boards.
    public let padSize: CGFloat
    public let padTracking: CGFloat
    /// Tabular figures: counts and times that must not jitter.
    public var monospacedDigits = false

    public init(
        _ size: CGFloat, _ weight: Weight, tracking: CGFloat = 0, tabular: Bool = false,
        pad: CGFloat? = nil, padTracking: CGFloat? = nil
    ) {
        self.size = size
        self.weight = weight
        self.tracking = tracking
        self.monospacedDigits = tabular
        self.padSize = pad ?? (size * Layout.padScale).rounded()
        self.padTracking = padTracking ?? tracking
    }

    /// The same role in another weight (e.g. a bold input role as a button).
    public func withWeight(_ weight: Weight) -> TypeStyle {
        TypeStyle(
            size, weight, tracking: tracking, tabular: monospacedDigits,
            pad: padSize, padTracking: padTracking
        )
    }

    /// The same role with a different iPad size, for a component whose iPad
    /// board differs from the role's usual value.
    public func padded(_ size: CGFloat, tracking: CGFloat? = nil) -> TypeStyle {
        TypeStyle(
            self.size, weight, tracking: self.tracking, tabular: monospacedDigits,
            pad: size, padTracking: tracking ?? padTracking
        )
    }

    /// Size in points on this device class (`scale > 1` is iPad).
    public func points(scale: CGFloat) -> CGFloat { scale > 1 ? padSize : size }

    /// Tracking in points on this device class.
    public func trackingPoints(scale: CGFloat) -> CGFloat {
        (scale > 1 ? padTracking : tracking) * points(scale: scale)
    }

    /// The font on this device class (1 on iPhone, anything above 1 on iPad).
    /// Display sizes are fixed so a large Dynamic Type setting cannot push a
    /// 104pt count off screen; text sizes follow Dynamic Type.
    public func font(scale: CGFloat = 1) -> Font {
        let resolved = points(scale: scale)
        let base: Font = resolved >= 40
            ? .custom(weight.postScriptName, fixedSize: resolved)
            : .custom(weight.postScriptName, size: resolved)
        return monospacedDigits ? base.monospacedDigit() : base
    }
}

/// The type scale. Each role reads `iPhone / iPad`: the first value is the
/// iPhone board, `pad:` the iPad board.
public enum TypeScale {
    // Titles
    /// 32 / 800 / -.025em, iPad 44 / -.03em: Home, Settings, Grammar.
    public static let screenTitle = TypeStyle(32, .extraBold, tracking: -0.025, pad: 44, padTracking: -0.03)
    /// 36 / 800 / -.03em, iPad 56 / -.035em: "3 words missed".
    public static let summaryTitle = TypeStyle(36, .extraBold, tracking: -0.03, pad: 56, padTracking: -0.035)
    /// 20 / 800 / -.015em, iPad 28 / -.02em: "Study".
    public static let sectionHeading = TypeStyle(20, .extraBold, tracking: -0.015, pad: 28, padTracking: -0.02)
    /// 16 / 800 / -.01em, iPad 20: Grammar group heading.
    public static let groupHeading = TypeStyle(16, .extraBold, tracking: -0.01, pad: 20)
    /// 17 / 800 / -.01em, iPad 22 / -.015em: card titles ("Daily study time").
    public static let cardTitle = TypeStyle(17, .extraBold, tracking: -0.01, pad: 22, padTracking: -0.015)
    /// 17 / 800 / -.01em, iPad 26 / -.02em: a mode tile's title.
    public static let tileTitle = TypeStyle(17, .extraBold, tracking: -0.01, pad: 26, padTracking: -0.02)
    /// 17 / 800 / -.01em, iPad 22: the Grammar card's title.
    public static let navTitle = TypeStyle(17, .extraBold, tracking: -0.01, pad: 22)
    /// 22 / 800 / -.02em, iPad 30: sheet title, empty state.
    public static let heading = TypeStyle(22, .extraBold, tracking: -0.02, pad: 30)
    /// 22 / 800 / -.02em, iPad 32 / -.025em: the noun on a summary row.
    public static let summaryWord = TypeStyle(22, .extraBold, tracking: -0.02, pad: 32, padTracking: -0.025)

    // Body
    /// 17 / 700, iPad 26: German example sentence.
    public static let example = TypeStyle(17, .bold, pad: 26)
    /// 16 / 700, iPad 19: list row title.
    public static let rowTitle = TypeStyle(16, .bold, pad: 19)
    /// 15 / 500, iPad 20: body, hints.
    public static let body = TypeStyle(15, .medium, pad: 20)
    /// 14 / 500, iPad 17: secondary text, translations.
    public static let secondary = TypeStyle(14, .medium, pad: 17)
    /// 13 / 500, iPad 16: captions, sublines.
    public static let caption = TypeStyle(13, .medium, pad: 16)
    /// 13 / 500, iPad 15: the second line of a Grammar row.
    public static let listDetail = TypeStyle(13, .medium, pad: 15)
    /// 13 / 500, iPad 16, tabular: counts next to bars, intervals.
    public static let captionNumber = TypeStyle(13, .medium, tabular: true, pad: 16)
    /// 14 / 500, iPad 17, tabular: "238/510".
    public static let secondaryNumber = TypeStyle(14, .medium, tabular: true, pad: 17)
    /// 14 / 700, iPad 17, tabular: "3 / 6".
    public static let railLabel = TypeStyle(14, .bold, tabular: true, pad: 17)
    /// 15 / 800, iPad 18: "A1", "December", verdict.
    public static let label = TypeStyle(15, .extraBold, pad: 18)
    /// 14 / 800, iPad 17: chips, "Why?".
    public static let chip = TypeStyle(14, .extraBold, pad: 17)
    /// 13 / 800, iPad 15: small pills and tags.
    public static let tag = TypeStyle(13, .extraBold, pad: 15)

    // Controls
    /// 18 / 800 / -.01em, iPad 22: button labels.
    public static let buttonLabel = TypeStyle(18, .extraBold, tracking: -0.01, pad: 22)
    /// 17 / 800, iPad 22: Hard / Good / Easy.
    public static let gradeLabel = TypeStyle(17, .extraBold, pad: 22)
    /// 17 / 800, iPad 23: the case choice tiles.
    public static let choiceLabel = TypeStyle(17, .extraBold, pad: 23)
    /// 19 / 700, iPad 26: typed answer.
    public static let fieldInput = TypeStyle(19, .bold, pad: 26)
    /// 16 / 700, iPad 19: search input.
    public static let searchInput = TypeStyle(16, .bold, pad: 19)
    /// 15 / 800, iPad 17: filter chips.
    public static let filterChip = TypeStyle(15, .extraBold, pad: 17)

    // Display
    /// 44 / 800 / -.035em, iPad 72 / -.04em: the prompt on the front of a card.
    public static let reviewPrompt = TypeStyle(44, .extraBold, tracking: -0.035, pad: 72, padTracking: -0.04)
    /// 56 / 800 / -.035em, iPad 76: a preposition prompt.
    public static let prepPrompt = TypeStyle(56, .extraBold, tracking: -0.035, pad: 76)
    /// 64 / 800 / -.03em, iPad 104: the article on the back of a card.
    public static let article = TypeStyle(64, .extraBold, tracking: -0.03, pad: 104)
    /// 48 / 800 / -.035em, iPad 76 / -.04em: the noun on the back of a card.
    public static let noun = TypeStyle(48, .extraBold, tracking: -0.035, pad: 76, padTracking: -0.04)
    /// 104 / 800 / -.05em, iPad 140: the card count on Session start.
    public static let sessionCount = TypeStyle(104, .extraBold, tracking: -0.05, tabular: true, pad: 140)
    /// 60 / 800 / -.04em, iPad 88 / -.045em: the Settings stepper value.
    public static let stepperValue = TypeStyle(60, .extraBold, tracking: -0.04, tabular: true, pad: 88, padTracking: -0.045)
    /// 32 / 800 / -.03em, iPad 44: "about 8".
    public static let figure = TypeStyle(32, .extraBold, tracking: -0.03, tabular: true, pad: 44)
    /// 24 / 800 / -.02em, iPad 40 / -.03em: a mode tile's count.
    public static let tileCount = TypeStyle(24, .extraBold, tracking: -0.02, tabular: true, pad: 40, padTracking: -0.03)
}

/// Registers the bundled Plus Jakarta Sans files. The Info.plist is
/// generated, so the fonts are registered at launch instead of via UIAppFonts.
public enum FontRegistry {
    public static func register() {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [])
            + (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: "Fonts") ?? [])
        for url in urls where url.lastPathComponent.hasPrefix("PlusJakartaSans") {
            // Already-registered errors on a second call are harmless.
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

private struct TypeStyleModifier: ViewModifier {
    @Environment(\.layoutScale) private var k
    let style: TypeStyle

    func body(content: Content) -> some View {
        content
            .font(style.font(scale: k))
            .tracking(style.trackingPoints(scale: k))
    }
}

extension View {
    /// Font, weight and tracking of a type role for the size class.
    func typeStyle(_ style: TypeStyle) -> some View { modifier(TypeStyleModifier(style: style)) }

    /// A type role in a colour.
    func typeStyle(_ style: TypeStyle, color: Color) -> some View {
        typeStyle(style).foregroundStyle(color)
    }

    /// Old small-label helper, kept until the screens are rewritten.
    func labelStyle(_ color: Color) -> some View {
        typeStyle(TypeScale.caption, color: color)
    }
}
