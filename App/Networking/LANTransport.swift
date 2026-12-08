import Foundation
import Network

@MainActor
final class LANTransport {
    enum Event {
        case rooms([NearbyRoom]), ready(UUID), message(UUID, Data), closed(UUID, String?), issue(String)
        case discoveryIssue(RoomDiscoveryIssue?)
    }

    var onEvent: ((Event) -> Void)?
    private let discovery = LANDiscovery()
    private var connections: [UUID: LANConnection] = [:]

    func host(named name: String) throws {
        try discovery.advertise(name: name, onConnection: { [weak self] connection in
            self?.attach(connection)
        }, onIssue: { [weak self] in self?.onEvent?(.issue($0)) })
    }

    func browse() {
        discovery.stopBrowsing()
        discovery.browse(onRooms: { [weak self] in self?.onEvent?(.rooms($0)) },
                         onIssue: { [weak self] in self?.onEvent?(.discoveryIssue($0)) })
    }

    func connect(_ room: NearbyRoom) -> UUID {
        discovery.stopBrowsing()
        return attach(NWConnection(to: room.endpoint, using: LANDiscovery.parameters()))
    }

    func send<Message: Encodable>(_ message: Message, to peer: UUID, closeAfter: Bool = false) {
        guard let connection = connections[peer] else { return }
        do {
            connection.send(try JSONEncoder().encode(message), closeAfter: closeAfter)
        } catch {
            print("😡 ERROR: \(error.localizedDescription) sending a game message")
            connection.close("Couldn’t send the game message.")
        }
    }

    func close(_ peer: UUID) { connections[peer]?.close() }

    func stop() {
        discovery.stop()
        let oldConnections = connections.values
        connections.removeAll()
        for connection in oldConnections {
            connection.onClose = nil
            connection.close()
        }
    }

    @discardableResult
    private func attach(_ connection: NWConnection) -> UUID {
        let link = LANConnection(connection)
        let peer = link.id
        connections[peer] = link
        link.onReady = { [weak self] in self?.onEvent?(.ready(peer)) }
        link.onMessage = { [weak self] in self?.onEvent?(.message(peer, $0)) }
        link.onClose = { [weak self] explanation in
            self?.connections.removeValue(forKey: peer)
            self?.onEvent?(.closed(peer, explanation))
        }
        link.start()
        return peer
    }
}
