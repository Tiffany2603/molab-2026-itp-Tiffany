import SwiftUI
import SwiftData

struct TaskDetailView: View {
    @Bindable var task: AppTask
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var showingOriginal = false
    @State private var editing = false
    @State private var justFinished = false

    var body: some View {
        ScreenScroll {
            hero

            if !task.steps.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("What to do").font(.bodyStrong).foregroundStyle(Color.ink)
                    ForEach(Array(task.steps.enumerated()), id: \.offset) { i, step in
                        HStack(alignment: .top, spacing: 10) {
                            StepNumber(n: i + 1)
                            Text(step).font(.bodyApp).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18).surfaceCard()
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Why it’s on top").font(.bodyStrong).foregroundStyle(Color.ink)
                Text(task.whyText).font(.bodyApp).foregroundStyle(Color.inkSecondary).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18).surfaceCard()

            source

            if task.state == .done {
                Label(justFinished ? "Done" : "Done \(task.completedAt?.relativeShort ?? "")", systemImage: "checkmark.circle.fill")
                    .font(.bodyStrong).foregroundStyle(Color.mintDeep)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Color.mintTint, in: Capsule())
                Button("Reopen task") {
                    task.state = task.acknowledgedAt == nil ? .open : .acknowledged
                    task.completedAt = nil
                }
                .buttonStyle(SecondaryButtonStyle())
            } else {
                VStack(spacing: 10) {
                    Button("Mark as done") {
                        withAnimation(.snappy) {
                            task.state = .done
                            task.completedAt = .now
                            justFinished = true
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .sensoryFeedback(.success, trigger: justFinished)

                    if task.state == .open {
                        Button("Acknowledged") {
                            task.state = .acknowledged
                            task.acknowledgedAt = .now
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                    Text(task.state == .acknowledged
                         ? "Acknowledged. It stays on Home until you mark it done."
                         : "Acknowledged keeps this task on Home until you mark it done.")
                        .font(.captionApp).foregroundStyle(Color.inkSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(.top, 4)
            }
        }
        .navigationTitle("Task")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Edit task", systemImage: "pencil") { editing = true }
                    Button("Delete task", systemImage: "trash", role: .destructive) {
                        context.delete(task)
                        dismiss()
                    }
                } label: { Image(systemName: "ellipsis") }
                .accessibilityLabel("More actions")
            }
        }
        .sheet(isPresented: $editing) {
            if let app = task.application { TaskFormView(application: app, task: task) }
        }
        .sheet(isPresented: $showingOriginal) {
            OriginalEmailView(update: ApplicationUpdate(date: task.sourceDate ?? task.createdAt, kind: .note,
                                                        title: "From \(task.sourceSender)", originalText: task.sourceOriginalText,
                                                        provider: task.sourceProvider,
                                                        messageLink: task.sourceProvider == .gmail ? "https://mail.google.com/mail/u/0/#inbox" : nil))
        }
    }

    @ViewBuilder private var hero: some View {
        if task.state == .done {
            VStack(alignment: .leading, spacing: 8) {
                Text(task.title).font(.titleL1).foregroundStyle(Color.ink)
                Text(meta).font(.bodyApp).foregroundStyle(Color.inkSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18).surfaceCard(radius: Layout.l1Radius)
        } else if AlertLevel.of(task) == .l1 {
            TaskCardL1(task: task)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text(task.dueText).font(.labelApp).foregroundStyle(Color.coralText)
                Text(task.title).font(.titleL1).foregroundStyle(Color.ink)
                Text(meta).font(.bodyApp).foregroundStyle(Color.coralTextSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Color.coralSoft, in: RoundedRectangle(cornerRadius: Layout.l1Radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Layout.l1Radius, style: .continuous).strokeBorder(Color.coralSoftBorder))
        }
    }

    private var meta: String {
        [task.application?.company, task.application?.role].compactMap { $0 }.joined(separator: " · ")
    }

    @ViewBuilder private var source: some View {
        HStack(spacing: 12) {
            Image(systemName: task.isManual ? "hand.point.up.left" : "envelope")
                .font(.system(size: 16)).foregroundStyle(Color.sky)
                .frame(width: 36, height: 36)
                .background(Color.skyTint, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                if task.isManual {
                    Text("Added by you").font(.labelApp).foregroundStyle(Color.ink)
                    Text(task.createdAt.formatted(date: .abbreviated, time: .shortened)).font(.captionApp).foregroundStyle(Color.inkSecondary)
                } else {
                    Text("From \(task.sourceSender)").font(.labelApp).foregroundStyle(Color.ink)
                    Text([task.sourceProvider?.title, task.sourceDate?.formatted(date: .abbreviated, time: .shortened)]
                        .compactMap { $0 }.joined(separator: " · "))
                        .font(.captionApp).foregroundStyle(Color.inkSecondary)
                    if !task.sourceOriginalText.isEmpty {
                        Button("View original email") { showingOriginal = true }
                            .font(.labelApp).foregroundStyle(Color.mintDeep).buttonStyle(.plain)
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .surfaceCard()
    }
}
