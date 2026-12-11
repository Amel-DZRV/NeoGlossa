import Foundation

/// Decides how many new words to introduce today.
///
/// The one setting is daily study minutes. The throttle spends whatever the
/// day's reviews leave of that budget, and never exceeds the daily new-word
/// cap derived from the same setting (`StudySettings.newWordsPerDay`).
///
/// Reviews are always served first. New cards are what fits afterwards, which
/// is what makes the system self-correcting: a heavy review day introduces
/// nothing, and the backlog never compounds.
public struct NewCardThrottle: Sendable {

    /// Assumed cost of a first exposure, in seconds. Refine from real data.
    public static let assumedNewCardSeconds = 25.0

    /// Fallback until the rolling average has data.
    public static let assumedReviewSeconds = 12.0

    public let targetMinutes: Double

    public init(targetMinutes: Double = Double(StudySettings.defaultMinutes)) {
        self.targetMinutes = targetMinutes
    }

    /// The daily cap on new words for this throttle's minutes.
    public var dailyCap: Int {
        StudySettings.newWordsPerDay(minutes: Int(targetMinutes.rounded()))
    }

    /// Rolling mean seconds per card over the last 14 days of reviews.
    public static func rollingAverageSeconds(
        _ durations: [TimeInterval], fallback: Double = NewCardThrottle.assumedReviewSeconds
    ) -> Double {
        guard !durations.isEmpty else { return fallback }
        return durations.reduce(0, +) / Double(durations.count)
    }

    /// - Parameter introducedToday: words already introduced today, so a
    ///   second ordinary session on the same day cannot exceed the daily cap.
    ///   Study ahead is the one deliberate exception (see `DayPlanner`).
    public func newCardCount(
        dueReviewCount: Int,
        averageSecondsPerCard: Double,
        introducedToday: Int = 0
    ) -> Int {
        let room = dailyCap - introducedToday
        guard room > 0 else { return 0 }

        let targetSeconds = targetMinutes * 60
        let reviewSeconds = Double(dueReviewCount) * averageSecondsPerCard
        let remaining = targetSeconds - reviewSeconds
        guard remaining > 0 else { return 0 }

        let affordable = Int(remaining / Self.assumedNewCardSeconds)
        return min(max(affordable, 0), room)
    }
}
