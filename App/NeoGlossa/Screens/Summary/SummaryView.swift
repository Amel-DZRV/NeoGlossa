import SwiftUI

/// Only the misses. Not a summary of everything. Placeholder styling: the
/// summary track rewrites this to the design.
struct SummaryView: View {
    let model: SummaryModel
    var actions: SummaryActions = .none

    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Session ended").labelStyle(Theme.placeholder)
                .padding(.bottom, Theme.Space.m)

            Text(model.headline)
                .typeStyle(TypeScale.figure)
                .foregroundStyle(Theme.ink)
            Text(model.subline)
                .typeStyle(TypeScale.secondary)
                .foregroundStyle(Theme.secondary)
                .padding(.top, 6)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(model.misses) { miss in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(miss.prompt).labelStyle(Theme.placeholder)
                            HStack(spacing: 6) {
                                if let article = miss.article {
                                    ArticleText(article, gender: Gender(article: article), size: 17)
                                }
                                Text(miss.word)
                                    .typeStyle(TypeScale.example)
                                    .foregroundStyle(Theme.ink)
                            }
                            Text(miss.givenLine)
                                .typeStyle(TypeScale.secondary)
                                .foregroundStyle(Theme.placeholder)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, Theme.Space.s)
                        Rectangle().fill(Theme.border).frame(height: 1)
                    }
                }
            }
            .padding(.top, Theme.Space.m)

            VStack(spacing: Theme.Space.xs) {
                PrimaryButton(
                    copied ? "Copied" : "Copy list",
                    kind: .outlined,
                    leadingIcon: Icon.copy,
                    isEnabled: !model.misses.isEmpty
                ) {
                    actions.copyList()
                    copied = true
                }
                Button("Back to home", action: actions.backToHome)
                    .typeStyle(TypeScale.buttonLabel)
                    .foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .pageFrame(column: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
