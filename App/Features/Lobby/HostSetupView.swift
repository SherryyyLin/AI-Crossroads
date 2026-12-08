import SwiftUI
import UIKit

struct HostSetupView: View {
    private enum Field { case room, player }

    @ObservedObject var store: GameStore
    @Environment(\.prefersTextFirstLayout) private var prefersTextFirstLayout
    @FocusState private var focusedField: Field?
    @State private var roomName = ""
    @State private var playerName = ""
    @State private var hostPlays = UIDevice.current.userInterfaceIdiom == .phone

    var body: some View {
        GameSetupForm(docksActions: !prefersTextFirstLayout && focusedField == nil) {
            Section {
                TextField("Room name (default: AI Crossroads)", text: $roomName)
                    .focused($focusedField, equals: .room)
                    .submitLabel(.done)
                Picker("This device is", selection: $hostPlays) {
                    Text("Class Display").tag(false)
                    Text("A Player").tag(true)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("host-role")
                if hostPlays {
                    TextField("Nickname (optional)", text: $playerName)
                        .focused($focusedField, equals: .player)
                        .submitLabel(.done)
                }
            } header: {
                Text("Room Setup")
            } footer: {
                Text(hostPlays
                     ? "You play on this device and also record the group’s decisions and votes. Allow local network access when prompted."
                     : "For the teacher: this screen shows the board, every dice roll and every player’s cards. Students join on their own phones; you record the group’s decisions here. Allow local network access when prompted.")
            }
        } actions: {
            GameActionButton(title: "Create Room", systemImage: "wifi") {
                focusedField = nil
                store.createRoom(name: roomName, hostPlays: hostPlays, playerName: playerName)
            }
            .accessibilityIdentifier("advertise-room")
        }
        .scrollDismissesKeyboard(.interactively)
        .onSubmit { focusedField = nil }
    }
}
