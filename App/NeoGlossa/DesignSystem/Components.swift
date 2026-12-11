import SwiftUI

// Shared building blocks. Every metric is the iPhone board's value times the
// environment's `layoutScale` (1 on iPhone, 1.35 on iPad), so a component is
// drawn once and adapts. See Article.swift, Study.swift and Input.swift for
// the rest of the library.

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
    static let copy = "doc.on.doc"
    static let star = "star"
    static let starFilled = "star.fill"
    static let plus = "plus"
    static let minus = "minus"
    static let arrow = "arrow.right"
    static let search = "magnifyingglass"
}

/// A bordered icon, sized for the boards' 2.2px strokes.
struct IconImage: View {
    @Environment(\.layoutScale) private var k
    let systemName: String
    var size: CGFloat = 20
    var weight: Font.Weight = .semibold

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * k, weight: weight))
            .accessibilityHidden(true)
    }
}

/// Fades on press; the boards have no other pressed state.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.8 : 1)
    }
}

// MARK: - Buttons

/// The full-width action: 58 high, radius 20.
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

    @Environment(\.layoutScale) private var k
    let title: String
    var kind: Kind = .primary
    var leadingIcon: String?
    var trailingIcon: String?
    var isEnabled = true
    let action: () -> Void

    init(
        _ title: String,
        kind: Kind = .primary,
        leadingIcon: String? = nil,
        trailingIcon: String? = nil,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.kind = kind
        self.leadingIcon = leadingIcon
        self.trailingIcon = trailingIcon
        self.isEnabled = isEnabled
        self.action = action
    }

    var body: some View {
        Button(action: action) { label }
            .buttonStyle(PressableStyle())
            .disabled(!isEnabled)
            .opacity(isEnabled ? 1 : 0.45)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Theme.Radius.button * k)
    }

    private var label: some View {
        content
            .frame(maxWidth: .infinity, minHeight: height * k)
            .background(fill, in: shape)
            .overlay { if case .outlined = kind { shape.strokeBorder(Theme.primary, lineWidth: 1.5) } }
            .contentShape(shape)
    }

    @ViewBuilder private var content: some View {
        switch kind {
        case .wrong(let subline):
            VStack(spacing: 2 * k) {
                Text(title).typeStyle(TypeScale.buttonLabel)
                Text(subline).typeStyle(TypeScale.caption, color: Color.white.opacity(0.9))
            }
            .foregroundStyle(Theme.onPrimary)
        case .primary, .outlined:
            HStack(spacing: 10 * k) {
                if let leadingIcon { IconImage(systemName: leadingIcon, size: 22) }
                Text(title).typeStyle(TypeScale.buttonLabel)
                if let trailingIcon { IconImage(systemName: trailingIcon, size: 22) }
            }
            .padding(.horizontal, 16 * k)
            .foregroundStyle(isOutlined ? Theme.primary : Theme.onPrimary)
        }
    }

    private var isOutlined: Bool { if case .outlined = kind { true } else { false } }
    private var height: CGFloat {
        if case .wrong = kind { Theme.Space.gradeHeight } else { Theme.Space.primaryActionHeight }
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
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.button * k)
        Button(action: action) {
            VStack(spacing: 2 * k) {
                Text(title).typeStyle(TypeScale.gradeLabel)
                Text(interval).typeStyle(
                    TypeScale.captionNumber,
                    color: isEmphasised ? Theme.onPrimarySecondary : Theme.secondary
                )
            }
            .foregroundStyle(isEmphasised ? Theme.onPrimary : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: Theme.Space.gradeHeight * k)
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
struct IconButton: View {
    @Environment(\.layoutScale) private var k
    let systemName: String
    let label: String
    let action: () -> Void

    init(_ systemName: String, label: String, action: @escaping () -> Void) {
        self.systemName = systemName
        self.label = label
        self.action = action
    }

    var body: some View {
        let side = Layout.pick(Theme.Space.touchTarget, 52, k)
        Button(action: action) {
            IconImage(systemName: systemName, size: 20)
                .foregroundStyle(Theme.ink)
                .frame(width: side, height: side)
                .overlay {
                    RoundedRectangle(cornerRadius: Layout.pick(Theme.Radius.icon, 16, k))
                        .strokeBorder(Theme.border, lineWidth: 1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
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
                .typeStyle(TypeScale.searchInput.withWeight(.extraBold), color: Theme.ink)
                .padding(.horizontal, 20 * k)
                .frame(minHeight: Layout.pick(Theme.Space.touchTarget, 52, k))
                .overlay {
                    RoundedRectangle(cornerRadius: Layout.pick(Theme.Radius.icon, 16, k))
                        .strokeBorder(Theme.border, lineWidth: 1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Containers

/// White container with a 1px border (named SurfaceCard because the model layer owns `Card`). Radius 24 for cards, 32 for hero
/// cards; padding 0 for a card that holds full-bleed rows.
struct SurfaceCard<Content: View>: View {
    @Environment(\.layoutScale) private var k
    var radius: CGFloat
    var padding: CGFloat
    var content: Content

    init(
        radius: CGFloat = Theme.Radius.card,
        padding: CGFloat = 18,
        @ViewBuilder content: () -> Content
    ) {
        self.radius = radius
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding * k)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: radius * k))
            .overlay {
                RoundedRectangle(cornerRadius: radius * k).strokeBorder(Theme.border, lineWidth: 1)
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
/// Grammar card.
struct NavCard: View {
    @Environment(\.layoutScale) private var k
    let systemImage: String
    let title: String
    let subtitle: String
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        let radius = Theme.Radius.card * k
        Button(action: action) {
            HStack(spacing: Layout.pick(14, 22, k)) {
                IconChip(systemName: systemImage, side: Layout.pick(44, 56, k), radius: Layout.pick(14, 18, k))
                VStack(alignment: .leading, spacing: 2 * k) {
                    Text(title).typeStyle(TypeScale.cardTitle, color: Theme.ink)
                    Text(subtitle).typeStyle(TypeScale.caption, color: Theme.secondary)
                }
                Spacer(minLength: 0)
                IconImage(systemName: Icon.forward, size: 18).foregroundStyle(Theme.secondary)
            }
            .padding(.horizontal, 16 * k)
            .frame(maxWidth: .infinity, minHeight: 76 * k)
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
/// empty state).
struct IconChip: View {
    let systemName: String
    var side: CGFloat = 44
    var radius: CGFloat = Theme.Radius.icon
    var fill: Color = Theme.chip
    var ink: Color = Theme.primary

    var body: some View {
        IconImage(systemName: systemName, size: side >= 52 ? 24 : 20)
            .foregroundStyle(ink)
            .frame(width: side, height: side)
            .background(fill, in: RoundedRectangle(cornerRadius: radius))
    }
}

/// The grabber at the top of the Why? sheet.
struct SheetGrabber: View {
    var body: some View {
        Capsule()
            .fill(Theme.sheetHandle)
            .frame(width: 40, height: 5)
            .accessibilityHidden(true)
    }
}

/// Centred empty result: icon, title, body, outlined pill button.
struct EmptyState: View {
    @Environment(\.layoutScale) private var k
    let systemImage: String
    let title: String
    let message: String
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 10 * k) {
            IconChip(systemName: systemImage, side: 72 * k, radius: Theme.Radius.card * k)
            Text(title)
                .typeStyle(TypeScale.heading, color: Theme.ink)
                .multilineTextAlignment(.center)
                .padding(.top, 8 * k)
            Text(message)
                .typeStyle(TypeScale.body, color: Theme.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280 * k)
            Button(action: action) {
                Text(buttonTitle)
                    .typeStyle(TypeScale.searchInput.withWeight(.extraBold), color: Theme.primary)
                    .padding(.horizontal, 24 * k)
                    .frame(minHeight: 48 * k)
                    .overlay { Capsule().strokeBorder(Theme.primary, lineWidth: 1.5) }
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())
            .padding(.top, 10 * k)
        }
        .frame(maxWidth: .infinity)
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
        VStack(spacing: 8 * k) {
            Capsule()
                .fill(Theme.track)
                .frame(height: Layout.pick(10, 14, k))
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule().fill(Theme.primary).frame(width: proxy.size.width * fraction)
                    }
                }
            if title != nil || valueText != nil {
                HStack(alignment: .firstTextBaseline, spacing: 8 * k) {
                    if let title { Text(title).typeStyle(TypeScale.label, color: Theme.ink) }
                    Spacer(minLength: 0)
                    Text(valueText ?? "\(value)/\(total)")
                        .typeStyle(TypeScale.secondaryNumber, color: Theme.secondary)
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
