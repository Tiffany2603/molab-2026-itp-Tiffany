import Foundation

// Email checking runs on the server (Firebase Cloud Functions), not on the phone:
// - Gmail: the app gets OAuth consent and sends the server an auth code.
// - 163 Mail: the app sends the address + client authorization code to the server once;
//   the server stores the code encrypted and checks imap.163.com:993 every few minutes
//   (sending the IMAP ID command after login). The code is never saved on the phone.
//
// The backend isn't deployed yet, so `MailBackend.current` is a demo client that
// validates input and pretends to connect. Replace it with `RemoteMailBackend`.

enum MailConnectError: LocalizedError, Equatable {
    case invalidAddress
    case badAuthorizationCode
    case googleNotConfigured
    case serverNotConfigured

    var errorDescription: String? {
        switch self {
        case .invalidAddress: "Enter a 163.com email address, like name@163.com."
        case .badAuthorizationCode: "The authorization code didn’t work. Check that IMAP is turned on in 163 Mail, then create a new code."
        case .googleNotConfigured: "Google sign-in isn’t set up in this build yet. It needs the app’s Google client ID."
        case .serverNotConfigured: "The email server isn’t connected yet."
        }
    }
}

struct ConnectedMailbox: Sendable {
    var provider: MailProvider
    var address: String
}

protocol MailBackend: Sendable {
    func connectGmail() async throws -> ConnectedMailbox
    func connect163(address: String, authorizationCode: String) async throws -> ConnectedMailbox
    func setPaused(_ paused: Bool, provider: MailProvider) async throws
    func disconnect(_ provider: MailProvider) async throws
}

enum MailBackendRegistry {
    static let current: any MailBackend = DemoMailBackend()
    static let isDemo = true
}

/// Validates like the real flow would, but connects nothing.
struct DemoMailBackend: MailBackend {
    func connectGmail() async throws -> ConnectedMailbox {
        throw MailConnectError.googleNotConfigured
    }

    func connect163(address: String, authorizationCode: String) async throws -> ConnectedMailbox {
        let address = address.trimmed.lowercased()
        guard address.hasSuffix("@163.com"), address.count > 8, !address.contains(" ") else {
            throw MailConnectError.invalidAddress
        }
        // 163 client authorization codes are 16 letters.
        let code = authorizationCode.trimmed
        guard code.count == 16, code.allSatisfy({ $0.isASCII && $0.isLetter }) else {
            throw MailConnectError.badAuthorizationCode
        }
        try await Task.sleep(for: .milliseconds(700))
        return ConnectedMailbox(provider: .mail163, address: address)
    }

    func setPaused(_ paused: Bool, provider: MailProvider) async throws {}
    func disconnect(_ provider: MailProvider) async throws {}
}

/// Talks to our Cloud Functions. Endpoints are placeholders until the backend exists.
struct RemoteMailBackend: MailBackend {
    let baseURL: URL
    func connectGmail() async throws -> ConnectedMailbox { throw MailConnectError.serverNotConfigured }
    func connect163(address: String, authorizationCode: String) async throws -> ConnectedMailbox {
        // POST \(baseURL)/mail/163/connect  { address, authorizationCode } over HTTPS.
        throw MailConnectError.serverNotConfigured
    }
    func setPaused(_ paused: Bool, provider: MailProvider) async throws { throw MailConnectError.serverNotConfigured }
    func disconnect(_ provider: MailProvider) async throws { throw MailConnectError.serverNotConfigured }
}
