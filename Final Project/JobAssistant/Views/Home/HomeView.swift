import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(Router.self) private var router
    @Environment(\.modelContext) private var context
    @Query private var applications: [JobApplication]
    @Query private var tasks: [AppTask]
    @Query private var mailAccounts: [MailAccount]

    private var summary: ProgressSummary { ProgressSummary(applications) }

    /// Unfinished tasks with a deadline inside 7 days, most urgent first. Acknowledged tasks stay.
    private var urgent: [(task: AppTask, level: AlertLevel)] {
        tasks.compactMap { task -> (AppTask, AlertLevel)? in
            let level = AlertLevel.of(task)
            return level == .none ? nil : (task, level)
        }
        .sorted { ($0.1, $0.0.dueAt ?? .distantFuture) < ($1.1, $1.0.dueAt ?? .distantFuture) }
    }

    private var nextInterview: JobApplication? {
        applications
            .filter { ($0.interviewAt ?? .distantPast) > .now }
            .min { ($0.interviewAt ?? .distantFuture) < ($1.interviewAt ?? .distantFuture) }
    }

    private var recentUpdates: [ApplicationUpdate] {
        applications.flatMap(\.updates)
            .filter { $0.kind.isWorthReading || $0.kind == .rejection }
            .sorted { $0.date > $1.date }
            .prefix(3).map { $0 }
    }

    var body: some View {
        ScreenScroll {
            HStack {
                Text(Date.now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                    .font(.titleL1).foregroundStyle(Color.ink)
                Spacer()
                Button { router.tab = .settings } label: { MailChip(accounts: mailAccounts) }
                    .buttonStyle(.plain)
            }
            .padding(.leading, 4)
            .padding(.top, 8)

            ProgressPanel(summary: summary) { filter in
                ApplicationsFilter.shared.filter = filter
                router.tab = .applications
            }

            if urgent.isEmpty {
                EmptyStateView(title: "No tasks this week", message: "Add an application to start, or connect your email in Settings.")
            }
            ForEach(urgent, id: \.task.persistentModelID) { item in
                NavigationLink(value: item.task) {
                    if item.level == .l1 { TaskCardL1(task: item.task) } else { TaskCardL2(task: item.task) }
                }
                .buttonStyle(.plain)
            }

            if let app = nextInterview {
                NavigationLink(value: PrepRoute(application: app)) { ScheduleCard(application: app) }
                    .buttonStyle(.plain)
            }

            if !recentUpdates.isEmpty {
                SectionHeader(title: "Recent")
                VStack(spacing: 0) {
                    ForEach(recentUpdates, id: \.persistentModelID) { update in
                        if let app = update.application {
                            NavigationLink(value: app) { RecentRow(update: update) }
                                .buttonStyle(.plain)
                        }
                        if update.persistentModelID != recentUpdates.last?.persistentModelID {
                            Divider().padding(.leading, 18)
                        }
                    }
                }
                .surfaceCard()
            }
        }
        .refreshable { await MailSync.checkAll(context, force: true) }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct RecentRow: View {
    let update: ApplicationUpdate
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle().fill(update.kind == .rejection ? Color.neutralStage : Color.sky)
                .frame(width: 8, height: 8).padding(.top, 5)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(update.application?.company ?? "") · \(update.title)").font(.labelApp).foregroundStyle(Color.ink)
                if !update.summary.isEmpty {
                    Text(update.summary).font(.captionApp).foregroundStyle(Color.inkSecondary).lineLimit(2)
                }
            }
            Spacer()
            Text(update.date.relativeShort).font(.captionApp).foregroundStyle(Color.inkSecondary)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}
