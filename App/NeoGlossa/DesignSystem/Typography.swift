import SwiftUI
import CoreText

/// One role in the type scale: size, weight and tracking, as drawn on the
/// iPhone boards. `typeStyle(_:)` scales it for iPad.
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

    public let size: CGFloat
    public let weight: Weight
    /// Tracking in em (the boards' letter-spacing), e.g. -0.025.
    public let tracking: CGFloat
    /// Tabular figures: counts and times that must not jitter.
    public var monospacedDigits = false

    public init(_ size: CGFloat, _ weight: Weight, tracking: CGFloat = 0, tabular: Bool = false) {
        self.size = size
        self.weight = weight
        self.tracking = tracking
        self.monospacedDigits = tabular
    }

    /// The same role in another weight (e.g. a bold input role as a button).
    public func withWeight(_ weight: Weight) -> TypeStyle {
        TypeStyle(size, weight, tracking: tracking, tabular: monospacedDigits)
    }

    /// The font at a layout scale (1 on iPhone, 1.35 on iPad). Display sizes
    /// are fixed so a large Dynamic Type setting cannot push a 104pt count
    /// off screen; text sizes follow Dynamic Type.
    public func font(scale: CGFloat = 1) -> Font {
        let base: Font = size >= 40
            ? .custom(weight.postScriptName, fixedSize: size * scale)
            : .custom(weight.postScriptName, size: size * scale)
        return monospacedDigits ? base.monospacedDigit() : base
    }
}

/// The type scale, from tokens.md. Every size is the iPhone value in points.
public enum TypeScale {
    // Titles
    /// 32 / 800 / -.025em: Home, Settings, Grammar.
    public static let screenTitle = TypeStyle(32, .extraBold, tracking: -0.025)
    /// 36 / 800 / -.03em: "3 words missed".
    public static let summaryTitle = TypeStyle(36, .extraBold, tracking: -0.03)
    /// 20 / 800 / -.015em: "Study".
    public static let sectionHeading = TypeStyle(20, .extraBold, tracking: -0.015)
    /// 16 / 800 / -.01em: Grammar group heading.
    public static let groupHeading = TypeStyle(16, .extraBold, tracking: -0.01)
    /// 17 / 800 / -.01em: card and tile titles, "New words per day".
    public static let cardTitle = TypeStyle(17, .extraBold, tracking: -0.01)
    /// 22 / 800 / -.02em: sheet title, empty state, summary noun.
    public static let heading = TypeStyle(22, .extraBold, tracking: -0.02)

    // Body
    /// 17 / 700: German example sentence.
    public static let example = TypeStyle(17, .bold)
    /// 16 / 700: list row title.
    public static let rowTitle = TypeStyle(16, .bold)
    /// 15 / 500: body, hints.
    public static let body = TypeStyle(15, .medium)
    /// 14 / 500: secondary text, translations.
    public static let secondary = TypeStyle(14, .medium)
    /// 13 / 500: captions, sublines.
    public static let caption = TypeStyle(13, .medium)
    /// 13 / 500, tabular: counts next to bars, intervals.
    public static let captionNumber = TypeStyle(13, .medium, tabular: true)
    /// 14 / 500, tabular: "238/510".
    public static let secondaryNumber = TypeStyle(14, .medium, tabular: true)
    /// 14 / 700, tabular: "3 / 6".
    public static let railLabel = TypeStyle(14, .bold, tabular: true)
    /// 15 / 800: "A1", "December", verdict.
    public static let label = TypeStyle(15, .extraBold)
    /// 14 / 800: chips, "Why?".
    public static let chip = TypeStyle(14, .extraBold)
    /// 13 / 800: small pills and tags.
    public static let tag = TypeStyle(13, .extraBold)

    // Controls
    /// 18 / 800 / -.01em: button labels.
    public static let buttonLabel = TypeStyle(18, .extraBold, tracking: -0.01)
    /// 17 / 800: Hard / Good / Easy, choice tiles.
    public static let gradeLabel = TypeStyle(17, .extraBold)
    /// 19 / 700: typed answer.
    public static let fieldInput = TypeStyle(19, .bold)
    /// 16 / 700: search input, "Done".
    public static let searchInput = TypeStyle(16, .bold)
    /// 15 / 800: filter chips.
    public static let filterChip = TypeStyle(15, .extraBold)

    // Display
    /// 44 / 800 / -.035em: the prompt on the front of a card.
    public static let reviewPrompt = TypeStyle(44, .extraBold, tracking: -0.035)
    /// 56 / 800 / -.035em: a preposition prompt.
    public static let prepPrompt = TypeStyle(56, .extraBold, tracking: -0.035)
    /// 64 / 800 / -.03em: the article on the back of a card.
    public static let article = TypeStyle(64, .extraBold, tracking: -0.03)
    /// 48 / 800 / -.035em: the noun on the back of a card.
    public static let noun = TypeStyle(48, .extraBold, tracking: -0.035)
    /// 104 / 800 / -.05em: the card count on Session start.
    public static let sessionCount = TypeStyle(104, .extraBold, tracking: -0.05, tabular: true)
    /// 60 / 800 / -.04em: the Settings stepper value.
    public static let stepperValue = TypeStyle(60, .extraBold, tracking: -0.04, tabular: true)
    /// 32 / 800 / -.03em: "about 8", the article tiles' letters.
    public static let figure = TypeStyle(32, .extraBold, tracking: -0.03, tabular: true)
    /// 24 / 800 / -.02em: a mode tile's count.
    public static let tileCount = TypeStyle(24, .extraBold, tracking: -0.02, tabular: true)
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
            .tracking(style.tracking * style.size * k)
    }
}

extension View {
    /// Font, weight and tracking of a type role, scaled for the size class.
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
