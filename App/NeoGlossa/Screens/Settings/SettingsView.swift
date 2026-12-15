import SwiftUI
import NeoGlossaCore

/// Settings: one card with the daily study time and the words per day that
/// follow from it. Drawn from HomeSettings.dc.html / SettingsIpad.dc.html.
struct SettingsView: View {
    @Environment(\.layoutScale) private var k
    let model: SettingsModel
    var actions: SettingsActions = .none

    private var minutes: Binding<Int> {
        Binding(get: { model.dailyMinutes }, set: actions.setMinutes)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            card.padding(.top, Layout.pick(24, 32, k))
            Spacer(minLength: 0)
        }
        .pageFrame(column: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }

    private var header: some View {
        HStack(spacing: 16) {
            Text("Settings")
                .typeStyle(TypeScale.screenTitle, color: Theme.ink)
                .lineLimit(1)
                .frame(height: Layout.pick(38, 52, k))
            Spacer(minLength: 0)
            BorderedTextButton("Done", action: actions.done)
        }
    }

    /// iPad draws "New words per day" at 20 / -.01em and its detail at 16.
    private var newWordsTitle: TypeStyle { TypeScale.cardTitle.padded(20, tracking: -0.01) }
    private var newWordsDetail: TypeStyle { TypeScale.secondary.padded(16) }

    private var card: some View {
        SurfaceCard(padding: 20, padPadding: 32) {
            VStack(alignment: .leading, spacing: Layout.pick(20, 28, k)) {
                VStack(alignment: .leading, spacing: Layout.pick(4, 6, k)) {
                    Text("Daily study time").typeStyle(TypeScale.cardTitle, color: Theme.ink)
                        .lineBox(Layout.pick(22, 28, k), TypeScale.cardTitle)
                    Text("How long you want to practise each day.")
                        .typeStyle(TypeScale.secondary, color: Theme.secondary)
                        .lineBox(Layout.pick(20, 24, k), TypeScale.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // Board row: the 64 / 92 line box of the value, taller than the buttons.
                ValueStepper(value: minutes, in: StudySettings.minutesRange)
                    .frame(height: Layout.pick(64, 92, k))
                CardDivider()
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("New words per day")
                            .typeStyle(newWordsTitle, color: Theme.ink)
                            .lineBox(Layout.pick(22, 26, k), newWordsTitle)
                        Text("Worked out from your study time.")
                            .typeStyle(newWordsDetail, color: Theme.secondary)
                            .lineBox(Layout.pick(20, 22, k), newWordsDetail)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    HStack(alignment: .firstTextBaseline, spacing: Layout.pick(4, 6, k)) {
                        Text("about").typeStyle(TypeScale.secondary, color: Theme.secondary)
                        Text("\(model.newWordsPerDay)")
                            .typeStyle(TypeScale.figure, color: Theme.ink)
                            .frame(height: Layout.pick(38, 50, k))
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

private extension View {
    /// Gives text the board's CSS line-height: the font's own line height is
    /// topped up with line spacing, and a single line gets a minimum height.
    func lineBox(_ height: CGFloat, _ style: TypeStyle) -> some View {
        modifier(LineBox(height: height, style: style))
    }
}

private struct LineBox: ViewModifier {
    @Environment(\.layoutScale) private var k
    let height: CGFloat
    let style: TypeStyle

    func body(content: Content) -> some View {
        let natural = UIFont(name: style.weight.postScriptName, size: style.points(scale: k))?.lineHeight ?? height
        content
            .lineSpacing(max(0, height - natural))
            .frame(minHeight: height, alignment: .leading)
    }
}
