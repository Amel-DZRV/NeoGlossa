import SwiftUI
import NeoGlossaCore

/// Placeholder Session start. The session-start track rewrites this to the
/// design.
struct SessionStartView: View {
    let model: SessionStartModel
    var actions: SessionStartActions = .none

    private static let modes: [(StudyMode, String)] = [
        (.mixed, "Mixed"), (.nouns, "Nouns"), (.verbs, "Verbs"), (.preps, "Prepositions"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack {
                IconButton(Icon.back, label: "Back", action: actions.back)
                Spacer()
            }
            Text("Session start").typeStyle(TypeScale.screenTitle, color: Theme.ink)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(Self.modes, id: \.0) { mode, title in
                        FilterChip(title, isSelected: model.mode == mode) { actions.selectMode(mode) }
                    }
                }
            }
            Text("\(model.total) cards · \(model.newCount) new · \(model.dueCount) due · about \(model.estimatedMinutes) min")
                .typeStyle(TypeScale.body, color: Theme.secondary)
            Spacer()
            PrimaryButton("Begin", trailingIcon: Icon.arrow, action: actions.begin)
        }
        .pageFrame(column: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
