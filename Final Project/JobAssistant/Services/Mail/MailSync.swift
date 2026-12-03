import Foundation
import SwiftData

/// Checks connected 163 mailboxes and turns new job emails into application updates.
enum MailSync {
    private static var running = false

    /// Checks every active 163 account. Without `force`, skips accounts checked in the last 2 minutes.
    /// Returns how many job emails were added.
    @discardableResult
    static func checkAll(_ context: ModelContext, force: Bool = false) async -> Int {
        guard !running else { return 0 }
        running = true
        defer { running = false }
        let accounts = (try? context.fetch(FetchDescriptor<MailAccount>())) ?? []
        var added = 0
        for account in accounts where account.provider == .mail163 && !account.isPaused {
            if !force, let last = account.lastCheckedAt, Date.now.timeIntervalSince(last) < 120 { continue }
            added += await check(account, in: context)
        }
        try? context.save()
        return added
    }

    @discardableResult
    static func check(_ account: MailAccount, in context: ModelContext) async -> Int {
        guard let code = MailKeychain.code(for: account.address) else {
            account.status = .failed
            return 0
        }
        account.status = .syncing
        do {
            let result = try await Mail163Client.fetchNew(address: account.address, code: code, afterUID: account.lastSeenUID)
            var added = 0
            for mail in result.messages {
                let email = IncomingEmail(from: mail.from, subject: mail.subject, body: mail.body,
                                          receivedAt: mail.date, provider: .mail163)
                guard let analysis = try? await AIServices.current.emails.analyze(email),
                      analysis.isJobRelated, analysis.updateKind != .unclear else { continue }
                if EmailIngestor.apply(analysis, from: email, in: context) != nil { added += 1 }
            }
            account.lastSeenUID = result.highestUID
            account.lastFoundCount = added
            account.lastCheckedAt = .now
            account.status = .connected
            return added
        } catch IMAPError.authFailed {
            account.status = .failed
        } catch {
            // Network trouble isn't the account's fault; try again next time.
            account.status = .connected
        }
        return 0
    }

    /// Removes the stored code when a mailbox is disconnected.
    static func forget(_ account: MailAccount) {
        MailKeychain.delete(address: account.address)
    }
}
