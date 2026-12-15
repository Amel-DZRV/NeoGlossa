import SwiftUI
import NeoGlossaCore

/// Review: the session rail with its close button, then one card face. Pure:
/// everything comes from `ReviewModel`, every tap goes to `ReviewActions`.
///
/// The frame is shared by every card kind (noun, verb, preposition): close
/// button and rail on top, the card-type chip (front) or the verdict (back)
/// under it, the face below. iPad draws the same column, 640 wide. The Why?
/// sheet is drawn over the whole screen when `model.why` is set.
struct ReviewView: View {
    @Environment(\.layoutScale) private var k
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let model: ReviewModel
    var actions: ReviewActions = .none

    var body: some View {
        ZStack {
            page
            if let why = model.why {
                ReviewWhyOverlay(why: why, onClose: actions.closeWhy)
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .animation(.easeOut(duration: reduceMotion ? 0.12 : 0.24), value: model.why != nil)
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            face
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .pageFrame(column: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(model.why != nil)
    }

    // MARK: - Header

    /// The close button sits left of the rail, which shrinks to make room.
    /// The boards do not draw it, so it is a quiet 44pt outline, and the row
    /// keeps the board's height (the rail's label line) with the button
    /// centred on it: everything the boards draw stays where they draw it.
    private var header: some View {
        HStack(spacing: Layout.pick(14, 18, k)) {
            IconButton(Icon.cross, label: "End session", action: actions.close)
            ProgressRail(total: model.total, completed: model.completed, inProgress: model.isFront)
        }
        .frame(height: Layout.pick(20, 24, k))
    }

    // MARK: - Faces

    /// Both faces stack in one place while one replaces the other, so the
    /// layout does not jump during the flip.
    private var face: some View {
        ZStack {
            switch model.face {
            case .front(let front):
                ReviewFrontFace(kind: model.kind, front: front, actions: actions)
                    .id(model.faceKey)
                    .transition(.asymmetric(insertion: fadeIn, removal: flipOut))
            case .back(let back):
                ReviewBackFace(back: back, actions: actions)
                    .id(model.faceKey)
                    .transition(.asymmetric(insertion: flipIn, removal: fadeOut))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.linear(duration: 0.56), value: model.faceKey)
    }

    // MARK: - Flip

    // Front to back is the 560 ms Y-axis flip: the front turns edge-on in the
    // first half, the back turns in from the edge in the second. The next
    // card's front fades in once the back has faded out. With Reduce Motion
    // every change is a short cross-fade.
    private var fadeOut: AnyTransition { .opacity.animation(.linear(duration: 0.17)) }
    private var fadeIn: AnyTransition { .opacity.animation(.linear(duration: 0.17).delay(0.18)) }
    private var flipOut: AnyTransition {
        reduceMotion ? fadeOut : .modifier(active: FlipEffect(degrees: 90), identity: FlipEffect(degrees: 0))
            .animation(.timingCurve(0.5, 0, 0.8, 0.6, duration: 0.28))
    }
    private var flipIn: AnyTransition {
        reduceMotion ? fadeIn : .modifier(active: FlipEffect(degrees: -90), identity: FlipEffect(degrees: 0))
            .animation(.timingCurve(0.2, 0.7, 0.16, 1, duration: 0.28).delay(0.28))
    }
}

/// One half of the flip: turned edge-on, a face is not drawn at all.
private struct FlipEffect: ViewModifier {
    let degrees: Double

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(degrees), axis: (0, 1, 0), perspective: 0.28)
            .opacity(abs(degrees) >= 90 ? 0 : 1)
    }
}

// MARK: - Front

/// The front of any card: the type chip, the prompt in the middle and the
/// answer controls at the bottom. The typed text and its focus live here, so
/// every new card starts empty.
struct ReviewFrontFace: View {
    @Environment(\.layoutScale) private var k
    let kind: ReviewModel.Kind
    let front: ReviewModel.Front
    let actions: ReviewActions

    @State private var typed = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            Chip(kind.chip, style: .soft, size: .card)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Layout.pick(22, 28, k))
            prompt
            controls
        }
        .onAppear {
            if case .typed(let input) = front.input, input.focusesField {
                DispatchQueue.main.async { focused = true }
            }
        }
    }

    // The prompt is centred, deliberately: a flashcard is read at arm's
    // length and the eye should land in the same place every time.
    private var prompt: some View {
        VStack(spacing: Layout.pick(14, 18, k)) {
            Text(front.prompt)
                .typeStyle(front.isPrepPrompt ? TypeScale.prepPrompt : TypeScale.reviewPrompt, color: Theme.ink)
                .minimumScaleFactor(0.5)
                .lineLimit(3)
            Text(front.hint).typeStyle(TypeScale.body, color: Theme.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var controls: some View {
        switch front.input {
        case .typed(let input): typedControls(input)
        case .articleTiles(let heard): articleTiles(heard: heard)
        case .caseTiles: caseTiles
        }
    }

    // MARK: Typed

    private func submit() {
        let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        actions.submit(text)
    }

    private func typedControls(_ input: ReviewModel.Typed) -> some View {
        VStack(spacing: Layout.pick(12, 16, k)) {
            if let notice = input.notice { noticeView(notice) }
            AnswerField(
                text: $typed,
                placeholder: input.placeholder,
                isListening: input.isListening,
                onMic: actions.toggleMic,
                onSubmit: submit
            )
            .focused($focused)
            PrimaryButton("Submit", height: .tall, action: submit)
        }
    }

    /// The live transcript, or why voice did not work, over the field.
    private func noticeView(_ notice: ReviewModel.Notice) -> some View {
        VStack(spacing: Layout.pick(2, 4, k)) {
            Text(notice.title).typeStyle(TypeStyle(17, .bold, pad: 22), color: Theme.ink)
            if let detail = notice.detail {
                Text(detail).typeStyle(TypeScale.caption.padded(15), color: Theme.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 2)
        .accessibilityElement(children: .combine)
    }

    // MARK: Spoken answer without an article

    /// The microphone heard the noun but not its article. That is not a miss:
    /// the article is tapped instead, and the tap is what gets graded.
    private func articleTiles(heard: String) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: Layout.pick(14, 18, k)) {
                HStack(spacing: Layout.pick(10, 12, k)) {
                    Text("heard “\(heard)”").typeStyle(TypeStyle(17, .bold, pad: 22), color: Theme.ink)
                    Chip("article missing", style: .soft, size: .small)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)

                HStack(spacing: Layout.pick(12, 16, k)) {
                    ForEach(Gender.allCases, id: \.self) { gender in
                        ArticleTile(gender, variant: .tap) { actions.tapArticle(gender) }
                    }
                }

                Text("Tap the article. Your tap is graded.")
                    .typeStyle(TypeScale.caption.padded(15), color: Theme.secondary)
            }
            Color.clear.frame(height: Layout.pick(76, 100, k))
        }
    }

    // MARK: Preposition case

    private var caseTiles: some View {
        VStack(spacing: 0) {
            VStack(spacing: Layout.pick(14, 19, k)) {
                HStack(spacing: Layout.pick(12, 16, k)) {
                    ForEach(PrepCase.allCases, id: \.self) { prepCase in
                        ChoiceTile(prepCase.label) { actions.tapCase(prepCase) }
                    }
                }
                Text("Tap the case. Your tap is graded.")
                    .typeStyle(TypeScale.caption.padded(18), color: Theme.secondary)
            }
            Color.clear.frame(height: Layout.pick(76, 103, k))
        }
    }
}
