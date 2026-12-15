import SwiftUI
import NeoGlossaCore

/// The widget faces, compiled into both the app (so the harness can render
/// them at exact size) and the widget extension. They draw only from a
/// `WidgetPresentation` and the design-system tokens: no store, no clock.

/// Sizes the Home Screen gives the two families, in points. The harness
/// renders at these.
enum WidgetMetrics {
    static let small = CGSize(width: 170, height: 170)
    static let medium = CGSize(width: 364, height: 170)
    /// Corner radius the boards draw (the Home Screen clips the real widget).
    static let cornerRadius: CGFloat = 30
    static let padding: CGFloat = 16
}

/// Fixed-size type for widgets: a widget is laid out for exact points, so it
/// does not follow Dynamic Type.
private struct WidgetText: ViewModifier {
    let style: TypeStyle
    let lineHeight: CGFloat
    let color: Color
    /// Smallest scale a value that can outgrow its box may shrink to, or nil
    /// for text that always fits. A shrinking text takes the width it is
    /// offered (up to its natural width) instead of insisting on it.
    let shrinkTo: CGFloat?

    func body(content: Content) -> some View {
        let text = content
            .font(.custom(style.weight.postScriptName, fixedSize: style.size))
            .tracking(style.size * style.tracking)
            .foregroundStyle(color)
            .lineLimit(1)
        if let shrinkTo {
            // Only the width may force a smaller size: the height is the
            // text's own, so the line box does not shrink it.
            text.minimumScaleFactor(shrinkTo)
                .fixedSize(horizontal: false, vertical: true)
                .frame(height: lineHeight)
        } else {
            text.frame(height: lineHeight).fixedSize()
        }
    }
}

private extension Text {
    func widgetText(
        _ size: CGFloat, _ weight: TypeStyle.Weight, tracking: CGFloat = 0,
        line: CGFloat, color: Color, shrinkTo: CGFloat? = nil
    ) -> some View {
        modifier(WidgetText(
            style: TypeStyle(size, weight, tracking: tracking), lineHeight: line, color: color, shrinkTo: shrinkTo
        ))
    }
}

enum WidgetStyle {
    /// Cream on the green face (#F4F0E6, the board's text colour).
    static let cream = Theme.bg
    static let creamSecondary = Color(hex: 0xF4F0E6, opacity: 0.85)
    static let creamTertiary = Color(hex: 0xF4F0E6, opacity: 0.8)
    static let creamOutline = Color(hex: 0xF4F0E6, opacity: 0.4)

    /// Green while today is not studied yet, white once it is.
    static func background(_ presentation: WidgetPresentation) -> Color {
        presentation.todayDone ? Theme.surface : Theme.primary
    }
}

// MARK: - Shapes

/// The board's star polygon, in its 24-unit view box.
struct WidgetStar: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [(CGFloat, CGFloat)] = [
            (12, 2), (15.09, 8.26), (22, 9.27), (17, 14.14), (18.18, 21.02),
            (12, 17.77), (5.82, 21.02), (7, 14.14), (2, 9.27), (8.91, 8.26),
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

private struct WidgetCheck: Shape {
    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x / 24 * rect.width, y: rect.minY + y / 24 * rect.height)
        }
        var path = Path()
        path.move(to: point(20, 6))
        path.addLine(to: point(9, 17))
        path.addLine(to: point(4, 12))
        return path
    }
}

/// A star: filled (fill and stroke the same colour, 1.6 wide) or outlined.
struct WidgetStarIcon: View {
    let side: CGFloat
    /// Filled star colour, or nil for an outline.
    var fill: Color?
    var outline: Color = .clear
    var outlineWidth: CGFloat = 1.8

    var body: some View {
        Group {
            if let fill {
                WidgetStar()
                    .fill(fill)
                    .overlay { WidgetStar().stroke(fill, style: stroke(1.6)) }
            } else {
                WidgetStar().stroke(outline, style: stroke(outlineWidth))
            }
        }
        .frame(width: side, height: side)
    }

    private func stroke(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width * side / 24, lineCap: .butt, lineJoin: .round)
    }
}

/// The green check badge on the done faces.
private struct WidgetCheckBadge: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Theme.primary)
            .frame(width: 44, height: 44)
            .overlay {
                WidgetCheck()
                    .stroke(WidgetStyle.cream, style: StrokeStyle(lineWidth: 3 * 26 / 24, lineCap: .round, lineJoin: .round))
                    .frame(width: 26, height: 26)
            }
    }
}

// MARK: - Frame

private struct WidgetFace: ViewModifier {
    let presentation: WidgetPresentation

    func body(content: Content) -> some View {
        // The done face has a 1pt border inside its padding box.
        let inset = presentation.todayDone ? WidgetMetrics.padding + 1 : WidgetMetrics.padding
        content
            .padding(inset)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(WidgetStyle.background(presentation))
            .overlay {
                if presentation.todayDone {
                    RoundedRectangle(cornerRadius: WidgetMetrics.cornerRadius)
                        .strokeBorder(Theme.border, lineWidth: 1)
                }
            }
    }
}

private extension View {
    func widgetFace(_ presentation: WidgetPresentation) -> some View { modifier(WidgetFace(presentation: presentation)) }
}

// MARK: - Small

struct SmallWidgetView: View {
    let presentation: WidgetPresentation

    var body: some View {
        Group {
            if presentation.todayDone { done } else { risk }
        }
        .widgetFace(presentation)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.accessibilityLabel)
    }

    private var risk: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                WidgetStarIcon(side: 20, fill: WidgetStyle.cream)
                Text("\(presentation.streakDays) day streak")
                    .widgetText(15, .extraBold, line: 20, color: WidgetStyle.cream, shrinkTo: 0.5)
            }
            Spacer(minLength: 0)
            Text("Ends tonight · \(presentation.hoursLeft) h left")
                .widgetText(12, .extraBold, line: 16, color: Theme.amber, shrinkTo: 0.5)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(presentation.dueToday)")
                    .widgetText(48, .extraBold, tracking: -0.04, line: 52, color: WidgetStyle.cream, shrinkTo: 0.4)
                // The board sets the label beside the count on two lines, the
                // first on the count's baseline.
                VStack(alignment: .leading, spacing: 0) {
                    Text("cards").widgetText(15, .bold, line: 20, color: WidgetStyle.creamSecondary)
                    Text("due").widgetText(15, .bold, line: 20, color: WidgetStyle.creamSecondary)
                }
                .layoutPriority(1)
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var done: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetCheckBadge()
            Spacer(minLength: 0)
            // "Done for today" does not fit the 136pt content box on one line,
            // so the board wraps it after "for".
            Text("Done for")
                .widgetText(20, .extraBold, tracking: -0.02, line: 24, color: Theme.ink)
            Text("today")
                .widgetText(20, .extraBold, tracking: -0.02, line: 24, color: Theme.ink)
            Text("\(presentation.streakDays) day streak")
                .widgetText(13, .bold, line: 18, color: Theme.primary, shrinkTo: 0.5)
                .padding(.top, 2)
            Text("Tomorrow: \(presentation.dueTomorrow) due")
                .widgetText(12, .medium, line: 16, color: Theme.secondary, shrinkTo: 0.5)
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Medium

/// Monday-to-Sunday strip: a star over its weekday initial.
private struct WidgetWeekStrip: View {
    let presentation: WidgetPresentation

    private static let initials = ["M", "T", "W", "T", "F", "S", "S"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { index in
                if index > 0 { Spacer(minLength: 0) }
                day(index)
            }
        }
    }

    private func isStudied(_ index: Int) -> Bool {
        let stored = index < presentation.studiedWeekdays.count && presentation.studiedWeekdays[index]
        return stored || (presentation.todayDone && index == presentation.todayIndex)
    }

    private func day(_ index: Int) -> some View {
        let studied = isStudied(index)
        let isToday = index == presentation.todayIndex
        let done = presentation.todayDone
        return VStack(spacing: 2) {
            star(studied: studied, isToday: isToday, done: done)
            Text(Self.initials[index])
                .widgetText(11, .extraBold, line: 14, color: labelColor(studied: studied, isToday: isToday, done: done))
        }
        .frame(width: 22)
    }

    @ViewBuilder
    private func star(studied: Bool, isToday: Bool, done: Bool) -> some View {
        if done {
            if studied {
                WidgetStarIcon(side: 22, fill: Theme.primary)
            } else {
                WidgetStarIcon(side: 22, fill: nil, outline: Theme.widgetDoneStar)
            }
        } else if studied {
            WidgetStarIcon(side: 22, fill: WidgetStyle.cream)
        } else if isToday {
            WidgetStarIcon(side: 22, fill: nil, outline: Theme.amber, outlineWidth: 2.4)
        } else {
            WidgetStarIcon(side: 22, fill: nil, outline: WidgetStyle.creamOutline)
        }
    }

    private func labelColor(studied: Bool, isToday: Bool, done: Bool) -> Color {
        if done { return isToday ? Theme.primary : Theme.secondary }
        return isToday && !studied ? Theme.amber : WidgetStyle.creamTertiary
    }
}

struct MediumWidgetView: View {
    let presentation: WidgetPresentation

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if presentation.todayDone { doneHeader } else { riskHeader }
            Spacer(minLength: 0)
            WidgetWeekStrip(presentation: presentation)
        }
        .widgetFace(presentation)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.accessibilityLabel)
    }

    private var riskHeader: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    WidgetStarIcon(side: 20, fill: WidgetStyle.cream)
                    Text("\(presentation.streakDays) day streak")
                        .widgetText(15, .extraBold, line: 20, color: WidgetStyle.cream, shrinkTo: 0.5)
                }
                Text("Ends tonight · \(presentation.hoursLeft) h left")
                    .widgetText(13, .extraBold, line: 18, color: Theme.amber, shrinkTo: 0.5)
            }
            Spacer(minLength: 0)
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text("\(presentation.dueToday)")
                    .widgetText(44, .extraBold, tracking: -0.04, line: 46, color: WidgetStyle.cream, shrinkTo: 0.4)
                Text("due")
                    .widgetText(14, .bold, line: 18, color: WidgetStyle.creamSecondary)
            }
        }
    }

    private var doneHeader: some View {
        HStack(alignment: .top, spacing: 12) {
            HStack(spacing: 12) {
                WidgetCheckBadge()
                VStack(alignment: .leading, spacing: 1) {
                    Text("Done for today")
                        .widgetText(20, .extraBold, tracking: -0.02, line: 24, color: Theme.ink)
                    Text("\(presentation.streakDays) day streak")
                        .widgetText(13, .bold, line: 18, color: Theme.primary)
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 0) {
                Text("Tomorrow")
                    .widgetText(12, .bold, line: 16, color: Theme.secondary)
                Text("\(presentation.dueTomorrow) due")
                    .widgetText(20, .extraBold, tracking: -0.02, line: 24, color: Theme.ink)
            }
        }
    }
}
