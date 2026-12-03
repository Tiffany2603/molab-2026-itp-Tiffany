import SwiftUI
import SwiftData

struct ApplicationDetailView: View {
    @Bindable var application: JobApplication
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var addingTask = false
    @State private var addingNote = false
    @State private var originalToShow: ApplicationUpdate?
    @State private var confirmDelete = false

    var body: some View {
        ScreenScroll {
            summaryCard

            let open = application.openTasks
            if !open.isEmpty {
                SectionHeader(title: "Needs you")
                ForEach(open) { task in
                    NavigationLink(value: task) {
                        if AlertLevel.of(task) == .l1 {
                            TaskCardL1(task: task, meta: task.details.isEmpty ? nil : task.details)
                        } else {
                            TaskRow(task: task)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            SectionHeader(title: "Updates", trailing: nil)
            timeline

            NavigationLink(value: PrepRoute(application: application)) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Interview prep").font(.bodyStrong).foregroundStyle(Color.ink)
                        Text(prepSubtitle).font(.captionApp).foregroundStyle(Color.inkSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                }
                .padding(.leading, 18).padding(.trailing, 16).padding(.vertical, 14)
                .surfaceCard()
            }
            .buttonStyle(.plain)

            if !application.notes.isEmpty || !application.links.isEmpty {
                SectionHeader(title: "Notes")
                VStack(alignment: .leading, spacing: 8) {
                    if !application.notes.isEmpty {
                        Text(application.notes).font(.bodyApp).foregroundStyle(Color.ink)
                    }
                    ForEach(application.links, id: \.self) { link in
                        if let url = URL(string: link) { Link(link, destination: url).font(.captionApp).lineLimit(1) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18).surfaceCard()
            }
        }
        .navigationTitle(application.company)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Edit application", systemImage: "pencil") { editing = true }
                    Button("Add task", systemImage: "checklist") { addingTask = true }
                    Button("Add note to timeline", systemImage: "text.badge.plus") { addingNote = true }
                    Menu("Move to stage") {
                        ForEach(Stage.allCases) { stage in
                            Button(stage.title) { application.stage = stage }
                        }
                    }
                    Divider()
                    Button("Delete application", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel("More actions")
            }
        }
        .sheet(isPresented: $editing) { ApplicationFormView(application: application) }
        .sheet(isPresented: $addingTask) { TaskFormView(application: application) }
        .sheet(isPresented: $addingNote) { NoteFormView(application: application) }
        .sheet(item: $originalToShow) { OriginalEmailView(update: $0) }
        .confirmationDialog("Delete \(application.company)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                context.delete(application)
                dismiss()
            }
        } message: {
            Text("Its tasks, updates and saved answers are deleted too.")
        }
    }

    private var prepSubtitle: String {
        let q = application.questions.count
        let parts = [application.jobDescription.isEmpty ? nil : "Job description",
                     q == 0 ? "No questions yet" : "\(q) question\(q == 1 ? "" : "s") saved"].compactMap { $0 }
        return parts.joined(separator: " · ")
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                InitialTile(text: application.initial, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(application.role).font(.titleL1).tracking(-0.3).foregroundStyle(Color.ink)
                    Text(appliedLine).font(.captionApp).foregroundStyle(Color.inkSecondary)
                }
            }
            StageTracker(stage: application.stage)
        }
        .padding(18)
        .surfaceCard(radius: Layout.l1Radius)
    }

    private var appliedLine: String {
        let date = application.appliedAt.formatted(.dateTime.month(.abbreviated).day())
        return application.source.isEmpty ? "Applied \(date)" : "Applied \(date) · via \(application.source)"
    }

    private var timeline: some View {
        VStack(alignment: .leading, spacing: 14) {
            if application.updates.isEmpty {
                Text("No updates yet. Updates from your email appear here.").font(.captionApp).foregroundStyle(Color.inkSecondary)
            }
            ForEach(application.sortedUpdates) { update in
                HStack(alignment: .top, spacing: 12) {
                    Text(update.date.formatted(.dateTime.month(.abbreviated).day()))
                        .font(.captionApp).foregroundStyle(Color.inkSecondary)
                        .frame(width: 48, alignment: .leading)
                    Circle().fill(dotColor(update.kind)).frame(width: 8, height: 8).padding(.top, 4)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(update.title).font(.labelApp)
                            .foregroundStyle(update.kind == .confirmation ? Color.inkSecondary : Color.ink)
                        if !update.summary.isEmpty {
                            Text(update.summary).font(.captionApp).foregroundStyle(Color.inkSecondary)
                        }
                        if update.hasOriginal {
                            Button("View original email") { originalToShow = update }
                                .font(.captionApp.weight(.semibold)).foregroundStyle(Color.mintDeep)
                                .buttonStyle(.plain)
                                .padding(.top, 2)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceCard()
    }

    private func dotColor(_ kind: UpdateKind) -> Color {
        switch kind {
        case .assessment: .coralRing
        case .reply, .invitation, .unclear: .sky
        case .rejection, .confirmation, .note: .neutralStage
        }
    }
}

struct StageTracker: View {
    let stage: Stage

    /// 0 = Applied … 3 = Offer; closed keeps whatever was reached and greys the rest.
    private var reached: Int {
        switch stage {
        case .waiting, .closed: 0
        case .test: 1
        case .interview: 2
        case .offer: 3
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(Stage.trackerSteps.enumerated()), id: \.offset) { i, name in
                let isNow = i == reached && stage != .closed && i > 0
                let done = i < reached || (i == 0)
                VStack(alignment: .leading, spacing: 6) {
                    Capsule().fill(isNow ? Color.coralRing : done ? Color.mintRing : Color.neutralStage).frame(height: 6)
                    Text(name).font(.microApp)
                        .foregroundStyle(isNow ? Color.coralText : done ? Color.mintDeep : Color.inkSecondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .overlay(alignment: .trailing) {
            if stage == .closed { StagePill(stage: .closed).offset(y: -18) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Stage: \(stage.title)")
    }
}

struct TaskRow: View {
    let task: AppTask
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title).font(.bodyStrong).foregroundStyle(Color.ink)
                Text(task.dueText).font(.captionApp).foregroundStyle(Color.inkSecondary)
            }
            Spacer()
            if task.state == .acknowledged { TagChip(text: "Acknowledged", style: .coral) }
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
        }
        .padding(.leading, 18).padding(.trailing, 16).padding(.vertical, 14)
        .surfaceCard()
    }
}

/// Gmail: open the message in Gmail. 163 Mail has no web link, so the saved text is shown.
struct OriginalEmailView: View {
    let update: ApplicationUpdate
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScreenScroll {
                VStack(alignment: .leading, spacing: 4) {
                    Text(update.title).font(.titleL1).foregroundStyle(Color.ink)
                    Text([update.provider?.title, update.date.formatted(date: .abbreviated, time: .shortened)].compactMap { $0 }.joined(separator: " · "))
                        .font(.captionApp).foregroundStyle(Color.inkSecondary)
                }
                .padding(.top, 8)
                if !update.originalText.isEmpty {
                    Text(update.originalText).font(.bodyApp).foregroundStyle(Color.ink)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18).surfaceCard()
                }
                if update.provider == .gmail, let link = update.messageLink, let url = URL(string: link) {
                    Link("Open in Gmail", destination: url).buttonStyle(PrimaryButtonStyle())
                }
            }
            .navigationTitle("Original email")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
