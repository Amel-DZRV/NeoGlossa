import SwiftUI

/// The Grammar list (boards GrammarList, GrammarListIpad, GrammarEmpty): back
/// button and title, search field, All / A1 / A2 chips, then the groups of
/// topics, or the "no topics match" state. iPhone is one scrolling column; on
/// iPad the search field shares a row with the chips and the groups sit in two
/// columns.
struct GrammarListView: View {
    @Environment(\.layoutScale) private var k
    let model: GrammarListModel
    var actions: GrammarListActions = .none

    private var isPad: Bool { k > 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if isPad {
                HStack(spacing: 16) {
                    searchField
                    chips
                }
                .padding(.top, 24)
            } else {
                searchField.padding(.top, 16)
                chips.padding(.top, 12)
            }
            if model.isEmpty {
                emptyState.padding(.top, Layout.pick(16, 22, k))
            } else {
                list.padding(.top, Layout.pick(16, 28, k))
            }
        }
        .pageFrame()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.bg.ignoresSafeArea())
    }

    private var header: some View {
        HStack(spacing: Layout.pick(14, 18, k)) {
            IconButton(Icon.back, label: "Back", action: actions.back)
            Text("Grammar")
                .typeStyle(TypeScale.screenTitle, color: Theme.ink)
                // The boards' line box (38 / 52).
                .frame(height: Layout.pick(38, 52, k))
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var searchField: some View {
        SearchField(text: Binding(get: { model.query }, set: actions.setQuery))
    }

    private var chips: some View {
        HStack(spacing: Layout.pick(8, 10, k)) {
            ForEach(GrammarListModel.Filter.allCases, id: \.self) { filter in
                FilterChip(filter.rawValue, isSelected: model.filter == filter) {
                    actions.setFilter(filter)
                }
            }
        }
    }

    // MARK: - Groups

    private var list: some View {
        ScrollView {
            Group {
                if isPad {
                    HStack(alignment: .top, spacing: 28) {
                        column(.left)
                        column(.right)
                    }
                } else {
                    VStack(spacing: 18) { groupViews(model.groups) }
                }
            }
            .padding(.bottom, Layout.pick(8, 0, k))
        }
    }

    private func column(_ side: GrammarContent.Group.Column) -> some View {
        VStack(spacing: 28) { groupViews(model.groups(in: side)) }
            .frame(maxWidth: .infinity, alignment: .top)
    }

    private func groupViews(_ groups: [GrammarListModel.Group]) -> some View {
        ForEach(groups) { group in
            ListGroup(title: group.title, count: group.rows.count) {
                ForEach(group.rows) { row in
                    ListRow(row.title, detail: row.detail, level: row.level) {
                        actions.openTopic(row.id)
                    }
                    // Take the height the text needs at the column's width;
                    // without it iPad rows measure one line and truncate.
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - No results

    private var emptyState: some View {
        EmptyState(
            systemImage: Icon.search,
            title: model.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "No topics match" : "No topics match \u{201C}\(model.query)\u{201D}",
            message: "Try a shorter word, or switch the A1 / A2 filter back to All.",
            buttonTitle: "Clear search",
            action: actions.clearSearch
        )
        .frame(maxHeight: .infinity)
        .padding(.bottom, Layout.pick(60, 81, k))
    }
}
