import SwiftUI
import NeoGlossaCore

/// The back of any card: the verdict, the answer card (noun, verb or
/// preposition), the example sentence and the buttons that move on.
struct ReviewBackFace: View {
    @Environment(\.layoutScale) private var k
    let back: ReviewModel.Back
    let actions: ReviewActions

    var body: some View {
        VStack(spacing: 0) {
            VerdictPill(isCorrect: back.isCorrect, detail: back.verdictDetail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Layout.pick(18, 24, k))
            card
                .padding(.top, Layout.pick(14, 20, k))
            if case .noun(let noun) = back.card, let line = noun.answerLine {
                Text(line)
                    .typeStyle(TypeScale.cardTitle, color: Theme.ink)
                    .multilineTextAlignment(.center)
                    .padding(.top, Layout.pick(14, 20, k))
            }
            if let example = back.example {
                exampleView(example)
                    .padding(.top, Layout.pick(18, 26, k))
            }
            Color.clear.frame(height: Layout.pick(18, 24, k))
            grades
        }
    }

    @ViewBuilder private var card: some View {
        switch back.card {
        case .noun(let noun):
            ArticleHeroCard(
                gender: noun.gender, noun: noun.noun,
                onWhy: noun.hasWhy ? actions.openWhy : nil
            )
        case .verb(let verb):
            VerbAnswerCard(verb: verb)
        case .preposition(let prep):
            PrepAnswerCard(prep: prep)
        }
    }

    private func exampleView(_ example: ReviewModel.Example) -> some View {
        VStack(spacing: Layout.pick(4, 6, k)) {
            Text(example.german).typeStyle(TypeScale.example, color: Theme.ink)
            Text(example.english).typeStyle(TypeScale.secondary.padded(18), color: Theme.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var grades: some View {
        switch back.grades {
        case .rate(let grades):
            HStack(spacing: Layout.pick(10, 14, k)) {
                ForEach(grades, id: \.rating.rawValue) { grade in
                    GradeButton(
                        title: grade.title, interval: grade.interval,
                        isEmphasised: grade.rating == .good
                    ) { actions.rate(grade.rating) }
                }
            }
        case .again(let subline):
            PrimaryButton("Again", kind: .wrong(subline: subline)) { actions.rate(.again) }
        }
    }
}

// MARK: - Verb

/// The soft-green card on a verb back: a "Verb · separable" tag, the verb
/// with its prefix marked, the meaning and the forms table.
private struct VerbAnswerCard: View {
    @Environment(\.layoutScale) private var k
    let verb: ReviewModel.VerbCard

    var body: some View {
        VStack(spacing: Layout.pick(12, 16, k)) {
            if verb.isSeparable {
                Text("Verb · separable")
                    .typeStyle(TypeScale.tag.padded(18), color: Theme.primary)
                    .padding(.horizontal, Layout.pick(12, 16, k))
                    .padding(.vertical, Layout.pick(4, 5, k))
                    .background(Theme.surface, in: Capsule())
            }
            word
                .padding(.top, Layout.pick(6, 8, k))
            Text(verb.meaning)
                .typeStyle(TypeStyle(16, .medium, pad: 22), color: Theme.secondary)
            if !verb.forms.isEmpty {
                forms.padding(.top, Layout.pick(10, 14, k))
            }
        }
        .padding(.horizontal, Layout.pick(16, 22, k))
        .padding(.vertical, Layout.pick(20, 27, k))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.chip, in: RoundedRectangle(cornerRadius: Layout.pick(Theme.Radius.hero, 43, k)))
        .accessibilityElement(children: .contain)
    }

    /// "anrufen" with "an" in green over a line: the part that splits off.
    private var word: some View {
        let style = TypeScale.noun.padded(65)
        let cue = Layout.pick(4, 5, k)
        // The board's inline border sits at the bottom of the font's content
        // area: 11 (iPad 15) below the baseline, which is `drop` under the
        // line box; `gap` is the space left under it for the meaning.
        let drop = Layout.pick(4, 6.5, k)
        let gap = Layout.pick(2.5, 4.5, k)
        return HStack(alignment: .firstTextBaseline, spacing: 0) {
            if let prefix = verb.prefix {
                Text(prefix)
                    .typeStyle(style, color: Theme.primary)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(Theme.primary).frame(height: cue).offset(y: cue + drop)
                    }
                    .padding(.bottom, gap)
            }
            Text(verb.stem).typeStyle(style, color: Theme.ink)
        }
        .minimumScaleFactor(0.5)
        .lineLimit(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel((verb.prefix ?? "") + verb.stem)
    }

    private var forms: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.pick(22, 30, k))
        return VStack(spacing: 0) {
            ForEach(Array(verb.forms.enumerated()), id: \.offset) { index, form in
                if index > 0 { CardDivider() }
                HStack(spacing: Layout.pick(12, 16, k)) {
                    Text(form.label).typeStyle(TypeScale.secondary.withWeight(.bold).padded(19), color: Theme.secondary)
                    Spacer(minLength: 0)
                    Text(form.value).typeStyle(TypeStyle(17, .extraBold, pad: 23), color: Theme.ink)
                }
                .padding(.horizontal, Layout.pick(16, 22, k))
                .frame(height: Layout.pick(46, 62, k))
                .accessibilityElement(children: .combine)
            }
        }
        .background(Theme.surface, in: shape)
        .overlay { shape.strokeBorder(Theme.border, lineWidth: 1) }
        .clipShape(shape)
    }
}

// MARK: - Preposition

/// The soft-green card on a preposition back: the word, a solid "+ Dativ"
/// pill, the group's name and the prepositions in it. No gender colours.
private struct PrepAnswerCard: View {
    @Environment(\.layoutScale) private var k
    let prep: ReviewModel.PrepCard

    var body: some View {
        VStack(spacing: Layout.pick(12, 16, k)) {
            Text(prep.word)
                .typeStyle(TypeStyle(60, .extraBold, tracking: -0.04, pad: 81, lineHeight: 66, padLineHeight: 89), color: Theme.ink)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text("+ \(prep.caseTitle)")
                .typeStyle(TypeStyle(24, .extraBold, pad: 32, lineHeight: 30, padLineHeight: 40), color: Theme.onPrimary)
                .padding(.horizontal, Layout.pick(22, 30, k))
                .padding(.vertical, Layout.pick(8, 11, k))
                .background(Theme.primary, in: Capsule())
            Text(prep.summary)
                .typeStyle(TypeStyle(14, .bold, pad: 19, lineHeight: 20, padLineHeight: 27), color: Theme.secondary)
                .padding(.top, Layout.pick(8, 11, k))
            Text(prep.group)
                .typeStyle(TypeStyle(15, .medium, pad: 20, lineHeight: 22, padLineHeight: 30), color: Theme.ink)
                .multilineTextAlignment(.center)
                .frame(maxWidth: Layout.pick(280, 378, k))
        }
        .padding(.horizontal, Layout.pick(16, 22, k))
        .padding(.vertical, Layout.pick(20, 27, k))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.chip, in: RoundedRectangle(cornerRadius: Layout.pick(Theme.Radius.hero, 43, k)))
        .accessibilityElement(children: .combine)
    }
}
