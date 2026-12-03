import SwiftUI
import SwiftData

struct InterviewPrepView: View {
    @Bindable var application: JobApplication
    @Query private var library: [ExperienceEntry]
    @State private var selected: PrepQuestion?
    @State private var newQuestion = ""
    @State private var showingJD = false
    @FocusState private var askFocused: Bool

    private var sortedQuestions: [PrepQuestion] { application.questions.sorted { $0.savedAt > $1.savedAt } }

    var body: some View {
        ScreenScroll {
            context

            VStack(alignment: .leading, spacing: 10) {
                Text("Ask a question you might get").font(.labelApp).foregroundStyle(Color.inkSecondary)
                TextField("Tell me about a time…", text: $newQuestion, axis: .vertical)
                    .font(.section).foregroundStyle(Color.ink).lineLimit(1...4)
                    .focused($askFocused)
                    .submitLabel(.done)
                Button("Add question") { addQuestion() }
                    .font(.labelApp).foregroundStyle(Color.mintDeep)
                    .disabled(newQuestion.trimmed.isEmpty)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18).surfaceCard()

            if let q = selected ?? sortedQuestions.first {
                AnswerCard(question: q, application: application, library: library)
                    .id(q.persistentModelID)
            }

            if sortedQuestions.count > 1 {
                SectionHeader(title: "Saved questions")
                VStack(spacing: 0) {
                    ForEach(sortedQuestions) { q in
                        Button { withAnimation(.snappy) { selected = q } } label: {
                            HStack {
                                Text(q.question).font(.bodyApp).foregroundStyle(Color.ink).lineLimit(2).multilineTextAlignment(.leading)
                                Spacer()
                                if q.draft.isEmpty { TagChip(text: "No answer yet", style: .coral) }
                            }
                            .padding(.horizontal, 18).padding(.vertical, 14).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if q.persistentModelID != sortedQuestions.last?.persistentModelID { RowDivider() }
                    }
                }
                .surfaceCard()
            }
        }
        .navigationTitle("Interview prep")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingJD) { JobDescriptionSheet(application: application) }
    }

    private var context: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                if let at = application.interviewAt { DateTile(date: at) } else { InitialTile(text: application.initial, size: 46) }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(application.company) · \(application.role)").font(.bodyStrong).foregroundStyle(Color.ink)
                    Text(interviewLine).font(.captionApp).foregroundStyle(Color.inkSecondary)
                }
            }
            HStack(spacing: 8) {
                Button { showingJD = true } label: { TagChip(text: application.jobDescription.isEmpty ? "Add job description" : "Job description") }
                    .buttonStyle(.plain)
                if !application.notes.isEmpty { TagChip(text: "Notes") }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18).surfaceCard(radius: Layout.l1Radius)
    }

    private var interviewLine: String {
        guard let at = application.interviewAt else { return "No interview scheduled yet" }
        return [at.formatted(.dateTime.weekday(.wide).hour().minute()), application.interviewDetail].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func addQuestion() {
        let q = PrepQuestion(question: newQuestion.trimmed)
        application.questions.append(q)
        newQuestion = ""
        askFocused = false
        withAnimation(.snappy) { selected = q }
    }
}

private struct AnswerCard: View {
    @Bindable var question: PrepQuestion
    let application: JobApplication
    let library: [ExperienceEntry]
    @State private var options = AnswerOptions()
    @State private var working = false
    @State private var editing = false
    @State private var error: String?
    @State private var saved = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(question.question).font(.section).foregroundStyle(Color.ink)

            HStack {
                Text("Draft answer").font(.bodyStrong).foregroundStyle(Color.ink)
                Spacer()
                Button(question.draft.isEmpty ? "Generate" : "Regenerate") { Task { await generate() } }
                    .font(.labelApp).foregroundStyle(Color.mintDeep).disabled(working)
            }

            HStack(spacing: 6) {
                optionMenu(AnswerOptions.languages, $options.language)
                optionMenu(AnswerOptions.lengths, $options.length)
                optionMenu(AnswerOptions.tones, $options.tone)
            }

            if working {
                ProgressView().frame(maxWidth: .infinity, minHeight: 60)
            } else if editing {
                TextField("Answer", text: $question.draft, axis: .vertical).font(.bodyApp).lineLimit(4...14)
                    .padding(12).background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.neutralStage))
            } else if question.draft.isEmpty {
                Text("Generate a draft from your experience library and the job description.")
                    .font(.bodyApp).foregroundStyle(Color.inkSecondary)
            } else {
                Text(question.draft).font(.bodyApp).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }

            if !question.usedExperienceTitles.isEmpty {
                Text("Based on").font(.microApp).foregroundStyle(Color.inkSecondary)
                FlowRow(items: question.usedExperienceTitles)
            }

            if !question.missingNote.isEmpty {
                Text(question.missingNote).font(.captionApp).foregroundStyle(Color.coralTextSecondary)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.coralSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if question.generatedOffline && !question.draft.isEmpty && !AIServices.current.isConnected {
                Text("AI isn’t connected yet, so this draft only rearranges what’s in your library.")
                    .font(.captionApp).foregroundStyle(Color.inkSecondary)
            }

            if let error { ErrorBox(text: error) }

            if !question.draft.isEmpty {
                HStack(spacing: 10) {
                    Button(saved ? "Saved" : "Save answer") {
                        editing = false
                        question.savedAt = .now
                        saved = true
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .sensoryFeedback(.success, trigger: saved)
                    Button(editing ? "Done editing" : "Edit") { editing.toggle(); saved = false }
                        .buttonStyle(SecondaryButtonStyle())
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18).surfaceCard()
        .onAppear {
            options = AnswerOptions(language: question.language, length: question.length, tone: question.tone)
        }
    }

    private func optionMenu(_ values: [String], _ binding: Binding<String>) -> some View {
        Menu {
            Picker("", selection: binding) { ForEach(values, id: \.self) { Text($0) } }
        } label: {
            TagChip(text: binding.wrappedValue, style: .mint)
        }
    }

    private func generate() async {
        working = true
        error = nil
        saved = false
        defer { working = false }
        let picks = ExperienceRetriever.rank(library, question: question.question, jobDescription: application.jobDescription)
        let request = AnswerRequest(question: question.question, company: application.company, role: application.role,
                                    jobDescription: application.jobDescription, experiences: picks.map(\.snippet), options: options)
        do {
            let draft = try await AIServices.current.answers.draft(request)
            question.draft = draft.text
            question.usedExperienceTitles = draft.usedExperienceTitles
            question.missingNote = draft.missingNote
            question.generatedOffline = draft.generatedOffline
            question.language = options.language
            question.length = options.length
            question.tone = options.tone
        } catch {
            self.error = error.localizedDescription
        }
    }
}

/// Chips that wrap onto new lines.
private struct FlowRow: View {
    let items: [String]
    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(items, id: \.self) { TagChip(text: $0) }
        }
    }
}

struct FlowLayout: SwiftUI.Layout {
    var spacing: CGFloat = 6
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > width, x > 0 { x = 0; y += rowH + spacing; rowH = 0 }
            x += s.width + spacing; rowH = max(rowH, s.height); maxX = max(maxX, x)
        }
        return CGSize(width: min(maxX, width), height: y + rowH)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: .unspecified)
            x += s.width + spacing; rowH = max(rowH, s.height)
        }
    }
}

private struct JobDescriptionSheet: View {
    @Bindable var application: JobApplication
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                TextField("Paste the job description", text: $application.jobDescription, axis: .vertical).lineLimit(8...30)
            }
            .font(.bodyApp)
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle("Job description")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
