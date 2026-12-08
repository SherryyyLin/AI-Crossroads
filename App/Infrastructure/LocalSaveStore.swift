import Foundation
import GameCore

enum LocalSaveError: String, Error {
    case incompatible = "This saved game was made with a different version and can’t be resumed."
    case corrupt = "The saved game couldn’t be opened."
}

struct LocalSaveStore {
    let directory: URL
    private var file: URL { return directory.appendingPathComponent("current.json") }
    var exists: Bool { return FileManager.default.fileExists(atPath: file.path) }

    static func standard() -> LocalSaveStore {
        let location = URL.applicationSupportDirectory.appendingPathComponent("AICrossroads", isDirectory: true)
        return LocalSaveStore(directory: location)
    }

    func write(_ game: GameState) throws {
        let contents = try JSONEncoder().encode(SaveFile(formatVersion: 1, game: game))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try contents.write(to: file, options: .atomic)
    }

    func read(contentVersion: Int) throws -> GameState {
        let saved: SaveFile
        do {
            let data = try Data(contentsOf: file)
            saved = try JSONDecoder().decode(SaveFile.self, from: data)
        } catch {
            print("😡 ERROR: \(error.localizedDescription) reading the saved game")
            throw LocalSaveError.corrupt
        }
        var game = saved.game
        // A save from an older version of the app or the cards can't be resumed.
        guard saved.formatVersion == 1, game.ruleVersion == RuleSet.version, game.contentVersion == contentVersion else {
            throw LocalSaveError.incompatible
        }
        // The card-reveal animation isn't saved, so a game saved mid-reveal resumes with the card shown.
        if game.table.phase == .reading { try GameReducer.perform(.confirmReading, in: &game) }
        return game
    }

    func erase() throws {
        if exists { try FileManager.default.removeItem(at: file) }
    }

    private struct SaveFile: Codable {
        let formatVersion: Int
        let game: GameState
    }
}
