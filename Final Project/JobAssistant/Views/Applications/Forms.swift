import SwiftUI
import SwiftData

/// Add or edit an application by hand (for offers that came by phone, chat or with no email).
struct ApplicationFormView: View {
    let application: JobApplication?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var company = ""
    @State private var role = ""
    @State private var stage: Stage = .waiting
    @State private var source = ""
    @State private var appliedAt = Date.now
    @State private var hasReply = false
    @State private var hasInterview = false
    @State private var interviewAt = Calendar.current.date(byAdding: .day, value: 3, to: .now) ?? .now
    @State private var interviewDetail = ""
    @State private var jobDescription = ""
    @State private var notes = ""
    @State private var linksText = ""

    private var canSave: Bool { !company.trimmed.isEmpty && !role.trimmed.isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Company", text: $company)
                    TextField("Role", text: $role)
                    Picker("Stage", selection: $stage) {
                        ForEach(Stage.allCases) { Text($0.title).tag($0) }
                    }
                    TextField("Source, like LinkedIn or a referral", text: $source)
                    DatePicker("Applied", selection: $appliedAt, displayedComponents: .date)
                    Toggle("They’ve replied", isOn: $hasReply)
                }
                Section("Interview") {
                    Toggle("Interview scheduled", isOn: $hasInterview)
                    if hasInterview {
                        DatePicker("When", selection: $interviewAt)
                        TextField("Where, like Video call", text: $interviewDetail)
                    }
                }
                Section("Job description") {
                    TextField("Paste the job description", text: $jobDescription, axis: .vertical).lineLimit(3...10)
                }
                Section("Notes and links") {
                    TextField("Notes", text: $notes, axis: .vertical).lineLimit(2...6)
                    TextField("Links, one per line", text: $linksText, axis: .vertical).lineLimit(1...4)
                        .textInputAutocapitalization(.never).keyboardType(.URL)
                }
            }
            .font(.bodyApp)
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle(application == nil ? "New application" : "Edit application")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.disabled(!canSave) }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let a = application else { return }
        company = a.company; role = a.role; stage = a.stage; source = a.source; appliedAt = a.appliedAt
        hasReply = a.hasReply; jobDescription = a.jobDescription; notes = a.notes; linksText = a.links.joined(separator: "\n")
        if let at = a.interviewAt { hasInterview = true; interviewAt = at; interviewDetail = a.interviewDetail }
    }

    private func save() {
        let target = application ?? JobApplication(company: company, role: role)
        target.company = company.trimmed
        target.role = role.trimmed
        target.stage = stage
        target.source = source.trimmed
        target.appliedAt = appliedAt
        if hasReply, target.repliedAt == nil { target.repliedAt = .now }
        if !hasReply { target.repliedAt = nil }
        target.interviewAt = hasInterview ? interviewAt : nil
        target.interviewDetail = hasInterview ? interviewDetail.trimmed : ""
        target.jobDescription = jobDescription.trimmed
        target.notes = notes.trimmed
        target.links = linksText.split(separator: "\n").map { String($0).trimmed }.filter { !$0.isEmpty }
        if application == nil {
            context.insert(target)
            target.updates.append(ApplicationUpdate(date: appliedAt, kind: .note, title: "Added by you"))
        }
        dismiss()
    }
}

/// Manual tasks follow the same reminder and completion rules as tasks from email.
struct TaskFormView: View {
    let application: JobApplication
    var task: AppTask? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var kind: TaskKind = .other
    @State private var hasDeadline = true
    @State private var dueAt = Calendar.current.date(byAdding: .day, value: 2, to: .now) ?? .now
    @State private var details = ""
    @State private var stepsText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What needs doing", text: $title)
                    Picker("Type", selection: $kind) { ForEach(TaskKind.allCases) { Text($0.title).tag($0) } }
                    Toggle("Deadline", isOn: $hasDeadline)
                    if hasDeadline { DatePicker("Due", selection: $dueAt) }
                }
                Section("Details") {
                    TextField("Where to submit, who to contact…", text: $details, axis: .vertical).lineLimit(1...4)
                    TextField("Steps, one per line", text: $stepsText, axis: .vertical).lineLimit(2...6)
                }
            }
            .font(.bodyApp)
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle(task == nil ? "New task" : "Edit task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.disabled(title.trimmed.isEmpty) }
            }
            .onAppear {
                guard let t = task else { return }
                title = t.title; kind = t.kind; details = t.details; stepsText = t.steps.joined(separator: "\n")
                if let d = t.dueAt { dueAt = d } else { hasDeadline = false }
            }
        }
    }

    private func save() {
        let target = task ?? AppTask(title: title)
        target.title = title.trimmed
        target.kind = kind
        target.dueAt = hasDeadline ? dueAt : nil
        target.details = details.trimmed
        target.steps = stepsText.split(separator: "\n").map { String($0).trimmed }.filter { !$0.isEmpty }
        if task == nil { application.tasks.append(target) }
        dismiss()
    }
}

struct NoteFormView: View {
    let application: JobApplication
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var summary = ""
    @State private var date = Date.now
    @State private var markReply = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("What happened, like Recruiter called", text: $title)
                TextField("Details", text: $summary, axis: .vertical).lineLimit(2...6)
                DatePicker("When", selection: $date)
                Toggle("This was a reply from the company", isOn: $markReply)
            }
            .font(.bodyApp)
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle("Add update")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        application.updates.append(ApplicationUpdate(date: date, kind: markReply ? .reply : .note,
                                                                     title: title.trimmed, summary: summary.trimmed))
                        if markReply, application.repliedAt == nil { application.repliedAt = date }
                        dismiss()
                    }
                    .disabled(title.trimmed.isEmpty)
                }
            }
        }
    }
}
