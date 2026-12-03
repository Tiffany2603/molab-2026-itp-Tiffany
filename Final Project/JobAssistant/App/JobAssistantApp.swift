import SwiftUI
import SwiftData
@preconcurrency import UserNotifications

@main
struct JobAssistantApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var router = Router.shared

    init() {
        AppFont.registerBundledFonts()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .tint(.mintDeep)
        }
        .modelContainer(for: [JobApplication.self, AppTask.self, ApplicationUpdate.self,
                              ExperienceEntry.self, PrepQuestion.self, MailAccount.self])
    }
}

enum AppTab: Hashable {
    case home, applications, experience, settings
}

/// Shared navigation state, so a tapped notification can open its task.
@Observable
final class Router {
    static let shared = Router()
    var tab: AppTab = .home
    var homePath = NavigationPath()
    var applicationsPath = NavigationPath()
    var experiencePath = NavigationPath()
    var settingsPath = NavigationPath()
    /// Set by a notification tap; RootView resolves it to a task.
    var pendingTaskID: UUID?
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let raw = response.notification.request.content.userInfo[ReminderScheduler.taskIDKey] as? String
        guard let raw, let id = UUID(uuidString: raw) else { return }
        await MainActor.run {
            Router.shared.tab = .home
            Router.shared.pendingTaskID = id
        }
    }
}

struct RootView: View {
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var context
    @Query private var tasks: [AppTask]

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            Tab("Home", systemImage: "house", value: AppTab.home) {
                NavigationStack(path: $router.homePath) {
                    HomeView().withAppDestinations()
                }
            }
            Tab("Applications", systemImage: "folder", value: AppTab.applications) {
                NavigationStack(path: $router.applicationsPath) {
                    ApplicationsView().withAppDestinations()
                }
            }
            Tab("Experience", systemImage: "book.closed", value: AppTab.experience) {
                NavigationStack(path: $router.experiencePath) {
                    ExperienceLibraryView().withAppDestinations()
                }
            }
            Tab("Settings", systemImage: "slider.horizontal.3", value: AppTab.settings) {
                NavigationStack(path: $router.settingsPath) {
                    SettingsView().withAppDestinations()
                }
            }
        }
        .task {
            SampleData.loadIfEmpty(context)
            await ReminderScheduler.requestPermission()
            ReminderScheduler.reschedule(tasks)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { Task { await MailSync.checkAll(context) } }
        }
        .onChange(of: tasks.map(\.stateRaw)) { ReminderScheduler.reschedule(tasks) }
        .onChange(of: router.pendingTaskID) { _, id in
            guard let id, let task = tasks.first(where: { $0.uid == id }) else { return }
            router.homePath = NavigationPath()
            router.homePath.append(task)
            router.pendingTaskID = nil
        }
    }
}

/// One place for every pushed screen, shared by all tab stacks.
enum AppRoute: Hashable {
    case connectEmail
    case connect163
}

extension View {
    func withAppDestinations() -> some View {
        navigationDestination(for: JobApplication.self) { ApplicationDetailView(application: $0) }
            .navigationDestination(for: AppTask.self) { TaskDetailView(task: $0) }
            .navigationDestination(for: ExperienceEntry.self) { ExperienceDetailView(entry: $0) }
            .navigationDestination(for: PrepRoute.self) { InterviewPrepView(application: $0.application) }
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .connectEmail: ConnectEmailView()
                case .connect163: Connect163View()
                }
            }
    }
}

/// Interview prep is pushed with its application.
struct PrepRoute: Hashable {
    let application: JobApplication
}
