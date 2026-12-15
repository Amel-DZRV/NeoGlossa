import Testing
@testable import NeoGlossaCore

@Suite("Why? explanations come from a fixed rule table")
struct GenderExplainerTests {

    /// A small lexicon. Note `Tag` is deliberately der here and `Zeit` die.
    let lexicon: [(word: String, gender: String)] = [
        ("Tag", "der"), ("Monat", "der"), ("Montag", "der"), ("Termin", "der"),
        ("Abend", "der"), ("Zeit", "die"), ("Stunde", "die"), ("Datum", "das"),
        ("Zeitung", "die"), ("Wohnung", "die"), ("Rechnung", "die"), ("Übung", "die"),
        ("Einladung", "die"), ("Ausstellung", "die"),
        ("Mädchen", "das"), ("Brötchen", "das"), ("Museum", "das"), ("Raum", "der"),
        ("Moment", "der"), ("Instrument", "das"),
        ("Chefin", "die"), ("Freundin", "die"), ("Wein", "der"),
        ("Tisch", "der"), ("Kaffee", "der"),
    ]

    var explainer: GenderExplainer { GenderExplainer(nouns: lexicon) }

    @Test("Termin falls under the time-words rule and the chips include der Tag")
    func termin() throws {
        let result = try #require(explainer.explanation(word: "Termin", gender: "der"))
        #expect(result.ruleId == "group-time")
        #expect(result.gender == "der")
        #expect(result.pattern == "Words for days, months and times are mostly masculine.")
        let tag = ArticleChip(article: "der", word: "Tag")
        #expect(result.examples.contains(tag))
        // The word itself is the last chip.
        #expect(result.examples.last == ArticleChip(article: "der", word: "Termin"))
        #expect(result.examples.filter { $0.word == "Termin" }.count == 1)
    }

    @Test("Listed exceptions come from the lexicon with the lexicon's article")
    func timeExceptions() throws {
        let result = try #require(explainer.explanation(word: "Termin", gender: "der"))
        #expect(result.exceptions == [
            ArticleChip(article: "die", word: "Zeit"),
            ArticleChip(article: "die", word: "Stunde"),
            ArticleChip(article: "das", word: "Datum"),
        ])
    }

    @Test("Zeitung is explained by the -ung ending, feminine")
    func zeitung() throws {
        let result = try #require(explainer.explanation(word: "Zeitung", gender: "die"))
        #expect(result.ruleId == "die-ung")
        #expect(result.gender == "die")
        #expect(result.examples.last == ArticleChip(article: "die", word: "Zeitung"))
        #expect(result.examples.count == 4)  // three others, then the word, as the design draws it
        #expect(result.examples.allSatisfy { $0.article == "die" && $0.word.hasSuffix("ung") })
        #expect(result.exceptions.isEmpty)
    }

    @Test("Other examples are the shortest matching words, never the word itself twice")
    func exampleSelection() throws {
        let result = try #require(explainer.explanation(word: "Zeitung", gender: "die"))
        #expect(result.examples.map(\.word) == [
            "Übung", "Wohnung", "Rechnung", "Zeitung",
        ])
    }

    @Test("A word with no rule gives nil")
    func noRule() {
        #expect(explainer.explanation(word: "Tisch", gender: "der") == nil)
        #expect(explainer.explanation(word: "Kaffee", gender: "der") == nil)
    }

    @Test("A rule that predicts another gender does not explain the word")
    func rulePredictingOtherGender() {
        // Raum ends in -um (neuter) but is der: the rule would say the opposite.
        #expect(explainer.explanation(word: "Raum", gender: "der") == nil)
        // Zeit is an exception of the time group, not a member.
        #expect(explainer.explanation(word: "Zeit", gender: "die") == nil)
        #expect(explainer.explanation(word: "Stunde", gender: "die") == nil)
    }

    @Test("Chip genders come from the lexicon rows, not the rule")
    func chipGendersFromLexicon() throws {
        // Moment is a time word (der) and ends in -ment (neuter). Under -ment,
        // it is an exception, shown with the lexicon's der.
        let result = try #require(explainer.explanation(word: "Instrument", gender: "das"))
        #expect(result.ruleId.hasSuffix("ment"))
        #expect(result.exceptions == [ArticleChip(article: "der", word: "Moment")])

        // If the lexicon says Tag is die, it is never shown as an example of
        // the masculine rule, and never with the rule's article.
        var altered = lexicon
        altered[0] = ("Tag", "die")
        let changed = try #require(
            GenderExplainer(nouns: altered).explanation(word: "Termin", gender: "der")
        )
        #expect(changed.examples.contains(ArticleChip(article: "der", word: "Tag")) == false)
        #expect(changed.examples.contains { $0.word == "Tag" } == false)
        #expect(changed.exceptions.contains(ArticleChip(article: "der", word: "Tag")) == false)
    }

    @Test("Words listed in a rule but missing from the lexicon are never shown")
    func missingWordsAbsent() throws {
        let result = try #require(explainer.explanation(word: "Termin", gender: "der"))
        let shown = Set((result.examples + result.exceptions).map(\.word))
        #expect(shown.isDisjoint(with: ["Dienstag", "Januar", "Jahr", "Woche"]))
    }

    @Test("Short words need a stem: Ei is not an -ei word, Tor not an -or word")
    func stemRequired() {
        let nouns: [(word: String, gender: String)] = [("Ei", "das"), ("Tor", "das"), ("Gast", "der")]
        let explainer = GenderExplainer(nouns: nouns)
        #expect(explainer.explanation(word: "Ei", gender: "das") == nil)
        #expect(explainer.explanation(word: "Tor", gender: "das") == nil)
        #expect(explainer.explanation(word: "Gast", gender: "der")?.ruleId == "der-ast")
    }

    @Test("-in explains women's titles but not Wein")
    func womanEnding() throws {
        let chefin = try #require(explainer.explanation(word: "Chefin", gender: "die"))
        #expect(chefin.examples.map(\.word) == ["Freundin", "Chefin"])
        #expect(explainer.explanation(word: "Wein", gender: "der") == nil)
    }

    @Test("Longest ending wins, and word groups beat endings")
    func precedence() {
        #expect(GenderRules.rule(forWord: "Gesundheit", gender: "die")?.id == "die-heit")
        #expect(GenderRules.rule(forWord: "Brötchen", gender: "das")?.id == "das-chen")
        // Termin ends in -in (feminine) but the time group applies for der.
        #expect(GenderRules.rule(forWord: "Termin", gender: "der")?.id == "group-time")
    }

    @Test("Every rule has an id, one sentence and one of the three genders")
    func tableIsWellFormed() {
        let ids = GenderRules.all.map(\.id)
        #expect(Set(ids).count == ids.count)
        for rule in GenderRules.all {
            #expect(["der", "die", "das"].contains(rule.gender))
            #expect(rule.pattern.hasSuffix("."))
            #expect(rule.pattern.filter { $0 == "." }.count == 1)
        }
    }
}
