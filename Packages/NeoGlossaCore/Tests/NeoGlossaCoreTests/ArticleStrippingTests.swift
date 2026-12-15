import Testing
@testable import NeoGlossaCore

@Suite("Stripping a leading article")
struct ArticleStrippingTests {

    @Test("der, die and das are removed")
    func articles() {
        #expect(ArticleStripping.withoutArticle("der Termin") == "Termin")
        #expect(ArticleStripping.withoutArticle("die Zeitung") == "Zeitung")
        #expect(ArticleStripping.withoutArticle("das Kind") == "Kind")
    }

    @Test("Only the leading article goes")
    func onlyLeading() {
        #expect(ArticleStripping.withoutArticle("der der Termin") == "der Termin")
        #expect(ArticleStripping.withoutArticle("die Frau und die Kinder") == "Frau und die Kinder")
    }

    @Test("Words that merely start with der, die or das are kept")
    func prefixOnly() {
        #expect(ArticleStripping.withoutArticle("Dermatologe") == "Dermatologe")
        #expect(ArticleStripping.withoutArticle("dermatologe") == "dermatologe")
        #expect(ArticleStripping.withoutArticle("derselbe") == "derselbe")
        #expect(ArticleStripping.withoutArticle("diese") == "diese")
        #expect(ArticleStripping.withoutArticle("dass") == "dass")
        #expect(ArticleStripping.withoutArticle("Dasein") == "Dasein")
    }

    @Test("Matching is case-sensitive: a capitalised article is not stripped")
    func caseVariants() {
        #expect(ArticleStripping.withoutArticle("Der Termin") == "Der Termin")
        #expect(ArticleStripping.withoutArticle("DIE ZEITUNG") == "DIE ZEITUNG")
        #expect(ArticleStripping.withoutArticle("Das Kind") == "Das Kind")
    }

    @Test("Without a following space nothing is stripped; empty stays empty")
    func edges() {
        #expect(ArticleStripping.withoutArticle("der") == "der")
        #expect(ArticleStripping.withoutArticle("der ") == "")
        #expect(ArticleStripping.withoutArticle("") == "")
        #expect(ArticleStripping.withoutArticle("an der Wand") == "an der Wand")
        #expect(ArticleStripping.withoutArticle("sich ärgern") == "sich ärgern")
    }
}
