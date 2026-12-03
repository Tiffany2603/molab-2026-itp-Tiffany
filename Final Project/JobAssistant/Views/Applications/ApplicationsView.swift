import SwiftUI
import SwiftData

enum ApplicationFilter: String, CaseIterable, Identifiable {
    case all, replied, tasks, waiting, test, interview, closed
    var id: String { rawValue }
    var title: String {
        switch self {
        case .all: "All"
        case .replied: "Replied"
        case .tasks: "With tasks"
        case .waiting: "Waiting"
        case .test: "Tests"
        case .interview: "Interview"
        case .closed: "Closed"
        }
    }
    func matches(_ app: JobApplication) -> Bool {
        switch self {
        case .all: true
        case .replied: app.hasReply
        case .tasks: app.hasTask
        case .waiting: app.stage == .waiting
        case .test: app.stage == .test
        case .interview: app.reachedInterview
        case .closed: app.stage == .closed
        }
    }
}

/// Lets the Home rings open Applications with a filter already applied.
@Observable
final class ApplicationsFilter {
    static let shared = ApplicationsFilter()
    var filter: ApplicationFilter = .all
}

struct ApplicationsView: View {
    @Query(sort: \JobApplication.appliedAt, order: .reverse) private var applications: [JobApplication]
    @State private var filterState = ApplicationsFilter.shared
    @State private var search = ""
    @State private var showingAdd = false

    private var visible: [JobApplication] {
        applications
            .filter { filterState.filter.matches($0) }
            .filter { search.trimmed.isEmpty || $0.company.localizedCaseInsensitiveContains(search) || $0.role.localizedCaseInsensitiveContains(search) }
            .sorted { rank($0) < rank($1) }
    }

    /// Things that need you first, closed last.
    private func rank(_ app: JobApplication) -> Int {
        if !app.openTasks.isEmpty { return 0 }
        switch app.stage {
        case .interview, .offer: return 1
        case .test: return 2
        case .waiting: return 3
        case .closed: return 4
        }
    }

    var body: some View {
        ScreenScroll {
            HStack {
                Text("Applications").font(.largeTitleApp).tracking(-0.6).foregroundStyle(Color.ink)
                Spacer()
                Button { showingAdd = true } label: {
                    Image(systemName: "plus").font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44).background(Color.mintDeep, in: Circle())
                }
                .accessibilityLabel("Add application")
            }
            .padding(.leading, 4).padding(.top, 8)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.inkSecondary)
                TextField("Search company or role", text: $search).font(.bodyApp)
            }
            .padding(.horizontal, 14).frame(height: 44)
            .glassEffect(.regular.interactive(), in: .capsule)

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(ApplicationFilter.allCases) { f in
                        FilterChip(title: "\(f.title) \(applications.filter(f.matches).count)", selected: filterState.filter == f) {
                            withAnimation(.snappy) { filterState.filter = f }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()

            if visible.isEmpty {
                EmptyStateView(title: applications.isEmpty ? "No applications yet" : "Nothing matches",
                               message: applications.isEmpty ? "Tap + to add your first application." : "Try another filter or search.")
            }
            LazyVStack(spacing: 10) {
                ForEach(visible) { app in
                    NavigationLink(value: app) { ApplicationRow(application: app) }
                        .buttonStyle(.plain)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingAdd) { ApplicationFormView(application: nil) }
    }
}
