import Foundation
import SwiftData

/// Turns an analyzed job email into record changes. On the real backend this runs in
/// Cloud Functions after each mail check; in the app it powers "Try a sample email".
enum EmailIngestor {
    @discardableResult
    static func apply(_ analysis: EmailAnalysis, from email: IncomingEmail, in context: ModelContext) -> JobApplication? {
        guard analysis.isJobRelated else { return nil }
        let apps = (try? context.fetch(FetchDescriptor<JobApplication>())) ?? []
        let company = analysis.company ?? "Unknown company"
        // Connect the email to an existing record when the company matches.
        let app = apps.first { a in
            a.company.localizedCaseInsensitiveContains(company) || company.localizedCaseInsensitiveContains(a.company)
        } ?? {
            let new = JobApplication(company: company, role: analysis.role ?? "Role to confirm", source: "Email", appliedAt: email.receivedAt)
            context.insert(new)
            return new
        }()

        let title: String
        switch analysis.updateKind {
        case .confirmation: title = "Application received"
        case .reply: title = "Recruiter replied"
        case .invitation: title = "Interview invitation"
        case .assessment: title = "Assignment received"
        case .rejection: title = "Not moving forward"
        case .unclear: title = "Check this email"
        case .note: title = email.subject
        }
        app.updates.append(ApplicationUpdate(date: email.receivedAt, kind: analysis.updateKind, title: title,
                                             summary: analysis.needsUserCheck ? "Some details were unclear. Check the original." : analysis.summary,
                                             originalText: email.body, provider: email.provider))

        if analysis.updateKind != .confirmation, app.repliedAt == nil { app.repliedAt = email.receivedAt }
        switch analysis.updateKind {
        case .rejection: app.stage = .closed           // one standard notice, never a task
        case .assessment: if app.stage == .waiting { app.stage = .test }
        case .invitation: if app.stage == .waiting || app.stage == .test { app.stage = .interview }
        default: break
        }

        if let action = analysis.requiredAction, analysis.updateKind != .rejection {
            app.tasks.append(AppTask(title: action, dueAt: analysis.deadline,
                                     kind: analysis.updateKind == .assessment ? .assessment : .scheduling,
                                     sourceSender: email.from, sourceDate: email.receivedAt, sourceProvider: email.provider,
                                     sourceOriginalText: email.body))
        }
        return app
    }
}
