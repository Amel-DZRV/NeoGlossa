import SwiftUI
import SwiftData
import UIKit
import NeoGlossaCore

/// Only the misses. Not a summary of everything.
struct SummaryView: View {
    @Environment(\.modelContext) private var context
    let store: StudyStore
    let onDone: () -> Void

    @State private var copied = false

    private var misses: [StudyStore.Miss] { store.uniqueMisses }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Session ended").labelStyle(Theme.placeholder)
                .padding(.bottom, Theme.Space.m)

            Text(headline)
                .typeStyle(TypeScale.figure)
                .foregroundStyle(Theme.ink)
            Text(subline)
                .typeStyle(TypeScale.secondary)
                .foregroundStyle(Theme.secondary)
                .padding(.top, 6)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(misses) { miss in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(miss.prompt).labelStyle(Theme.placeholder)
                            HStack(spacing: 6) {
                                if let article = miss.article {
                                    GenderArticle(article: article, gender: Gender(article: article))
                                        .typeStyle(TypeScale.example)
                                }
                                Text(miss.word)
                                    .typeStyle(TypeScale.example)
                                    .foregroundStyle(Theme.ink)
                            }
                            Text(givenLine(miss))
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
                    title: copied ? "Copied" : "Copy list",
                    trailing: "markdown",
                    isEnabled: !misses.isEmpty
                ) {
                    UIPasteboard.general.string = ErrorLogExport.markdown(for: misses)
                    copied = true
                }
                Button("Back to home", action: onDone)
                    .typeStyle(TypeScale.buttonLabel)
                    .foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .padding(.horizontal, Theme.Space.gutter)
        .padding(.top, Theme.Space.safeTop)
        .padding(.bottom, Theme.Space.safeBottom)
    }

    private var headline: String {
        if store.cardsSeen == 0 { return "Nothing due" }
        return misses.isEmpty
            ? "Nothing missed"
            : "\(misses.count) word\(misses.count == 1 ? "" : "s") missed"
    }

    private var subline: String {
        if store.cardsSeen == 0 {
            return "No cards are due today, and the daily budget is already spent."
        }
        return misses.isEmpty
            ? "All \(store.cardsSeen) answered on the first try."
            : "Only the misses are listed. \(store.cardsSeen) cards seen."
    }

    private func givenLine(_ miss: StudyStore.Miss) -> String {
        let base = "you said “\(miss.given)”"
        return miss.correctedLater ? base + " · second pass correct" : base
    }
}
