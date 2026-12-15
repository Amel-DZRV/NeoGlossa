import Foundation
import Testing
@testable import NeoGlossaCore

@Suite("Home figures: month calendar, level progress, widget snapshot")
struct HomeStatsTests {

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    @Test("The month summary names the month, counts its days and marks studied ones")
    func monthSummary() {
        let studied = [date(2026, 12, 3), date(2026, 12, 10), date(2026, 11, 30), date(2025, 12, 5)]
        let month = StudyCalendar.month(
            studiedDays: studied, now: date(2026, 12, 11), calendar: calendar
        )
        #expect(month.name == "December")
        #expect(month.year == 2026)
        #expect(month.dayCount == 31)
        #expect(month.studiedDays == [3, 10])  // other months and years are excluded
        #expect(month.today == 11)
        #expect(month.todayStudied == false)
    }

    @Test("Today studied is reported, and a leap-year February has 29 days")
    func todayStudiedAndLeap() {
        let month = StudyCalendar.month(
            studiedDays: [date(2028, 2, 29, hour: 8)], now: date(2028, 2, 29, hour: 20),
            calendar: calendar
        )
        #expect(month.dayCount == 29)
        #expect(month.todayStudied)
    }

    @Test("The week runs Monday to Sunday whatever day it is today")
    func studiedWeekdays() {
        // 2026-12-07 is a Monday. Studied: Mon and Sat. Today is Sunday.
        let studied = [date(2026, 12, 7), date(2026, 12, 12), date(2026, 12, 6)]
        let week = StudyCalendar.studiedWeekdays(
            studiedDays: studied, now: date(2026, 12, 13), calendar: calendar
        )
        #expect(week == [true, false, false, false, false, true, false])  // Sun 6th is last week
        let midweek = StudyCalendar.studiedWeekdays(
            studiedDays: studied, now: date(2026, 12, 9), calendar: calendar
        )
        #expect(midweek == week)
        // On a Monday the week has only just begun.
        let monday = StudyCalendar.studiedWeekdays(
            studiedDays: studied, now: date(2026, 12, 7), calendar: calendar
        )
        #expect(monday == week)
    }

    @Test("Level progress counts lexemes whose primary card is learned")
    func levelProgress() {
        let catalogue = [
            makeLexeme(1, pos: "noun", cefr: "A1"),
            makeLexeme(2, pos: "noun", cefr: "A1"),
            makeLexeme(3, pos: "verb", cefr: "A1", isIrregular: true),
            makeLexeme(4, pos: "noun", cefr: "A2"),
            makeLexeme(5, pos: "preposition", cefr: "A2", governedCase: "dativ"),
        ]
        func card(_ id: Int, _ type: CardType, stability: Double) -> Card {
            var card = makeCard(id, type)
            card.scheduler.stability = stability
            return card
        }
        let cards = [
            card(1, .nounProduction, stability: 30),   // learned
            card(1, .nounRecognition, stability: 30),  // second card of the same word: once
            card(2, .nounProduction, stability: 21),   // 21 is not past 21
            card(2, .nounRecognition, stability: 90),  // not the primary card
            card(3, .verbPartizip, stability: 40),     // learned
            card(5, .prepCase, stability: 25),         // learned
        ]
        let levels = DeckProgress.levels(catalogue: catalogue, cards: cards)
        #expect(levels["A1"] == LevelProgress(learned: 2, total: 3))
        #expect(levels["A2"] == LevelProgress(learned: 1, total: 2))
    }

    @Test("Cards for words outside the catalogue are not counted")
    func levelProgressIgnoresStrays() {
        var stray = makeCard(99, .prepCase)
        stray.scheduler.stability = 50
        let levels = DeckProgress.levels(
            catalogue: [makeLexeme(1, pos: "noun", cefr: "A1")], cards: [stray]
        )
        #expect(levels["A1"] == LevelProgress(learned: 0, total: 1))
    }

    @Test("Due tomorrow counts active cards falling on the next calendar day")
    func dueTomorrow() {
        let now = date(2026, 12, 11, hour: 9)
        var locked = makeCard(3, .nounPlural, due: date(2026, 12, 12))
        locked.availability = .locked
        let cards = [
            makeCard(1, .nounProduction, due: date(2026, 12, 11, hour: 23)),  // today
            makeCard(2, .nounProduction, due: date(2026, 12, 12, hour: 0)),
            makeCard(2, .nounRecognition, due: date(2026, 12, 12, hour: 23)),
            makeCard(4, .verbPartizip, due: date(2026, 12, 13)),             // the day after
            locked,
        ]
        #expect(WidgetSnapshot.dueTomorrow(cards: cards, now: now, calendar: calendar) == 2)
    }

    @Test("The snapshot round-trips through JSON")
    func snapshotCodable() throws {
        let snapshot = WidgetSnapshot(
            streakDays: 4, todayDone: true, dueToday: 12, dueTomorrow: 30,
            studiedWeekdays: [true, true, false, false, false, false, false],
            generatedAt: date(2026, 12, 11)
        )
        let data = try JSONEncoder().encode(snapshot)
        #expect(try JSONDecoder().decode(WidgetSnapshot.self, from: data) == snapshot)
    }
}
