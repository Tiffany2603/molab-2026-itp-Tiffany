import SwiftUI
import SwiftData

struct ConnectEmailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(Router.self) private var router
    @State private var choice: MailProvider = .mail163
    @State private var error: String?
    @State private var working = false

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 6) {
                Text("Choose your mailbox").font(.titleL1).foregroundStyle(Color.ink)
                Text("The app reads job-related emails to update your applications. You can pause or disconnect anytime.")
                    .font(.bodyApp).foregroundStyle(Color.inkSecondary)
            }
            .padding(.leading, 4).padding(.top, 4)

            option(.gmail, subtitle: "Sign in with Google")
            option(.mail163, subtitle: "Use a client authorization code")

            Text("QQ Mail and Outlook will be added later.").font(.captionApp).foregroundStyle(Color.inkSecondary)
                .padding(.leading, 4)

            if let error {
                ErrorBox(text: error)
            }

            Spacer(minLength: 120)

            if choice == .gmail {
                Button {
                    Task { await connectGmail() }
                } label: {
                    if working { ProgressView().tint(.white) } else { Text("Continue with Google") }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(working)
            } else {
                NavigationLink(value: AppRoute.connect163) { Text("Continue with 163 Mail") }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
        .navigationTitle("Connect email")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func option(_ provider: MailProvider, subtitle: String) -> some View {
        Button {
            withAnimation(.snappy) { choice = provider; error = nil }
        } label: {
            HStack(spacing: 14) {
                MailProviderIcon(provider: provider)
                VStack(alignment: .leading, spacing: 2) {
                    Text(provider.title).font(.bodyStrong).foregroundStyle(Color.ink)
                    Text(subtitle).font(.captionApp).foregroundStyle(Color.inkSecondary)
                }
                Spacer()
                Image(systemName: choice == provider ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22)).foregroundStyle(choice == provider ? Color.mintDeep : Color.neutralStage)
            }
            .padding(.leading, 16).padding(.trailing, 18).padding(.vertical, 18)
            .surfaceCard()
            .overlay(RoundedRectangle(cornerRadius: Layout.rowRadius, style: .continuous)
                .strokeBorder(choice == provider ? Color.mintDeep : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(choice == provider ? .isSelected : [])
    }

    private func connectGmail() async {
        working = true
        defer { working = false }
        do {
            let box = try await MailBackendRegistry.current.connectGmail()
            context.insert(MailAccount(provider: box.provider, address: box.address))
            router.settingsPath = NavigationPath()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct Connect163View: View {
    @Environment(\.modelContext) private var context
    @Environment(Router.self) private var router
    @State private var address = ""
    /// Saved to the Keychain only after 163 accepts it.
    @State private var code = ""
    @State private var error: MailConnectError?
    @State private var working = false
    @State private var showSteps = true
    @State private var connected = false

    var body: some View {
        ScreenScroll {
            LabeledField(label: "163 email address", text: $address, prompt: "name@163.com", error: error == .invalidAddress)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .padding(.top, 4)
            LabeledField(label: "Authorization code", text: $code, prompt: "16-letter code", secure: true, error: error == .badAuthorizationCode)

            if let error {
                ErrorBox(text: error.localizedDescription)
            } else {
                Text("Use an authorization code, not your 163 password. Create one in 163 Mail: Settings → POP3/SMTP/IMAP → turn on IMAP.")
                    .font(.captionApp).foregroundStyle(Color.inkSecondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                Button {
                    withAnimation(.snappy) { showSteps.toggle() }
                } label: {
                    HStack {
                        Text("How to get a code").font(.bodyStrong).foregroundStyle(Color.ink)
                        Spacer()
                        Image(systemName: "chevron.down").rotationEffect(.degrees(showSteps ? 0 : -90))
                            .font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isHeader)
                if showSteps {
                    ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                        HStack(alignment: .top, spacing: 10) {
                            StepNumber(n: i + 1)
                            Text(s).font(.captionApp).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(.horizontal, 18).padding(.vertical, 16)
            .surfaceCard()

            Button {
                Task { await connect() }
            } label: {
                if working { ProgressView().tint(.white) } else { Text(connected ? "163 Mail connected" : "Connect 163 Mail") }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(working || address.trimmed.isEmpty || code.trimmed.isEmpty)
            .sensoryFeedback(.success, trigger: connected)

            Text("The code is saved in this iPhone’s Keychain and used only to read your 163 inbox. Nothing is marked as read or changed.")
                .font(.captionApp).foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
        }
        .navigationTitle("163 Mail")
        .navigationBarTitleDisplayMode(.inline)
    }

    private let steps = [
        "Open mail.163.com on a computer and go to Settings",
        "Choose POP3/SMTP/IMAP and turn on IMAP/SMTP",
        "Verify by text message, then copy the code it shows",
        "Paste the code here. You can revoke it in 163 anytime",
    ]

    private func connect() async {
        working = true
        error = nil
        defer { working = false }
        do {
            let box = try await MailBackendRegistry.current.connect163(address: address, authorizationCode: code)
            code = ""
            let existing = (try? context.fetch(FetchDescriptor<MailAccount>()))?.first { $0.address == box.address }
            let account = existing ?? MailAccount(provider: .mail163, address: box.address)
            if existing == nil { context.insert(account) }
            account.status = .connected
            try? context.save()
            connected = true
            Task { await MailSync.check(account, in: context); try? context.save() }
            try? await Task.sleep(for: .milliseconds(800))
            router.settingsPath = NavigationPath()
        } catch let e as MailConnectError {
            withAnimation(.snappy) { error = e }
        } catch {
            withAnimation(.snappy) { self.error = .unreachable(error.localizedDescription) }
        }
    }
}

struct ErrorBox: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill").foregroundStyle(Color.coralRing)
            Text(text).font(.captionApp).foregroundStyle(Color.coralText).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(Color.coralSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.coralSoftBorder))
        .accessibilityElement(children: .combine)
    }
}
