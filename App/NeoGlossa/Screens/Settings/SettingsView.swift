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
            Spacer(minLength: 0)
            BorderedTextButton("Done", action: actions.done)
        }
    }

    /// iPad draws "New words per day" at 20 / -.01em and its detail at 16.
    /// Line boxes: 22 / 26 for the title, 20 / 22 for the detail.
    private var newWordsTitle: TypeStyle { TypeScale.cardTitle.padded(20, tracking: -0.01, lineHeight: 26) }
    private var newWordsDetail: TypeStyle { TypeScale.secondary.padded(16, lineHeight: 22) }

    /// The board breaks the phone's detail after "study". SwiftUI's text
    /// avoids a one-word last line and moves "study" down (and ignores a
    /// paragraph style asking otherwise), so the break is explicit; the iPad
    /// draws one line.
    private var newWordsDetailText: String {
        k > 1 ? "Worked out from your study time." : "Worked out from your study\ntime."
    }

    private var card: some View {
        SurfaceCard(padding: 20, padPadding: 32) {
            VStack(alignment: .leading, spacing: Layout.pick(20, 28, k)) {
                VStack(alignment: .leading, spacing: Layout.pick(4, 6, k)) {
                    Text("Daily study time").typeStyle(TypeScale.cardTitle, color: Theme.ink)
                    Text("How long you want to practise each day.")
                        .typeStyle(TypeScale.secondary, color: Theme.secondary)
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
                        Text(newWordsDetailText)
                            .typeStyle(newWordsDetail, color: Theme.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    // The text column takes all the width the figure leaves
                    // (the board's min-width:0 flex column), not a Spacer's share.
                    .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(alignment: .firstTextBaseline, spacing: Layout.pick(4, 6, k)) {
                        Text("about").typeStyle(TypeScale.secondary, color: Theme.secondary)
                        Text("\(model.newWordsPerDay)")
                            .typeStyle(TypeScale.figure, color: Theme.ink)
                    }
                    .fixedSize()
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
