import Foundation
import Testing
@testable import NeoGlossaCore

@Suite("Adaptive new-card throttle")
struct ThrottleTests {

    let throttle = NewCardThrottle(targetMinutes: 45)

    @Test("A heavy review day yields no new cards at all")
    func heavyDayYieldsNothing() {
        // 300 reviews at 12s each is 60 minutes — already over target.
        let count = throttle.newCardCount(
            dueReviewCount: 300, averageSecondsPerCard: 12
        )
        #expect(count == 0)
    }

    @Test("An empty day is capped by the daily new-word cap, not by the clock")
    func emptyDayRespectsCap() {
        // 45 minutes of nothing would afford 108 new cards; the cap says 8.
        let count = throttle.newCardCount(dueReviewCount: 0, averageSecondsPerCard: 12)
        #expect(count == 8)
    }

    @Test("The throttle never exceeds the cap derived from its minutes")
    func neverExceedsCap() {
        for minutes in stride(from: 10, through: 120, by: 5) {
            let throttle = NewCardThrottle(targetMinutes: Double(minutes))
            let count = throttle.newCardCount(dueReviewCount: 0, averageSecondsPerCard: 1)
            #expect(count == StudySettings.newWordsPerDay(minutes: minutes))
            #expect(count <= throttle.dailyCap)
        }
    }

    @Test("Words already introduced today use up the cap")
    func introducedTodayCounts() {
        #expect(throttle.newCardCount(
            dueReviewCount: 0, averageSecondsPerCard: 12, introducedToday: 5) == 3)
        #expect(throttle.newCardCount(
            dueReviewCount: 0, averageSecondsPerCard: 12, introducedToday: 8) == 0)
        #expect(throttle.newCardCount(
            dueReviewCount: 0, averageSecondsPerCard: 12, introducedToday: 20) == 0)
    }

    @Test("New cards taper as reviews eat the budget")
    func taperingUnderLoad() {
        let light = throttle.newCardCount(dueReviewCount: 50, averageSecondsPerCard: 12)
        // 220 reviews at 12s leave 60s of the 45-minute budget: 2 new at 25s.
        let heavy = throttle.newCardCount(dueReviewCount: 220, averageSecondsPerCard: 12)
        #expect(light == 8)       // capped by the daily cap
        #expect(heavy == 2)       // 60s / 25s per new card, rounded down
    }

    @Test("A slower user gets fewer new cards for the same review count")
    func slowerUserGetsFewer() {
        let quick = throttle.newCardCount(dueReviewCount: 180, averageSecondsPerCard: 8)
        let slow = throttle.newCardCount(dueReviewCount: 180, averageSecondsPerCard: 16)
        // 180 x 16s is 48 minutes: over the 45-minute budget, nothing is left.
        #expect(quick == 8)
        #expect(slow == 0)
    }

    @Test("A bigger time budget buys a higher cap")
    func budgetScalesCap() {
        let short = NewCardThrottle(targetMinutes: 10)
        let long = NewCardThrottle(targetMinutes: 120)
        #expect(short.newCardCount(dueReviewCount: 0, averageSecondsPerCard: 12) == 2)
        #expect(long.newCardCount(dueReviewCount: 0, averageSecondsPerCard: 12) == 21)
    }

    @Test("The rolling average falls back before there is data")
    func rollingAverageFallback() {
        #expect(NewCardThrottle.rollingAverageSeconds([]) == NewCardThrottle.assumedReviewSeconds)
        #expect(NewCardThrottle.rollingAverageSeconds([10, 20, 30]) == 20)
    }
}
