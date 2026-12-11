import SwiftUI

/// Placeholder Grammar list. The grammar track rewrites this to the design.
struct GrammarListView: View {
    let model: GrammarListModel
    var actions: GrammarListActions = .none

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack {
                IconButton(Icon.back, label: "Back", action: actions.back)
                Spacer()
            }
            Text("Grammar").typeStyle(TypeScale.screenTitle, color: Theme.ink)
            ForEach(model.topics) { topic in
                Button { actions.openTopic(topic.id) } label: {
                    Text(topic.title).typeStyle(TypeScale.rowTitle, color: Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
            }
            Spacer()
        }
        .pageFrame()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
