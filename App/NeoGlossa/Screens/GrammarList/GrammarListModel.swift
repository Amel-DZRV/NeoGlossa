import Foundation

/// Everything the Grammar list draws. The search text and the level filter
/// live here (not as view state) so a harness state can show "gerund" and the
/// ViewManager can keep the filtered result cached.
struct GrammarListModel: Equatable {
    /// The search field's text, as typed.
    var query = ""
    var filter: Filter = .all
    /// The groups that have at least one matching row, in the file's order.
    var groups: [Group] = []

    /// All / A1 / A2.
    enum Filter: String, CaseIterable, Equatable {
        case all = "All", a1 = "A1", a2 = "A2"

        func includes(_ level: Theme.Level) -> Bool {
            switch self {
            case .all: true
            case .a1: level == .a1
            case .a2: level == .a2
            }
        }
    }

    struct Group: Equatable, Identifiable {
        var title: String
        /// Which iPad column the group sits in.
        var column: GrammarContent.Group.Column
        var rows: [Row]
        var id: String { title }
    }

    struct Row: Equatable, Identifiable {
        var id: String
        var title: String
        var detail: String?
        var level: Theme.Level
    }

    /// No topic matches the search and filter: the empty state replaces the list.
    var isEmpty: Bool { groups.isEmpty }

    /// The groups of one iPad column.
    func groups(in column: GrammarContent.Group.Column) -> [Group] {
        groups.filter { $0.column == column }
    }

    /// The list for a query and filter: topics whose title or description
    /// contains the trimmed query (case and accents ignored) and whose level
    /// the filter admits; groups left with no rows are dropped.
    static func make(content: GrammarContent, query: String, filter: Filter) -> GrammarListModel {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        func matches(_ topic: GrammarContent.Topic) -> Bool {
            guard filter.includes(topic.level) else { return false }
            if needle.isEmpty { return true }
            return [topic.title, topic.description].compactMap { $0 }.contains {
                $0.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            }
        }
        let groups: [Group] = content.groups.compactMap { group in
            let rows = content.topics
                .filter { $0.group == group.title && matches($0) }
                .map { Row(id: $0.id, title: $0.title, detail: $0.description, level: $0.level) }
            return rows.isEmpty ? nil : Group(title: group.title, column: group.ipadColumn, rows: rows)
        }
        return GrammarListModel(query: query, filter: filter, groups: groups)
    }
}

/// What the Grammar list can ask for.
struct GrammarListActions {
    var setQuery: (_ query: String) -> Void = { _ in }
    var setFilter: (_ filter: GrammarListModel.Filter) -> Void = { _ in }
    var clearSearch: () -> Void = {}
    var openTopic: (_ topicID: String) -> Void = { _ in }
    var back: () -> Void = {}

    static var none: GrammarListActions { GrammarListActions() }
}
