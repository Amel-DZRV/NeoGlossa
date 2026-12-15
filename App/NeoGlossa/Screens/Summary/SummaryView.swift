import SwiftUI

/// Only the misses. Not a summary of everything. Two layouts: the list of
/// missed words with Copy list / Back to home pinned below, and the clean
/// board (large check, "Nothing missed").
struct SummaryView: View {
    @Environment(\.layoutScale) private var k
    let model: SummaryModel
    var actions: SummaryActions = .none

    @State private var copied = false
    /// Counts copies so the reset task restarts when the list is copied again.
    @State private var copyCount = 0

    var body: some View {
        Group {
            if model.misses.isEmpty { clean } else { missed }
        }
        .pageFrame(column: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
        // "Copied" goes back to "Copy list" after 2 s. The task is cancelled
        // with the view or by the next copy, and never starts without one.
        .task(id: copyCount) {
            guard copyCount > 0 else { return }
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            copied = false
        }
    }

    // MARK: Missed

    private var missed: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Layout.pick(4, 6, k)) {
                Text("Session ended")
                    .typeStyle(TypeStyle(14, .bold, pad: 18), color: Theme.secondary)
                    .frame(minHeight: Layout.pick(20, 24, k), alignment: .leading)
                Text(model.headline)
                    .typeStyle(TypeScale.summaryTitle, color: Theme.ink)
                    .frame(minHeight: Layout.pick(42, 64, k), alignment: .leading)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(model.subline)
                    .typeStyle(TypeScale.body, color: Theme.secondary)
                    .frame(minHeight: Layout.pick(20, 28, k), alignment: .leading)
            }
            .padding(.top, Layout.pick(0, 24, k))
            .accessibilityElement(children: .combine)

            ScrollView {
                VStack(spacing: Layout.pick(12, 16, k)) {
                    ForEach(model.misses) { MissRow(miss: $0) }
                }
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .padding(.top, Layout.pick(22, 36, k))
            .padding(.bottom, Layout.pick(18, 28, k))

            VStack(spacing: Layout.pick(12, 16, k)) {
                PrimaryButton(
                    copied ? "Copied" : "Copy list",
                    kind: .outlined,
                    leadingIcon: Icon.copy,
                    height: .tall
                ) {
                    actions.copyList()
                    copied = true
                    copyCount += 1
                }
                PrimaryButton("Back to home", height: .tall, action: actions.backToHome)
            }
        }
    }

    // MARK: Clean

    private var clean: some View {
        VStack(spacing: 0) {
            VStack(spacing: Layout.pick(18, 28, k)) {
                // Left early: no success check, a neutral cross in ink on the track colour.
                IconImage(
                    systemName: model.quitEarly ? Icon.cross : Icon.check,
                    size: 44, padSize: 64, weight: .heavy
                )
                    .foregroundStyle(model.quitEarly ? Theme.secondary : Theme.primary)
                    .frame(width: Layout.pick(104, 152, k), height: Layout.pick(104, 152, k))
                    .background(
                        model.quitEarly ? Theme.track : Theme.chip,
                        in: RoundedRectangle(cornerRadius: Layout.pick(36, 52, k))
                    )
                VStack(spacing: Layout.pick(6, 8, k)) {
                    Text(model.headline)
                        .typeStyle(TypeScale.summaryTitle, color: Theme.ink)
                        .frame(minHeight: Layout.pick(42, 64, k))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(model.subline)
                        .typeStyle(TypeScale.body, color: Theme.secondary)
                        .multilineTextAlignment(.center)
                        .frame(minHeight: Layout.pick(20, 28, k))
                }
                .accessibilityElement(children: .combine)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            PrimaryButton("Back to home", height: .tall, action: actions.backToHome)
        }
    }
}

/// One missed word: the article tile (or the card's icon), the English word,
/// the German word, what was said and, where it applies, the second-pass pill.
private struct MissRow: View {
    @Environment(\.layoutScale) private var k
    let miss: SummaryModel.Miss

    var body: some View {
        let radius = Layout.radius(Theme.Radius.card, k)
        HStack(spacing: Layout.pick(14, 20, k)) {
            tile
            VStack(alignment: .leading, spacing: 2) {
                Text(miss.prompt)
                    .typeStyle(TypeScale.caption, color: Theme.secondary)
                    .frame(minHeight: Layout.pick(18, 22, k), alignment: .leading)
                Text(miss.word)
                    .typeStyle(TypeScale.summaryWord, color: Theme.ink)
                    .frame(minHeight: Layout.pick(28, 40, k), alignment: .leading)
                Text(miss.givenLine)
                    .typeStyle(TypeScale.caption, color: Theme.secondary)
                    .frame(minHeight: Layout.pick(18, 22, k), alignment: .leading)
                if miss.correctedLater {
                    SecondPassPill().padding(.top, Layout.pick(4, 6, k))
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Layout.pick(16, 24, k))
        .padding(.vertical, Layout.pick(14, 20, k))
        .frame(maxWidth: .infinity, alignment: .leading)
        .borderedSurface(radius: radius)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder private var tile: some View {
        if let gender = Gender(article: miss.article) {
            ArticleTile(gender, variant: .summary)
        } else {
            // Verbs and prepositions have no article: the card's own icon.
            IconChip(
                systemName: miss.iconName,
                side: Layout.pick(56, 76, k),
                radius: Layout.pick(Theme.Radius.field, 24, k),
                glyph: Layout.pick(24, 32, k)
            )
        }
    }

    private var accessibilityText: String {
        let word = [miss.article, miss.word].compactMap { $0 }.joined(separator: " ")
        let tail = miss.correctedLater ? ", right on second pass" : ""
        return "\(miss.prompt), \(word), \(miss.givenLine)\(tail)"
    }
}

/// "✓ Right on second pass": 12 / 800 on a 16 line (iPad 15 on 20), padding 3 x 10 / 8 (iPad 4 x 14 / 10).
private struct SecondPassPill: View {
    @Environment(\.layoutScale) private var k

    var body: some View {
        HStack(spacing: Layout.pick(4, 6, k)) {
            IconImage(systemName: Icon.check, size: 14, padSize: 16, weight: .heavy)
            Text("Right on second pass")
                .typeStyle(TypeStyle(12, .extraBold, pad: 15, lineHeight: 16, padLineHeight: 20))
        }
        .foregroundStyle(Theme.primary)
        .padding(.leading, Layout.pick(8, 10, k))
        .padding(.trailing, Layout.pick(10, 14, k))
        .padding(.vertical, Layout.pick(3, 4, k))
        .background(Theme.chip, in: Capsule())
        .fixedSize()
    }
}
