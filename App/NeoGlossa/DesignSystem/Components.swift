import SwiftUI

// Shared building blocks. Every metric has one value per device class, read
// from the iPhone and iPad boards (`Layout.pick(phone, pad, k)`, where `k` is
// the environment's `layoutScale`; above 1 is iPad). The iPad boards are not
// a uniform scale-up, so nothing here multiplies by `k`. The values are
// tabulated in design/ipad-scale.md. See Article.swift, Study.swift and
// Input.swift for the rest of the library.

/// SF Symbols closest to the boards' 2.2px line icons.
enum Icon {
    static let gear = "gearshape"
    static let mixed = "shuffle"
    static let nouns = "cube"
    static let verbs = "waveform.path.ecg"
    static let preps = "arrow.up.right"
    static let grammar = "book"
    static let mic = "mic"
    static let back = "chevron.left"
    static let forward = "chevron.right"
    static let check = "checkmark"
    static let cross = "xmark"
    static let copy = "square.on.square"
    static let star = "star"
    static let starFilled = "star.fill"
    static let plus = "plus"
    static let minus = "minus"
    static let arrow = "arrow.right"
    static let search = "magnifyingglass"
}

/// An icon. `size` is the iPhone point size, `padSize` the iPad board's
/// (1.35x when the iPad boards do not draw the icon).
///
/// Glyphs the boards draw as stroked SVGs (chevrons, arrows, shuffle, cube,
/// plus / minus, check, cross, copy, magnifier, mic: see `BoardGlyph`) are
/// drawn from the board's own path data, so `size` is the SVG's box and the
/// painted extent matches the board. `stroke` is the board's stroke width on
/// its 24-unit grid; without it the glyph's usual one is used (`.heavy`
/// weight asks for the 2.8 the check and cross pills use). Other symbols
/// (gear, book) are SF Symbols at `size` and `weight`.
struct IconImage: View {
    @Environment(\.layoutScale) private var k
    let systemName: String
    var size: CGFloat = 20
    var padSize: CGFloat?
    var weight: Font.Weight = .semibold
    var stroke: CGFloat?

    private var points: CGFloat { k > 1 ? (padSize ?? (size * Layout.padScale).rounded()) : size }

    var body: some View {
        if let glyph = BoardGlyph(symbol: systemName) {
            BoardGlyphShape(glyph)
                .boardStroke(stroke ?? (weight == .heavy ? 2.8 : glyph.defaultStroke), side: points)
                .frame(width: points, height: points)
                .accessibilityHidden(true)
        } else {
            Image(systemName: systemName)
                .font(.system(size: points, weight: weight))
                .accessibilityHidden(true)
        }
    }
}

/// Fades on press; the boards have no other pressed state.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.8 : 1)
    }
}

// MARK: - Buttons

/// The full-width action: 58 high, radius 20 (iPad 68 / 24, label 22, icon
/// 26, gap 12; `.tall` is the 72pt button on Review and Summary).
///
/// `.primary` is the green fill (Start, Submit, Begin, Got it). `.wrong` is
/// the red Again button with its subline ("3 cards from now"), 64 high.
/// `.outlined` is the green outline (Copy list).
struct PrimaryButton: View {
    enum Kind {
        case primary
        case wrong(subline: String)
        case outlined
    }

    /// iPad height: Home, Session start and the sheets draw 68; Review front
    /// and Summary draw 72. The iPhone height is 58 either way.
    enum Height {
        case standard
        case tall
    }

    @Environment(\.layoutScale) private var k
    let title: String
    var kind: Kind = .primary
    var leadingIcon: String?
    var trailingIcon: String?
    var isEnabled = true
    var height: Height = .standard
    let action: () -> Void

    init(
        _ title: String,
        kind: Kind = .primary,
        leadingIcon: String? = nil,
        trailingIcon: String? = nil,
        isEnabled: Bool = true,
        height: Height = .standard,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.kind = kind
        self.leadingIcon = leadingIcon
        self.trailingIcon = trailingIcon
        self.isEnabled = isEnabled
        self.height = height
        self.action = action
    }

    var body: some View {
        Button(action: action) { label }
            .buttonStyle(PressableStyle())
            .disabled(!isEnabled)
            .opacity(isEnabled ? 1 : 0.45)
    }

    private var isWrong: Bool { if case .wrong = kind { true } else { false } }

    private var shape: RoundedRectangle {
        // The Again button is a grade-size button: 88 high, radius 26.
        RoundedRectangle(cornerRadius: isWrong ? Layout.pick(Theme.Radius.button, 26, k) : Layout.radius(Theme.Radius.button, k))
    }

    private var label: some View {
        content
            .frame(maxWidth: .infinity, minHeight: buttonHeight)
            .background(fill, in: shape)
            .overlay { if case .outlined = kind { shape.strokeBorder(Theme.primary, lineWidth: 1.5) } }
            .contentShape(shape)
    }

    @ViewBuilder private var content: some View {
        switch kind {
        case .wrong(let subline):
            VStack(spacing: 2) {
                Text(title).typeStyle(TypeScale.buttonLabel.padded(23))
                Text(subline).typeStyle(TypeScale.caption, color: Color.white.opacity(0.9))
            }
            .foregroundStyle(Theme.onPrimary)
        case .primary, .outlined:
            HStack(spacing: Layout.pick(10, 12, k)) {
                if let leadingIcon { IconImage(systemName: leadingIcon, size: 22, padSize: 26) }
                Text(title).typeStyle(TypeScale.buttonLabel)
                if let trailingIcon { IconImage(systemName: trailingIcon, size: 22, padSize: 26) }
            }
            .padding(.horizontal, Layout.pick(16, 22, k))
            .foregroundStyle(isOutlined ? Theme.primary : Theme.onPrimary)
        }
    }

    private var isOutlined: Bool { if case .outlined = kind { true } else { false } }
    private var buttonHeight: CGFloat {
        if isWrong { return Layout.pick(Theme.Space.gradeHeight, 88, k) }
        return Layout.pick(Theme.Space.primaryActionHeight, height == .tall ? 72 : 68, k)
    }
    private var fill: Color {
        switch kind {
        case .primary: Theme.primary
        case .wrong: Theme.wrong
        case .outlined: .clear
        }
    }
}

/// One of Hard / Good / Easy, with the interval it schedules ("4 D").
/// `isEmphasised` is Good: filled green; the others are white.
struct GradeButton: View {
    @Environment(\.layoutScale) private var k
    let title: String
    let interval: String
    var isEmphasised = false
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.pick(Theme.Radius.button, 26, k))
        Button(action: action) {
            VStack(spacing: 2) {
                Text(title).typeStyle(TypeScale.gradeLabel)
                Text(interval).typeStyle(
                    TypeScale.captionNumber,
                    color: isEmphasised ? Theme.onPrimarySecondary : Theme.secondary
                )
            }
            .foregroundStyle(isEmphasised ? Theme.onPrimary : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: Layout.pick(Theme.Space.gradeHeight, 88, k))
            .background(isEmphasised ? Theme.primary : Theme.surface, in: shape)
            .overlay { if !isEmphasised { shape.strokeBorder(Theme.border, lineWidth: 1) } }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(interval)")
    }
}

/// The 44x44 bordered button: gear, back chevron, close. `label` is the
/// VoiceOver name ("Settings", "Back").
///
/// iPad: 52 square, radius 16, glyph 26 on the Home and Grammar boards;
/// `.large` is Session start's 59 square, radius 19, glyph 30 (a 1.35x board).
/// The iPhone button is the same either way.
struct IconButton: View {
    enum Size {
        case standard
        case large
    }

    @Environment(\.layoutScale) private var k
    let systemName: String
    let label: String
    var size: Size = .standard
    let action: () -> Void

    init(_ systemName: String, label: String, size: Size = .standard, action: @escaping () -> Void) {
        self.systemName = systemName
        self.label = label
        self.size = size
        self.action = action
    }

    private var isLarge: Bool { size == .large && k > 1 }

    var body: some View {
        let side = isLarge ? 59 : Layout.pick(Theme.Space.touchTarget, 52, k)
        let radius = isLarge ? 19 : Layout.radius(Theme.Radius.icon, k)
        Button(action: action) {
            glyph
                .foregroundStyle(Theme.ink)
                .frame(width: side, height: side)
                .overlay {
                    RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(Theme.border, lineWidth: 1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }

    /// The boards' SVG icons sit in a 22 box (iPad 26, `.large` 30); the SF
    /// Symbols (gear) are sized to paint the same.
    @ViewBuilder private var glyph: some View {
        if BoardGlyph.isDrawn(systemName) {
            IconImage(systemName: systemName, size: 22, padSize: isLarge ? 30 : 26, stroke: 2.2)
        } else {
            IconImage(systemName: systemName, size: 20, padSize: 24)
        }
    }
}

/// The text twin of `IconButton`: "Done" on Settings.
struct BorderedTextButton: View {
    @Environment(\.layoutScale) private var k
    let title: String
    let action: () -> Void

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .typeStyle(TypeScale.searchInput.withWeight(.extraBold).padded(18), color: Theme.ink)
                // The board's width is the label plus its padding plus the border.
                .padding(.horizontal, Layout.pick(20, 26, k) + 1)
                .frame(minHeight: Layout.pick(Theme.Space.touchTarget, 52, k))
                .overlay {
                    RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.icon, k))
                        .strokeBorder(Theme.border, lineWidth: 1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Containers

/// White container with a 1px border (named SurfaceCard because the model layer owns `Card`). Radius 24 for cards, 32 for hero
/// cards; padding 0 for a card that holds full-bleed rows. `radius` is the
/// iPhone token; the iPad board's radius follows from it (`Layout.radius`).
/// `padding` is the iPhone padding; on iPad it is multiplied by 1.35 unless
/// `padPadding` gives the iPad board's value (Home's progress card: 28).
///
/// The border is drawn outside the padding, as the boards' CSS does: a card
/// with `padding: 18` is the content plus 18 on every side plus the 1pt
/// border, so pass the board's padding as it is.
struct SurfaceCard<Content: View>: View {
    @Environment(\.layoutScale) private var k
    var radius: CGFloat
    var padding: CGFloat
    var padPadding: CGFloat?
    var content: Content

    init(
        radius: CGFloat = Theme.Radius.card,
        padding: CGFloat = 18,
        padPadding: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.radius = radius
        self.padding = padding
        self.padPadding = padPadding
        self.content = content()
    }

    var body: some View {
        content
            .padding(k > 1 ? (padPadding ?? padding * k) : padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .borderedSurface(radius: Layout.radius(radius, k))
    }
}

extension View {
    /// A surface with a hairline border drawn outside the view's own padding
    /// (CSS `border` on a content-box): the result is `lineWidth` larger on
    /// every side than the view, and the content is not moved by the border.
    func borderedSurface(
        radius: CGFloat,
        fill: Color = Theme.surface,
        border: Color = Theme.border,
        lineWidth: CGFloat = 1
    ) -> some View {
        padding(lineWidth)
            .background(fill, in: RoundedRectangle(cornerRadius: radius))
            .overlay {
                RoundedRectangle(cornerRadius: radius).strokeBorder(border, lineWidth: lineWidth)
            }
    }
}

/// The 1px rule inside a card.
struct CardDivider: View {
    var body: some View {
        Rectangle().fill(Theme.border).frame(height: 1)
    }
}

/// A card that is one tap: icon chip, title, subline, chevron. The Home
/// Grammar card: 76 high on iPhone, 96 on iPad (title 17 / 22, subline 13 /
/// 16, chevron 20, line boxes 22 + 18 and 27 + 21 with a 2pt gap).
struct NavCard: View {
    @Environment(\.layoutScale) private var k
    let systemImage: String
    let title: String
    let subtitle: String
    let accessibilityLabel: String
    /// Replaces the 76 / 96 minimum height (final points). The board's
    /// card is a flex item that gives up a few points when its page is tight;
    /// the screen passes the shortened height then.
    var minHeight: CGFloat?
    let action: () -> Void

    /// The card's drawn height when nothing squeezes it.
    static func naturalHeight(k: CGFloat) -> CGFloat { Layout.pick(76, 96, k) }

    var body: some View {
        let radius = Layout.radius(Theme.Radius.card, k)
        Button(action: action) {
            HStack(spacing: Layout.pick(14, 22, k)) {
                IconChip(systemName: systemImage, side: Layout.pick(44, 56, k), radius: Layout.pick(14, 18, k))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .typeStyle(TypeScale.navTitle, color: Theme.ink)
                        .frame(height: Layout.pick(22, 27, k), alignment: .leading)
                    Text(subtitle)
                        .typeStyle(TypeScale.caption, color: Theme.secondary)
                        .frame(height: Layout.pick(18, 21, k), alignment: .leading)
                }
                Spacer(minLength: 0)
                IconImage(systemName: Icon.forward, size: 20, padSize: 20, stroke: 2.2).foregroundStyle(Theme.secondary)
            }
            .padding(.horizontal, Layout.pick(16, 24, k))
            .frame(maxWidth: .infinity, minHeight: minHeight ?? Self.naturalHeight(k: k))
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(Theme.border, lineWidth: 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }
}

/// A soft-green rounded square holding an icon (Grammar card, mode tiles,
/// empty state). `side`, `radius` and `glyph` are final points: the caller
/// picks them per device class. The glyph defaults to half the chip.
struct IconChip: View {
    let systemName: String
    var side: CGFloat = 44
    var radius: CGFloat = Theme.Radius.icon
    var fill: Color = Theme.chip
    var ink: Color = Theme.primary
    var glyph: CGFloat?

    private var glyphSize: CGFloat {
        glyph ?? (side >= 52 ? (side * 0.46).rounded() : 20)
    }

    var body: some View {
        IconImage(systemName: systemName, size: glyphSize, padSize: glyphSize)
            .foregroundStyle(ink)
            .frame(width: side, height: side)
            .background(fill, in: RoundedRectangle(cornerRadius: radius))
    }
}

/// The grabber at the top of the Why? sheet.
struct SheetGrabber: View {
    @Environment(\.layoutScale) private var k

    var body: some View {
        Capsule()
            .fill(Theme.sheetHandle)
            .frame(width: Layout.pick(40, 54, k), height: Layout.pick(5, 7, k))
            .accessibilityHidden(true)
    }
}

/// The empty-results icon: a magnifier with a diagonal slash inside the lens
/// (the board's "no match" glyph). `size` is the SVG's box; the line scales
/// with it.
struct SlashedMagnifier: View {
    var size: CGFloat = 30
    var stroke: CGFloat = 2.2

    var body: some View {
        ZStack {
            BoardGlyphShape(.magnifier).boardStroke(stroke, side: size)
            BoardGlyphShape(data: "M8 8l6 6").boardStroke(stroke, side: size)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Centred empty result: icon, title, body, outlined pill button.
///
/// The icon sits in a soft-green chip (72, iPad 97). `systemImage` is an SF
/// Symbol name drawn like any `IconImage`; `Icon.search` draws the board's
/// slashed magnifier. For anything else pass a view with `icon:`; it is drawn
/// in the chip's green at the chip's glyph size (30, iPad 40), which is the
/// `size` to give it.
struct EmptyState: View {
    @Environment(\.layoutScale) private var k
    let title: String
    let message: String
    let buttonTitle: String
    let action: () -> Void
    private let icon: AnyView

    init(
        systemImage: String,
        title: String,
        message: String,
        buttonTitle: String,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.message = message
        self.buttonTitle = buttonTitle
        self.action = action
        icon = AnyView(EmptyStateGlyph(systemName: systemImage))
    }

    init<IconContent: View>(
        title: String,
        message: String,
        buttonTitle: String,
        action: @escaping () -> Void,
        @ViewBuilder icon: () -> IconContent
    ) {
        self.title = title
        self.message = message
        self.buttonTitle = buttonTitle
        self.action = action
        self.icon = AnyView(icon())
    }

    var body: some View {
        VStack(spacing: Layout.pick(10, 14, k)) {
            icon
                .foregroundStyle(Theme.primary)
                .frame(width: Layout.pick(72, 97, k), height: Layout.pick(72, 97, k))
                .background(Theme.chip, in: RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.card, k)))
            Text(title)
                .typeStyle(TypeScale.heading, color: Theme.ink)
                .multilineTextAlignment(.center)
                .padding(.top, Layout.pick(8, 11, k))
            Text(message)
                // The board's message line box is 22 (iPad 30), not the body's 20 (28).
                .typeStyle(TypeScale.body.withLineHeight(22, pad: 30), color: Theme.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: Layout.pick(280, 378, k))
            Button(action: action) {
                Text(buttonTitle)
                    .typeStyle(TypeScale.searchInput.withWeight(.extraBold).padded(22), color: Theme.primary)
                    // Label plus padding plus the 1.5 border, as the board's width.
                    .padding(.horizontal, Layout.pick(24, 32, k) + 1.5)
                    .frame(minHeight: Layout.pick(48, 65, k))
                    .overlay { Capsule().strokeBorder(Theme.primary, lineWidth: 1.5) }
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())
            .padding(.top, Layout.pick(10, 14, k))
        }
        .frame(maxWidth: .infinity)
    }
}

/// The icon inside an `EmptyState`'s chip: the slashed magnifier for
/// `Icon.search`, otherwise the symbol at the chip's 30 (iPad 40) glyph size.
private struct EmptyStateGlyph: View {
    @Environment(\.layoutScale) private var k
    let systemName: String

    var body: some View {
        if systemName == Icon.search {
            SlashedMagnifier(size: Layout.pick(30, 40, k))
        } else {
            IconImage(systemName: systemName, size: 30, padSize: 40)
        }
    }
}

// MARK: - Progress

/// A learned / total bar, optionally with its title and count underneath
/// ("A1" ... "238/510"). `accessibilityLabel` is the bar's name
/// ("A1 words learned").
struct ProgressBar: View {
    @Environment(\.layoutScale) private var k
    let value: Int
    let total: Int
    var title: String?
    var valueText: String?
    let accessibilityLabel: String

    init(
        value: Int,
        total: Int,
        title: String? = nil,
        valueText: String? = nil,
        accessibilityLabel: String
    ) {
        self.value = value
        self.total = total
        self.title = title
        self.valueText = valueText
        self.accessibilityLabel = accessibilityLabel
    }

    private var fraction: Double {
        total > 0 ? min(max(Double(value) / Double(total), 0), 1) : 0
    }

    var body: some View {
        VStack(spacing: Layout.pick(8, 12, k)) {
            Capsule()
                .fill(Theme.track)
                .frame(height: Layout.pick(10, 14, k))
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule().fill(Theme.primary).frame(width: proxy.size.width * fraction)
                    }
                }
            if title != nil || valueText != nil {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if let title {
                        Text(title).typeStyle(TypeScale.label, color: Theme.ink)
                            .frame(height: Layout.pick(20, 24, k))
                    }
                    Spacer(minLength: 0)
                    Text(valueText ?? "\(value)/\(total)")
                        .typeStyle(TypeScale.secondaryNumber, color: Theme.secondary)
                        .frame(height: Layout.pick(20, 24, k))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue("\(value) of \(total)")
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// A home-screen figure with its caption. Kept for the current Home screen;
/// goes when Home is rebuilt from the new components.
struct StatBlock: View {
    let value: String
    var suffix: String?
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(value).typeStyle(TypeScale.figure, color: Theme.ink)
                if let suffix {
                    Text(suffix).typeStyle(TypeScale.secondary, color: Theme.placeholder)
                }
            }
            Text(caption).labelStyle(Theme.placeholder)
        }
    }
}
