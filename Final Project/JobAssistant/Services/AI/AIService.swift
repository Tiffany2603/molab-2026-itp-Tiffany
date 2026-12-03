import Foundation

// AI is NOT connected in this build. Every AI feature goes through the protocols below.
// `AIServices.current` returns offline implementations that use simple local rules, so the
// app works end to end. To connect a real model later, implement these protocols in
// `RemoteAIClient` (calls our own backend over HTTPS; the API key stays on the server)
// and switch `AIServices.current` to it.

// MARK: - Email analysis

struct IncomingEmail: Sendable {
    var from: String
    var subject: String
    var body: String
    var receivedAt: Date
    var provider: MailProvider
}

struct EmailAnalysis: Sendable, Equatable {
    var isJobRelated: Bool
    var company: String?
    var role: String?
    var updateKind: UpdateKind
    var summary: String
    var requiredAction: String?
    var deadline: Date?
    /// Set when the company, deadline or meaning is unclear and the user should check.
    var needsUserCheck: Bool
}

protocol EmailAnalyzing: Sendable {
    func analyze(_ email: IncomingEmail) async throws -> EmailAnalysis
}

// MARK: - Experience organizing (voice or file → structured entry)

struct OrganizedExperience: Sendable, Equatable {
    var title: String
    var kind: ExperienceKind
    var background: String
    var role: String
    var actions: String
    var result: String
}

protocol ExperienceOrganizing: Sendable {
    func organize(_ text: String) async throws -> OrganizedExperience
}

// MARK: - Interview answers

struct AnswerOptions: Sendable, Equatable {
    var language: String = "English"
    var length: String = "About 1 min"
    var tone: String = "Confident"
    static let languages = ["English", "中文"]
    static let lengths = ["About 30 sec", "About 1 min", "About 2 min"]
    static let tones = ["Confident", "Warm", "Direct"]
}

struct ExperienceSnippet: Sendable, Equatable {
    var title: String
    var background: String
    var role: String
    var actions: String
    var result: String
}

struct AnswerRequest: Sendable {
    var question: String
    var company: String
    var role: String
    var jobDescription: String
    var experiences: [ExperienceSnippet]
    var options: AnswerOptions
}

struct AnswerDraft: Sendable, Equatable {
    var text: String
    var usedExperienceTitles: [String]
    /// Asks for details instead of inventing responsibilities or results.
    var missingNote: String
    var generatedOffline: Bool
}

protocol AnswerDrafting: Sendable {
    func draft(_ request: AnswerRequest) async throws -> AnswerDraft
}

// MARK: - Mock interview (questions from your library, feedback on your answer)

struct MockInterviewRequest: Sendable {
    var company: String          // empty = general practice
    var role: String
    var jobDescription: String
    var experiences: [ExperienceSnippet]
    var count: Int
}

struct MockQuestion: Sendable, Equatable, Identifiable {
    enum Category: String, Sendable { case behavioral = "Behavioral", project = "Project", roleFit = "Role fit", skills = "Skills" }
    var id = UUID()
    var text: String
    var category: Category
    /// The library entry this question was written from, if any.
    var basedOn: String?
}

struct AnswerFeedback: Sendable, Equatable {
    var strengths: [String]
    var improvements: [String]
    var generatedOffline: Bool
}

protocol InterviewCoaching: Sendable {
    /// Writes practice questions from the user's library and the job description.
    func questions(for request: MockInterviewRequest) async throws -> [MockQuestion]
    /// Reviews the user's own answer. Never rewrites it with invented facts.
    func review(answer: String, to question: MockQuestion, experiences: [ExperienceSnippet]) async throws -> AnswerFeedback
}

// MARK: - Registry

enum AIError: LocalizedError {
    case notConnected
    var errorDescription: String? { "AI isn’t connected in this build yet." }
}

struct AIServices: Sendable {
    var emails: any EmailAnalyzing
    var experiences: any ExperienceOrganizing
    var answers: any AnswerDrafting
    var interviews: any InterviewCoaching
    var isConnected: Bool

    /// Swap to `.remote(baseURL:)` once the backend exists.
    static let current = AIServices.offline

    static let offline = AIServices(emails: OfflineEmailAnalyzer(), experiences: OfflineExperienceOrganizer(),
                                    answers: OfflineAnswerDrafter(), interviews: OfflineInterviewCoach(), isConnected: false)

    static func remote(baseURL: URL) -> AIServices {
        let client = RemoteAIClient(baseURL: baseURL)
        return AIServices(emails: client, experiences: client, answers: client, interviews: client, isConnected: true)
    }
}

/// Placeholder for the real connection. Requests go to our own backend (Cloud Functions),
/// which holds the model API key. Not wired up yet.
struct RemoteAIClient: EmailAnalyzing, ExperienceOrganizing, AnswerDrafting, InterviewCoaching {
    let baseURL: URL
    func analyze(_ email: IncomingEmail) async throws -> EmailAnalysis { throw AIError.notConnected }
    func organize(_ text: String) async throws -> OrganizedExperience { throw AIError.notConnected }
    func draft(_ request: AnswerRequest) async throws -> AnswerDraft { throw AIError.notConnected }
    func questions(for request: MockInterviewRequest) async throws -> [MockQuestion] { throw AIError.notConnected }
    func review(answer: String, to question: MockQuestion, experiences: [ExperienceSnippet]) async throws -> AnswerFeedback {
        throw AIError.notConnected
    }
}
