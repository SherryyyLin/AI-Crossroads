import Foundation

extension GameStore {
    func handle(_ event: LANTransport.Event) {
        switch event {
        case .rooms(let rooms) where route == .join: nearby = rooms
        case .discoveryIssue(let issue) where route == .join && !connecting:
            roomDiscoveryIssue = issue
            roomSearchID = issue == nil ? UUID() : nil
        case .issue(let issue) where route == .join || route == .lobby: notice = issue
        case .ready(let peer) where peer == hostLink:
            guard let catalog else { return }
            transport.send(ClientMessage.join(JoinRequest(protocolVersion: RoomProtocol.version,
                                                          contentVersion: catalog.version, playerName: joiningName)), to: peer)
        case .message(let peer, let data):
            if role == .host { receiveClient(data, from: peer) }
            else if role == .guest, peer == hostLink { receiveHost(data) }
        case .closed(let peer, _): handleClose(peer)
        default: break
        }
    }

    private func receiveClient(_ data: Data, from peer: UUID) {
        guard var room = hostRoom else { return }
        let message: ClientMessage
        do {
            message = try JSONDecoder().decode(ClientMessage.self, from: data)
        } catch {
            print("😡 ERROR: \(error.localizedDescription) reading a message from a player")
            transport.close(peer)
            return
        }
        switch message {
        case .join(let request):
            do {
                let seat = try room.join(request, peer: peer)
                transport.send(HostMessage.joined(seat: seat, lobby: room.lobby), to: peer)
                updateLobby(room)
            } catch let error as RoomJoinError {
                transport.send(HostMessage.rejected(error.rawValue), to: peer, closeAfter: true)
            } catch {
                print("😡 ERROR: \(error.localizedDescription) adding a player to the room")
                transport.close(peer)
            }
        case .token(let token):
            guard let seat = room.seatsByPeer[peer] else { return }
            if !applyToken(token, seat: seat) {
                transport.send(HostMessage.rejected("That token is already taken."), to: peer)
            }
        case .action(let request):
            guard let seat = room.seatsByPeer[peer] else { return }
            if !executePlayer(request, seat: seat), let table {
                transport.send(HostMessage.table(table), to: peer)
            }
        }
    }

    private func receiveHost(_ data: Data) {
        let reply: HostMessage
        do {
            reply = try JSONDecoder().decode(HostMessage.self, from: data)
        } catch {
            print("😡 ERROR: \(error.localizedDescription) reading a message from the host")
            if let hostLink { transport.close(hostLink) }
            return
        }
        switch reply {
        case .joined(let seat, let lobby):
            connecting = false
            mySeat = seat
            self.lobby = lobby
            route = .lobby
        case .lobby(let lobby): self.lobby = lobby
        case .table(let table):
            guard mySeat != nil, table.revision >= (self.table?.revision ?? 0) else { return }
            self.table = table
            route = .table
        case .rejected(let message):
            if route == .join { browseRooms() }
            notice = message
        }
    }

    private func handleClose(_ peer: UUID) {
        if role == .guest, peer == hostLink {
            hostLink = nil
            connecting = false
            if route == .join {
                browseRooms()
                notice = "Couldn’t join the room. Make sure you’re connected to the same Wi-Fi as the host."
            } else {
                roomFailed = true
                notice = "Connection lost. You can’t rejoin a game in progress."
            }
        } else if role == .host, var room = hostRoom, room.leave(peer) {
            if room.isStarted && table?.phase != .finished {
                roomFailed = true
                notice = "A player left. This multiplayer game can’t continue."
                transport.stop()
            }
            hostRoom = room
            if !room.isStarted { updateLobby(room) }
        }
    }
}
