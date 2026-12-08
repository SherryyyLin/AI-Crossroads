import SwiftUI
import GameCore

struct TurnControlsView: View {
    @ObservedObject var store: GameStore
    let table: TableState
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var consensusLabelHeight = 38.0

    var body: some View {
        if !store.roomFailed {
            if store.canAct(for: table) {
                playerControls
            } else if let player = table.player(table.actionSeat) {
                bar { GameActionStatus(title: waitingForPlayer(player)) }
            } else if store.isHost {
                hostControls
            } else if let message = waitingForHost {
                bar { GameActionStatus(title: message) }
            }
        }
    }

    private func waitingForPlayer(_ player: GamePlayer) -> LocalizedStringKey {
        switch table.phase {
        case .openingRoll, .roll, .consequence, .challengeMove: "Waiting for \(player.displayName) to roll"
        case .caseStatement: "Waiting for \(player.displayName) to present their case"
        case .handoff: "Waiting for \(player.displayName) to pass the turn"
        default: "Waiting for \(player.displayName)"
        }
    }

    private var waitingForHost: LocalizedStringKey? {
        // A host without a seat is the teacher's class display.
        let host = store.lobby?.hostSeat == nil ? "the teacher" : "the host"
        switch table.phase {
        case .consensus, .challenge: return "Waiting for \(host) to record the outcome"
        case .debateStatements: return "Waiting for \(host) to open voting"
        case .vote: return "Waiting for \(host) to submit the vote totals"
        default: return nil
        }
    }

    @ViewBuilder private var playerControls: some View {
        switch table.phase {
        case .openingRoll:
            playerButton("Roll to Go First", systemImage: "dice", command: .roll)
        case .roll:
            playerButton("Roll Two Dice", systemImage: "dice", command: .roll)
        case .caseStatement:
            playerButton("Case Presented", systemImage: "checkmark.bubble", command: .confirmCase)
        case .challengeMove:
            if let direction = table.challengerMove {
                playerButton(direction.movementPrompt, systemImage: "die.face.4", command: .roll)
            }
        case .consequence:
            if let judgment = table.judgment {
                playerButton(judgment.movementPrompt, systemImage: "die.face.4", command: .roll)
            }
        case .handoff:
            playerButton("Next Player", systemImage: "arrow.right.circle", command: .nextTurn)
        default: EmptyView()
        }
    }

    @ViewBuilder private var hostControls: some View {
        switch table.phase {
        case .consensus:
            consensusChoices
        case .challenge:
            if let judgment = table.judgment {
                choices {
                    hostChoice("Keep Judgment", action: .keepJudgment)
                    // Record who is challenging: they argue against the player who drew the card,
                    // and move forward if the group sides with them.
                    Menu {
                        Section("Who is challenging?") {
                            ForEach(table.players.filter { $0.id != table.currentSeat }) { player in
                                Button(player.displayName) {
                                    store.hostAction(.challenge(judgment.opposite, by: player.id), revision: table.revision)
                                }
                            }
                        }
                    } label: {
                        Text("Challenge: \(judgment.opposite.title)…")
                            .multilineTextAlignment(.center)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityHint("Choose the player who is challenging.")
                    .accessibilityIdentifier("challenge-menu")
                }
            }
        case .debateStatements:
            if table.debate != nil {
                bar {
                    GameActionButton(title: "Start the Debate Vote", systemImage: "checkmark.bubble") {
                        store.hostAction(.confirmDebate, revision: table.revision)
                    }
                }
            }
        case .vote:
            if let vote = table.vote {
                bar {
                    GameActionButton(title: "Submit Vote Totals", systemImage: "checkmark.circle") {
                        store.hostAction(.submitVotes(store.voteDraft), revision: table.revision)
                    }
                    .disabled(!canSubmit(store.voteDraft, eligible: vote.eligible))
                }
            }
        default: EmptyView()
        }
    }

    // The group's judgment is either positive or negative — two equal buttons, styled like the rules' +/− cards.
    private var consensusChoices: some View {
        bar {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 8))
                : AnyLayout(HStackLayout(spacing: 10))
            layout {
                consensusChoice(.positive)
                consensusChoice(.negative)
            }
            .padding(.horizontal, 16)
        }
    }

    private func consensusChoice(_ judgment: Judgment) -> some View {
        let tint = judgment == .positive ? BoardPalette.positiveDie : BoardPalette.negativeDie
        return Button { store.hostAction(.resolveConsensus(judgment), revision: table.revision) } label: {
            HStack(spacing: 10) {
                Image(systemName: judgment == .positive ? "plus" : "minus")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(tint, in: Circle())
                Text(judgment.title)
                    .font(.boardDisplay(19, relativeTo: .headline, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(maxWidth: .infinity, minHeight: max(52, consensusLabelHeight))
            .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(tint.opacity(0.35)) }
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(judgment.title) judgment")
        .accessibilityHint(judgment == .positive ? "Then roll the red dice to move forward." : "Then roll the green dice to move backward.")
        .accessibilityIdentifier("consensus-\(judgment.rawValue)")
    }

    private func playerButton(_ title: String, systemImage: String, command: PlayerCommand) -> some View {
        bar {
            GameActionButton(title: title, systemImage: systemImage) {
                store.playerAction(command, revision: table.revision)
            }
            .accessibilityIdentifier(table.phase == .openingRoll ? "opening-roll" : "player-\(command.rawValue)")
        }
    }

    private func hostChoice(_ title: String, action: GameAction) -> some View {
        Button { store.hostAction(action, revision: table.revision) } label: {
            Text(title).multilineTextAlignment(.center).frame(minWidth: 44, minHeight: 44)
        }
    }

    private func choices<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        bar {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { content() }
                    .fixedSize(horizontal: true, vertical: false)
                VStack(spacing: 6) { content() }
            }
            .buttonStyle(.bordered)
        }
    }

    private func bar<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) {
            Divider()
            content()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
        }
        .background(GameTheme.paper)
    }

    /// The vote totals can be submitted once they add up to a clear result.
    private func canSubmit(_ draft: VoteTally, eligible: Int) -> Bool {
        do {
            _ = try DecisionRules.result(draft, eligible: eligible)
            return true
        } catch {
            // Not an error: the host is still counting the votes.
            return false
        }
    }
}
