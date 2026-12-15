import SwiftUI

// Everything that shows der / die / das: the text with its line cue, pills,
// tap tiles, the Why? example chips and the back-of-card hero.

/// The line under an article: solid, double or dashed, so the gender never
/// relies on colour alone. Thickness follows the type size, as in the boards
/// (13pt chip 2px, 20pt tile 3px, 64pt hero 4px; double adds 2px). The iPad
/// boards keep the same thickness up to 46pt text and draw the 104pt hero
/// at 6px.
struct LineCue: View {
    let cue: Gender.Cue?
    let color: Color
    /// Font size of the text it sits under, in design points.
    let fontSize: CGFloat

    /// iPad factor: only the hero (64 -> 104pt) gets a thicker line.
    static func padFactor(forFontSize size: CGFloat) -> CGFloat { size >= 60 ? 1.5 : 1 }

    /// Stroke height of a solid or dashed cue.
    static func thickness(forFontSize size: CGFloat) -> CGFloat {
        size >= 60 ? 4 : (size >= 16 ? 3 : 2)
    }

    /// Total height: a double cue is 2px taller than a solid one (3 at the
    /// smallest size), like the CSS `double` border it mirrors.
    static func totalHeight(for cue: Gender.Cue?, fontSize size: CGFloat) -> CGFloat {
        let base = thickness(forFontSize: size)
        return cue == .double ? (base == 2 ? 3 : base + 2) : base
    }

    @Environment(\.layoutScale) private var k

    var body: some View {
        let factor = k > 1 ? Self.padFactor(forFontSize: fontSize) : 1
        let base = Self.thickness(forFontSize: fontSize) * factor
        switch cue {
        case .double:
            let total = Self.totalHeight(for: .double, fontSize: fontSize) * factor
            let stripe = (total / 3).rounded()
            VStack(spacing: total - 2 * stripe) {
                Rectangle().fill(color).frame(height: stripe)
                Rectangle().fill(color).frame(height: stripe)
            }
        case .dashed:
            DashedLine(thickness: base)
                .fill(color)
                .frame(height: base)
        default:
            Rectangle().fill(color).frame(height: base)
        }
    }
}

/// A dashed line whose whole dashes fill the width, like the boards'
/// (Chrome) dashed border: the first dash starts at the left edge and the last
/// ends at the right edge. The dash stays at the board's length (6pt up to a
/// 3pt line, twice the thickness above) and the gaps absorb the rest; the
/// number of dashes is whatever puts the gaps nearest half a dash. The boards
/// show 6 dashes on the 32pt iPhone tile, 9 on the 46pt iPad tile, 4 on the
/// Why? chips and the 20pt summary tile, 3 on the Nouns tile pills.
struct DashedLine: Shape {
    let thickness: CGFloat

    /// Dash length and gap that fill `width` with whole dashes.
    static func pattern(width: CGFloat, thickness: CGFloat) -> (count: Int, dash: CGFloat, gap: CGFloat) {
        guard width > 0 else { return (0, 0, 0) }
        let dash = max(2 * thickness, 6)
        let target = dash / 2
        let minimum = dash / 4
        guard width > dash + minimum else { return (1, width, 0) }
        var count = Int(((width + target) / (dash + target)).rounded())
        count = max(1, min(count, Int(((width + minimum) / (dash + minimum)).rounded(.down))))
        guard count > 1 else { return (1, min(dash, width), 0) }
        return (count, dash, (width - CGFloat(count) * dash) / CGFloat(count - 1))
    }

    func path(in rect: CGRect) -> Path {
        let (count, dash, gap) = Self.pattern(width: rect.width, thickness: thickness)
        var path = Path()
        for index in 0..<count {
            let x = rect.minX + CGFloat(index) * (dash + gap)
            path.addRect(CGRect(x: x, y: rect.minY, width: dash, height: rect.height))
        }
        return path
    }
}

/// An article in its gender colour, over its line cue. `size` is the iPhone
/// point size; the iPad board's size follows from it (13 -> 15, 16 -> 22,
/// 20 -> 28, 32 -> 46, 64 -> 104).
///
/// The text sits in the board's line box (16 / 22 / 24 / 36 / 70 on iPhone,
/// 20 / 30 / 34 / 52 / 112 on iPad); the cue is a border under it, so it adds
/// its own height, after 1pt of padding on the small sizes and 2pt on the
/// hero.
///
/// Verbs and prepositions pass `gender: nil`: plain ink with a neutral
/// underline, so the coloured nouns read as a category, not decoration.
struct ArticleText: View {
    @Environment(\.layoutScale) private var k
    let article: String
    var gender: Gender?
    var size: CGFloat

    init(_ article: String, gender: Gender?, size: CGFloat = 20) {
        self.article = article
        self.gender = gender
        self.size = size
    }

    /// The iPad board's point size for an iPhone article size.
    static func padSize(for size: CGFloat) -> CGFloat {
        switch size {
        case 13: 15
        case 16: 22
        case 20: 28
        case 32: 46
        case 64: 104
        default: (size * Layout.padScale).rounded()
        }
    }

    /// The board's line box for an iPhone article size (iPhone, iPad).
    static func lineHeights(for size: CGFloat) -> (phone: CGFloat, pad: CGFloat) {
        switch size {
        case 13: (16, 20)
        case 16: (22, 30)
        case 20: (24, 34)
        case 32: (36, 52)
        case 64: (70, 112)
        default: ((size * 1.12).rounded(), (padSize(for: size) * 1.12).rounded())
        }
    }

    /// Padding between the text and its cue: the boards pad 1pt on the 13pt
    /// pills, 2pt on the 64pt hero and nothing elsewhere.
    static func cueGap(for size: CGFloat) -> CGFloat {
        switch size {
        case ..<14: 1
        case 60...: 2
        default: 0
        }
    }

    var body: some View {
        let lines = Self.lineHeights(for: size)
        // Only the answer tile (32) and the hero (64) carry -0.03em in the
        // boards; the pills, chips and summary tile have none, and the width
        // of the text is the width of its cue.
        let style = TypeStyle(
            size, .extraBold, tracking: size >= 30 ? -0.03 : 0, pad: Self.padSize(for: size),
            lineHeight: lines.phone, padLineHeight: lines.pad
        )
        let color = gender?.text ?? Theme.ink
        let factor = k > 1 ? LineCue.padFactor(forFontSize: size) : 1
        let cueHeight = LineCue.totalHeight(for: gender?.cue, fontSize: size) * factor
        Text(article)
            .typeStyle(style, color: color)
            .padding(.bottom, cueHeight + Self.cueGap(for: size))
            .overlay(alignment: .bottom) {
                LineCue(cue: gender?.cue ?? .solid, color: gender?.text ?? Theme.placeholder, fontSize: size)
            }
            .accessibilityLabel(article)
    }
}

/// A gender pill. With no `label` it shows the article with its cue ("der"
/// on the Nouns tile); with one it shows plain text on the gender's
/// background ("masculine" in the Why? sheet).
struct GenderPill: View {
    @Environment(\.layoutScale) private var k
    let gender: Gender
    var label: String?
    var size: CGFloat

    init(_ gender: Gender, label: String? = nil, size: CGFloat = 13) {
        self.gender = gender
        self.label = label
        self.size = size
    }

    var body: some View {
        Group {
            if let label {
                Text(label)
                    .typeStyle(TypeScale.chip.padded(19, lineHeight: 27), color: gender.text)
                    .padding(.horizontal, Layout.pick(12, 16, k))
                    .padding(.vertical, Layout.pick(4, 5, k))
            } else {
                ArticleText(gender.rawValue, gender: gender, size: size)
                    .padding(.horizontal, Layout.pick(size > 13 ? 12 : 9, 12, k))
                    .padding(.vertical, Layout.pick(size > 13 ? 5 : 3, 5, k))
            }
        }
        .background(gender.bg, in: Capsule())
    }
}

/// The big der / die / das tile. `.tap` is the 96pt answer tile on the
/// spoken-article screen; `.summary` is the 56pt decorative tile on a missed
/// word's row.
struct ArticleTile: View {
    enum Variant { case tap, summary }

    @Environment(\.layoutScale) private var k
    let gender: Gender
    var variant: Variant
    var action: (() -> Void)?

    init(_ gender: Gender, variant: Variant = .tap, action: (() -> Void)? = nil) {
        self.gender = gender
        self.variant = variant
        self.action = action
    }

    var body: some View {
        switch variant {
        case .tap:
            Button { action?() } label: {
                ArticleText(gender.rawValue, gender: gender, size: 32)
                    // The board's tile has 6 (iPad 8) of bottom padding, so the
                    // label sits above the centre.
                    .padding(.bottom, Layout.pick(6, 8, k))
                    .frame(maxWidth: .infinity, minHeight: Layout.pick(96, 132, k))
                    .background(gender.bg, in: RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.card, k)))
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(gender.rawValue)
        case .summary:
            ArticleText(gender.rawValue, gender: gender, size: 20)
                .frame(width: Layout.pick(56, 76, k), height: Layout.pick(56, 76, k))
                .background(gender.bg, in: RoundedRectangle(cornerRadius: Layout.pick(Theme.Radius.field, 24, k)))
                .accessibilityHidden(true)
        }
    }
}

/// An example word in the Why? sheet: article with cue, then the noun, on
/// the gender's background.
struct ArticleChip: View {
    @Environment(\.layoutScale) private var k
    let gender: Gender
    let noun: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Layout.pick(6, 8, k)) {
            ArticleText(gender.rawValue, gender: gender, size: 16)
            Text(noun).typeStyle(TypeStyle(16, .extraBold, pad: 22, lineHeight: 22, padLineHeight: 30), color: Theme.ink)
        }
        .padding(.horizontal, Layout.pick(12, 16, k))
        .padding(.vertical, Layout.pick(6, 8, k))
        .background(gender.bg, in: RoundedRectangle(cornerRadius: Layout.pick(Theme.Radius.icon, 19, k)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(gender.rawValue) \(noun)")
    }
}

/// The back of a noun card: the article at 64 and the noun at 48 on a hero
/// card tinted in the gender's colour, with "masculine · der" and the
/// "Why?" chip. Pass `onWhy: nil` to hide the chip.
struct ArticleHeroCard: View {
    @Environment(\.layoutScale) private var k
    let gender: Gender
    let noun: String
    var onWhy: (() -> Void)?

    var body: some View {
        VStack(spacing: Layout.pick(10, 14, k)) {
            ArticleText(gender.rawValue, gender: gender, size: 64)
            Text(noun)
                .typeStyle(TypeScale.noun, color: Theme.ink)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .padding(.top, Layout.pick(6, 8, k))
            HStack(spacing: Layout.pick(12, 16, k)) {
                Text("\(gender.label) · \(gender.rawValue)")
                    .typeStyle(TypeScale.secondary.padded(18, lineHeight: 24), color: Theme.secondary)
                if let onWhy {
                    Button(action: onWhy) {
                        Text("Why?")
                            .typeStyle(TypeScale.chip, color: Theme.ink)
                            // Width is label + padding + the border.
                            .padding(.horizontal, Layout.pick(14, 20, k) + 1)
                            .frame(minHeight: Layout.pick(Theme.Space.touchTarget, 52, k))
                            .background(Theme.surface, in: Capsule())
                            .overlay { Capsule().strokeBorder(Theme.border, lineWidth: 1) }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.top, Layout.pick(6, 10, k))
        }
        .padding(.horizontal, Layout.pick(16, 24, k))
        .padding(.vertical, Layout.pick(24, 32, k))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(gender.bg, in: RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.hero, k)))
        .accessibilityElement(children: .contain)
    }
}

/// A neutral white answer tile (Akkusativ / Dativ / Two-way). No gender
/// colours: blue / pink / yellow only ever mean der / die / das.
struct ChoiceTile: View {
    @Environment(\.layoutScale) private var k
    let title: String
    let action: () -> Void

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.card, k))
        Button(action: action) {
            Text(title)
                .typeStyle(TypeScale.choiceLabel, color: Theme.ink)
                .padding(.horizontal, Layout.pick(6, 8, k))
                .frame(maxWidth: .infinity, minHeight: Layout.pick(84, 113, k))
                .background(Theme.surface, in: shape)
                .overlay { shape.strokeBorder(Theme.border, lineWidth: 1) }
                .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
    }
}
