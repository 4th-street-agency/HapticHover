import Foundation

/// Communicates with the HapticWebPlugin running on the MX Master 4 via WebSocket.
/// The plugin exposes a WSS endpoint at wss://local.jmw.nz:41443/ws
/// Send a single byte (waveform index 0-14) to trigger haptic feedback.
final class HapticBridge: NSObject, URLSessionWebSocketDelegate {

    enum Waveform: UInt8, CaseIterable {
        // Precision
        case sharpCollision = 0
        case dampCollision = 3
        case subtleCollision = 6
        case dampStateChange = 9

        // Progress
        case sharpStateChange = 1
        case mad = 4
        case completed = 7
        case firework = 10
        case happyAlert = 11
        case wave = 12
        case angryAlert = 13
        case square = 14

        // Incoming
        case knock = 2
        case ringing = 5
        case jingle = 8
    }

    private var webSocket: URLSessionWebSocketTask?
    private var session: URLSession!
    private var isConnected = false
    private let reconnectInterval: TimeInterval = 3.0

    override init() {
        super.init()
        // Trust the local.jmw.nz certificate (resolves to 127.0.0.1)
        session = URLSession(
            configuration: .default,
            delegate: self,
            delegateQueue: OperationQueue()
        )
        connect()
    }

    func connect() {
        guard let url = URL(string: "wss://127.0.0.1:41443/ws") else { return }
        webSocket = session.webSocketTask(with: url)
        webSocket?.resume()
        listenForDisconnect()
    }

    private func listenForDisconnect() {
        webSocket?.receive { [weak self] result in
            switch result {
            case .failure:
                self?.handleDisconnect()
            case .success:
                self?.listenForDisconnect()
            }
        }
    }

    private func handleDisconnect() {
        isConnected = false
        DispatchQueue.global().asyncAfter(deadline: .now() + reconnectInterval) { [weak self] in
            self?.connect()
        }
    }

    func trigger(_ waveform: Waveform) {
        guard isConnected else { return }
        let data = Data([waveform.rawValue])
        webSocket?.send(.data(data)) { error in
            if error != nil {
                self.handleDisconnect()
            }
        }
    }

    // MARK: - URLSessionWebSocketDelegate

    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didOpenWithProtocol protocol: String?
    ) {
        isConnected = true
        print("[HapticBridge] Connected to HapticWebPlugin")
    }

    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        handleDisconnect()
    }

    // Accept the self-signed certificate on 127.0.0.1
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        if challenge.protectionSpace.host == "127.0.0.1",
           let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}
