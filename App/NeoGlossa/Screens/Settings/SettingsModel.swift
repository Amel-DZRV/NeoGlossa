/// Everything the Settings screen draws.
struct SettingsModel: Equatable {
    /// Daily study minutes, 10...120 in steps of 5.
    var dailyMinutes = 45
    /// Words introduced per day, derived from the minutes.
    var newWordsPerDay = 8
}

/// What the Settings screen can ask for.
struct SettingsActions {
    var setMinutes: (Int) -> Void = { _ in }
    var done: () -> Void = {}

    static var none: SettingsActions { SettingsActions() }
}
