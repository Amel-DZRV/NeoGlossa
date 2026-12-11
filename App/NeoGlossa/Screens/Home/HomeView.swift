import SwiftUI

/// Placeholder Home: the old four-element screen, drawn from `HomeModel`.
/// The home track rewrites this to the design.
struct HomeView: View {
    let model: HomeModel
    var actions: HomeActions = .none

    private var due: Int { model.modes.first { $0.mode == .mixed }?.due ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Home").typeStyle(TypeScale.screenTitle, color: Theme.ink)
                Spacer()
                IconButton(Icon.gear, label: "Settings", action: actions.openSettings)
            }

            Spacer()

            VStack(alignment: .leading, spacing: Theme.Space.l) {
                StatBlock(
                    value: "\(model.a1Learned + model.a2Learned)",
                    suffix: "/ \(model.a1Total + model.a2Total)",
                    caption: "words learned"
                )
                StatBlock(value: "\(due)", caption: "due today")
                StatBlock(value: "\(model.streak)", caption: "days")
            }

            Spacer()

            NavCard(
                systemImage: Icon.grammar, title: "Grammar", subtitle: "Rules and examples",
                accessibilityLabel: "Grammar", action: actions.openGrammar
            )
            .padding(.bottom, Theme.Space.s)

            PrimaryButton("Start", trailingIcon: Icon.arrow, action: actions.start)
        }
        .pageFrame()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
