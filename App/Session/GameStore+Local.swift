import Foundation
import GameCore

extension GameStore {
    func startLocal(players: [GamePlayer], board: GameBoard) {
        guard let catalog else { return }
        do {
            let new = try GameState(players: players, board: board, contentVersion: catalog.version,
                                    cards: catalog.references, shuffle: random.shuffle)
            try saves.write(new)
            role = .local
            hasLocalSave = true
            accept(new, saveLocally: false)
        } catch {
            print("😡 ERROR: \(error.localizedDescription) starting the game")
            explain(error)
        }
    }

    func continueLocal() {
        guard let catalog else { return }
        do {
            let saved = try saves.read(contentVersion: catalog.version)
            role = .local
            accept(saved, saveLocally: false)
        } catch {
            print("😡 ERROR: \(error.localizedDescription) opening the saved game")
            explain(error)
        }
    }

    func deleteLocalSave() {
        do {
            try saves.erase()
            hasLocalSave = false
        } catch {
            print("😡 ERROR: \(error.localizedDescription) deleting the saved game")
            explain(error)
        }
    }

    func saveLocal() {
        guard role == .local, let game else { return }
        do {
            try saves.write(game)
            hasLocalSave = true
            saveIssue = false
        } catch {
            print("😡 ERROR: \(error.localizedDescription) saving the game")
            saveIssue = true
        }
    }

    func accept(_ newGame: GameState, saveLocally: Bool = true) {
        game = newGame
        table = newGame.table
        voteDraft = newGame.voteDraft
        route = .table
        if role == .local && saveLocally { saveLocal() }
        if role == .host { broadcast(.table(newGame.table)) }
    }
}
