import SwiftUI

// Home and Review components: mode tiles, the star calendar, the progress
// rail, chips, the verdict pill and the Settings stepper.

/// One of the four Home study modes. Single-select: selected is green with
/// white text and a checkmark; unselected is white with a border.
struct ModeTile: View {
    /// The line under the title.
    enum Detail {
        case none
        case text(String)
        /// Three der / die / das pills, for Nouns.
        case genderPills
    }

    @Environment(\.layoutScale) private var k
    let title: String
    let count: Int
    /// "due", or "new" on the first-run Home.
    var unit: String
    let systemImage: String
    var detail: Detail
    let isSelected: Bool
    let action: () -> Void

    init(
        title: String,
        count: Int,
        unit: String = "due",
        systemImage: String,
        detail: Detail = .none,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.count = count
        self.unit = unit
        self.systemImage = systemImage
        self.detail = detail
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.card, k))
        let ink = isSelected ? Theme.onPrimary : Theme.ink
        let sub = isSelected ? Theme.onPrimarySecondary : Theme.secondary
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    IconChip(
                        systemName: systemImage,
                        side: Layout.pick(36, 52, k),
                        radius: Layout.pick(Theme.Radius.chipIcon, 18, k),
                        fill: isSelected ? Theme.onPrimaryChip : Theme.chip,
                        ink: isSelected ? Theme.onPrimary : Theme.primary,
                        glyph: Layout.pick(20, 26, k)
                    )
                    Spacer(minLength: 0)
                    HStack(alignment: .firstTextBaseline, spacing: Layout.pick(4, 6, k)) {
                        Text("\(count)")
                            .typeStyle(TypeScale.tileCount, color: ink)
                            .frame(height: Layout.pick(28, 44, k))
                        Text(unit)
                            .typeStyle(TypeScale.caption, color: sub)
                            .frame(height: Layout.pick(18, 22, k))
                    }
                }
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: Layout.pick(6, 8, k)) {
                    HStack(spacing: Layout.pick(6, 8, k)) {
                        Text(title)
                            .typeStyle(TypeScale.tileTitle, color: ink)
                            .frame(height: Layout.pick(22, 32, k))
                        if isSelected { IconImage(systemName: Icon.check, size: 18, padSize: 22, stroke: 2) }
                    }
                    // A fixed line box whatever the detail is, so every tile's
                    // title lands on the same line (boards: 24 / 30).
                    detailLine(sub: sub)
                        .frame(height: Layout.pick(24, 30, k), alignment: .leading)
                }
            }
            .foregroundStyle(ink)
            .padding(.horizontal, Layout.pick(16, 24, k))
            .padding(.vertical, Layout.pick(12, 24, k))
            // Exactly the board's height: 118 on iPhone, 188 on iPad.
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: Layout.pick(118, 188, k), alignment: .top)
            .background(isSelected ? Theme.primary : Theme.surface, in: shape)
            .overlay { shape.strokeBorder(isSelected ? Theme.primary : Theme.border, lineWidth: 1) }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(count) \(unit)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder private func detailLine(sub: Color) -> some View {
        switch detail {
        case .none: Color.clear.frame(height: 0)
        case .text(let text): Text(text).typeStyle(TypeScale.caption, color: sub)
        case .genderPills:
            HStack(spacing: Layout.pick(5, 8, k)) {
                ForEach(Gender.allCases, id: \.self) { GenderPill($0) }
            }
            .accessibilityHidden(true)
        }
    }
}

// MARK: - Stars

private struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [(CGFloat, CGFloat)] = [
            (12, 2.5), (15.09, 8.76), (22, 9.77), (17, 14.64), (18.18, 21.52),
            (12, 18.27), (5.82, 21.52), (7, 14.64), (2, 9.77), (8.91, 8.76),
        ]
        var path = Path()
        for (index, p) in points.enumerated() {
            let point = CGPoint(x: rect.minX + p.0 / 24 * rect.width, y: rect.minY + p.1 / 24 * rect.height)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

/// One star per day of the month, wrapping. Filled green = studied;
/// outline = not studied or still to come; today = a heavier ink outline
/// (or the filled star if today is already done). Weekends are ordinary days.
struct StarCalendar: View {
    struct Day: Identifiable {
        let id: Int
        var studied: Bool
        var isToday: Bool
    }

    /// Days 1...`count`, with `studied` as a set of day numbers.
    static func days(count: Int, studied: Set<Int>, today: Int?) -> [Day] {
        (1...max(count, 1)).map { Day(id: $0, studied: studied.contains($0), isToday: $0 == today) }
    }

    @Environment(\.layoutScale) private var k
    let days: [Day]
    let accessibilityLabel: String

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: k > 1 ? 16 : 11)
        LazyVGrid(columns: columns, spacing: Layout.pick(6, 12, k)) {
            ForEach(days) { day in star(day) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(.isImage)
    }

    @ViewBuilder private func star(_ day: Day) -> some View {
        let side = Layout.pick(22, 30, k)
        let width = (day.isToday ? 2.4 : 1.6) * side / 24
        if day.studied {
            StarShape()
                .fill(Theme.primary)
                .overlay { StarShape().stroke(Color(hex: 0x164230), style: stroke(width)) }
                .frame(width: side, height: side)
        } else {
            StarShape()
                .stroke(day.isToday ? Theme.ink : Theme.starOutline, style: stroke(width))
                .frame(width: side, height: side)
        }
    }

    private func stroke(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }
}

// MARK: - Rail

/// The session progress rail: one segment per card (done green, current
/// 45% green, remaining track) with "3 / 6" on the right. Past 20 cards it
/// becomes one continuous bar, since 20+ segments would be slivers.
struct ProgressRail: View {
    /// Above this many cards, draw a continuous bar.
    static let segmentLimit = 20

    @Environment(\.layoutScale) private var k
    let total: Int
    /// Cards finished so far.
    let completed: Int
    /// True on a card's front, where the next segment is the one in progress.
    var inProgress = false

    init(total: Int, completed: Int, inProgress: Bool = false) {
        self.total = total
        self.completed = completed
        self.inProgress = inProgress
    }

    private var position: Int { min(completed + (inProgress ? 1 : 0), total) }

    var body: some View {
        HStack(spacing: Layout.pick(14, 18, k)) {
            Group {
                if total > Self.segmentLimit { continuous } else { segments }
            }
            .frame(height: Layout.pick(8, 10, k))
            Text("\(position) / \(total)")
                .typeStyle(TypeScale.railLabel, color: Theme.secondary)
                .fixedSize()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Session progress")
        .accessibilityValue("\(position) of \(total)")
    }

    private var segments: some View {
        HStack(spacing: Layout.pick(6, 8, k)) {
            ForEach(0..<max(total, 1), id: \.self) { index in
                Capsule().fill(color(for: index))
            }
        }
    }

    private var continuous: some View {
        GeometryReader { proxy in
            let unit = proxy.size.width / CGFloat(max(total, 1))
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.track)
                Capsule().fill(Theme.primaryCurrent)
                    .frame(width: unit * CGFloat(min(completed + (inProgress ? 1 : 0), total)))
                Capsule().fill(Theme.primary)
                    .frame(width: unit * CGFloat(min(completed, total)))
            }
        }
    }

    private func color(for index: Int) -> Color {
        if index < completed { Theme.primary }
        else if inProgress && index == completed { Theme.primaryCurrent }
        else { Theme.track }
    }
}

// MARK: - Chips and pills

/// A small rounded label: the card-type chip ("Noun"), mode chip, "+ Dativ".
struct Chip: View {
    enum Style {
        /// Soft green background, green text.
        case soft
        /// Border only.
        case outlined
        /// Solid green, white text ("+ Dativ").
        case solid
    }

    enum Size {
        /// The Home status chip: 14pt on a 20 line, 5 x 14 padding, 30 high
        /// (iPad 17pt on 24, 6 x 18, 36 high).
        case regular
        /// The card-type chip on Review ("Noun"): 14pt on a 20 line, 6 x 14,
        /// 32 high (iPad 17pt on 24, 8 x 18, 40 high).
        case card
        /// 13pt, 4 x 12 padding, "article missing" (iPad 15pt, 5 x 14).
        case small
        /// The mode chip on Session start ("Mixed · random order"): 15pt on a
        /// 20 line, 6 x 16 padding, 32 high (iPad 20pt on 27, 8 x 22, 43 high).
        case mode
    }

    @Environment(\.layoutScale) private var k
    let text: String
    var style: Style
    var size: Size

    init(_ text: String, style: Style = .soft, size: Size = .regular) {
        self.text = text
        self.style = style
        self.size = size
    }

    var body: some View {
        Text(text)
            .typeStyle(textStyle, color: foreground)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background(background, in: Capsule())
            .overlay { if style == .outlined { Capsule().strokeBorder(Theme.border, lineWidth: 1) } }
    }

    private var textStyle: TypeStyle {
        switch size {
        case .regular, .card: TypeScale.chip
        case .small: TypeScale.tag
        case .mode: TypeStyle(15, .extraBold, pad: 20, lineHeight: 20, padLineHeight: 27)
        }
    }
    private var horizontalPadding: CGFloat {
        switch size {
        case .regular, .card: Layout.pick(14, 18, k)
        case .small: Layout.pick(12, 14, k)
        case .mode: Layout.pick(16, 22, k)
        }
    }
    private var verticalPadding: CGFloat {
        switch size {
        case .regular: Layout.pick(5, 6, k)
        case .card, .mode: Layout.pick(6, 8, k)
        case .small: Layout.pick(4, 5, k)
        }
    }

    private var foreground: Color {
        switch style {
        case .soft: Theme.primary
        case .outlined: Theme.ink
        case .solid: Theme.onPrimary
        }
    }
    private var background: Color {
        switch style {
        case .soft: Theme.chip
        case .outlined: .clear
        case .solid: Theme.primary
        }
    }
}

/// A single-select filter chip (All / A1 / A2): 44 high, green when selected.
struct FilterChip: View {
    @Environment(\.layoutScale) private var k
    let title: String
    let isSelected: Bool
    let action: () -> Void

    init(_ title: String, isSelected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .typeStyle(TypeScale.filterChip, color: isSelected ? Theme.onPrimary : Theme.ink)
                // The board's width is the label plus its padding plus the border.
                .padding(.horizontal, Layout.pick(20, 26, k) + 1)
                .frame(minHeight: Layout.pick(Theme.Space.touchTarget, 52, k))
                .background(isSelected ? Theme.primary : .clear, in: Capsule())
                .overlay { Capsule().strokeBorder(isSelected ? Theme.primary : Theme.border, lineWidth: 1) }
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// "Correct" (green) or "Incorrect" (red) with an icon, optionally followed
/// by the answer in secondary text ("you said “die Termin”").
struct VerdictPill: View {
    @Environment(\.layoutScale) private var k
    let isCorrect: Bool
    var detail: String?

    init(isCorrect: Bool, detail: String? = nil) {
        self.isCorrect = isCorrect
        self.detail = detail
    }

    var body: some View {
        HStack(spacing: Layout.pick(12, 14, k)) {
            HStack(spacing: Layout.pick(6, 8, k)) {
                IconImage(systemName: isCorrect ? Icon.check : Icon.cross, size: 18, padSize: 22, stroke: 2.8)
                // The board's 20 (iPad 24) line box makes the pill 32 (iPad 40) high.
                Text(isCorrect ? "Correct" : "Incorrect").typeStyle(TypeScale.label)
            }
            .foregroundStyle(isCorrect ? Theme.primary : Theme.wrongText)
            .padding(.leading, Layout.pick(10, 14, k))
            .padding(.trailing, Layout.pick(14, 18, k))
            .padding(.vertical, Layout.pick(6, 8, k))
            .background(isCorrect ? Theme.chip : Theme.wrongBg, in: Capsule())
            if let detail {
                Text(detail).typeStyle(TypeScale.secondary, color: Theme.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The A1 / A2 tag on Grammar rows and topic headers.
struct LevelTag: View {
    @Environment(\.layoutScale) private var k
    let level: Theme.Level

    init(_ level: Theme.Level) { self.level = level }

    var body: some View {
        Text(level.rawValue)
            .typeStyle(TypeScale.tag, color: level.text)
            .padding(.horizontal, Layout.pick(10, 12, k))
            .padding(.vertical, Layout.pick(3, 4, k))
            .background(level.bg, in: Capsule())
            .accessibilityLabel("Level \(level.rawValue)")
    }
}

// MARK: - Stepper

/// Minus, a big value with its unit, plus. Named `ValueStepper` so it does
/// not shadow SwiftUI's `Stepper`. Disabled at the ends of `range`.
struct ValueStepper: View {
    @Environment(\.layoutScale) private var k
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int
    let unit: String
    let decrementLabel: String
    let incrementLabel: String

    init(
        value: Binding<Int>,
        in range: ClosedRange<Int>,
        step: Int = 5,
        unit: String = "min",
        decrementLabel: String = "5 minutes less",
        incrementLabel: String = "5 minutes more"
    ) {
        _value = value
        self.range = range
        self.step = step
        self.unit = unit
        self.decrementLabel = decrementLabel
        self.incrementLabel = incrementLabel
    }

    var body: some View {
        HStack(spacing: Layout.pick(12, 16, k)) {
            button(Icon.minus, label: decrementLabel, enabled: value - step >= range.lowerBound) {
                value = max(value - step, range.lowerBound)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: Layout.pick(8, 10, k)) {
                Text("\(value)").typeStyle(TypeScale.stepperValue, color: Theme.ink)
                Text(unit).typeStyle(TypeStyle(18, .bold, pad: 22), color: Theme.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Daily study time")
            .accessibilityValue("\(value) minutes")
            Spacer(minLength: 0)
            button(Icon.plus, label: incrementLabel, enabled: value + step <= range.upperBound) {
                value = min(value + step, range.upperBound)
            }
        }
    }

    private func button(_ icon: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            IconImage(systemName: icon, size: 24, padSize: 30)
                .foregroundStyle(Theme.primary)
                .frame(width: Layout.pick(56, 72, k), height: Layout.pick(56, 72, k))
                .background(Theme.chip, in: RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.button, k)))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
        .accessibilityLabel(label)
    }
}
