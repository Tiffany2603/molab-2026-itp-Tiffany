import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \MailAccount.connectedAt) private var accounts: [MailAccount]
    @AppStorage("notify.deadlines") private var deadlineReminders = true
    @AppStorage("notify.replies") private var replyAlerts = true
    @AppStorage("reading.askWhenUnclear") private var askWhenUnclear = true
    @AppStorage("reading.reminderLead") private var reminderLead = "1 day"
    @State private var disconnecting: MailAccount?
    @State private var confirmReset = false
    @State private var showingSampleEmail = false

    var body: some View {
        ScreenScroll {
            Text("Settings").font(.largeTitleApp).tracking(-0.6).foregroundStyle(Color.ink)
                .padding(.leading, 4).padding(.top, 8)

            group("Email") {
                if accounts.isEmpty {
                    Text("No mailbox connected. Applications update only when you add them by hand.")
                        .font(.captionApp).foregroundStyle(Color.inkSecondary)
                        .padding(18)
                }
                ForEach(accounts) { account in
                    MailAccountRows(account: account) { disconnecting = account }
                    if account.persistentModelID != accounts.last?.persistentModelID { RowDivider() }
                }
            }

            NavigationLink(value: AppRoute.connectEmail) {
                HStack(spacing: 12) {
                    Image(systemName: "plus").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.mintDeep)
                        .frame(width: 40, height: 40).background(Color.mintTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(accounts.isEmpty ? "Connect a mailbox" : "Connect another mailbox").font(.bodyStrong).foregroundStyle(Color.mintDeep)
                        Text("Gmail or 163 Mail").font(.captionApp).foregroundStyle(Color.inkSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
                .surfaceCard()
            }
            .buttonStyle(.plain)

            group("Notifications") {
                ToggleRow(title: "Deadline reminders", isOn: $deadlineReminders)
                RowDivider()
                ToggleRow(title: "Recruiter replies", isOn: $replyAlerts)
                RowDivider()
                ValueRow(title: "Rejections", value: "Once")
            }

            group("Email reading") {
                ToggleRow(title: "Ask me when an email is unclear", isOn: $askWhenUnclear)
                RowDivider()
                HStack {
                    Text("Reminder before deadline").font(.bodyApp).foregroundStyle(Color.ink)
                    Spacer()
                    Picker("Reminder before deadline", selection: $reminderLead) {
                        ForEach(["1 day"], id: \.self) { Text($0) }
                    }
                    .labelsHidden()
                    .tint(Color.inkSecondary)
                }
                .padding(.leading, 18).padding(.trailing, 8).padding(.vertical, 6)
                RowDivider()
                ValueRow(title: "AI", value: AIServices.current.isConnected ? "Connected" : "Not connected yet")
            }

            group("Demo") {
                Button { showingSampleEmail = true } label: {
                    HStack {
                        Text("Try a sample email").font(.bodyApp).foregroundStyle(Color.ink)
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                    }
                    .padding(.horizontal, 18).padding(.vertical, 15).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                RowDivider()
                Button { confirmReset = true } label: {
                    HStack {
                        Text("Reset sample data").font(.bodyApp).foregroundStyle(Color.coralText)
                        Spacer()
                    }
                    .padding(.horizontal, 18).padding(.vertical, 15)
                }
                .buttonStyle(.plain)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog("Disconnect \(disconnecting?.provider.title ?? "")?", isPresented: Binding(
            get: { disconnecting != nil }, set: { if !$0 { disconnecting = nil } }), titleVisibility: .visible) {
            Button("Disconnect", role: .destructive) {
                if let account = disconnecting {
                    let provider = account.provider
                    MailSync.forget(account)
                    context.delete(account)
                    Task { try? await MailBackendRegistry.current.disconnect(provider) }
                }
                disconnecting = nil
            }
        } message: {
            Text("New emails won’t update your applications. Existing records stay.")
        }
        .sheet(isPresented: $showingSampleEmail) { SampleEmailView() }
        .confirmationDialog("Reset sample data?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset", role: .destructive) { SampleData.reset(context) }
        } message: {
            Text("This deletes everything you added and reloads the demo applications.")
        }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.labelApp).foregroundStyle(Color.inkSecondary).padding(.leading, 4)
            VStack(spacing: 0) { content() }
                .surfaceCard()
        }
        .padding(.top, 8)
    }
}

private struct MailAccountRows: View {
    @Environment(\.modelContext) private var context
    @Bindable var account: MailAccount
    let onDisconnect: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                MailProviderIcon(provider: account.provider)
                VStack(alignment: .leading, spacing: 2) {
                    Text(account.provider.title).font(.bodyStrong).foregroundStyle(Color.ink)
                    Text(account.address).font(.captionApp).foregroundStyle(Color.inkSecondary)
                }
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(account.isPaused ? Color.neutralStage : account.status == .failed ? Color.coralRing : Color.mintRing)
                        .frame(width: 7, height: 7)
                    Text(statusText).font(.captionApp).foregroundStyle(account.status == .failed ? Color.coralText : Color.inkSecondary)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            if account.provider == .mail163 {
                RowDivider()
                Button {
                    Task { _ = await MailSync.checkAll(context, force: true) }
                } label: {
                    HStack {
                        Text("Check now").font(.bodyApp).foregroundStyle(Color.mintDeep)
                        Spacer()
                        if account.status == .syncing {
                            ProgressView()
                        } else if account.lastCheckedAt != nil {
                            Text("\(account.lastFoundCount) job email\(account.lastFoundCount == 1 ? "" : "s") last time")
                                .font(.captionApp).foregroundStyle(Color.inkSecondary)
                        }
                    }
                    .padding(.horizontal, 18).padding(.vertical, 15).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(account.status == .syncing || account.isPaused)
            }
            RowDivider()
            ToggleRow(title: "Pause checking", isOn: $account.isPaused)
                .onChange(of: account.isPaused) { _, paused in
                    let provider = account.provider
                    Task { try? await MailBackendRegistry.current.setPaused(paused, provider: provider) }
                }
            RowDivider()
            Button(action: onDisconnect) {
                HStack {
                    Text("Disconnect \(account.provider.title)").font(.bodyApp).foregroundStyle(Color.coralText)
                    Spacer()
                }
                .padding(.horizontal, 18).padding(.vertical, 15)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var statusText: String {
        if account.isPaused { return "Paused" }
        if account.status == .syncing { return "Checking…" }
        if account.status == .failed { return "Needs reconnecting" }
        if account.provider == .mail163, account.lastCheckedAt == nil { return "Not checked yet" }
        return (account.lastCheckedAt ?? account.connectedAt).relativeShort
    }
}

struct MailProviderIcon: View {
    let provider: MailProvider
    var body: some View {
        Group {
            if provider == .gmail {
                Text("G").font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [Color(hex: 0x4285F4), Color(hex: 0x34A853), Color(hex: 0xFBBC05), Color(hex: 0xEA4335)],
                                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 40, height: 40)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.neutralStage))
            } else {
                Text("163").font(.labelApp).foregroundStyle(Color.mintDeep)
                    .frame(width: 40, height: 40)
                    .background(Color.mintTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .accessibilityHidden(true)
    }
}

struct ToggleRow: View {
    let title: String
    @Binding var isOn: Bool
    var body: some View {
        Toggle(title, isOn: $isOn)
            .font(.bodyApp).foregroundStyle(Color.ink)
            .tint(Color.mintRing)
            .padding(.leading, 18).padding(.trailing, 16).padding(.vertical, 10)
    }
}

struct ValueRow: View {
    let title: String
    let value: String
    var body: some View {
        HStack {
            Text(title).font(.bodyApp).foregroundStyle(Color.ink)
            Spacer()
            Text(value).font(.bodyApp).foregroundStyle(Color.inkSecondary)
        }
        .padding(.horizontal, 18).padding(.vertical, 15)
    }
}

struct RowDivider: View {
    var body: some View { Divider().overlay(Color.neutralStage.opacity(0.4)).padding(.leading, 18) }
}
