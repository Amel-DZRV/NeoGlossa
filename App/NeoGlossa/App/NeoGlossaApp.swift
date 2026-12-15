import SwiftUI
import SwiftData
import NeoGlossaCore

@main
struct NeoGlossaApp: App {
    let container: ModelContainer
    let lexicon: Lexicon

    /// A harness launch never touches the on-disk store.
    private static var inMemory: Bool {
        #if DEBUG
        Harness.key != nil
        #else
        false
        #endif
    }

    init() {
        FontRegistry.register()
        do {
            container = try ModelContainer(
                for: CardRecord.self, ReviewLogEntry.self, ErrorLogEntry.self, StudyMeta.self,
                configurations: ModelConfiguration(
                    isStoredInMemoryOnly: Self.inMemory,
                    // The app now carries an App Group entitlement (for the widget), and
                    // the default `.automatic` would then open the store inside the group
                    // container, orphaning the existing store in Application Support.
                    // Backup.write at session end would overwrite the backup with an
                    // empty state. The widget reads a JSON snapshot, never the store.
                    groupContainer: .none
                )
            )
        } catch {
            fatalError("Could not open the store: \(error)")
        }

        guard let path = Bundle.main.path(forResource: "lexicon", ofType: "sqlite"),
              let opened = try? Lexicon(path: path)
        else {
            fatalError("lexicon.sqlite is missing from the bundle")
        }
        lexicon = opened
    }

    @ViewBuilder private var content: some View {
        #if DEBUG
        if let key = Harness.key {
            HarnessRootView(key: key)
        } else {
            RootView(lexicon: lexicon)
        }
        #else
        RootView(lexicon: lexicon)
        #endif
    }

    var body: some Scene {
        WindowGroup {
            content
                .layoutScaled()
                .modelContainer(container)
                .preferredColorScheme(.light)  // Forest & Cream is light only
        }
    }
}

/// Draws the top route of the `Router` and wires every transition. This is
/// the only place that knows how screens connect; a screen track changes its
/// own folder and never this file.
struct RootView: View {
    @Environment(\.modelContext) private var context
    let lexicon: Lexicon

    @State private var store: StudyStore?
    @State private var router = Router()

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            if let store {
                screen(for: router.current, store: store)
            } else {
                ProgressView()
            }
        }
        .task {
            if store == nil {
                let opened = StudyStore(context: context, lexicon: lexicon)
                store = opened
                // A new day changes "due today" with no answer to trigger it.
                WidgetSnapshotStore.write(opened.widgetSnapshot())
            }
        }
    }

    @ViewBuilder
    private func screen(for route: Route, store: StudyStore) -> some View {
        switch route {
        case .home:
            HomeScreen(store: store, navigation: .init(
                start: { router.push(.sessionStart($0)) },
                openSettings: { router.push(.settings) },
                openGrammar: { router.push(.grammarList) }
            ))
        case .settings:
            SettingsScreen(store: store, navigation: .init(done: { router.pop() }))
        case .sessionStart(let mode):
            SessionStartScreen(store: store, mode: mode, navigation: .init(
                begin: { isEmpty in router.replaceTop(with: isEmpty ? .summary : .review) },
                back: { router.pop() }
            ))
        case .review:
            ReviewScreen(store: store, navigation: .init(finish: {
                Backup.write(context: context)
                router.replaceTop(with: .summary)
            }))
        case .summary:
            SummaryScreen(store: store, navigation: .init(backToHome: { router.popToHome() }))
        case .grammarList:
            GrammarListScreen(navigation: .init(
                openTopic: { router.push(.grammarDetail(topicID: $0)) },
                back: { router.pop() }
            ))
        case .grammarDetail(let topicID):
            GrammarDetailScreen(topicID: topicID, navigation: .init(back: { router.pop() }))
        }
    }
}
