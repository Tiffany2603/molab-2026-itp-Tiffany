import Foundation
import SwiftData

// MARK: - Enums

nonisolated enum Stage: String, Codable, CaseIterable, Identifiable {
    case waiting, test, interview, offer, closed
    var id: String { rawValue }
    var title: String {
        switch self {
        case .waiting: "Waiting"
        case .test: "Test"
        case .interview: "Interview"
        case .offer: "Offer"
        case .closed: "Closed"
        }
    }
    /// Steps shown in the stage tracker on Application Details.
    static let trackerSteps: [String] = ["Applied", "Test", "Interview", "Offer"]
}

nonisolated enum TaskKind: String, Codable, CaseIterable, Identifiable {
    case assessment, scheduling, documents, reply, other
    var id: String { rawValue }
    var title: String {
        switch self {
        case .assessment: "Test or assignment"
        case .scheduling: "Choose a time"
        case .documents: "Send documents"
        case .reply: "Reply"
        case .other: "Other"
        }
    }
}

/// Acknowledged and Completed are separate states (proposal: Messages and reminders).
nonisolated enum TaskState: String, Codable {
    case open, acknowledged, done
}

/// What an update did. Maps to alert levels L3/L4 in the spec.
nonisolated enum UpdateKind: String, Codable, CaseIterable {
    case confirmation, reply, invitation, assessment, rejection, note, unclear
    var isWorthReading: Bool { self == .reply || self == .invitation || self == .assessment || self == .unclear }
}

nonisolated enum MailProvider: String, Codable, CaseIterable, Identifiable {
    case gmail, mail163
    var id: String { rawValue }
    var title: String { self == .gmail ? "Gmail" : "163 Mail" }
}

nonisolated enum MailStatus: String, Codable {
    case connected, syncing, failed
}

nonisolated enum ExperienceKind: String, Codable, CaseIterable, Identifiable {
    case work, project, skills, education, example
    var id: String { rawValue }
    var title: String {
        switch self {
        case .work: "Work"
        case .project: "Projects"
        case .skills: "Skills"
        case .education: "Education"
        case .example: "Interview examples"
        }
    }
    var singular: String {
        switch self {
        case .work: "Work"
        case .project: "Project"
        case .skills: "Skills"
        case .education: "Education"
        case .example: "Example"
        }
    }
}

nonisolated enum ExperienceSource: String, Codable {
    case typed, voice, file
}

// MARK: - Models

@Model
final class JobApplication {
    var company: String
    var role: String
    var stageRaw: String
    var source: String
    var appliedAt: Date
    var repliedAt: Date?
    var notes: String
    var links: [String]
    var jobDescription: String
    var interviewAt: Date?
    var interviewDetail: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \AppTask.application) var tasks: [AppTask] = []
    @Relationship(deleteRule: .cascade, inverse: \ApplicationUpdate.application) var updates: [ApplicationUpdate] = []
    @Relationship(deleteRule: .cascade, inverse: \PrepQuestion.application) var questions: [PrepQuestion] = []

    init(company: String, role: String, stage: Stage = .waiting, source: String = "", appliedAt: Date = .now,
         repliedAt: Date? = nil, notes: String = "", links: [String] = [], jobDescription: String = "",
         interviewAt: Date? = nil, interviewDetail: String = "") {
        self.company = company
        self.role = role
        self.stageRaw = stage.rawValue
        self.source = source
        self.appliedAt = appliedAt
        self.repliedAt = repliedAt
        self.notes = notes
        self.links = links
        self.jobDescription = jobDescription
        self.interviewAt = interviewAt
        self.interviewDetail = interviewDetail
        self.createdAt = .now
    }

    var stage: Stage {
        get { Stage(rawValue: stageRaw) ?? .waiting }
        set { stageRaw = newValue.rawValue }
    }

    var initial: String { String(company.prefix(1)).uppercased() }
    var hasReply: Bool { repliedAt != nil }
    var hasTask: Bool { !tasks.isEmpty }
    var reachedInterview: Bool { stage == .interview || stage == .offer }
    var openTasks: [AppTask] { tasks.filter { $0.state != .done }.sorted { ($0.dueAt ?? .distantFuture) < ($1.dueAt ?? .distantFuture) } }
    var sortedUpdates: [ApplicationUpdate] { updates.sorted { $0.date > $1.date } }

    /// Short line used in the Applications list.
    var listSummary: String {
        if let task = openTasks.first { return "\(role) · \(task.title)" }
        if stage == .closed { return "\(role) · Not moving forward" }
        if let latest = sortedUpdates.first, latest.kind.isWorthReading { return "\(role) · \(latest.title) \(latest.date.relativeShort)" }
        return "\(role) · Applied \(appliedAt.formatted(.dateTime.month(.abbreviated).day()))"
    }
}

@Model
final class AppTask {
    var uid: UUID = UUID()
    var title: String
    var details: String
    var steps: [String]
    var dueAt: Date?
    var stateRaw: String
    var kindRaw: String
    var sourceSender: String
    var sourceDate: Date?
    var sourceProviderRaw: String?
    var sourceOriginalText: String
    var createdAt: Date
    var acknowledgedAt: Date?
    var completedAt: Date?
    var application: JobApplication?

    init(title: String, details: String = "", steps: [String] = [], dueAt: Date? = nil, kind: TaskKind = .other,
         sourceSender: String = "", sourceDate: Date? = nil, sourceProvider: MailProvider? = nil, sourceOriginalText: String = "") {
        self.title = title
        self.details = details
        self.steps = steps
        self.dueAt = dueAt
        self.stateRaw = TaskState.open.rawValue
        self.kindRaw = kind.rawValue
        self.sourceSender = sourceSender
        self.sourceDate = sourceDate
        self.sourceProviderRaw = sourceProvider?.rawValue
        self.sourceOriginalText = sourceOriginalText
        self.createdAt = .now
    }

    var state: TaskState {
        get { TaskState(rawValue: stateRaw) ?? .open }
        set { stateRaw = newValue.rawValue }
    }
    var kind: TaskKind {
        get { TaskKind(rawValue: kindRaw) ?? .other }
        set { kindRaw = newValue.rawValue }
    }
    var sourceProvider: MailProvider? { sourceProviderRaw.flatMap(MailProvider.init(rawValue:)) }
    var isManual: Bool { sourceSender.isEmpty }
}

@Model
final class ApplicationUpdate {
    var date: Date
    var kindRaw: String
    var title: String
    var summary: String
    var originalText: String
    var providerRaw: String?
    /// For Gmail, a link that opens the message in Gmail. 163 Mail has none, so the saved text is shown instead.
    var messageLink: String?
    var application: JobApplication?

    init(date: Date, kind: UpdateKind, title: String, summary: String = "", originalText: String = "",
         provider: MailProvider? = nil, messageLink: String? = nil) {
        self.date = date
        self.kindRaw = kind.rawValue
        self.title = title
        self.summary = summary
        self.originalText = originalText
        self.providerRaw = provider?.rawValue
        self.messageLink = messageLink
    }

    var kind: UpdateKind { UpdateKind(rawValue: kindRaw) ?? .note }
    var provider: MailProvider? { providerRaw.flatMap(MailProvider.init(rawValue:)) }
    var hasOriginal: Bool { !originalText.isEmpty || messageLink != nil }
}

@Model
final class ExperienceEntry {
    var title: String
    var kindRaw: String
    var period: String
    var background: String
    var role: String
    var actions: String
    var result: String
    var sourceRaw: String
    /// The untouched transcript or imported document text.
    var originalText: String
    var sourceFileName: String
    var createdAt: Date
    var updatedAt: Date

    init(title: String, kind: ExperienceKind, period: String = "", background: String = "", role: String = "",
         actions: String = "", result: String = "", source: ExperienceSource = .typed, originalText: String = "",
         sourceFileName: String = "") {
        self.title = title
        self.kindRaw = kind.rawValue
        self.period = period
        self.background = background
        self.role = role
        self.actions = actions
        self.result = result
        self.sourceRaw = source.rawValue
        self.originalText = originalText
        self.sourceFileName = sourceFileName
        self.createdAt = .now
        self.updatedAt = .now
    }

    var kind: ExperienceKind {
        get { ExperienceKind(rawValue: kindRaw) ?? .project }
        set { kindRaw = newValue.rawValue }
    }
    var source: ExperienceSource { ExperienceSource(rawValue: sourceRaw) ?? .typed }

    /// Fields the library marks for the user to fill in. Skills and education don't need a result.
    var missingFields: [String] {
        guard kind == .work || kind == .project || kind == .example else { return [] }
        var missing: [String] = []
        if background.trimmed.isEmpty { missing.append("Background") }
        if role.trimmed.isEmpty { missing.append("Your role") }
        if actions.trimmed.isEmpty { missing.append("What you did") }
        if result.trimmed.isEmpty { missing.append("Result") }
        return missing
    }

    var searchableText: String { [title, period, background, role, actions, result].joined(separator: " ") }
}

@Model
final class PrepQuestion {
    var question: String
    var draft: String
    var language: String
    var length: String
    var tone: String
    var usedExperienceTitles: [String]
    var missingNote: String
    var generatedOffline: Bool
    var savedAt: Date
    var application: JobApplication?

    init(question: String, draft: String = "", language: String = "English", length: String = "About 1 min",
         tone: String = "Confident", usedExperienceTitles: [String] = [], missingNote: String = "", generatedOffline: Bool = true) {
        self.question = question
        self.draft = draft
        self.language = language
        self.length = length
        self.tone = tone
        self.usedExperienceTitles = usedExperienceTitles
        self.missingNote = missingNote
        self.generatedOffline = generatedOffline
        self.savedAt = .now
    }
}

@Model
final class MailAccount {
    var providerRaw: String
    var address: String
    var lastCheckedAt: Date?
    var isPaused: Bool
    var statusRaw: String
    var connectedAt: Date
    /// Highest inbox UID already read, so each check only reads newer mail.
    var lastSeenUID: Int = 0
    /// Job emails found by the last check, shown in Settings.
    var lastFoundCount: Int = 0

    init(provider: MailProvider, address: String) {
        self.providerRaw = provider.rawValue
        self.address = address
        self.isPaused = false
        self.statusRaw = MailStatus.connected.rawValue
        self.connectedAt = .now
    }

    var provider: MailProvider { MailProvider(rawValue: providerRaw) ?? .gmail }
    var status: MailStatus {
        get { MailStatus(rawValue: statusRaw) ?? .connected }
        set { statusRaw = newValue.rawValue }
    }
}

// MARK: - Helpers

nonisolated extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

nonisolated extension Date {
    /// "4 min ago", "2d ago"
    var relativeShort: String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: self, relativeTo: .now)
    }
}
