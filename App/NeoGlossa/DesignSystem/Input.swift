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
        HStack(spacing: 8 * k) {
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

            Button(action: onMic) {
                IconImage(systemName: Icon.mic, size: 22)
                    .foregroundStyle(isListening ? Theme.onPrimary : Theme.primary)
                    .frame(width: 46 * k, height: 46 * k)
                    .background(
                        isListening ? Theme.primary : Theme.chip,
                        in: RoundedRectangle(cornerRadius: Theme.Radius.mic * k)
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Answer by voice")
            .accessibilityAddTraits(isListening ? .isSelected : [])
        }
        .padding(.leading, 20 * k)
        .padding(.trailing, 10 * k)
        .frame(height: Theme.Space.inputHeight * k)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.input * k))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.input * k).strokeBorder(Theme.border, lineWidth: 1)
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
        HStack(spacing: 10 * k) {
            IconImage(systemName: Icon.search, size: 18).foregroundStyle(Theme.secondary)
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
        .padding(.horizontal, 16 * k)
        .frame(height: Layout.pick(52, 64, k))
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.field * k))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.field * k).strokeBorder(Theme.border, lineWidth: 1)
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
            HStack(spacing: 12 * k) {
                VStack(alignment: .leading, spacing: 1 * k) {
                    Text(title).typeStyle(TypeScale.rowTitle, color: Theme.ink)
                    if let detail {
                        Text(detail).typeStyle(TypeScale.caption, color: Theme.secondary)
                    }
                }
                Spacer(minLength: 0)
                if let level { LevelTag(level) }
                IconImage(systemName: Icon.forward, size: 16).foregroundStyle(Theme.chevron)
            }
            .padding(.horizontal, 16 * k)
            .padding(.vertical, 10 * k)
            .frame(maxWidth: .infinity, minHeight: 60 * k, alignment: .leading)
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
        VStack(alignment: .leading, spacing: 8 * k) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).typeStyle(TypeScale.groupHeading, color: Theme.ink)
                Spacer(minLength: 0)
                Text("\(count)").typeStyle(TypeScale.caption, color: Theme.secondary)
            }
            .padding(.horizontal, 4 * k)
            .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                Group(subviews: content) { subviews in
                    ForEach(subviews.indices, id: \.self) { index in
                        if index > 0 { CardDivider() }
                        subviews[index]
                    }
                }
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.card * k))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.card * k).strokeBorder(Theme.border, lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card * k))
        }
    }
}
