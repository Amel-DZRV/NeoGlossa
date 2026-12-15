import Foundation

/// One entry of the fixed rule table behind the "Why?" chip.
///
/// The table is data in code, on purpose: an explanation is either one of
/// these sentences or nothing. It is never generated, so it can never be
/// wrong in a new way.
public struct GenderRule: Sendable, Equatable, Identifiable {

    public enum Matcher: Sendable, Equatable {
        /// Words ending in `suffix`, keeping at least `minStem` letters before
        /// it (so `Ei` does not match -ei, and `Tor` does not match -or) and
        /// not ending in any of `unless` (so `Wein` does not match -in).
        case ending(suffix: String, minStem: Int, unless: [String])
        /// An explicit list of lemmas (headwords without article). Words
        /// that break the pattern are listed as `exceptions` so the card can
        /// show them.
        case group(members: [String], exceptions: [String])
    }

    public let id: String
    /// "der", "die" or "das": the gender the rule predicts.
    public let gender: String
    /// One sentence, shown as the explanation.
    public let pattern: String
    public let matcher: Matcher

    public var isWordGroup: Bool {
        if case .group = matcher { true } else { false }
    }

    /// Whether `word` falls under this rule's pattern. Says nothing about
    /// whether the rule's gender is the word's gender.
    public func matches(_ word: String) -> Bool {
        switch matcher {
        case let .ending(suffix, minStem, unless):
            let lower = word.lowercased()
            return lower.hasSuffix(suffix)
                && lower.count >= suffix.count + minStem
                && !unless.contains { lower.hasSuffix($0) }
        case let .group(members, _):
            return members.contains(word)
        }
    }

    /// The length that orders competing ending rules: the longest wins.
    var specificity: Int {
        if case let .ending(suffix, _, _) = matcher { suffix.count } else { Int.max }
    }
}

public enum GenderRules {

    private static func ending(
        _ gender: String, _ suffix: String, minStem: Int = 2, unless: [String] = [],
        _ pattern: String
    ) -> GenderRule {
        GenderRule(
            id: "\(gender)-\(suffix)", gender: gender, pattern: pattern,
            matcher: .ending(suffix: suffix, minStem: minStem, unless: unless)
        )
    }

    private static func group(
        _ id: String, _ gender: String, _ pattern: String,
        members: [String], exceptions: [String]
    ) -> GenderRule {
        GenderRule(
            id: id, gender: gender, pattern: pattern,
            matcher: .group(members: members, exceptions: exceptions)
        )
    }

    /// Word-group rules come first: for a word that is in a group, the group
    /// is the better explanation than a suffix that happens to fit.
    public static let wordGroups: [GenderRule] = [
        group(
            "group-time", "der",
            "Words for days, months and times are mostly masculine.",
            members: [
                "Tag", "Monat", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag",
                "Samstag", "Sonnabend", "Sonntag", "Januar", "Februar", "März", "April", "Mai",
                "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember",
                "Frühling", "Sommer", "Herbst", "Winter", "Morgen", "Vormittag", "Mittag",
                "Nachmittag", "Abend", "Feierabend", "Termin", "Moment", "Augenblick",
                "Geburtstag", "Feiertag", "Wochentag", "Werktag",
            ],
            exceptions: [
                "Zeit", "Woche", "Jahr", "Nacht", "Stunde", "Minute", "Sekunde", "Datum", "Uhr",
                "Wochenende", "Halbjahr", "Jahreszeit",
            ]
        ),
        group(
            "group-weather", "der",
            "Words for rain, snow, wind and other weather are mostly masculine.",
            members: ["Regen", "Schnee", "Wind", "Nebel", "Sturm", "Frost", "Hagel", "Donner", "Blitz"],
            exceptions: ["Wetter", "Gewitter", "Wolke", "Sonne", "Eis"]
        ),
        group(
            "group-men", "der",
            "Words for men and boys are masculine.",
            members: [
                "Mann", "Junge", "Vater", "Sohn", "Bruder", "Opa", "Großvater", "Ehemann",
                "Onkel", "Neffe", "Freund", "Kollege", "Nachbar", "Lehrer", "Student", "Kunde",
                "Verkäufer", "Rentner", "Schüler", "Tourist", "Arzt", "Herr",
            ],
            exceptions: []
        ),
        group(
            "group-women", "die",
            "Words for women and female relatives are feminine.",
            members: [
                "Frau", "Mutter", "Tochter", "Schwester", "Oma", "Großmutter", "Ehefrau",
                "Tante", "Nichte", "Hausfrau",
            ],
            exceptions: ["Mädchen", "Fräulein"]
        ),
        group(
            "group-fruit", "die",
            "Most fruits and vegetables are feminine.",
            members: [
                "Banane", "Birne", "Orange", "Tomate", "Zitrone", "Kartoffel", "Bohne",
                "Erdbeere", "Kirsche", "Zwiebel", "Karotte", "Gurke", "Traube", "Pflaume",
            ],
            exceptions: ["Apfel", "Salat", "Gemüse", "Obst", "Pilz"]
        ),
    ]

    public static let endings: [GenderRule] = [
        // die
        ending("die", "ung", "Nouns ending in -ung are feminine."),
        ending("die", "heit", "Nouns ending in -heit are feminine."),
        ending("die", "keit", "Nouns ending in -keit are feminine."),
        ending("die", "schaft", "Nouns ending in -schaft are feminine."),
        ending("die", "ion", "Nouns ending in -ion are feminine."),
        ending("die", "tät", "Nouns ending in -tät are feminine."),
        ending("die", "ik", "Nouns ending in -ik are feminine."),
        ending("die", "ei", "Nouns ending in -ei are feminine."),
        ending("die", "ie", "Nouns ending in -ie are feminine."),
        ending("die", "ur", "Nouns ending in -ur are feminine."),
        ending("die", "enz", "Nouns ending in -enz are feminine."),
        ending("die", "anz", "Nouns ending in -anz are feminine."),
        ending(
            "die", "in", unless: ["ein"],
            "Nouns ending in -in that name a woman are feminine."
        ),
        // das
        ending("das", "chen", "Nouns ending in the diminutive -chen are neuter."),
        ending("das", "lein", "Nouns ending in the diminutive -lein are neuter."),
        ending("das", "ment", "Nouns ending in -ment are mostly neuter."),
        ending("das", "um", "Nouns ending in -um are mostly neuter."),
        ending("das", "tum", "Nouns ending in -tum are mostly neuter."),
        // der
        ending("der", "ling", "Nouns ending in -ling are masculine."),
        ending("der", "ismus", "Nouns ending in -ismus are masculine."),
        ending("der", "or", "Nouns ending in -or are mostly masculine."),
        ending("der", "ig", "Nouns ending in -ig are mostly masculine."),
        ending("der", "ich", "Nouns ending in -ich are mostly masculine."),
        ending("der", "ast", minStem: 1, "Nouns ending in -ast are mostly masculine."),
    ]

    public static let all: [GenderRule] = wordGroups + endings

    /// The rule that explains `word` having gender `gender`: a word-group
    /// rule if the word is in one, else the longest matching ending. A rule
    /// that predicts a different gender is skipped, because it would explain
    /// the opposite of what the card says; such a word has no rule (nil).
    public static func rule(forWord word: String, gender: String) -> GenderRule? {
        let fitting = all.filter { $0.gender == gender && $0.matches(word) }
        if let group = fitting.first(where: \.isWordGroup) { return group }
        return fitting.max { $0.specificity < $1.specificity }
    }
}
