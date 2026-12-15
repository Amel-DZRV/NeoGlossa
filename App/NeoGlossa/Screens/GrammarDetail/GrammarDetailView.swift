import SwiftUI

/// The Grammar topic page (boards GrammarDetail, GrammarDetailIpad): back
/// button, title and level tag, subtitle, then a scrolling column of cards.
/// One layout for every topic; a card a topic does not have is left out. The
/// Examples card is two columns on iPad.
struct GrammarDetailView: View {
    @Environment(\.layoutScale) private var k
    let model: GrammarDetailModel
    var actions: GrammarDetailActions = .none

    private var isPad: Bool { k > 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Text(model.subtitle)
                // 15 / 20 on iPhone, 19 / 26 on iPad.
                .typeStyle(TypeScale.body.padded(19, lineHeight: 26), color: Theme.secondary)
                .padding(.top, Layout.pick(2, 6, k))
            ScrollView {
                VStack(spacing: Layout.pick(12, 20, k)) {
                    ruleCard
                    if let forms = model.forms { formsCard(forms) }
                    if !model.examples.isEmpty { examplesCard }
                }
                .padding(.bottom, Layout.pick(8, 0, k))
            }
            .padding(.top, Layout.pick(16, 24, k))
        }
        .pageFrame()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.bg.ignoresSafeArea())
    }

    // MARK: - Header

    private var title: some View {
        Text(model.title)
            .typeStyle(TypeScale.screenTitle, color: Theme.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private var header: some View {
        if isPad {
            HStack(spacing: 18) {
                IconButton(Icon.back, label: "Back", action: actions.back)
                title
                Spacer(minLength: 0)
                LevelTag(model.level)
            }
        } else {
            HStack {
                IconButton(Icon.back, label: "Back", action: actions.back)
                Spacer(minLength: 0)
                LevelTag(model.level)
            }
            title.padding(.top, 14)
        }
    }

    // MARK: - Cards

    /// The board's card: white, 1pt border outside the padding (16 x 14 on
    /// iPhone, 24 on iPad), radius 24 / 28. `SurfaceCard` has one padding for
    /// all sides and maps 24 to 32 on iPad, so the card is built on
    /// `borderedSurface` directly.
    private func card<Content: View>(
        _ heading: String, @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: Layout.pick(12, 16, k)) {
            Text(heading)
                .typeStyle(TypeScale.groupHeading, color: Theme.ink)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .padding(.horizontal, Layout.pick(14, 24, k))
        .padding(.vertical, Layout.pick(16, 24, k))
        .frame(maxWidth: .infinity, alignment: .leading)
        .borderedSurface(radius: Layout.pick(24, 28, k))
    }

    private var ruleCard: some View {
        card("The rule") {
            Text(model.rule)
                .typeStyle(TypeStyle(16, .medium, pad: 20, lineHeight: 24, padLineHeight: 30), color: Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if !model.diagram.isEmpty {
                diagram.padding(.top, Layout.pick(4, 6, k))
            }
        }
    }

    // MARK: Chip diagram

    private var diagram: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(model.diagram.enumerated()), id: \.offset) { index, chip in
                if index > 0 { Spacer(minLength: 4) }
                VStack(spacing: Layout.pick(6, 8, k)) {
                    diagramChip(chip)
                    Text(chip.role)
                        .typeStyle(TypeStyle(12, .bold, pad: 14, lineHeight: 16, padLineHeight: 18), color: Theme.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func diagramChip(_ chip: GrammarContent.DiagramChip) -> some View {
        let radius = Layout.radius(Theme.Radius.icon, k)
        return Text(chip.text)
            .typeStyle(TypeStyle(16, .extraBold, pad: 20, lineHeight: 22, padLineHeight: 26), color: chip.style == .key ? Theme.onPrimary : Theme.ink)
            // Never truncated: the roles under the chips give way instead.
            .fixedSize()
            .padding(.vertical, Layout.pick(8, 10, k))
            .padding(.horizontal, Layout.pick(12, 16, k))
            .borderedSurface(radius: radius, fill: fill(chip.style), border: border(chip.style))
            .overlay {
                if chip.style == .last {
                    RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(Theme.starOutline, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                }
            }
    }

    private func border(_ style: GrammarContent.DiagramChip.Style) -> Color {
        switch style {
        case .plain: Theme.border
        case .key: Theme.primary
        // Drawn dashed over the chip instead.
        case .last: .clear
        }
    }

    private func fill(_ style: GrammarContent.DiagramChip.Style) -> Color {
        switch style {
        case .plain: Theme.surface
        case .key: Theme.primary
        case .last: Theme.track
        }
    }

    // MARK: Forms

    private func formsCard(_ forms: GrammarContent.Forms) -> some View {
        let personWidth = Layout.pick(64, 96, k)
        let rowHeight = Layout.pick(38, 46, k)
        return card("Forms") {
            VStack(spacing: 2) {
                HStack(spacing: 0) {
                    Color.clear.frame(width: personWidth, height: 1)
                    ForEach(Array(forms.columns.enumerated()), id: \.offset) { _, column in
                        VStack(spacing: 0) {
                            // Shrink only a word that is too wide: the scale factor
                            // sits on each text, and the stack takes its own height so
                            // the exact line boxes never read as a vertical squeeze.
                            Text(column.head)
                                .typeStyle(TypeStyle(14, .extraBold, pad: 18, lineHeight: 20, padLineHeight: 24), color: Theme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text(column.meaning)
                                .typeStyle(TypeStyle(12, .medium, pad: 14, lineHeight: 16, padLineHeight: 20), color: Theme.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 2)
                .padding(.bottom, Layout.pick(8, 10, k))
                ForEach(Array(forms.rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 0) {
                        Text(row.person)
                            .typeStyle(TypeStyle(12, .bold, pad: 16, lineHeight: 18, padLineHeight: 22), color: Theme.secondary)
                            .lineLimit(1)
                            .padding(.leading, Layout.pick(8, 14, k))
                            .frame(width: personWidth, alignment: .leading)
                        ForEach(Array(row.cells.enumerated()), id: \.offset) { _, cell in
                            Text(cell)
                                .typeStyle(TypeStyle(13, .bold, pad: 18, lineHeight: 20, padLineHeight: 24), color: Theme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: rowHeight)
                    .background(
                        row.tinted ? Theme.chip : .clear,
                        in: RoundedRectangle(cornerRadius: Layout.pick(12, 14, k))
                    )
                }
            }
            if let note = forms.note {
                Text(note)
                    .typeStyle(TypeStyle(13, .medium, pad: 15, lineHeight: 18, padLineHeight: 20), color: Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Examples

    private var examplesCard: some View {
        card("Examples") {
            Group {
                if isPad {
                    // Rows of two cells; a cell fills its row's height so the
                    // rules line up.
                    Grid(horizontalSpacing: 36, verticalSpacing: 0) {
                        ForEach(Array(stride(from: 0, to: model.examples.count, by: 2)), id: \.self) { start in
                            GridRow {
                                exampleCell(model.examples[start])
                                if start + 1 < model.examples.count {
                                    exampleCell(model.examples[start + 1])
                                } else {
                                    Color.clear.frame(height: 0)
                                }
                            }
                        }
                    }
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(model.examples.enumerated()), id: \.offset) { _, example in
                            exampleCell(example)
                        }
                    }
                }
            }
            // The board pulls the list up under its heading and down over
            // the card's bottom padding.
            .padding(.top, -4)
            .padding(.bottom, Layout.pick(-12, -14, k))
        }
    }

    private func exampleCell(_ example: GrammarContent.Example) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(example.de)
                .typeStyle(TypeStyle(16, .bold, pad: 20, lineHeight: 22, padLineHeight: 28), color: Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(example.en)
                .typeStyle(TypeStyle(14, .medium, pad: 16, lineHeight: 20, padLineHeight: 22), color: Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, Layout.pick(12, 14, k))
        // The board's cell is 1pt taller: the rule is a top border above the
        // padding, not an overlay.
        .padding(.top, 1)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .top) { CardDivider() }
    }
}
