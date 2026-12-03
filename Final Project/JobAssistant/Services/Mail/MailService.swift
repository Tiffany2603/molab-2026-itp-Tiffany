import Foundation

// 163 Mail is read directly from the phone over IMAP (imap.163.com:993, TLS).
// The client authorization code is kept in the iPhone Keychain, and mail is checked
// when the app opens, on pull-to-refresh on Home, and from Settings → Check now.
// The app doesn't run in the background, so new mail shows up the next time it's opened.
//
// Gmail still needs OAuth (a Google client ID), so it isn't connected in this build.

enum MailConnectError: LocalizedError, Equatable {
    case invalidAddress
    case badAuthorizationCode
    case googleNotConfigured
    case serverNotConfigured
    case unreachable(String)

    var errorDescription: String? {
        switch self {
        case .invalidAddress: "Enter a 163.com email address, like name@163.com."
        case .badAuthorizationCode: "The authorization code didn’t work. Check that IMAP is turned on in 163 Mail, then create a new code."
        case .googleNotConfigured: "Google sign-in isn’t set up in this build yet. It needs the app’s Google client ID."
        case .serverNotConfigured: "The email server isn’t connected yet."
        case .unreachable(let detail): detail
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
    static let current: any MailBackend = DirectMailBackend()
}

/// Connects 163 Mail straight from the phone.
struct DirectMailBackend: MailBackend {
    func connectGmail() async throws -> ConnectedMailbox {
        throw MailConnectError.googleNotConfigured
    }

    func connect163(address: String, authorizationCode: String) async throws -> ConnectedMailbox {
        let address = address.trimmed.lowercased()
        guard address.hasSuffix("@163.com"), address.count > 8, !address.contains(" ") else {
            throw MailConnectError.invalidAddress
        }
        let code = authorizationCode.filter { !$0.isWhitespace }
        guard code.count >= 8 else { throw MailConnectError.badAuthorizationCode }
        do {
            try await Mail163Client.verify(address: address, code: code)
        } catch IMAPError.authFailed {
            throw MailConnectError.badAuthorizationCode
        } catch let error as IMAPError {
            throw MailConnectError.unreachable(error.localizedDescription)
        }
        try? MailKeychain.save(code, for: address)
        return ConnectedMailbox(provider: .mail163, address: address)
    }

    func setPaused(_ paused: Bool, provider: MailProvider) async throws {}

    /// The Keychain entry is removed by MailSync.forget(_:) with the account's address.
    func disconnect(_ provider: MailProvider) async throws {}
}
