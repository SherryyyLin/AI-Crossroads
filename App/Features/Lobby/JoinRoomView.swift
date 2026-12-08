import SwiftUI
import UIKit

struct JoinRoomView: View {
    @ObservedObject var store: GameStore
    @Environment(\.openURL) private var openURL
    @State private var name = ""
    @State private var finishedSearch: UUID?

    var body: some View {
        let searchID = store.roomSearchID
        Form {
            Section("Your Nickname") {
                TextField("Optional", text: $name)
                    .accessibilityLabel("Your Nickname")
            }
            Section {
                if store.connecting {
                    ProgressView("Joining…")
                    Button("Cancel Joining", role: .cancel) { store.browseRooms() }
                } else if let issue = store.roomDiscoveryIssue {
                    discoveryIssue(issue)
                    searchAgain
                } else if store.nearby.isEmpty && (searchID == nil || finishedSearch != searchID) {
                    ProgressView("Looking for nearby rooms…")
                } else {
                    if store.nearby.isEmpty {
                        Label("No nearby rooms yet", systemImage: "wifi")
                    }
                    ForEach(store.nearby) { room in
                        Button(room.name, systemImage: "arrow.right.circle") { store.joinRoom(room, name: name) }
                    }
                    searchAgain
                }
            } header: {
                Text("Nearby Rooms")
            } footer: {
                Text("Connect to the same Wi-Fi as the host. Some guest networks block connections between devices.")
            }
        }
        .task(id: searchID) {
            guard let searchID else { return }
            do {
                try await Task.sleep(for: .seconds(4))
                guard !Task.isCancelled else { return }
                finishedSearch = searchID
            } catch {
                print("😡 ERROR: \(error.localizedDescription) waiting for nearby rooms")
            }
        }
    }

    private var searchAgain: some View {
        Button("Search Again", systemImage: "arrow.clockwise") { store.browseRooms() }
    }

    @ViewBuilder private func discoveryIssue(_ issue: RoomDiscoveryIssue) -> some View {
        switch issue {
        case .localNetworkAccess:
            Label("Local Network access is needed to find rooms.", systemImage: "wifi.exclamationmark")
            Button("Open Settings", systemImage: "gear") {
                if let settings = URL(string: UIApplication.openSettingsURLString) { openURL(settings) }
            }
        case .unavailable:
            Label("Couldn’t search for rooms. Check your Wi-Fi connection.", systemImage: "wifi.exclamationmark")
        }
    }
}
