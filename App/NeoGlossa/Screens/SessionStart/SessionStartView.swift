import SwiftUI
import NeoGlossaCore

/// The calm "ready?" beat before the first card: mode chip, the count of
/// cards, a breakdown by kind, and Begin pinned to the bottom.
struct SessionStartView: View {
    @Environment(\.layoutScale) private var k
    let model: SessionStartModel
    var actions: SessionStartActions = .none

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                IconButton(Icon.back, label: "Back", size: .large, action: actions.back)
                Spacer(minLength: 0)
            }
            summary
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            breakdown
            Spacer().frame(height: Layout.pick(16, 22, k))
            PrimaryButton("Begin", action: actions.begin)
        }
        .pageFrame(column: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }

    // MARK: Centre

    private var summary: some View {
        VStack(spacing: Layout.pick(8, 11, k)) {
            Chip(model.modeLabel, style: .soft, size: .mode)
            Text("\(model.total)")
                .typeStyle(TypeScale.sessionCount, color: Theme.ink)
                .lineLimit(1)
                .padding(.top, Layout.pick(14, 19, k))
            Text(model.isStudyAhead ? "cards ahead" : "cards today")
                .typeStyle(TypeStyle(20, .bold, pad: 27, lineHeight: 26, padLineHeight: 35), color: Theme.ink)
            Text(detail)
                .typeStyle(TypeStyle(15, .medium, pad: 20, lineHeight: 20, padLineHeight: 27), color: Theme.secondary)
        }
        .multilineTextAlignment(.center)
    }

    private var detail: String {
        let second = model.isStudyAhead ? "\(model.dueCount) ahead" : "\(model.dueCount) due"
        return "\(model.newCount) new · \(second) · about \(model.estimatedMinutes) min"
    }

    // MARK: Breakdown

    private var rows: [(title: String, count: Int)] {
        [("Nouns", model.nouns), ("Verbs", model.verbs), ("Prepositions", model.prepositions)]
            .filter { $0.1 > 0 }
    }

    @ViewBuilder private var breakdown: some View {
        if !rows.isEmpty {
            SurfaceCard(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                        if index > 0 { CardDivider() }
                        HStack {
                            Text(row.title).typeStyle(TypeStyle(17, .bold, pad: 23, lineHeight: 24, padLineHeight: 32), color: Theme.ink)
                            Spacer(minLength: 0)
                            Text("\(row.count)")
                                .typeStyle(TypeStyle(20, .extraBold, tabular: true, pad: 27, lineHeight: 26, padLineHeight: 35), color: Theme.ink)
                        }
                        .padding(.horizontal, Layout.pick(18, 24, k))
                        .frame(minHeight: Layout.pick(56, 76, k))
                    }
                }
            }
        }
    }
}
