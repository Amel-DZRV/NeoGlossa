import SwiftUI

/// The full-width primary action. Its label is flush left, per the system —
/// a button wider than its label starts the text at the left padding edge.
struct PrimaryButton: View {
    let title: String
    var trailing: String?
    var tint: Color?
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title).typeStyle(TypeScale.buttonLabel)
                Spacer()
                if let trailing {
                    Text(trailing).typeStyle(TypeScale.buttonLabel).opacity(0.7)
                }
            }
            .padding(.horizontal, Theme.Space.s)
            .frame(maxWidth: .infinity, minHeight: Theme.Space.primaryActionHeight)
            .background(background)
            .foregroundStyle(foreground)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }

    private var background: Color {
        guard isEnabled else { return Theme.surface }
        return tint ?? Theme.ink
    }
    private var foreground: Color {
        isEnabled ? Theme.bg : Theme.placeholder
    }
}

/// One of Hard / Good / Easy, with the interval it would schedule.
struct RatingButton: View {
    let title: String
    let interval: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).typeStyle(TypeScale.buttonLabel)
                Text(interval).typeStyle(TypeScale.secondary).foregroundStyle(Theme.placeholder)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: Theme.Space.gradeHeight)
            .overlay(Rectangle().stroke(Theme.border, lineWidth: 1))
            .foregroundStyle(Theme.ink)
        }
        .buttonStyle(.plain)
    }
}

/// An article rendered in its gender colour, over its gender's rule cue.
///
/// Verbs and prepositions pass `gender: nil` and render in plain ink with a
/// neutral underline, which is what makes the coloured nouns read as a
/// category rather than decoration.
struct GenderArticle: View {
    let article: String
    let gender: Gender?

    var body: some View {
        Text(article)
            .foregroundStyle(gender?.text ?? Theme.ink)
            .overlay(alignment: .bottom) { cue.offset(y: 6) }
            .padding(.bottom, 6)
    }

    @ViewBuilder private var cue: some View {
        let color = gender?.text ?? Theme.placeholder
        switch gender?.cue {
        case .double:
            VStack(spacing: 2) {
                Rectangle().fill(color).frame(height: 3)
                Rectangle().fill(color).frame(height: 3)
            }
        case .dashed:
            Rectangle()
                .fill(.clear)
                .frame(height: 5)
                .overlay(
                    Rectangle()
                        .stroke(style: StrokeStyle(lineWidth: 5, dash: [7, 5]))
                        .foregroundStyle(color)
                        .clipped()
                )
        default:
            Rectangle().fill(color).frame(height: 5)
        }
    }
}

/// The session progress rail: one bar per queued card. It grows as misses
/// are reinserted, so failing visibly lengthens the session.
struct ProgressRail: View {
    let total: Int
    let current: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<max(total, 1), id: \.self) { index in
                Rectangle()
                    .fill(color(for: index))
                    .frame(height: 3)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: total)
    }

    private func color(for index: Int) -> Color {
        if index < current { Theme.ink }
        else if index == current { Theme.secondary }
        else { Theme.border }
    }
}

/// A home-screen figure with its caption.
struct StatBlock: View {
    let value: String
    var suffix: String?
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(value).typeStyle(TypeScale.figure).foregroundStyle(Theme.ink)
                if let suffix {
                    Text(suffix).typeStyle(TypeScale.secondary).foregroundStyle(Theme.placeholder)
                }
            }
            Text(caption).labelStyle(Theme.placeholder)
        }
    }
}
