import SwiftUI
import GameCore

@main
@MainActor
struct AICrossroadsApp: App {
    @StateObject private var store: GameStore

    init() {
        var catalog: ContentCatalog?
        do {
            catalog = try ContentCatalog(bundle: .main)
        } catch {
            print("😡 ERROR: \(error.localizedDescription) loading the cards and boards")
        }
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if let directory = environment["AICROSSROADS_UI_TEST_DIRECTORY"] {
            let firstCard = environment["AICROSSROADS_UI_TEST_FIRST_CARD"]
            var twoDieRolls = 0
            let inputs = RandomInputs(dice: { count in
                if count == 1 { return [2] }
                twoDieRolls += 1
                if twoDieRolls == 1 { return [6, 6] }
                return twoDieRolls <= RuleSet.minimumPlayers ? [1, 1] : [2, 3]
            }, shuffle: { cards in
                guard let firstCard, let index = cards.firstIndex(where: { $0.id == firstCard }) else { return cards }
                var ordered = cards
                let selected = ordered.remove(at: index)
                ordered.insert(selected, at: 0)
                return ordered
            })
            _store = StateObject(wrappedValue: GameStore(catalog: catalog,
                saves: LocalSaveStore(directory: URL.temporaryDirectory.appendingPathComponent(directory)), random: inputs))
            return
        }
        #endif
        _store = StateObject(wrappedValue: GameStore(catalog: catalog))
    }

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
                .tint(GameTheme.tint)
        }
    }
}
