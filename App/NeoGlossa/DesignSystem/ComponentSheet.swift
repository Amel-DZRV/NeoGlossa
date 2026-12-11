#if DEBUG
import SwiftUI

/// Every design-system component in every variant the boards draw, on the
/// cream background. A debug reference, not a screen: open it from a
/// preview or temporarily as the root view.
struct ComponentSheet: View {
    @State private var mode = 0
    @State private var minutes = 45
    @State private var answer = ""
    @State private var search = ""
    @State private var filter = 0
    @State private var listening = false

    private let studied: Set<Int> = [1, 2, 3, 4, 5, 6, 7, 8]

    var body: some View {
        ScrollView { content }
            .background(Theme.bg.ignoresSafeArea())
            .layoutScaled()
    }

    private var content: some View {
            VStack(alignment: .leading, spacing: 32) {
                Text("Components").typeStyle(TypeScale.screenTitle, color: Theme.ink)

                typeScale
                buttons
                cards
                progress
                stars
                modeTiles
                articles
                review
                chips
                fields
                lists
                sheetPieces
            }
            .pageFrame()
    }

    // MARK: - Sections

    private var typeScale: some View {
        section("Type: Plus Jakarta Sans 500 / 700 / 800") {
            specimen("Screen title 32 / 800", TypeScale.screenTitle)
            specimen("Section heading 20 / 800", TypeScale.sectionHeading)
            specimen("Card title 17 / 800", TypeScale.cardTitle)
            specimen("Body 15 / 500 · Dies ist ein Test", TypeScale.body)
            specimen("Example 17 / 700 · Ich habe morgen einen Termin.", TypeScale.example)
            specimen("Caption 13 / 500", TypeScale.caption)
            specimen("Tile count 24 / 800  46", TypeScale.tileCount)
            specimen("Review prompt 44", TypeScale.reviewPrompt)
        }
    }

    private var buttons: some View {
        section("Buttons") {
            labelled("PrimaryButton .primary with trailing arrow") {
                PrimaryButton("Start", trailingIcon: Icon.arrow) {}
            }
            labelled("PrimaryButton .tall (Review Submit, Summary: iPad 72)") {
                PrimaryButton("Submit", height: .tall) {}
            }
            labelled("PrimaryButton .primary, disabled") {
                PrimaryButton("Submit", isEnabled: false) {}
            }
            labelled("PrimaryButton .wrong (Again) with subline") {
                PrimaryButton("Again", kind: .wrong(subline: "3 cards from now")) {}
            }
            labelled("PrimaryButton .outlined with icon") {
                PrimaryButton("Copy list", kind: .outlined, leadingIcon: Icon.copy) {}
            }
            labelled("GradeButton Hard / Good (emphasised) / Easy") {
                HStack(spacing: 10) {
                    GradeButton(title: "Hard", interval: "1 D") {}
                    GradeButton(title: "Good", interval: "4 D", isEmphasised: true) {}
                    GradeButton(title: "Easy", interval: "9 D") {}
                }
            }
            labelled("IconButton: gear, back, close · BorderedTextButton") {
                HStack(spacing: 12) {
                    IconButton(Icon.gear, label: "Settings") {}
                    IconButton(Icon.back, label: "Back") {}
                    IconButton(Icon.cross, label: "Close") {}
                    BorderedTextButton("Done") {}
                }
            }
        }
    }

    private var cards: some View {
        section("Containers") {
            labelled("SurfaceCard (radius 24) with CardDivider") {
                SurfaceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Daily study time").typeStyle(TypeScale.cardTitle, color: Theme.ink)
                        CardDivider()
                        Text("How long you want to practise each day.")
                            .typeStyle(TypeScale.secondary, color: Theme.secondary)
                    }
                }
            }
            labelled("SurfaceCard hero (radius 32)") {
                SurfaceCard(radius: Theme.Radius.hero, padding: 24) {
                    Text("Hero card").typeStyle(TypeScale.cardTitle, color: Theme.ink)
                }
            }
            labelled("NavCard (Grammar)") {
                NavCard(
                    systemImage: Icon.grammar,
                    title: "Grammar",
                    subtitle: "36 topics · A1 and A2",
                    accessibilityLabel: "Grammar, 36 topics, A1 and A2"
                ) {}
            }
            labelled("IconChip") {
                HStack(spacing: 12) {
                    IconChip(systemName: Icon.grammar)
                    IconChip(systemName: Icon.mic, side: 46, radius: Theme.Radius.mic)
                }
            }
        }
    }

    private var progress: some View {
        section("Progress") {
            labelled("ProgressBar, labelled (A1 238/510, A2 0/338)") {
                HStack(spacing: 16) {
                    ProgressBar(value: 238, total: 510, title: "A1", accessibilityLabel: "A1 words learned")
                    ProgressBar(value: 0, total: 338, title: "A2", accessibilityLabel: "A2 words learned")
                }
            }
            labelled("ProgressRail, front (2 done, 1 in progress)") {
                ProgressRail(total: 6, completed: 2, inProgress: true)
            }
            labelled("ProgressRail, back (3 done)") {
                ProgressRail(total: 6, completed: 3)
            }
            labelled("ProgressRail, continuous (30 cards)") {
                ProgressRail(total: 30, completed: 11, inProgress: true)
            }
        }
    }

    private var stars: some View {
        section("StarCalendar") {
            labelled("8 studied, today (9th) outlined heavy") {
                SurfaceCard {
                    StarCalendar(
                        days: StarCalendar.days(count: 31, studied: studied, today: 9),
                        accessibilityLabel: "December: 8 days studied, today not started yet"
                    )
                }
            }
            labelled("Today done: filled") {
                SurfaceCard {
                    StarCalendar(
                        days: StarCalendar.days(count: 31, studied: studied.union([9]), today: 9),
                        accessibilityLabel: "December: 9 days studied, done for today"
                    )
                }
            }
        }
    }

    private var modeTiles: some View {
        section("ModeTile") {
            labelled("Selected / unselected, gender pills, text lines, “new” unit") {
                let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]
                LazyVGrid(columns: columns, spacing: 12) {
                    tile("Mixed", 46, Icon.mixed, .text("Random order"), 0)
                    tile("Nouns", 38, Icon.nouns, .genderPills, 1)
                    tile("Verbs", 6, Icon.verbs, .text("Irregular only"), 2)
                    ModeTile(
                        title: "Prepositions", count: 2, unit: "new", systemImage: Icon.preps,
                        detail: .text("Which case"), isSelected: false
                    ) {}
                }
            }
        }
    }

    private var articles: some View {
        section("Articles") {
            labelled("ArticleText with line cue (solid / double / dashed), size 32; plain nil") {
                HStack(spacing: 20) {
                    ForEach(Gender.allCases, id: \.self) { ArticleText($0.rawValue, gender: $0, size: 32) }
                    ArticleText("mit", gender: nil, size: 32)
                }
            }
            labelled("ArticleText at 64 and 20") {
                HStack(alignment: .bottom, spacing: 20) {
                    ArticleText("der", gender: .der, size: 64)
                    ArticleText("die", gender: .die, size: 64)
                    ArticleText("das", gender: .das, size: 20)
                }
            }
            labelled("GenderPill: article (13) / article (15) / labelled") {
                HStack(spacing: 8) {
                    ForEach(Gender.allCases, id: \.self) { GenderPill($0) }
                    GenderPill(.der, size: 15)
                    GenderPill(.die, label: "feminine")
                }
            }
            labelled("ArticleTile .tap (96)") {
                HStack(spacing: 12) {
                    ForEach(Gender.allCases, id: \.self) { ArticleTile($0) {} }
                }
            }
            labelled("ArticleTile .summary (56)") {
                HStack(spacing: 12) {
                    ForEach(Gender.allCases, id: \.self) { ArticleTile($0, variant: .summary) }
                }
            }
            labelled("ArticleChip (Why? examples)") {
                HStack(spacing: 8) {
                    ArticleChip(gender: .der, noun: "Tag")
                    ArticleChip(gender: .die, noun: "Zeit")
                    ArticleChip(gender: .das, noun: "Jahr")
                }
            }
            labelled("ArticleHeroCard (der, with Why?)") {
                ArticleHeroCard(gender: .der, noun: "Termin") {}.frame(height: 300)
            }
            labelled("ChoiceTile (preposition cases)") {
                HStack(spacing: 12) {
                    ChoiceTile("Akkusativ") {}
                    ChoiceTile("Dativ") {}
                    ChoiceTile("Two-way") {}
                }
            }
        }
    }

    private var review: some View {
        section("Verdicts") {
            labelled("VerdictPill correct, with detail") {
                VerdictPill(isCorrect: true, detail: "“der Termin”")
            }
            labelled("VerdictPill incorrect, with detail") {
                VerdictPill(isCorrect: false, detail: "you said “die Termin”")
            }
        }
    }

    private var chips: some View {
        section("Chips and tags") {
            labelled("Chip .soft / .outlined / .solid / .small") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Chip("Day 1 · 8 new words")
                        Chip("Noun", size: .card)
                        Chip("+ Dativ", style: .solid)
                        Chip("article missing", size: .small)
                    }
                    Chip("Mixed · random order", style: .outlined)
                }
            }
            labelled("FilterChip selected / unselected") {
                HStack(spacing: 8) {
                    ForEach(Array(["All", "A1", "A2"].enumerated()), id: \.offset) { index, title in
                        FilterChip(title, isSelected: filter == index) { filter = index }
                    }
                }
            }
            labelled("LevelTag A1 / A2") {
                HStack(spacing: 8) {
                    LevelTag(.a1)
                    LevelTag(.a2)
                }
            }
        }
    }

    private var fields: some View {
        section("Fields") {
            labelled("AnswerField (typing)") {
                AnswerField(text: $answer, isListening: false, onMic: { listening.toggle() }, onSubmit: {})
            }
            labelled("AnswerField (listening)") {
                AnswerField(text: $answer, isListening: true, onMic: { listening.toggle() }, onSubmit: {})
            }
            labelled("SearchField") {
                SearchField(text: $search)
            }
            labelled("ValueStepper (10–120, step 5)") {
                SurfaceCard { ValueStepper(value: $minutes, in: 10...120) }
            }
        }
    }

    private var lists: some View {
        section("Lists") {
            labelled("ListGroup with ListRow (title, description, tag, chevron)") {
                ListGroup(title: "Nouns and pronouns", count: 3) {
                    ListRow("Pronouns", detail: "ich, du, er… and du vs. Sie", level: .a1) {}
                    ListRow("Possessives, all cases", level: .a2) {}
                    ListRow("Demonstratives", detail: "dieser, jeder, welcher", level: .a2) {}
                }
            }
            labelled("EmptyState") {
                EmptyState(
                    systemImage: Icon.search,
                    title: "No topics match “gerund”",
                    message: "Try a shorter word, or switch the A1 / A2 filter back to All.",
                    buttonTitle: "Clear search"
                ) {}
            }
        }
    }

    private var sheetPieces: some View {
        section("Sheet") {
            labelled("SheetGrabber") {
                SheetGrabber().frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Helpers

    private func tile(_ title: String, _ count: Int, _ icon: String, _ detail: ModeTile.Detail, _ index: Int) -> some View {
        ModeTile(
            title: title, count: count, systemImage: icon, detail: detail, isSelected: mode == index
        ) { mode = index }
    }

    private func specimen(_ text: String, _ style: TypeStyle) -> some View {
        Text(text).typeStyle(style, color: Theme.ink)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(title).typeStyle(TypeScale.sectionHeading, color: Theme.ink)
            content()
        }
    }

    private func labelled<Content: View>(_ caption: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(caption).typeStyle(TypeScale.caption, color: Theme.secondary)
            content()
        }
    }
}

#Preview { ComponentSheet() }
#endif
