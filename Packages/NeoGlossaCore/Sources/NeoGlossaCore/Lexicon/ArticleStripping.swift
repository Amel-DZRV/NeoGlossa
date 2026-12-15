import Foundation

public enum ArticleStripping {
    /// "der Termin" -> "Termin". Anything without a leading der/die/das is kept.
    /// The match is case-sensitive and needs the space, so "Dermatologe" and
    /// "derselbe" stay whole.
    public static func withoutArticle(_ text: String) -> String {
        for article in ["der ", "die ", "das "] where text.hasPrefix(article) {
            return String(text.dropFirst(article.count))
        }
        return text
    }
}
