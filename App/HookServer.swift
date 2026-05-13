import Foundation
import Network

nonisolated final class HookServer: @unchecked Sendable {
    private let listener: NWListener
    private weak var store: EventStore?
    private let queue = DispatchQueue(label: "claudebar.server")

    init(store: EventStore) throws {
        self.store = store
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        params.requiredInterfaceType = .loopback
        self.listener = try NWListener(using: params, on: .any)
    }

    func start() throws {
        listener.newConnectionHandler = { [weak self] conn in
            self?.handle(connection: conn)
        }
        listener.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                if let port = self?.listener.port?.rawValue {
                    Self.writePortFile(port: Int(port))
                }
            case .failed(let err):
                NSLog("ClaudeBar: listener failed: \(err)")
            default: break
            }
        }
        listener.start(queue: queue)
    }

    private func handle(connection conn: NWConnection) {
        conn.start(queue: queue)
        receive(on: conn, accumulated: Data())
    }

    private func receive(on conn: NWConnection, accumulated: Data) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            var buffer = accumulated
            if let data { buffer.append(data) }

            if let body = Self.extractBody(from: buffer) {
                self.dispatch(body: body)
                Self.respondOK(conn: conn)
                return
            }

            if isComplete || error != nil {
                conn.cancel()
                return
            }
            self.receive(on: conn, accumulated: buffer)
        }
    }

    private func dispatch(body: Data) {
        guard let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else { return }
        Task { @MainActor in
            self.store?.ingest(json)
        }
    }

    private static func extractBody(from buffer: Data) -> Data? {
        // Find header/body delimiter.
        guard let range = buffer.range(of: Data("\r\n\r\n".utf8)) else { return nil }
        let headerData = buffer.subdata(in: 0..<range.lowerBound)
        let bodyStart = range.upperBound
        guard let headerString = String(data: headerData, encoding: .utf8) else { return nil }

        var contentLength: Int = 0
        for line in headerString.split(separator: "\r\n") where line.lowercased().hasPrefix("content-length:") {
            let val = line.split(separator: ":", maxSplits: 1).last ?? ""
            contentLength = Int(val.trimmingCharacters(in: .whitespaces)) ?? 0
        }

        let bodySoFar = buffer.count - bodyStart
        if bodySoFar < contentLength { return nil }
        return buffer.subdata(in: bodyStart..<(bodyStart + contentLength))
    }

    private static func respondOK(conn: NWConnection) {
        let response = "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
        conn.send(content: Data(response.utf8), completion: .contentProcessed { _ in
            conn.cancel()
        })
    }

    static func portFileURL() -> URL {
        Paths.claudeBarDir.appending(path: "port")
    }

    private static func writePortFile(port: Int) {
        let url = portFileURL()
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? Data("\(port)\n".utf8).write(to: url, options: .atomic)
    }

    static func clearPortFile() {
        try? FileManager.default.removeItem(at: portFileURL())
    }
}
