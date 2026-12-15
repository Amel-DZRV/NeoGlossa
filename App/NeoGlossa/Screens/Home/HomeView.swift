import SwiftUI
import NeoGlossaCore

/// Home: progress and streak card, the four study modes, Grammar, Start.
/// Pure: everything comes from `HomeModel`, every tap goes to `HomeActions`.
struct HomeView: View {
    @Environment(\.layoutScale) private var k
    let model: HomeModel
    var actions: HomeActions = .none

    /// The tile highlight is view state so a tap answers at once; the model
    /// only seeds it and `actions.selectMode` reports the choice.
    @State private var selectedMode: StudyMode

    init(model: HomeModel, actions: HomeActions = .none) {
        self.model = model
        self.actions = actions
        _selectedMode = State(initialValue: model.selectedMode)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Content scrolls on a small phone; Start stays pinned below it.
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    progressCard.padding(.top, Layout.pick(16, 28, k))
                    studyHeading
                    modeGrid
                    NavCard(
                        systemImage: Icon.grammar, title: "Grammar",
                        subtitle: k > 1 ? "36 topics · A1 and A2 · quick reference" : "36 topics · A1 and A2",
                        accessibilityLabel: "Grammar, 36 topics, A1 and A2",
                        action: actions.openGrammar
                    )
                    .padding(.top, Layout.pick(12, 16, k))
                }
                // The boards keep at least 16 / 24 above Start, but the first-run
                // and done states are 3pt taller than the 844pt board has room
                // for (the board squashes Grammar there). The scroll view fills
                // the space above Start, so the gap is whatever is left over;
                // this is only the floor, low enough that nothing scrolls.
                .padding(.bottom, Layout.pick(8, 24, k))
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)

            PrimaryButton(model.startTitle, trailingIcon: Icon.arrow, action: actions.start)
        }
        .pageFrame()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
        .onChange(of: model.selectedMode) { _, mode in selectedMode = mode }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: Layout.pick(16, 24, k)) {
            Text("NeoGlossa")
                .typeStyle(TypeScale.screenTitle, color: Theme.ink)
                // The boards' line box (38 / 52); the font's own is taller on
                // iPad and would push the gear and the card down.
                .frame(height: Layout.pick(38, 52, k))
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            IconButton(Icon.gear, label: "Settings", action: actions.openSettings)
        }
    }

    // MARK: - Progress and streak

    private var progressCard: some View {
        // The boards pad 18 / 28 inside a 1pt border; SurfaceCard draws its
        // border over the padding box, so add the border's point back.
        SurfaceCard(radius: Theme.Radius.card, padding: 18 + 1, padPadding: 28 + 1) {
            VStack(spacing: Layout.pick(16, 22, k)) {
                HStack(alignment: .top, spacing: Layout.pick(16, 32, k)) {
                    ProgressBar(
                        value: model.a1Learned, total: model.a1Total, title: "A1",
                        accessibilityLabel: "A1 words learned"
                    )
                    ProgressBar(
                        value: model.a2Learned, total: model.a2Total, title: "A2",
                        accessibilityLabel: "A2 words learned"
                    )
                }
                CardDivider()
                HStack(alignment: .firstTextBaseline, spacing: 12 * k) {
                    // Both texts sit in the board's line box (20 / 24).
                    Text(model.monthName).typeStyle(TypeScale.label, color: Theme.ink)
                        .frame(height: Layout.pick(20, 24, k))
                    Spacer(minLength: 0)
                    Text(model.streakText).typeStyle(TypeScale.secondary, color: Theme.secondary)
                        .frame(height: Layout.pick(20, 24, k))
                }
                StarCalendar(
                    days: StarCalendar.days(
                        count: model.dayCount, studied: model.studiedDays, today: model.today
                    ),
                    accessibilityLabel: model.calendarLabel
                )
            }
        }
    }

    // MARK: - Study

    private var studyHeading: some View {
        HStack(spacing: 12 * k) {
            Text("Study")
                .typeStyle(TypeScale.sectionHeading, color: Theme.ink)
                .frame(height: Layout.pick(26, 34, k))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let chip = model.studyChip { Chip(chip) }
        }
        // The board's chip has a 20 / 24 line box (30 / 36 tall with its
        // padding); Chip's text is shorter, so hold the row at the board's
        // height when the chip is there.
        .frame(minHeight: model.studyChip == nil ? nil : Layout.pick(30, 36, k))
        .padding(.top, Layout.pick(20, 40, k))
        .padding(.bottom, Layout.pick(10, 16, k))
    }

    private var modeGrid: some View {
        let gap = Layout.pick(12, 16, k)
        return Grid(horizontalSpacing: gap, verticalSpacing: gap) {
            GridRow { tile(.mixed); tile(.nouns) }
            GridRow { tile(.verbs); tile(.preps) }
        }
    }

    private func tile(_ mode: StudyMode) -> some View {
        let figures = model.modes.first { $0.mode == mode }
        let count = (model.isFirstRun ? figures?.new : figures?.due) ?? 0
        return ModeTile(
            title: Self.title(mode), count: count, unit: model.tileUnit,
            systemImage: Self.icon(mode), detail: Self.detail(mode),
            isSelected: selectedMode == mode
        ) {
            selectedMode = mode
            actions.selectMode(mode)
        }
    }

    private static func title(_ mode: StudyMode) -> String {
        switch mode {
        case .mixed: "Mixed"
        case .nouns: "Nouns"
        case .verbs: "Verbs"
        case .preps: "Prepositions"
        }
    }

    private static func icon(_ mode: StudyMode) -> String {
        switch mode {
        case .mixed: Icon.mixed
        case .nouns: Icon.nouns
        case .verbs: Icon.verbs
        case .preps: Icon.preps
        }
    }

    private static func detail(_ mode: StudyMode) -> ModeTile.Detail {
        switch mode {
        case .mixed: .text("Random order")
        case .nouns: .genderPills
        case .verbs: .text("Irregular only")
        case .preps: .text("Which case")
        }
    }
}
