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

    /// The board's Grammar card is a flex item: when the page is a few points
    /// too tall (first-run and done on the 844pt phone) it gives up the
    /// difference so the 16pt gap above Start stays. `nil` = natural height.
    @State private var grammarHeight: CGFloat?
    @State private var viewportHeight: CGFloat = 0
    @State private var contentHeight: CGFloat = 0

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
                        minHeight: grammarHeight,
                        action: actions.openGrammar
                    )
                    .padding(.top, Layout.pick(12, 16, k))
                }
                // The boards keep at least 16 / 24 above Start; the Grammar card
                // shortens (see `grammarHeight`) before that gap does.
                .padding(.bottom, Self.gapAboveStart(k))
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: {
                    contentHeight = $0
                    fitGrammar()
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: {
                viewportHeight = $0
                fitGrammar()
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

    // MARK: - Page fit

    private static func gapAboveStart(_ k: CGFloat) -> CGFloat { Layout.pick(16, 24, k) }

    /// The least the board's flex column squeezes the Grammar card to
    /// (icon chip plus the card's border and a little air).
    private static let grammarFloor: CGFloat = 60

    /// Shortens the Grammar card by whatever the content overflows the space
    /// above Start, down to `grammarFloor`; past that the page scrolls.
    private func fitGrammar() {
        guard viewportHeight > 0, contentHeight > 0 else { return }
        let natural = NavCard.naturalHeight(k: k)
        let current = grammarHeight ?? natural
        let naturalContent = contentHeight + (natural - current)
        let deficit = naturalContent - viewportHeight
        let target: CGFloat? = deficit > 0.25 ? max(Self.grammarFloor, natural - deficit) : nil
        let changed = switch (target, grammarHeight) {
        case (nil, nil): false
        case let (a?, b?): abs(a - b) > 0.1
        default: true
        }
        if changed { grammarHeight = target }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: Layout.pick(16, 24, k)) {
            Text("NeoGlossa")
                .typeStyle(TypeScale.screenTitle, color: Theme.ink)
                // The boards' line box (38 / 52); the font's own is taller on
                // iPad and would push the gear and the card down.
                .frame(minHeight: Layout.pick(38, 52, k))
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            IconButton(Icon.gear, label: "Settings", action: actions.openSettings)
        }
    }

    // MARK: - Progress and streak

    private var progressCard: some View {
        SurfaceCard(radius: Theme.Radius.card, padding: 18, padPadding: 28) {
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
                        .frame(minHeight: Layout.pick(20, 24, k))
                    Spacer(minLength: 0)
                    Text(model.streakText).typeStyle(TypeScale.secondary, color: Theme.secondary)
                        .frame(minHeight: Layout.pick(20, 24, k))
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
                .frame(minHeight: Layout.pick(26, 34, k))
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
