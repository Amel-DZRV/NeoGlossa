import Testing
@testable import NeoGlossaCore

@Suite("Grade button interval text")
struct IntervalTextTests {

    private let minute = 1.0 / 1440
    private let hour = 1.0 / 24

    @Test("Under an hour reads minutes, at least 1")
    func minutes() {
        #expect(IntervalText.text(days: 10 * minute) == "10 MIN")
        #expect(IntervalText.text(days: 1 * minute) == "1 MIN")
        #expect(IntervalText.text(days: 0) == "1 MIN")
        #expect(IntervalText.text(days: 0.2 * minute) == "1 MIN")
        #expect(IntervalText.text(days: 59.4 * minute) == "59 MIN")
    }

    @Test("59.6 minutes rounds up to 60 and reads 1 H, never 60 MIN")
    func almostAnHour() {
        #expect(IntervalText.text(days: 59.6 * minute) == "1 H")
        #expect(IntervalText.text(days: 59.5 * minute) == "1 H")
    }

    @Test("From one hour up to a day reads hours, rounded")
    func hours() {
        #expect(IntervalText.text(days: hour) == "1 H")
        #expect(IntervalText.text(days: 6 * hour) == "6 H")
        #expect(IntervalText.text(days: 0.5) == "12 H")
        #expect(IntervalText.text(days: 1.4 * hour) == "1 H")
        #expect(IntervalText.text(days: 1.6 * hour) == "2 H")
        #expect(IntervalText.text(days: 23.6 * hour) == "24 H")
    }

    @Test("One day is 1 D, below 30 days reads days")
    func days() {
        #expect(IntervalText.text(days: 1) == "1 D")
        #expect(IntervalText.text(days: 4) == "4 D")
        #expect(IntervalText.text(days: 4.4) == "4 D")
        #expect(IntervalText.text(days: 4.6) == "5 D")
        #expect(IntervalText.text(days: 29) == "29 D")
        #expect(IntervalText.text(days: 29.4) == "29 D")
        #expect(IntervalText.text(days: 29.6) == "30 D")
    }

    @Test("30 days is the first month; months are 30-day units")
    func months() {
        #expect(IntervalText.text(days: 30) == "1 M")
        #expect(IntervalText.text(days: 45) == "2 M")
        #expect(IntervalText.text(days: 60) == "2 M")
        #expect(IntervalText.text(days: 180) == "6 M")
        #expect(IntervalText.text(days: 364) == "12 M")
    }

    @Test("365 days is the first year")
    func years() {
        #expect(IntervalText.text(days: 365) == "1 Y")
        #expect(IntervalText.text(days: 547) == "1 Y")
        #expect(IntervalText.text(days: 548) == "2 Y")
        #expect(IntervalText.text(days: 1095) == "3 Y")
    }
}
