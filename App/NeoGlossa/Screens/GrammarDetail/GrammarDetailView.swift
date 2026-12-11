import SwiftUI

/// Placeholder Grammar topic page. The grammar track rewrites this to the
/// design.
struct GrammarDetailView: View {
    let model: GrammarDetailModel
    var actions: GrammarDetailActions = .none

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack {
                IconButton(Icon.back, label: "Back", action: actions.back)
                Spacer()
            }
            Text(model.title).typeStyle(TypeScale.screenTitle, color: Theme.ink)
            Spacer()
        }
        .pageFrame()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
