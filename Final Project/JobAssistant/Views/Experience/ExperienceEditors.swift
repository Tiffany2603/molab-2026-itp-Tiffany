import SwiftUI
import SwiftData

/// Detail = editable entry with missing fields marked, plus the original source.
struct ExperienceDetailView: View {
    @Bindable var entry: ExperienceEntry
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var confirmDelete = false

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.title).font(.titleL1).foregroundStyle(Color.ink)
                Text([entry.kind.singular, entry.period].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.captionApp).foregroundStyle(Color.inkSecondary)
            }
            .padding(.leading, 4).padding(.top, 4)

            if !entry.missingFields.isEmpty {
                ErrorBox(text: "Missing: \(entry.missingFields.joined(separator: ", ")). Answers leave these out until you add them.")
            }

            VStack(alignment: .leading, spacing: 14) {
                field("Background", entry.background)
                field("Your role", entry.role)
                field(entry.kind == .skills ? "Skills" : entry.kind == .education ? "Details" : "What you did", entry.actions)
                if entry.kind == .work || entry.kind == .project || entry.kind == .example {
                    field("Result", entry.result)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18).surfaceCard()

            if !entry.originalText.isEmpty {
                SectionHeader(title: entry.source == .voice ? "Original transcript" : "Original file")
                VStack(alignment: .leading, spacing: 6) {
                    if !entry.sourceFileName.isEmpty {
                        Label(entry.sourceFileName, systemImage: "doc").font(.labelApp).foregroundStyle(Color.ink)
                    }
                    Text(entry.originalText).font(.captionApp).foregroundStyle(Color.inkSecondary).lineLimit(12)
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18).surfaceCard()
            }

            Button("Edit") { editing = true }.buttonStyle(PrimaryButtonStyle()).padding(.top, 4)
            Button("Delete entry") { confirmDelete = true }.buttonStyle(DestructiveButtonStyle())
        }
        .navigationTitle(entry.kind.singular)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $editing) { ExperienceEditorView(entry: entry) }
        .confirmationDialog("Delete \(entry.title)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { context.delete(entry); dismiss() }
        }
    }

    private func field(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.microApp).foregroundStyle(Color.inkSecondary)
            Text(value.isEmpty ? "Not added yet" : value)
                .font(.bodyApp)
                .foregroundStyle(value.isEmpty ? Color.coralText : Color.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Used for typing, and for reviewing what voice or a file produced before saving.
struct ExperienceEditorView: View {
    let entry: ExperienceEntry?
    var draft: OrganizedExperience? = nil
    var source: ExperienceSource = .typed
    var originalText: String = ""
    var fileName: String = ""
    var onSaved: () -> Void = {}

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var kind: ExperienceKind = .project
    @State private var period = ""
    @State private var background = ""
    @State private var role = ""
    @State private var actions = ""
    @State private var result = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title, like Clinic check-in redesign", text: $title)
                    Picker("Type", selection: $kind) { ForEach(ExperienceKind.allCases) { Text($0.singular).tag($0) } }
                    TextField("When, like Spring 2026", text: $period)
                }
                Section {
                    TextField("Background: what was the situation?", text: $background, axis: .vertical).lineLimit(2...6)
                    TextField("Your role", text: $role, axis: .vertical).lineLimit(1...4)
                    TextField(kind == .skills ? "Skills, separated by commas" : "What you did", text: $actions, axis: .vertical).lineLimit(2...8)
                    if kind == .work || kind == .project || kind == .example {
                        TextField("Result, with numbers if you have them", text: $result, axis: .vertical).lineLimit(1...4)
                    }
                } footer: {
                    if source != .typed {
                        Text(AIServices.current.isConnected
                             ? "Organized by AI from your \(source == .voice ? "recording" : "file"). Check every field."
                             : "Sorted with simple rules from your \(source == .voice ? "recording" : "file"), because AI isn’t connected yet. Check every field.")
                    }
                }
            }
            .font(.bodyApp)
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle(entry == nil ? "New experience" : "Edit experience")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.disabled(title.trimmed.isEmpty) }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        if let e = entry {
            title = e.title; kind = e.kind; period = e.period; background = e.background
            role = e.role; actions = e.actions; result = e.result
        } else if let d = draft {
            title = d.title; kind = d.kind; background = d.background; role = d.role; actions = d.actions; result = d.result
        }
    }

    private func save() {
        let target = entry ?? ExperienceEntry(title: title, kind: kind, source: source, originalText: originalText, sourceFileName: fileName)
        target.title = title.trimmed
        target.kind = kind
        target.period = period.trimmed
        target.background = background.trimmed
        target.role = role.trimmed
        target.actions = actions.trimmed
        target.result = result.trimmed
        target.updatedAt = .now
        if entry == nil { context.insert(target) }
        onSaved()
        dismiss()
    }
}

struct VoiceCaptureView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var transcriber = SpeechTranscriber()
    @State private var organized: OrganizedExperience?
    @State private var reviewing = false

    var body: some View {
        NavigationStack {
            ScreenScroll {
                Text("Describe one experience out loud: what the situation was, what you did, and what changed.")
                    .font(.bodyApp).foregroundStyle(Color.inkSecondary).padding(.top, 4)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Transcript").font(.microApp).foregroundStyle(Color.inkSecondary)
                    TextField("Your words appear here. You can edit them.", text: $transcriber.transcript, axis: .vertical)
                        .font(.bodyApp).foregroundStyle(Color.ink).lineLimit(6...16)
                }
                .padding(18).surfaceCard()

                switch transcriber.status {
                case .denied: ErrorBox(text: "Microphone or speech access is off. Turn it on in Settings → Job Assistant.")
                case .unavailable: ErrorBox(text: "Speech recognition isn’t available right now. You can type instead.")
                case .failed(let message): ErrorBox(text: message)
                default: EmptyView()
                }

                Button {
                    Task {
                        if transcriber.isRecording { transcriber.stop() } else { await transcriber.start() }
                    }
                } label: {
                    Label(transcriber.isRecording ? "Stop recording" : (transcriber.transcript.isEmpty ? "Start recording" : "Keep recording"),
                          systemImage: transcriber.isRecording ? "stop.fill" : "mic.fill")
                }
                .buttonStyle(PrimaryButtonStyle())

                Button("Organize into an entry") {
                    transcriber.stop()
                    Task {
                        organized = try? await AIServices.current.experiences.organize(transcriber.transcript)
                        reviewing = organized != nil
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(transcriber.transcript.trimmed.isEmpty || transcriber.isRecording)
            }
            .navigationTitle("Speak")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { transcriber.stop(); dismiss() } } }
            .sheet(isPresented: $reviewing) {
                ExperienceEditorView(entry: nil, draft: organized, source: .voice, originalText: transcriber.transcript) { dismiss() }
            }
        }
    }
}

struct FileImportView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var picking = false
    @State private var text = ""
    @State private var fileName = ""
    @State private var error: String?
    @State private var organized: OrganizedExperience?
    @State private var reviewing = false

    var body: some View {
        NavigationStack {
            ScreenScroll {
                Text("Import a resume or project write-up. The original file’s text is kept with the entry.")
                    .font(.bodyApp).foregroundStyle(Color.inkSecondary).padding(.top, 4)
                Button { picking = true } label: { Label(fileName.isEmpty ? "Choose a file" : "Choose another file", systemImage: "doc.badge.arrow.up") }
                    .buttonStyle(PrimaryButtonStyle())
                Text("PDF, TXT and Markdown can be read now. Word and Pages files need exporting as PDF first.")
                    .font(.captionApp).foregroundStyle(Color.inkSecondary)

                if let error { ErrorBox(text: error) }

                if !text.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(fileName, systemImage: "doc").font(.labelApp).foregroundStyle(Color.ink)
                        Text(text).font(.captionApp).foregroundStyle(Color.inkSecondary).lineLimit(14)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18).surfaceCard()

                    Button("Organize into an entry") {
                        Task {
                            organized = try? await AIServices.current.experiences.organize(text)
                            reviewing = organized != nil
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
            }
            .navigationTitle("Import")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .fileImporter(isPresented: $picking, allowedContentTypes: DocumentImporter.allowedTypes) { result in
                switch result {
                case .success(let url):
                    do {
                        text = try DocumentImporter.extractText(from: url)
                        fileName = url.lastPathComponent
                        error = nil
                    } catch {
                        self.error = error.localizedDescription
                        text = ""
                    }
                case .failure(let e):
                    error = e.localizedDescription
                }
            }
            .sheet(isPresented: $reviewing) {
                ExperienceEditorView(entry: nil, draft: organized, source: .file, originalText: text, fileName: fileName) { dismiss() }
            }
        }
    }
}
