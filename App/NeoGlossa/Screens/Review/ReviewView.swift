import SwiftUI

/// Placeholder Review, drawn from `ReviewModel`. The app itself still runs
/// `ReviewLegacyView`; the review track builds the real screen here, switches
/// `ReviewScreen` over to it and deletes the legacy file.
struct ReviewView: View {
    let model: ReviewModel
    var actions: ReviewActions = .none

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack(spacing: Theme.Space.s) {
                ProgressRail(total: model.total, completed: model.completed, inProgress: model.inProgress)
                IconButton(Icon.cross, label: "Close", action: actions.close)
            }
            Spacer()
            Text("Review").typeStyle(TypeScale.screenTitle, color: Theme.ink)
            Spacer()
        }
        .pageFrame(column: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
