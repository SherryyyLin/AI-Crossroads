import GameCore

extension GameStore {
    func playerAction(_ command: PlayerCommand, revision: Int, openingRound: Int? = nil) {
        let request = PlayerRequest(revision: revision, command: command, openingRound: openingRound)
        guard let table, accepts(request, in: table), canAct(for: table) else { return }
        if role == .guest {
            guard let hostLink else { return }
            submittedOpeningRound = openingRound
            transport.send(ClientMessage.action(request), to: hostLink)
        } else {
            executePlayer(request, seat: role == .local ? table.actionSeat : mySeat)
        }
    }

    func hostAction(_ action: GameAction, revision: Int) {
        guard isHost, !roomFailed, table?.revision == revision else { return }
        execute(action)
    }

    func setVoteDraft(_ draft: VoteTally, revision: Int) {
        guard isHost, !roomFailed, var current = game, current.table.vote != nil,
              current.table.revision == revision else { return }
        current.voteDraft = draft
        game = current
        voteDraft = draft
        saveLocal()
    }

    @discardableResult
    func executePlayer(_ request: PlayerRequest, seat: Int?) -> Bool {
        guard let table, let seat, !roomFailed, accepts(request, in: table) else { return false }
        if table.parallelOpeningRound != nil {
            guard table.openingPending.contains(seat) else { return false }
            execute(.openingRoll(seat: seat, dice: random.dice(2)))
            return true
        }
        guard seat == table.actionSeat else { return false }
        let action: GameAction
        switch (request.command, table.phase) {
        case (.roll, .openingRoll), (.roll, .roll): action = .roll(random.dice(2))
        case (.roll, .consequence), (.roll, .challengeMove): action = .roll(random.dice(1))
        case (.confirmCase, .caseStatement): action = .confirmCase
        case (.nextTurn, .handoff): action = .nextTurn
        default: return false
        }
        execute(action)
        return true
    }

    private func accepts(_ request: PlayerRequest, in table: TableState) -> Bool {
        if let round = table.parallelOpeningRound {
            return request.command == .roll && request.openingRound == round
        }
        return request.openingRound == nil && request.revision == table.revision
    }

    private func execute(_ action: GameAction) {
        guard var current = game else { return }
        do {
            try GameReducer.perform(action, in: &current, shuffle: random.shuffle)
            accept(current)
        } catch {
            print("😡 ERROR: \(error.localizedDescription) doing a game action")
            explain(error)
        }
    }
}
