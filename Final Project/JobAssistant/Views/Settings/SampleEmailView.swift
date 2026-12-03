import SwiftUI
import SwiftData

/// Paste a job email to test the email → record → task flow without a mail server.
struct SampleEmailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(Router.self) private var router
    @State private var from = "Parallel Labs Recruiting"
    @State private var subject = "Next step: design exercise"
    @State private var body_ = "Hi Alex, thanks for applying. Please complete the take-home design exercise and submit it by tomorrow 6:00 PM."
    @State private var provider: MailProvider = .mail163
    @State private var result: EmailAnalysis?
    @State private var resultApp: JobApplication?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Mailbox", selection: $provider) { ForEach(MailProvider.allCases) { Text($0.title).tag($0) } }
                    TextField("From", text: $from)
                    TextField("Subject", text: $subject)
                    TextField("Body", text: $body_, axis: .vertical).lineLimit(4...12)
                } footer: {
                    Text(AIServices.current.isConnected ? "Analyzed by AI." : "AI isn’t connected yet, so simple keyword rules sort this email.")
                }
                if let result {
                    Section("Result") {
                        LabeledContent("Type", value: result.updateKind.rawValue.capitalized)
                        LabeledContent("Company", value: result.company ?? "Unclear")
                        LabeledContent("Action", value: result.requiredAction ?? "None")
                        LabeledContent("Deadline", value: result.deadline?.formatted(date: .abbreviated, time: .shortened) ?? "None found")
                        if result.needsUserCheck { Text("Marked for you to check.").foregroundStyle(Color.coralText) }
                        if let app = resultApp {
                            Button("Open \(app.company)") {
                                dismiss()
                                router.tab = .applications
                                router.applicationsPath.append(app)
                            }
                        }
                    }
                }
            }
            .font(.bodyApp)
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle("Try a sample email")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Process") { Task { await process() } }.disabled(body_.trimmed.isEmpty)
                }
            }
        }
    }

    private func process() async {
        let email = IncomingEmail(from: from, subject: subject, body: body_, receivedAt: .now, provider: provider)
        guard let analysis = try? await AIServices.current.emails.analyze(email) else { return }
        result = analysis
        resultApp = EmailIngestor.apply(analysis, from: email, in: context)
    }
}
