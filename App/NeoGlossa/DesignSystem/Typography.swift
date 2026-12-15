import SwiftUI
import UIKit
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
    /// The boards' CSS line-height in points (iPhone / iPad), or nil to use
    /// the font's own line. `.typeStyle` turns it into a fixed line box: a
    /// single line is exactly this tall, a wrapped text is this much per line,
    /// with the half-leading above the first and below the last line, as CSS
    /// does.
    public let lineHeight: CGFloat?
    public let padLineHeight: CGFloat?
    /// Tabular figures: counts and times that must not jitter.
    public var monospacedDigits = false

    public init(
        _ size: CGFloat, _ weight: Weight, tracking: CGFloat = 0, tabular: Bool = false,
        pad: CGFloat? = nil, padTracking: CGFloat? = nil,
        lineHeight: CGFloat? = nil, padLineHeight: CGFloat? = nil
    ) {
        self.size = size
        self.weight = weight
        self.tracking = tracking
        self.monospacedDigits = tabular
        let resolvedPad = pad ?? (size * Layout.padScale).rounded()
        self.padSize = resolvedPad
        self.padTracking = padTracking ?? tracking
        self.lineHeight = lineHeight
        // Without an iPad line height, the iPhone one scaled with the size.
        self.padLineHeight = padLineHeight ?? lineHeight.map { ($0 / size * resolvedPad).rounded() }
    }

    /// The same role in another weight (e.g. a bold input role as a button).
    public func withWeight(_ weight: Weight) -> TypeStyle {
        TypeStyle(
            size, weight, tracking: tracking, tabular: monospacedDigits,
            pad: padSize, padTracking: padTracking, lineHeight: lineHeight, padLineHeight: padLineHeight
        )
    }

    /// The same role with a different iPad size, for a component whose iPad
    /// board differs from the role's usual value. The line height follows the
    /// size unless `lineHeight` gives the board's.
    public func padded(_ size: CGFloat, tracking: CGFloat? = nil, lineHeight: CGFloat? = nil) -> TypeStyle {
        TypeStyle(
            self.size, weight, tracking: self.tracking, tabular: monospacedDigits,
            pad: size, padTracking: tracking ?? padTracking, lineHeight: self.lineHeight,
            padLineHeight: lineHeight ?? self.padLineHeight.map { ($0 / self.padSize * size).rounded() }
        )
    }

    /// The same role with the boards' line heights (iPhone, and iPad when it
    /// is not the size-proportional one).
    public func withLineHeight(_ phone: CGFloat?, pad: CGFloat? = nil) -> TypeStyle {
        TypeStyle(
            size, weight, tracking: tracking, tabular: monospacedDigits,
            pad: padSize, padTracking: padTracking, lineHeight: phone, padLineHeight: pad
        )
    }

    /// Size in points on this device class (`scale > 1` is iPad).
    public func points(scale: CGFloat) -> CGFloat { scale > 1 ? padSize : size }

    /// Tracking in points on this device class.
    public func trackingPoints(scale: CGFloat) -> CGFloat {
        (scale > 1 ? padTracking : tracking) * points(scale: scale)
    }

    /// The CSS line box in points on this device class, if the role has one.
    public func lineHeightPoints(scale: CGFloat) -> CGFloat? { scale > 1 ? padLineHeight : lineHeight }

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

    /// Whether the size is fixed (does not follow Dynamic Type).
    public func isFixedSize(scale: CGFloat) -> Bool { points(scale: scale) >= 40 }
}

/// The type scale. Each role reads `iPhone / iPad`: the first value is the
/// iPhone board, `pad:` the iPad board.
public enum TypeScale {
    // Titles
    /// 32 / 800 / -.025em, iPad 44 / -.03em: Home, Settings, Grammar.
    public static let screenTitle = TypeStyle(32, .extraBold, tracking: -0.025, pad: 44, padTracking: -0.03, lineHeight: 38, padLineHeight: 52)
    /// 36 / 800 / -.03em, iPad 56 / -.035em: "3 words missed".
    public static let summaryTitle = TypeStyle(36, .extraBold, tracking: -0.03, pad: 56, padTracking: -0.035, lineHeight: 42, padLineHeight: 64)
    /// 20 / 800 / -.015em, iPad 28 / -.02em: "Study".
    public static let sectionHeading = TypeStyle(20, .extraBold, tracking: -0.015, pad: 28, padTracking: -0.02, lineHeight: 26, padLineHeight: 34)
    /// 16 / 800 / -.01em, iPad 20: Grammar group heading.
    public static let groupHeading = TypeStyle(16, .extraBold, tracking: -0.01, pad: 20, lineHeight: 22, padLineHeight: 26)
    /// 17 / 800 / -.01em, iPad 22 / -.015em: card titles ("Daily study time").
    public static let cardTitle = TypeStyle(17, .extraBold, tracking: -0.01, pad: 22, padTracking: -0.015, lineHeight: 22, padLineHeight: 28)
    /// 17 / 800 / -.01em, iPad 26 / -.02em: a mode tile's title.
    public static let tileTitle = TypeStyle(17, .extraBold, tracking: -0.01, pad: 26, padTracking: -0.02, lineHeight: 22, padLineHeight: 32)
    /// 17 / 800 / -.01em, iPad 22: the Grammar card's title.
    public static let navTitle = TypeStyle(17, .extraBold, tracking: -0.01, pad: 22, lineHeight: 22, padLineHeight: 27)
    /// 22 / 800 / -.02em, iPad 30: sheet title, empty state.
    public static let heading = TypeStyle(22, .extraBold, tracking: -0.02, pad: 30, lineHeight: 28, padLineHeight: 38)
    /// 22 / 800 / -.02em, iPad 32 / -.025em: the noun on a summary row.
    public static let summaryWord = TypeStyle(22, .extraBold, tracking: -0.02, pad: 32, padTracking: -0.025, lineHeight: 28, padLineHeight: 40)

    // Body
    /// 17 / 700, iPad 26: German example sentence.
    public static let example = TypeStyle(17, .bold, pad: 26, lineHeight: 24, padLineHeight: 34)
    /// 16 / 700, iPad 19: list row title.
    public static let rowTitle = TypeStyle(16, .bold, pad: 19, lineHeight: 22, padLineHeight: 26)
    /// 15 / 500, iPad 20: body, hints.
    public static let body = TypeStyle(15, .medium, pad: 20, lineHeight: 20, padLineHeight: 28)
    /// 14 / 500, iPad 17: secondary text, translations.
    public static let secondary = TypeStyle(14, .medium, pad: 17, lineHeight: 20, padLineHeight: 24)
    /// 13 / 500, iPad 16: captions, sublines.
    public static let caption = TypeStyle(13, .medium, pad: 16, lineHeight: 18, padLineHeight: 22)
    /// 13 / 500, iPad 15: the second line of a Grammar row.
    public static let listDetail = TypeStyle(13, .medium, pad: 15, lineHeight: 18, padLineHeight: 20)
    /// 13 / 500, iPad 16, tabular: counts next to bars, intervals.
    public static let captionNumber = TypeStyle(13, .medium, tabular: true, pad: 16, lineHeight: 18, padLineHeight: 22)
    /// 14 / 500, iPad 17, tabular: "238/510".
    public static let secondaryNumber = TypeStyle(14, .medium, tabular: true, pad: 17, lineHeight: 20, padLineHeight: 24)
    /// 14 / 700, iPad 17, tabular: "3 / 6".
    public static let railLabel = TypeStyle(14, .bold, tabular: true, pad: 17, lineHeight: 20, padLineHeight: 24)
    /// 15 / 800, iPad 18: "A1", "December", verdict.
    public static let label = TypeStyle(15, .extraBold, pad: 18, lineHeight: 20, padLineHeight: 24)
    /// 14 / 800, iPad 17: chips, "Why?".
    public static let chip = TypeStyle(14, .extraBold, pad: 17, lineHeight: 20, padLineHeight: 24)
    /// 13 / 800, iPad 15: small pills and tags.
    public static let tag = TypeStyle(13, .extraBold, pad: 15, lineHeight: 18, padLineHeight: 20)

    // Controls
    /// 18 / 800 / -.01em, iPad 22: button labels.
    public static let buttonLabel = TypeStyle(18, .extraBold, tracking: -0.01, pad: 22)
    /// 17 / 800, iPad 22: Hard / Good / Easy.
    public static let gradeLabel = TypeStyle(17, .extraBold, pad: 22, lineHeight: 22, padLineHeight: 28)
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
    public static let reviewPrompt = TypeStyle(44, .extraBold, tracking: -0.035, pad: 72, padTracking: -0.04, lineHeight: 50, padLineHeight: 80)
    /// 56 / 800 / -.035em, iPad 76: a preposition prompt.
    public static let prepPrompt = TypeStyle(56, .extraBold, tracking: -0.035, pad: 76, lineHeight: 62, padLineHeight: 84)
    /// 64 / 800 / -.03em, iPad 104: the article on the back of a card.
    public static let article = TypeStyle(64, .extraBold, tracking: -0.03, pad: 104, lineHeight: 70, padLineHeight: 112)
    /// 48 / 800 / -.035em, iPad 76 / -.04em: the noun on the back of a card.
    public static let noun = TypeStyle(48, .extraBold, tracking: -0.035, pad: 76, padTracking: -0.04, lineHeight: 54, padLineHeight: 84)
    /// 104 / 800 / -.05em, iPad 140: the card count on Session start.
    public static let sessionCount = TypeStyle(104, .extraBold, tracking: -0.05, tabular: true, pad: 140, lineHeight: 104, padLineHeight: 140)
    /// 60 / 800 / -.04em, iPad 88 / -.045em: the Settings stepper value.
    public static let stepperValue = TypeStyle(60, .extraBold, tracking: -0.04, tabular: true, pad: 88, padTracking: -0.045, lineHeight: 64, padLineHeight: 92)
    /// 32 / 800 / -.03em, iPad 44: "about 8".
    public static let figure = TypeStyle(32, .extraBold, tracking: -0.03, tabular: true, pad: 44, lineHeight: 38, padLineHeight: 50)
    /// 24 / 800 / -.02em, iPad 40 / -.03em: a mode tile's count.
    public static let tileCount = TypeStyle(24, .extraBold, tracking: -0.02, tabular: true, pad: 40, padTracking: -0.03, lineHeight: 28, padLineHeight: 44)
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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let style: TypeStyle

    func body(content: Content) -> some View {
        let styled = content
            .font(style.font(scale: k))
            .tracking(style.trackingPoints(scale: k))
        if let box = style.lineHeightPoints(scale: k) {
            let line = style.lineBox(scale: k, box: box, contentSize: dynamicTypeSize.contentSizeCategory)
            // A CSS line box: every line is exactly `box` tall (a single line
            // too, and a text taller or shorter than the font's own line), with
            // the half-leading above the first and below the last line. The
            // exact line height pins each line's height; it keeps the baseline
            // one em from the top of the box, so the text is moved down by the
            // offset to sit where CSS puts it. Top and bottom padding that
            // cancel move the text and its baselines without changing the
            // height (an `.offset` would leave baseline alignment behind).
            // Padding and `lineSpacing` could not do this: SwiftUI clamps a
            // negative line spacing (box shorter than the font's line), and it
            // lays a font's line out rounded up to the pixel grid (25.2 is
            // 25.5 on a 2x screen), which made padding from `UIFont.lineHeight`
            // 0.3pt too tall per line.
            styled
                .lineHeight(.exact(points: line.box))
                .padding(.top, line.offset)
                .padding(.bottom, -line.offset)
        } else {
            styled
        }
    }
}

private extension DynamicTypeSize {
    /// The UIKit category, for `UIFontMetrics` (the scaling `Font.custom` uses).
    var contentSizeCategory: UIContentSizeCategory {
        switch self {
        case .xSmall: .extraSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .extraLarge
        case .xxLarge: .extraExtraLarge
        case .xxxLarge: .extraExtraExtraLarge
        case .accessibility1: .accessibilityMedium
        case .accessibility2: .accessibilityLarge
        case .accessibility3: .accessibilityExtraLarge
        case .accessibility4: .accessibilityExtraExtraLarge
        case .accessibility5: .accessibilityExtraExtraExtraLarge
        @unknown default: .large
        }
    }
}

extension TypeStyle {
    /// The line box of a role at the current Dynamic Type size.
    struct LineBox {
        /// Height of every line, in points.
        let box: CGFloat
        /// How far down to move the text from where an exact line height puts it.
        let offset: CGFloat
    }

    /// `Font.custom(_, size:)` scales its size with the body text style, and
    /// the curve is not linear in the size, so the factor comes from the
    /// style's own size. The board's line box keeps its ratio to the size,
    /// as a unitless CSS line-height does. Display sizes are fixed.
    func lineBox(scale: CGFloat, box: CGFloat, contentSize: UIContentSizeCategory) -> LineBox {
        let size = points(scale: scale)
        var factor: CGFloat = 1
        if !isFixedSize(scale: scale) {
            let traits = UITraitCollection(preferredContentSizeCategory: contentSize)
            factor = UIFontMetrics(forTextStyle: .body).scaledValue(for: size, compatibleWith: traits) / size
        }
        let fontSize = size * factor
        let scaledBox = box * factor
        guard let font = UIFont(name: weight.postScriptName, size: fontSize) else {
            return LineBox(box: scaledBox, offset: 0)
        }
        // An exact line height puts the baseline one em from the top of the
        // line whatever the box. CSS puts it half the leading plus the ascent
        // down, where the leading is the box less the font's own line; the
        // difference is the offset.
        let offset = (scaledBox - font.lineHeight) / 2 + font.ascender - fontSize
        return LineBox(box: scaledBox, offset: offset)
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
