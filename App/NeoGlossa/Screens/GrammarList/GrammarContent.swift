import Foundation

/// The bundled grammar file, `grammar.json`, decoded. Every Grammar screen
/// reads its text from here; the owner replaces the file to replace the
/// content (the shape is described in the file's `_note`).
struct GrammarContent: Decodable, Equatable {
    var groups: [Group]
    var topics: [Topic]

    struct Group: Decodable, Equatable {
        enum Column: String, Decodable { case left, right }

        var title: String
        /// Which iPad column the group sits in.
        var ipadColumn: Column
    }

    struct Topic: Decodable, Equatable {
        var id: String
        var group: String
        var title: String
        var description: String?
        var level: Theme.Level
        var subtitle: String
        var rule: Rule
        var forms: Forms?
        var examples: [Example]?
    }

    struct Rule: Decodable, Equatable {
        var text: String
        var diagram: [DiagramChip]?
    }

    struct DiagramChip: Decodable, Equatable {
        enum Style: String, Decodable { case plain, key, last }

        var text: String
        var role: String
        var style: Style
    }

    struct Forms: Decodable, Equatable {
        var columns: [Column]
        var rows: [Row]
        var note: String?

        struct Column: Decodable, Equatable {
            var head: String
            var meaning: String
        }

        struct Row: Decodable, Equatable {
            var person: String
            var cells: [String]
            var tinted: Bool
        }
    }

    struct Example: Decodable, Equatable {
        var de: String
        var en: String
    }

    /// The topic with this id, if the file has one.
    func topic(id: String) -> Topic? { topics.first { $0.id == id } }

    /// The bundled file, decoded once. A missing or malformed file gives an
    /// empty list (and a message in DEBUG) rather than a crash.
    static let bundled: GrammarContent = {
        guard let url = Bundle.main.url(forResource: "grammar", withExtension: "json") else {
            #if DEBUG
            print("[grammar.json] not found in the app bundle")
            #endif
            return GrammarContent(groups: [], topics: [])
        }
        do {
            let content = try JSONDecoder().decode(GrammarContent.self, from: Data(contentsOf: url))
            #if DEBUG
            content.reportCountMismatch()
            #endif
            return content
        } catch {
            #if DEBUG
            print("[grammar.json] could not be read: \(error)")
            #endif
            return GrammarContent(groups: [], topics: [])
        }
    }()

    #if DEBUG
    /// Sanity check of the shipped file: 36 topics, 16 A1, 20 A2. A message,
    /// not a failure, so an owner-edited file with other counts still runs.
    private func reportCountMismatch() {
        let a1 = topics.filter { $0.level == .a1 }.count
        let a2 = topics.filter { $0.level == .a2 }.count
        if (topics.count, a1, a2) != (36, 16, 20) {
            print("[grammar.json] expected 36 topics (16 A1, 20 A2), found \(topics.count) (\(a1) A1, \(a2) A2)")
        }
        let ids = Set(topics.map(\.id))
        if ids.count != topics.count { print("[grammar.json] duplicate topic ids") }
        let groupTitles = Set(groups.map(\.title))
        for topic in topics where !groupTitles.contains(topic.group) {
            print("[grammar.json] topic '\(topic.id)' names an unknown group '\(topic.group)'")
        }
    }
    #endif
}

extension Theme.Level: Decodable {}
