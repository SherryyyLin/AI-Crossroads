import Foundation
import Network
import dnssd

struct NearbyRoom: Identifiable, Equatable {
    let endpoint: NWEndpoint
    let name: String
    var id: NWEndpoint { return endpoint }
}

enum RoomDiscoveryIssue: Equatable {
    case localNetworkAccess
    case unavailable

    init(error: NWError) {
        if case .dns(let code) = error, Int(code) == kDNSServiceErr_PolicyDenied {
            self = .localNetworkAccess
        } else {
            self = .unavailable
        }
    }
}

@MainActor
final class LANDiscovery {
    private var browser: NWBrowser?
    private var listener: NWListener?

    static func parameters() -> NWParameters {
        let parameters = NWParameters.tcp
        #if !targetEnvironment(simulator)
        // Real devices meet over Wi-Fi. Simulators all run on one Mac, where a connection to
        // another simulator goes through the Mac's loopback interface, so they can't require Wi-Fi.
        parameters.requiredInterfaceType = .wifi
        #endif
        return parameters
    }

    func advertise(name: String, onConnection: @escaping (NWConnection) -> Void, onIssue: @escaping (String) -> Void) throws {
        let listener = try NWListener(using: Self.parameters())
        self.listener = listener
        listener.service = NWListener.Service(name: name, type: RoomProtocol.serviceType)
        listener.newConnectionHandler = { [weak self, weak listener] connection in
            Task { @MainActor in
                guard let self, let listener, self.listener === listener else { connection.cancel(); return }
                onConnection(connection)
            }
        }
        listener.stateUpdateHandler = { [weak self, weak listener] state in
            Task { @MainActor in
                guard let listener, self?.listener === listener else { return }
                switch state {
                case .failed, .waiting: onIssue("Couldn’t make the room discoverable. Check Wi-Fi and local network access in Settings.")
                default: break
                }
            }
        }
        listener.start(queue: .main)
    }

    func browse(onRooms: @escaping ([NearbyRoom]) -> Void, onIssue: @escaping (RoomDiscoveryIssue?) -> Void) {
        let browser = NWBrowser(for: .bonjour(type: RoomProtocol.serviceType, domain: "local."), using: Self.parameters())
        self.browser = browser
        browser.browseResultsChangedHandler = { [weak self, weak browser] results, _ in
            Task { @MainActor in
                guard let browser, self?.browser === browser else { return }
                let rooms = results.compactMap { result -> NearbyRoom? in
                    guard case .service(let name, _, _, _) = result.endpoint else { return nil }
                    return NearbyRoom(endpoint: result.endpoint, name: name)
                }
                onRooms(rooms.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending })
            }
        }
        browser.stateUpdateHandler = { [weak self, weak browser] state in
            Task { @MainActor in
                guard let browser, self?.browser === browser else { return }
                switch state {
                case .ready: onIssue(nil)
                case .failed(let error), .waiting(let error): onIssue(RoomDiscoveryIssue(error: error))
                default: break
                }
            }
        }
        browser.start(queue: .main)
    }

    func stopBrowsing() {
        browser?.cancel()
        browser = nil
    }

    func stop() {
        stopBrowsing()
        listener?.cancel()
        listener = nil
    }
}
