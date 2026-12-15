import SwiftUI

// Inputs and list rows: the answer field, search, Grammar rows.

/// The typed-answer field: 64 high, white, with the mic button inside.
/// Apply `.focused($flag)` to it from the screen; focus reaches the text
/// field. The mic turns green while `isListening`.
struct AnswerField: View {
    @Environment(\.layoutScale) private var k
    @Binding var text: String
    var placeholder: String
    var isListening: Bool
    let onMic: () -> Void
    let onSubmit: () -> Void

    init(
        text: Binding<String>,
        placeholder: String = "Type the answer",
        isListening: Bool = false,
        onMic: @escaping () -> Void,
        onSubmit: @escaping () -> Void
    ) {
        _text = text
        self.placeholder = placeholder
        self.isListening = isListening
        self.onMic = onMic
        self.onSubmit = onSubmit
    }

    var body: some View {
        HStack(spacing: Layout.pick(8, 10, k)) {
            TextField(
                "",
                text: $text,
                prompt: Text(placeholder).foregroundStyle(Theme.placeholder)
            )
            .typeStyle(TypeScale.fieldInput, color: Theme.ink)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.go)
            .onSubmit(onSubmit)
            .accessibilityLabel("Your answer")
            // The board's <input> has the browser's default 2px padding, so the
            // placeholder and the typed text start 2 further in than the
            // field's own padding (3 on the iPad board, measured: 122 against
            // 119 without it, 121 with 2).
            .padding(.horizontal, Layout.pick(2, 3, k))

            Button(action: onMic) {
                IconImage(systemName: Icon.mic, size: 22, padSize: 28)
                    .foregroundStyle(isListening ? Theme.onPrimary : Theme.primary)
                    .frame(width: Layout.pick(46, 60, k), height: Layout.pick(46, 60, k))
                    .background(
                        isListening ? Theme.primary : Theme.chip,
                        in: RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.mic, k))
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Answer by voice")
            .accessibilityAddTraits(isListening ? .isSelected : [])
        }
        // The board's padding sits inside its 1pt border.
        .padding(.leading, Layout.pick(20, 28, k) + 1)
        .padding(.trailing, Layout.pick(10, 14, k) + 1)
        .frame(height: Layout.pick(Theme.Space.inputHeight, 84, k))
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.input, k)))
        .overlay {
            RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.input, k)).strokeBorder(Theme.border, lineWidth: 1)
        }
    }
}

/// The Grammar search field: 52 high, radius 18, magnifier at the left.
struct SearchField: View {
    @Environment(\.layoutScale) private var k
    @Binding var text: String
    var placeholder: String

    init(text: Binding<String>, placeholder: String = "Search grammar") {
        _text = text
        self.placeholder = placeholder
    }

    var body: some View {
        HStack(spacing: Layout.pick(10, 12, k)) {
            IconImage(systemName: Icon.search, size: 20, padSize: 24).foregroundStyle(Theme.secondary)
            TextField(
                "",
                text: $text,
                prompt: Text(placeholder).foregroundStyle(Theme.placeholder)
            )
            .typeStyle(TypeScale.searchInput, color: Theme.ink)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.search)
            .accessibilityLabel(placeholder)
        }
        .padding(.horizontal, Layout.pick(16, 20, k) + 1)
        .frame(height: Layout.pick(52, 60, k))
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.field, k)))
        .overlay {
            RoundedRectangle(cornerRadius: Layout.radius(Theme.Radius.field, k)).strokeBorder(Theme.border, lineWidth: 1)
        }
    }
}

/// A Grammar list row: title, optional description, level tag, chevron.
/// Put rows inside a `ListGroup`.
struct ListRow: View {
    @Environment(\.layoutScale) private var k
    let title: String
    var detail: String?
    var level: Theme.Level?
    let action: () -> Void

    init(_ title: String, detail: String? = nil, level: Theme.Level? = nil, action: @escaping () -> Void) {
        self.title = title
        self.detail = detail
        self.level = level
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Layout.pick(12, 14, k)) {
                // Line boxes 22 + 18 (iPad 26 + 20); the detail wraps rather than
                // truncating next to the tag and chevron.
                VStack(alignment: .leading, spacing: Layout.pick(1, 2, k)) {
                    Text(title).typeStyle(TypeScale.rowTitle, color: Theme.ink)
                    if let detail {
                        Text(detail).typeStyle(TypeScale.listDetail, color: Theme.secondary)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if let level { LevelTag(level) }
                IconImage(systemName: Icon.forward, size: 18, padSize: 22).foregroundStyle(Theme.chevron)
            }
            .padding(.horizontal, Layout.pick(16, 22, k))
            .padding(.vertical, Layout.pick(10, 12, k))
            .frame(maxWidth: .infinity, minHeight: Layout.pick(60, 72, k), alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([title, detail, level.map { "Level \($0.rawValue)" }].compactMap { $0 }.joined(separator: ", "))
    }
}

/// A Grammar group: heading and row count above one white card of rows,
/// separated by 1px rules.
struct ListGroup<Content: View>: View {
    @Environment(\.layoutScale) private var k
    let title: String
    let count: Int
    let content: Content

    init(title: String, count: Int, @ViewBuilder content: () -> Content) {
        self.title = title
        self.count = count
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.pick(8, 10, k)) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).typeStyle(TypeScale.groupHeading, color: Theme.ink)
                Spacer(minLength: 0)
                Text("\(count)").typeStyle(TypeScale.listDetail, color: Theme.secondary)
            }
            .padding(.horizontal, Layout.pick(4, 6, k))
            .accessibilityAddTraits(.isHeader)

            // Rows sit inside the 1pt border, which the board draws outside
            // them (so a group is its rows plus 2).
            VStack(spacing: 0) {
                Group(subviews: content) { subviews in
                    ForEach(subviews.indices, id: \.self) { index in
                        if index > 0 { CardDivider() }
                        subviews[index]
                    }
                }
            }
            .borderedSurface(radius: Layout.pick(Theme.Radius.card, 28, k))
            .clipShape(RoundedRectangle(cornerRadius: Layout.pick(Theme.Radius.card, 28, k)))
        }
    }
}
