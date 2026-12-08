import Foundation
import Network

@MainActor
final class LANConnection {
    static let frameLimit = 2_000_000
    let id = UUID()
    private let connection: NWConnection
    private var closed = false
    var onReady: (() -> Void)?
    var onMessage: ((Data) -> Void)?
    var onClose: ((String?) -> Void)?

    init(_ connection: NWConnection) { self.connection = connection }

    func start() {
        connection.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                guard let self, !self.closed else { return }
                switch state {
                case .ready:
                    self.onReady?()
                    self.receiveHeader()
                case .failed(let error): self.close(error.localizedDescription)
                case .cancelled: self.close()
                default: break
                }
            }
        }
        connection.start(queue: .main)
    }

    func send(_ data: Data, closeAfter: Bool = false) {
        guard !closed else { return }
        var size = UInt32(data.count).bigEndian
        var framed = withUnsafeBytes(of: &size) { Data($0) }
        framed.append(data)
        connection.send(content: framed, completion: .contentProcessed { [weak self] error in
            Task { @MainActor in
                if let error { self?.close(error.localizedDescription) }
                else if closeAfter { self?.close() }
            }
        })
    }

    func close(_ explanation: String? = nil) {
        guard !closed else { return }
        closed = true
        connection.stateUpdateHandler = nil
        connection.cancel()
        onClose?(explanation)
    }

    private func receiveHeader() {
        guard !closed else { return }
        connection.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, _, error in
            Task { @MainActor in
                guard let self, !self.closed else { return }
                guard let data, data.count == 4, error == nil else {
                    self.close(error?.localizedDescription)
                    return
                }
                let length = data.reduce(0) { ($0 << 8) | Int($1) }
                guard (1...Self.frameLimit).contains(length) else {
                    self.close("The game message has an invalid size.")
                    return
                }
                self.receiveBody(length)
            }
        }
    }

    private func receiveBody(_ length: Int) {
        connection.receive(minimumIncompleteLength: length, maximumLength: length) { [weak self] data, _, complete, error in
            Task { @MainActor in
                guard let self, !self.closed else { return }
                guard let data, data.count == length, error == nil else {
                    self.close(error?.localizedDescription)
                    return
                }
                self.onMessage?(data)
                if complete { self.close() } else { self.receiveHeader() }
            }
        }
    }
}
