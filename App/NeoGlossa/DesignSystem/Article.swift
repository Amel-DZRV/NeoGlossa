import SwiftUI

// Everything that shows der / die / das: the text with its line cue, pills,
// tap tiles, the Why? example chips and the back-of-card hero.

/// The line under an article: solid, double or dashed, so the gender never
/// relies on colour alone. Thickness follows the type size, as in the boards
/// (13pt chip 2px, 20pt tile 3px, 64pt hero 4px; double adds 2px).
struct LineCue: View {
    let cue: Gender.Cue?
    let color: Color
    /// Font size of the text it sits under, in design points.
    let fontSize: CGFloat

    /// Stroke height of a solid or dashed cue.
    static func thickness(forFontSize size: CGFloat) -> CGFloat {
        size >= 60 ? 4 : (size >= 18 ? 3 : 2)
    }

    /// Total height: a double cue is 2px taller than a solid one (3 at the
    /// smallest size), like the CSS `double` border it mirrors.
    static func totalHeight(for cue: Gender.Cue?, fontSize size: CGFloat) -> CGFloat {
        let base = thickness(forFontSize: size)
        return cue == .double ? (base == 2 ? 3 : base + 2) : base
    }

    @Environment(\.layoutScale) private var k

    var body: some View {
        let base = Self.thickness(forFontSize: fontSize) * k
        switch cue {
        case .double:
            let total = Self.totalHeight(for: .double, fontSize: fontSize) * k
            let stripe = (total / 3).rounded()
            VStack(spacing: total - 2 * stripe) {
                Rectangle().fill(color).frame(height: stripe)
                Rectangle().fill(color).frame(height: stripe)
            }
        case .dashed:
            DashedLine()
                .stroke(color, style: StrokeStyle(lineWidth: base, dash: [base * 2, base * 1.5]))
                .frame(height: base)
        default:
            Rectangle().fill(color).frame(height: base)
        }
    }
}

private struct DashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

/// An article in its gender colour, over its line cue. `size` is the design
/// point size (the iPad scale is applied for you).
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

    var body: some View {
        let style = TypeStyle(size, .extraBold, tracking: -0.03)
        let color = gender?.text ?? Theme.ink
        let cueHeight = LineCue.totalHeight(for: gender?.cue, fontSize: size) * k
        let gap = (size >= 60 ? 2 : 1) * k
        Text(article)
            .font(style.font(scale: k))
            .tracking(style.tracking * size * k)
            .foregroundStyle(color)
            .padding(.bottom, cueHeight + gap)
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
                    .typeStyle(TypeScale.chip, color: gender.text)
                    .padding(.horizontal, 12 * k)
                    .padding(.vertical, 4 * k)
            } else {
                ArticleText(gender.rawValue, gender: gender, size: size)
                    .padding(.horizontal, (size > 13 ? 12 : 9) * k)
                    .padding(.vertical, (size > 13 ? 5 : 3) * k)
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
                    .frame(maxWidth: .infinity, minHeight: 96 * k)
                    .background(gender.bg, in: RoundedRectangle(cornerRadius: Theme.Radius.card * k))
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(gender.rawValue)
        case .summary:
            ArticleText(gender.rawValue, gender: gender, size: 20)
                .frame(width: 56 * k, height: 56 * k)
                .background(gender.bg, in: RoundedRectangle(cornerRadius: Theme.Radius.field * k))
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
        HStack(alignment: .firstTextBaseline, spacing: 6 * k) {
            ArticleText(gender.rawValue, gender: gender, size: 16)
            Text(noun).typeStyle(TypeStyle(16, .extraBold), color: Theme.ink)
        }
        .padding(.horizontal, 12 * k)
        .padding(.vertical, 6 * k)
        .background(gender.bg, in: RoundedRectangle(cornerRadius: Theme.Radius.icon * k))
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
        VStack(spacing: 10 * k) {
            ArticleText(gender.rawValue, gender: gender, size: 64)
            Text(noun)
                .typeStyle(TypeScale.noun, color: Theme.ink)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .padding(.top, 6 * k)
            HStack(spacing: 12 * k) {
                Text("\(gender.label) · \(gender.rawValue)")
                    .typeStyle(TypeScale.secondary, color: Theme.secondary)
                if let onWhy {
                    Button(action: onWhy) {
                        Text("Why?")
                            .typeStyle(TypeScale.chip, color: Theme.ink)
                            .padding(.horizontal, 14 * k)
                            .frame(minHeight: Theme.Space.touchTarget * k)
                            .background(Theme.surface, in: Capsule())
                            .overlay { Capsule().strokeBorder(Theme.border, lineWidth: 1) }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.top, 6 * k)
        }
        .padding(.horizontal, 16 * k)
        .padding(.vertical, 24 * k)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(gender.bg, in: RoundedRectangle(cornerRadius: Theme.Radius.hero * k))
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
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.card * k)
        Button(action: action) {
            Text(title)
                .typeStyle(TypeScale.gradeLabel, color: Theme.ink)
                .padding(.horizontal, 6 * k)
                .frame(maxWidth: .infinity, minHeight: 84 * k)
                .background(Theme.surface, in: shape)
                .overlay { shape.strokeBorder(Theme.border, lineWidth: 1) }
                .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
    }
}
