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
                .padding(.bottom, Layout.pick(16, 24, k))
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)

            PrimaryButton(model.startTitle, trailingIcon: Icon.arrow, action: actions.start)
        }
        .pageFrame()
        // The iPhone board pads 34 at the bottom, which the home indicator's
        // safe area already is; pageFrame adds 16 more, which pushes the
        // Grammar card into scrolling on a 844pt phone. Give those 16 back.
        .padding(.bottom, k > 1 ? 0 : -Layout.pageBottom(k))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
        .onChange(of: model.selectedMode) { _, mode in selectedMode = mode }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: Layout.pick(16, 24, k)) {
            Text("NeoGlossa")
                .typeStyle(TypeScale.screenTitle, color: Theme.ink)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            IconButton(Icon.gear, label: "Settings", action: actions.openSettings)
        }
    }

    // MARK: - Progress and streak

    private var progressCard: some View {
        // SurfaceCard multiplies its padding by the scale; the iPad board
        // pads 28, which is not 18 x 1.35.
        SurfaceCard(radius: Theme.Radius.card, padding: Layout.pick(18, 28, k) / k) {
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
                    Text(model.monthName).typeStyle(TypeScale.label, color: Theme.ink)
                    Spacer(minLength: 0)
                    Text(model.streakText).typeStyle(TypeScale.secondary, color: Theme.secondary)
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
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let chip = model.studyChip { Chip(chip) }
        }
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
