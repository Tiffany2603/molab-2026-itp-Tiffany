import SwiftUI
import SwiftData

/// Mock interview: questions are written from the experience library (and the job description when
/// practicing for an application). The user answers by typing or speaking, then asks for feedback
/// or a suggested answer. All AI work goes through `AIServices.current`.
struct MockInterviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var library: [ExperienceEntry]
    @Query(sort: \JobApplication.appliedAt, order: .reverse) private var applications: [JobApplication]

    @State private var phase: Phase = .setup
    @State private var target: JobApplication?
    @State private var count = 5
    @State private var questions: [MockQuestion] = []
    @State private var index = 0
    @State private var answers: [UUID: String] = [:]
    @State private var loading = false
    @State private var error: String?

    enum Phase { case setup, practice, summary }

    /// Applications worth practicing for: interviews and tests first, closed ones left out.
    private var candidates: [JobApplication] {
        let open = applications.filter { $0.stage != .closed }
        let soon = open.filter { $0.stage == .interview || $0.stage == .test || $0.stage == .offer }
        let rest = open.filter { $0.stage == .waiting }
        return Array((soon + rest).prefix(6))
    }

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .setup: setup
                case .practice: practice
                case .summary: summary
                }
            }
            .navigationTitle("Mock interview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(phase == .summary ? "Done" : "Close") { dismiss() } }
            }
        }
    }

    // MARK: Setup

    private var setup: some View {
        ScreenScroll {
            Text("Practice with questions written from your experience library. Answer by typing or speaking, then get feedback or a suggested answer.")
                .font(.bodyApp).foregroundStyle(Color.inkSecondary).padding(.top, 4)

            SectionHeader(title: "Practice for")
            VStack(spacing: 0) {
                targetRow(nil, title: "General practice", subtitle: "Common questions, no specific job")
                ForEach(candidates) { app in
                    RowDivider()
                    targetRow(app, title: app.company, subtitle: "\(app.role) · \(app.stage.title)")
                }
            }
            .surfaceCard()

            SectionHeader(title: "Questions")
            Picker("Number of questions", selection: $count) {
                ForEach([3, 5, 8], id: \.self) { Text("\($0)").tag($0) }
            }
            .pickerStyle(.segmented)

            if library.isEmpty {
                ErrorBox(text: "Your library is empty, so questions will be general. Add a project or job first for questions about your own work.")
            }
            if let error { ErrorBox(text: error) }

            Button { Task { await start() } } label: {
                if loading { ProgressView().tint(.white) } else { Text("Start practice") }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(loading)
            .padding(.top, 4)

            Text(AIServices.current.isConnected
                 ? "Questions and feedback come from AI, using only what’s in your library."
                 : "AI isn’t connected yet, so questions come from templates filled in with your library, and feedback uses simple checks.")
                .font(.captionApp).foregroundStyle(Color.inkSecondary)
        }
    }

    private func targetRow(_ app: JobApplication?, title: String, subtitle: String) -> some View {
        let selected = target?.persistentModelID == app?.persistentModelID
        return Button { withAnimation(.snappy) { target = app } } label: {
            HStack(spacing: 12) {
                if let app { InitialTile(text: app.initial, size: 40) } else {
                    Image(systemName: "sparkles").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.mintDeep)
                        .frame(width: 40, height: 40).background(Color.mintTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.bodyStrong).foregroundStyle(Color.ink)
                    Text(subtitle).font(.captionApp).foregroundStyle(Color.inkSecondary).lineLimit(1)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22)).foregroundStyle(selected ? Color.mintDeep : Color.neutralStage)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func start() async {
        loading = true
        error = nil
        defer { loading = false }
        let jd = target?.jobDescription ?? ""
        let picks = ExperienceRetriever.rank(library, question: target?.role ?? "", jobDescription: jd, limit: 3)
        let request = MockInterviewRequest(company: target?.company ?? "", role: target?.role ?? "",
                                           jobDescription: jd, experiences: picks.map(\.snippet), count: count)
        do {
            questions = try await AIServices.current.interviews.questions(for: request)
            answers = [:]
            index = 0
            withAnimation(.snappy) { phase = questions.isEmpty ? .setup : .practice }
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: Practice

    @ViewBuilder private var practice: some View {
        if questions.indices.contains(index) {
            let q = questions[index]
            ScreenScroll {
                ProgressView(value: Double(index + 1), total: Double(questions.count))
                    .tint(Color.mintRing)
                    .padding(.top, 4)
                    .accessibilityLabel("Question \(index + 1) of \(questions.count)")

                QuestionPracticeView(question: q, number: index + 1, total: questions.count, target: target, library: library,
                                     answer: Binding(get: { answers[q.id] ?? "" }, set: { answers[q.id] = $0 }))
                    .id(q.id)

                HStack(spacing: 10) {
                    if index > 0 {
                        Button("Previous") { withAnimation(.snappy) { index -= 1 } }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    Button(index + 1 < questions.count ? "Next question" : "Finish") {
                        withAnimation(.snappy) {
                            if index + 1 < questions.count { index += 1 } else { phase = .summary }
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .padding(.top, 4)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    // MARK: Summary

    private var answeredCount: Int { questions.filter { !(answers[$0.id] ?? "").trimmed.isEmpty }.count }

    private var summary: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 4) {
                Text("Practice done").font(.titleL1).foregroundStyle(Color.ink)
                Text("You answered \(answeredCount) of \(questions.count) questions.")
                    .font(.bodyApp).foregroundStyle(Color.inkSecondary)
            }
            .padding(.top, 4)

            VStack(spacing: 0) {
                ForEach(questions) { q in
                    let done = !(answers[q.id] ?? "").trimmed.isEmpty
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: done ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(done ? Color.mintDeep : Color.neutralStage)
                        Text(q.text).font(.bodyApp).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    if q.id != questions.last?.id { RowDivider() }
                }
            }
            .surfaceCard()

            if let target, answeredCount > 0 {
                SaveAllButton(target: target, questions: questions, answers: answers)
            }

            Button("Practice again") { withAnimation(.snappy) { phase = .setup } }
                .buttonStyle(SecondaryButtonStyle())
        }
    }
}

/// Saves every answered question to the application's interview prep.
private struct SaveAllButton: View {
    let target: JobApplication
    let questions: [MockQuestion]
    let answers: [UUID: String]
    @Environment(\.modelContext) private var context
    @State private var saved = false

    var body: some View {
        Button(saved ? "Saved to \(target.company) prep" : "Save answers to \(target.company) prep") {
            for q in questions {
                let answer = (answers[q.id] ?? "").trimmed
                guard !answer.isEmpty else { continue }
                if let existing = target.questions.first(where: { $0.question == q.text }) {
                    existing.draft = answer
                    existing.savedAt = .now
                } else {
                    target.questions.append(PrepQuestion(question: q.text, draft: answer, generatedOffline: false))
                }
            }
            try? context.save()
            saved = true
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(saved)
        .sensoryFeedback(.success, trigger: saved)
    }
}

/// One question: answer it, get feedback, or see a suggested answer.
private struct QuestionPracticeView: View {
    let question: MockQuestion
    let number: Int
    let total: Int
    let target: JobApplication?
    let library: [ExperienceEntry]
    @Binding var answer: String

    @State private var transcriber = SpeechTranscriber()
    @State private var answerBeforeRecording = ""
    @State private var feedback: AnswerFeedback?
    @State private var suggestion: AnswerDraft?
    @State private var working: Work?
    @State private var error: String?
    @FocusState private var answerFocused: Bool

    enum Work { case feedback, suggestion }

    /// The entry the question came from goes first, then the best matches.
    private var relevant: [ExperienceEntry] {
        let ranked = ExperienceRetriever.rank(library, question: question.text, jobDescription: target?.jobDescription ?? "")
        guard let source = library.first(where: { $0.title == question.basedOn }) else { return ranked }
        return [source] + ranked.filter { $0.persistentModelID != source.persistentModelID }.prefix(1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Question \(number) of \(total)").font(.labelApp).foregroundStyle(Color.inkSecondary)
                    Spacer()
                    TagChip(text: question.category.rawValue, style: .mint)
                }
                Text(question.text).font(.section).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                if let basedOn = question.basedOn {
                    Text("From your library: \(basedOn)").font(.captionApp).foregroundStyle(Color.inkSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18).surfaceCard(radius: Layout.l1Radius)

            answerCard

            switch transcriber.status {
            case .denied: ErrorBox(text: "Microphone or speech access is off. Turn it on in Settings → Job Assistant, or type instead.")
            case .unavailable: ErrorBox(text: "Speech recognition isn’t available right now. You can type instead.")
            case .failed(let message): ErrorBox(text: message)
            default: EmptyView()
            }
            if let error { ErrorBox(text: error) }

            HStack(spacing: 10) {
                Button { Task { await getFeedback() } } label: {
                    Label("Get feedback", systemImage: "checklist")
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(answer.trimmed.isEmpty || working != nil)

                Button { Task { await getSuggestion() } } label: {
                    Label("Suggested answer", systemImage: "text.bubble")
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(working != nil)
            }

            if working != nil { ProgressView().frame(maxWidth: .infinity, minHeight: 44) }
            if let feedback { feedbackCard(feedback) }
            if let suggestion { suggestionCard(suggestion) }
        }
        .onChange(of: transcriber.transcript) { _, spoken in
            guard transcriber.isRecording else { return }
            answer = [answerBeforeRecording, spoken].filter { !$0.isEmpty }.joined(separator: " ")
        }
        .onDisappear { transcriber.stop() }
    }

    private var answerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Your answer").font(.bodyStrong).foregroundStyle(Color.ink)
                Spacer()
                Button {
                    Task {
                        if transcriber.isRecording { transcriber.stop() } else {
                            answerBeforeRecording = answer.trimmed
                            transcriber.transcript = ""
                            await transcriber.start()
                        }
                    }
                } label: {
                    Label(transcriber.isRecording ? "Stop" : "Speak", systemImage: transcriber.isRecording ? "stop.fill" : "mic.fill")
                        .font(.labelApp)
                        .foregroundStyle(transcriber.isRecording ? Color.coralText : Color.mintDeep)
                        .padding(.horizontal, 12).frame(minHeight: 36)
                        .background(Capsule().fill(transcriber.isRecording ? Color.coralSoft : Color.mintTint))
                }
                .buttonStyle(.plain)
                .frame(minHeight: 44)
            }
            TextField("Type your answer, or tap Speak.", text: $answer, axis: .vertical)
                .font(.bodyApp).foregroundStyle(Color.ink).lineLimit(5...14)
                .focused($answerFocused)
            if !answer.isEmpty {
                let n = answer.split(whereSeparator: \.isWhitespace).count
                Text("\(n) word\(n == 1 ? "" : "s")")
                    .font(.microApp).foregroundStyle(Color.inkSecondary)
            }
        }
        .padding(18).surfaceCard()
    }

    private func feedbackCard(_ f: AnswerFeedback) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Feedback").font(.bodyStrong).foregroundStyle(Color.ink)
            ForEach(f.strengths, id: \.self) { line in
                Label { Text(line).font(.bodyApp).foregroundStyle(Color.ink) } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.mintDeep)
                }
            }
            ForEach(f.improvements, id: \.self) { line in
                Label { Text(line).font(.bodyApp).foregroundStyle(Color.ink) } icon: {
                    Image(systemName: "arrow.up.right.circle.fill").foregroundStyle(Color.coralRing)
                }
            }
            if f.generatedOffline && !AIServices.current.isConnected {
                Text("AI isn’t connected yet, so this checks length, numbers, ownership and outcome only.")
                    .font(.captionApp).foregroundStyle(Color.inkSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18).surfaceCard()
    }

    private func suggestionCard(_ s: AnswerDraft) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Suggested answer").font(.bodyStrong).foregroundStyle(Color.ink)
            if s.text.isEmpty {
                Text(s.missingNote).font(.bodyApp).foregroundStyle(Color.inkSecondary)
            } else {
                Text(s.text).font(.bodyApp).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                if !s.usedExperienceTitles.isEmpty {
                    Text("Based on").font(.microApp).foregroundStyle(Color.inkSecondary)
                    FlowLayout(spacing: 6) { ForEach(s.usedExperienceTitles, id: \.self) { TagChip(text: $0) } }
                }
                if !s.missingNote.isEmpty {
                    Text(s.missingNote).font(.captionApp).foregroundStyle(Color.coralTextSecondary)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.coralSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                if s.generatedOffline && !AIServices.current.isConnected {
                    Text("AI isn’t connected yet, so this only rearranges what’s in your library.")
                        .font(.captionApp).foregroundStyle(Color.inkSecondary)
                }
                Button("Use as my answer") { answer = s.text }
                    .font(.labelApp).foregroundStyle(Color.mintDeep)
                    .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18).surfaceCard()
    }

    private func getFeedback() async {
        transcriber.stop()
        answerFocused = false
        working = .feedback
        error = nil
        defer { working = nil }
        do {
            let result = try await AIServices.current.interviews.review(answer: answer, to: question,
                                                                         experiences: relevant.map(\.snippet))
            withAnimation(.snappy) { feedback = result }
        } catch { self.error = error.localizedDescription }
    }

    private func getSuggestion() async {
        transcriber.stop()
        answerFocused = false
        working = .suggestion
        error = nil
        defer { working = nil }
        let request = AnswerRequest(question: question.text, company: target?.company ?? "", role: target?.role ?? "",
                                    jobDescription: target?.jobDescription ?? "", experiences: relevant.map(\.snippet),
                                    options: AnswerOptions())
        do {
            let result = try await AIServices.current.answers.draft(request)
            withAnimation(.snappy) { suggestion = result }
        } catch { self.error = error.localizedDescription }
    }
}
