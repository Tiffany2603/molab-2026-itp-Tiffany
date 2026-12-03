import Foundation
import Network

// A small IMAP client for 163 Mail, enough to log in and read recent inbox mail.
// It runs on the phone: imap.163.com:993 over TLS, read-only (EXAMINE + BODY.PEEK),
// so nothing is marked as read and nothing is changed in the mailbox.

nonisolated enum IMAPError: LocalizedError, Equatable {
    case authFailed
    case rejected(String)
    case connection(String)
    case timeout

    var errorDescription: String? {
        switch self {
        case .authFailed: "163 Mail didn’t accept the authorization code."
        case .rejected(let text): "163 Mail refused the request: \(text)"
        case .connection(let text): "Couldn’t reach 163 Mail. \(text)"
        case .timeout: "163 Mail took too long to answer. Try again."
        }
    }
}

/// One email as read from the server, before analysis.
nonisolated struct FetchedMail: Sendable {
    var uid: Int
    var from: String
    var subject: String
    var date: Date
    var body: String
}

nonisolated struct FetchResult: Sendable {
    var messages: [FetchedMail]
    var highestUID: Int
}

nonisolated enum Mail163Client {
    static let host = "imap.163.com"
    static let port: UInt16 = 993

    /// Logs in and opens the inbox, then logs out. Used when connecting.
    static func verify(address: String, code: String) async throws {
        try await withTimeout(seconds: 20) { session in
            try await session.open(address: address, code: code)
            await session.logout()
        }
    }

    /// Reads inbox mail newer than `afterUID`. The first time (afterUID == 0) it
    /// reads the last `days` days. At most `limit` of the newest messages.
    static func fetchNew(address: String, code: String, afterUID: Int, days: Int = 30, limit: Int = 40) async throws -> FetchResult {
        try await withTimeout(seconds: 40) { session in
            try await session.open(address: address, code: code)
            let uids: [Int]
            if afterUID > 0 {
                uids = try await session.searchUIDs("UID \(afterUID + 1):*").filter { $0 > afterUID }
            } else {
                let since = Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
                uids = try await session.searchUIDs("SINCE \(imapDate(since))")
            }
            let picked = Array(uids.sorted().suffix(limit))
            let messages = picked.isEmpty ? [] : try await session.fetch(uids: picked)
            await session.logout()
            return FetchResult(messages: messages, highestUID: max(afterUID, uids.max() ?? 0))
        }
    }

    private static func imapDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "d-MMM-yyyy"
        return f.string(from: date)
    }

    private static func withTimeout<T: Sendable>(seconds: Double, _ work: @escaping @Sendable (IMAPSession) async throws -> T) async throws -> T {
        let session = IMAPSession(host: host, port: port)
        defer { Task { await session.close() } }
        return try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask { try await work(session) }
            group.addTask {
                try await Task.sleep(for: .seconds(seconds))
                await session.close()
                throw IMAPError.timeout
            }
            defer { group.cancelAll() }
            guard let first = try await group.next() else { throw IMAPError.timeout }
            return first
        }
    }
}

/// One untagged server response line, with any literals ({n} blocks) it carried.
nonisolated private struct IMAPResponse {
    var text: String
    var literals: [Data]
}

actor IMAPSession {
    private let connection: NWConnection
    private var buffer = Data()
    private var tagCounter = 0
    private var closed = false

    init(host: String, port: UInt16) {
        connection = NWConnection(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: port)!, using: .tls)
    }

    // MARK: Session steps

    func open(address: String, code: String) async throws {
        try await start()
        let greeting = try await readLine()
        guard greeting.hasPrefix("* OK") else { throw IMAPError.rejected(greeting) }
        do {
            _ = try await command("LOGIN \(quote(address)) \(quote(code))")
        } catch IMAPError.rejected {
            throw IMAPError.authFailed
        }
        // 163 refuses mailbox access ("Unsafe Login") unless the client identifies itself.
        _ = try? await command(#"ID ("name" "JobAssistant" "version" "1.0" "vendor" "JobAssistant")"#)
        _ = try await command("EXAMINE INBOX")
    }

    func searchUIDs(_ criteria: String) async throws -> [Int] {
        let responses = try await command("UID SEARCH \(criteria)")
        return responses
            .filter { $0.text.hasPrefix("* SEARCH") }
            .flatMap { $0.text.dropFirst("* SEARCH".count).split(separator: " ").compactMap { Int($0) } }
    }

    func fetch(uids: [Int]) async throws -> [FetchedMail] {
        let set = uids.map(String.init).joined(separator: ",")
        // First 120 KB of each message is plenty for the text part.
        let responses = try await command("UID FETCH \(set) (UID BODY.PEEK[]<0.120000>)")
        return responses.compactMap { r in
            guard r.text.contains("FETCH"), let raw = r.literals.last,
                  let uid = Self.firstInt(after: "UID ", in: r.text) else { return nil }
            let parsed = MIMEMessage.parse(raw)
            return FetchedMail(uid: uid, from: parsed.from, subject: parsed.subject, date: parsed.date, body: parsed.body)
        }
    }

    func logout() async {
        _ = try? await command("LOGOUT")
        close()
    }

    func close() {
        guard !closed else { return }
        closed = true
        connection.cancel()
    }

    // MARK: Protocol plumbing

    private func command(_ cmd: String) async throws -> [IMAPResponse] {
        tagCounter += 1
        let tag = "A\(tagCounter)"
        try await send("\(tag) \(cmd)\r\n")
        var responses: [IMAPResponse] = []
        while true {
            var line = try await readLine()
            if line.hasPrefix(tag + " ") {
                let status = line.dropFirst(tag.count + 1)
                if status.hasPrefix("OK") { return responses }
                throw IMAPError.rejected(String(status))
            }
            var literals: [Data] = []
            while let size = Self.literalSize(line) {
                literals.append(try await readBytes(size))
                line += try await readLine()
            }
            responses.append(IMAPResponse(text: line, literals: literals))
        }
    }

    private func start() async throws {
        let gate = ResumeOnce()
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready: gate.run { cont.resume() }
                case .failed(let error): gate.run { cont.resume(throwing: IMAPError.connection(error.localizedDescription)) }
                case .waiting(let error): gate.run { cont.resume(throwing: IMAPError.connection(error.localizedDescription)) }
                case .cancelled: gate.run { cont.resume(throwing: IMAPError.timeout) }
                default: break
                }
            }
            connection.start(queue: .global(qos: .userInitiated))
        }
    }

    private func send(_ text: String) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            connection.send(content: Data(text.utf8), completion: .contentProcessed { error in
                if let error { cont.resume(throwing: IMAPError.connection(error.localizedDescription)) } else { cont.resume() }
            })
        }
    }

    private func receiveMore() async throws {
        let chunk: Data = try await withCheckedThrowingContinuation { cont in
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { data, _, isComplete, error in
                if let error { cont.resume(throwing: IMAPError.connection(error.localizedDescription)); return }
                if let data, !data.isEmpty { cont.resume(returning: data); return }
                cont.resume(throwing: IMAPError.connection(isComplete ? "The server closed the connection." : "No data."))
            }
        }
        buffer.append(chunk)
    }

    private func readLine() async throws -> String {
        while true {
            if let range = buffer.firstRange(of: Data("\r\n".utf8)) {
                let line = buffer[buffer.startIndex..<range.lowerBound]
                buffer.removeSubrange(buffer.startIndex..<range.upperBound)
                return String(decoding: line, as: UTF8.self)
            }
            try await receiveMore()
        }
    }

    private func readBytes(_ count: Int) async throws -> Data {
        while buffer.count < count { try await receiveMore() }
        let out = Data(buffer.prefix(count))
        buffer.removeFirst(count)
        return out
    }

    private func quote(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    private static func literalSize(_ line: String) -> Int? {
        guard line.hasSuffix("}"), let open = line.lastIndex(of: "{") else { return nil }
        return Int(line[line.index(after: open)..<line.index(before: line.endIndex)])
    }

    private static func firstInt(after marker: String, in text: String) -> Int? {
        guard let r = text.range(of: marker) else { return nil }
        return Int(text[r.upperBound...].prefix { $0.isNumber })
    }
}

/// Makes sure a continuation is resumed only once.
nonisolated private final class ResumeOnce: @unchecked Sendable {
    private let lock = NSLock()
    private var done = false
    func run(_ body: () -> Void) {
        lock.lock(); defer { lock.unlock() }
        guard !done else { return }
        done = true
        body()
    }
}
