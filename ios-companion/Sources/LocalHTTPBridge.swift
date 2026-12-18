import Foundation
import Network

/// Lightweight local-only HTTP server on 127.0.0.1:8765 using Apple Network.framework.
/// Zepp App Side Service polls GET /nav over loopback to update Amazfit Active 3 Premium.
final class LocalHTTPBridge {
    private let port: NWEndpoint.Port = 8765
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "com.bandnav.amazfit.httpbridge")
    private let lock = NSLock()
    private var latestState = NavState()

    func update(state: NavState) {
        lock.lock()
        latestState = state
        lock.unlock()
    }

    private func currentState() -> NavState {
        lock.lock()
        defer { lock.unlock() }
        return latestState
    }

    func start() {
        guard listener == nil else { return }
        do {
            let params = NWParameters.tcp
            params.requiredLocalEndpoint = NWEndpoint.hostPort(host: .ipv4(.loopback), port: port)
            let newListener = try NWListener(using: params)
            newListener.newConnectionHandler = { [weak self] conn in
                self?.handle(connection: conn)
            }
            newListener.start(queue: queue)
            listener = newListener
        } catch {
            print("LocalHTTPBridge start error: \(error)")
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handle(connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] data, _, _, _ in
            guard let self = self else {
                connection.cancel()
                return
            }
            let reqStr = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            let firstLine = reqStr.split(separator: "\r\n").first ?? ""
            let path = firstLine.split(separator: " ").dropFirst().first.map(String.init) ?? "/nav"

            let body: Data
            if path.hasPrefix("/status") {
                body = Data(#"{"ok":true,"platform":"iOS","service":"BandNavAmazfitBridge"}"#.utf8)
            } else {
                body = self.currentState().toJSONData()
            }

            let header = [
                "HTTP/1.1 200 OK",
                "Content-Type: application/json; charset=utf-8",
                "Access-Control-Allow-Origin: *",
                "Content-Length: \(body.count)",
                "Connection: close",
                "",
                ""
            ].joined(separator: "\r\n")

            var response = Data(header.utf8)
            response.append(body)
            connection.send(content: response, completion: .contentProcessed { _ in
                connection.cancel()
            })
        }
    }
}
