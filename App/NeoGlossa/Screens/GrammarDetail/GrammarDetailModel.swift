import Foundation

/// Everything a Grammar topic page draws: the header, then the cards the
/// topic has (the rule with its optional chip diagram, optional forms table,
/// examples). A card the topic does not have is simply absent.
struct GrammarDetailModel: Equatable {
    var topicID = ""
    var title = ""
    var level: Theme.Level = .a1
    /// The line under the title ("Verbs · können, müssen, wollen, möchten").
    var subtitle = ""
    var rule = ""
    var diagram: [GrammarContent.DiagramChip] = []
    var forms: GrammarContent.Forms?
    var examples: [GrammarContent.Example] = []

    /// The page for a topic id; a page saying the topic is missing when the
    /// grammar file has no such id (a swapped-in file may drop topics).
    static func make(content: GrammarContent, topicID: String) -> GrammarDetailModel {
        guard let topic = content.topic(id: topicID) else {
            return GrammarDetailModel(
                topicID: topicID, title: "Grammar", subtitle: "Topic not found",
                rule: "This topic is not in the grammar file."
            )
        }
        return GrammarDetailModel(
            topicID: topic.id, title: topic.title, level: topic.level, subtitle: topic.subtitle,
            rule: topic.rule.text, diagram: topic.rule.diagram ?? [],
            forms: topic.forms, examples: topic.examples ?? []
        )
    }
}

/// What a Grammar topic page can ask for.
struct GrammarDetailActions {
    var back: () -> Void = {}

    static var none: GrammarDetailActions { GrammarDetailActions() }
}
