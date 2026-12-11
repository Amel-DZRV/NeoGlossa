import SwiftUI

/// Placeholder Settings. The settings track rewrites this to the design.
struct SettingsView: View {
    let model: SettingsModel
    var actions: SettingsActions = .none

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack {
                Text("Settings").typeStyle(TypeScale.screenTitle, color: Theme.ink)
                Spacer()
                BorderedTextButton("Done", action: actions.done)
            }
            Text("\(model.dailyMinutes) min a day · about \(model.newWordsPerDay) new words")
                .typeStyle(TypeScale.body, color: Theme.secondary)
            Spacer()
        }
        .pageFrame()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
