import SwiftUI

// MARK: - Stat ring (§6.2): open 270° gauge, fills from the left end by value / total

struct StatRing: View {
    let value: Int
    let total: Int
    let label: String
    let color: Color
    private let sweep = 0.75

    private var fraction: Double { total > 0 ? min(Double(value) / Double(total), 1) : 0 }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                ZStack {
                    Circle().trim(from: 0, to: sweep)
                        .stroke(Color.neutralStage.opacity(0.6), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    Circle().trim(from: 0, to: sweep * fraction)
                        .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                }
                .rotationEffect(.degrees(135))
                .padding(4)
                VStack(spacing: 0) {
                    Text("\(value)").font(.ringNumber).foregroundStyle(Color.ink).monospacedDigit()
                    Text("of \(total)").font(.captionApp).foregroundStyle(Color.inkSecondary)
                }
                .offset(y: 2)
            }
            .frame(width: 84, height: 84)
            Text(label).font(.labelApp).foregroundStyle(Color.inkSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value) of \(total) applications")
    }
}

// MARK: - Progress panel (glass)

struct ProgressPanel: View {
    let summary: ProgressSummary
    var onTapRing: (ApplicationFilter) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Progress").font(.section).foregroundStyle(Color.ink)
            HStack {
                Button { onTapRing(.replied) } label: {
                    StatRing(value: summary.replies, total: summary.total, label: "Replies", color: .mintRing)
                }
                Spacer()
                Button { onTapRing(.tasks) } label: {
                    StatRing(value: summary.tasks, total: summary.total, label: "Tasks", color: .coralRing)
                }
                Spacer()
                Button { onTapRing(.interview) } label: {
                    StatRing(value: summary.interviews, total: summary.total, label: "Interview", color: .sky)
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 6)
            VStack(spacing: 10) {
                HStack {
                    Text("\(summary.total) applications").font(.labelApp).foregroundStyle(Color.ink)
                    Spacer()
                    Text(summary.largestSegmentText).font(.captionApp).foregroundStyle(Color.inkSecondary)
                }
                StageBar(segments: summary.barSegments)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 20)
        .glassCard(radius: Layout.panelRadius)
    }
}

struct StageBar: View {
    let segments: [(stage: Stage, count: Int)]

    private func color(_ stage: Stage) -> Color {
        switch stage {
        case .waiting: .mintStage
        case .test: .coralStage
        case .interview, .offer: .sky
        case .closed: .neutralStage
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let visible = segments.filter { $0.count > 0 }
            let total = max(visible.reduce(0) { $0 + $1.count }, 1)
            let gaps = CGFloat(max(visible.count - 1, 0)) * 3
            HStack(spacing: 3) {
                ForEach(visible, id: \.stage) { seg in
                    Capsule().fill(color(seg.stage))
                        .frame(width: max((proxy.size.width - gaps) * CGFloat(seg.count) / CGFloat(total), 8))
                }
            }
        }
        .frame(height: 8)
        .accessibilityElement()
        .accessibilityLabel(segments.map { "\($0.count) \($0.stage.title)" }.joined(separator: ", "))
    }
}

// MARK: - Task cards (§6.3)

struct TaskCardL1: View {
    let task: AppTask
    var meta: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(task.dueText).font(.labelApp).foregroundStyle(Color.coralText)
                Spacer()
                Text(task.countdownText)
                    .font(.microApp).foregroundStyle(Color.ink)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Color.coralPill, in: Capsule())
            }
            Text(task.title).font(.titleL1).foregroundStyle(Color.ink)
                .tracking(-0.3)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Text(meta ?? [task.application?.company, task.application?.role].compactMap { $0 }.joined(separator: " · "))
                .font(.bodyApp).foregroundStyle(Color.coralTextSecondary)
            if task.state == .acknowledged {
                Label("Acknowledged", systemImage: "checkmark")
                    .font(.microApp).foregroundStyle(Color.coralText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 18)
        .background(
            RoundedRectangle(cornerRadius: Layout.l1Radius, style: .continuous)
                .fill(Color.coralCard)
                .shadow(color: Color.coralRing.opacity(0.22), radius: 12, y: 10)
        )
        .overlay(alignment: .top) {
            RoundedRectangle(cornerRadius: Layout.l1Radius, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.6), .clear], startPoint: .top, endPoint: .center), lineWidth: 1)
        }
    }
}

struct TaskCardL2: View {
    let task: AppTask

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title).font(.bodyStrong).foregroundStyle(Color.ink)
                Text(task.application?.company ?? "").font(.captionApp).foregroundStyle(Color.inkSecondary)
            }
            Spacer()
            Text(task.dueDayText).font(.labelApp).foregroundStyle(Color.coralText)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(Color.coralSoft, in: RoundedRectangle(cornerRadius: Layout.rowRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Layout.rowRadius, style: .continuous).strokeBorder(Color.coralSoftBorder))
    }
}

// MARK: - Schedule card (§6.4, glass)

struct DateTile: View {
    let date: Date
    var body: some View {
        VStack(spacing: 0) {
            Text(date.formatted(.dateTime.month(.abbreviated)).uppercased()).font(.microApp).foregroundStyle(Color.sky)
            Text(date.formatted(.dateTime.day())).font(.section).foregroundStyle(Color.ink)
        }
        .frame(width: 46, height: 46)
        .background(Color.skyTint, in: RoundedRectangle(cornerRadius: Layout.tileRadius, style: .continuous))
    }
}

struct ScheduleCard: View {
    let application: JobApplication

    var body: some View {
        HStack(spacing: 14) {
            if let at = application.interviewAt { DateTile(date: at) }
            VStack(alignment: .leading, spacing: 2) {
                Text(application.company).font(.bodyStrong).foregroundStyle(Color.ink)
                Text(scheduleText).font(.captionApp).foregroundStyle(Color.inkSecondary)
            }
            Spacer()
        }
        .padding(.leading, 12).padding(.trailing, 18).padding(.vertical, 12)
        .glassCard()
    }

    private var scheduleText: String {
        guard let at = application.interviewAt else { return "" }
        let day = at.formatted(.dateTime.weekday(.wide))
        let time = at.formatted(date: .omitted, time: .shortened)
        return [day + " " + time, application.interviewDetail].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

// MARK: - Stage pill and application row

struct StagePill: View {
    let stage: Stage
    var body: some View {
        Text(stage.title)
            .font(.microApp)
            .foregroundStyle(foreground)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(background, in: Capsule())
            .overlay(Capsule().strokeBorder(stage == .closed ? Color.neutralStage : .clear))
    }
    private var foreground: Color {
        switch stage {
        case .waiting, .closed: .inkSecondary
        case .test: .coralText
        case .interview: .ink
        case .offer: .mintDeep
        }
    }
    private var background: Color {
        switch stage {
        case .waiting: .neutralStage.opacity(0.6)
        case .test: .coralSoft
        case .interview: .skyTint
        case .offer: .mintTint
        case .closed: .white
        }
    }
}

struct InitialTile: View {
    let text: String
    var size: CGFloat = 40
    var body: some View {
        Text(text).font(size > 44 ? .section : .bodyStrong).foregroundStyle(Color.mintDeep)
            .frame(width: size, height: size)
            .background(Color.mintTint, in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
    }
}

struct ApplicationRow: View {
    let application: JobApplication

    private var hasNewReply: Bool {
        guard let latest = application.sortedUpdates.first else { return false }
        return latest.kind.isWorthReading && latest.date > Date.now.addingTimeInterval(-24 * 3600)
    }

    var body: some View {
        HStack(spacing: 12) {
            InitialTile(text: application.initial)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(application.company).font(.bodyStrong).foregroundStyle(Color.ink)
                    if hasNewReply {
                        Circle().fill(Color.sky).frame(width: 7, height: 7)
                            .accessibilityLabel("New reply")
                    }
                }
                Text(application.listSummary).font(.captionApp)
                    .foregroundStyle(hasNewReply ? Color.ink : Color.inkSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            StagePill(stage: application.stage)
        }
        .padding(.leading, 14).padding(.trailing, 16).padding(.vertical, 12)
        .surfaceCard()
        .opacity(application.stage == .closed ? 0.6 : 1)
    }
}

// MARK: - Mail status chip (§6.1, glass)

struct MailChip: View {
    let accounts: [MailAccount]

    var body: some View {
        HStack(spacing: 7) {
            switch state {
            case .none:
                Circle().fill(Color.neutralStage).frame(width: 7, height: 7)
                Text("No mailbox connected").foregroundStyle(Color.inkSecondary)
            case .paused(let name):
                Circle().fill(Color.neutralStage).frame(width: 7, height: 7)
                Text("\(name) paused").foregroundStyle(Color.inkSecondary)
            case .failed(let name):
                Image(systemName: "exclamationmark.circle.fill").foregroundStyle(Color.coralRing)
                Text("Reconnect \(name)").foregroundStyle(Color.coralText)
            case .syncing(let name):
                ProgressView().controlSize(.mini)
                Text("Checking \(name)").foregroundStyle(Color.inkSecondary)
            case .ok(let name, let date):
                Circle().fill(Color.mintRing).frame(width: 7, height: 7)
                Text("\(name) checked \(date.relativeShort)").foregroundStyle(Color.inkSecondary)
            }
        }
        .font(.captionApp)
        .padding(.leading, 11).padding(.trailing, 13).padding(.vertical, 7)
        .glassEffect(.regular, in: .capsule)
    }

    private enum ChipState {
        case none, paused(String), failed(String), syncing(String), ok(String, Date)
    }

    private var state: ChipState {
        guard !accounts.isEmpty else { return .none }
        let name = accounts.count > 1 ? "Mail" : accounts[0].provider.title
        if let failed = accounts.first(where: { $0.status == .failed }) { return .failed(failed.provider.title) }
        if accounts.allSatisfy(\.isPaused) { return .paused(name) }
        if accounts.contains(where: { $0.status == .syncing }) { return .syncing(name) }
        let last = accounts.compactMap(\.lastCheckedAt).max() ?? accounts[0].connectedAt
        return .ok(name, last)
    }
}

// MARK: - Buttons (§6.6)

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bodyStrong).foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.mintDeep, in: Capsule())
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var color: Color = .mintDeep
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bodyStrong).foregroundStyle(color)
            .frame(maxWidth: .infinity, minHeight: 50)
            .glassEffect(.regular.interactive(), in: .capsule)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct DestructiveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bodyStrong).foregroundStyle(Color.coralText)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.coralSoft, in: Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

// MARK: - Small pieces

struct FilterChip: View {
    let title: String
    let selected: Bool
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let icon { Image(systemName: icon).font(.system(size: 11, weight: .semibold)) }
                Text(title).font(.labelApp)
            }
                .foregroundStyle(selected ? Color.white : Color.inkSecondary)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background { if selected { Capsule().fill(Color.ink) } }
                .glassEffect(selected ? .identity : .regular.interactive(), in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct TagChip: View {
    enum Style { case mint, coral, outline }
    let text: String
    var style: Style = .outline
    var body: some View {
        Text(text).font(style == .outline ? .labelApp : .microApp)
            .foregroundStyle(style == .mint ? Color.mintDeep : style == .coral ? Color.coralText : Color.inkSecondary)
            .padding(.horizontal, style == .outline ? 11 : 9)
            .padding(.vertical, style == .outline ? 6 : 3)
            .background(Capsule().fill(style == .mint ? Color.mintTint : style == .coral ? Color.coralSoft : Color.white.opacity(0.9)))
            .overlay(Capsule().strokeBorder(style == .outline ? Color.neutralStage : .clear))
    }
}

struct SectionHeader: View {
    let title: String
    var trailing: String? = nil
    var body: some View {
        HStack {
            Text(title).font(.section).foregroundStyle(Color.ink)
            Spacer()
            if let trailing { Text(trailing).font(.labelApp).foregroundStyle(Color.mintDeep) }
        }
        .padding(.leading, 4)
        .padding(.top, 10)
    }
}

struct StepNumber: View {
    let n: Int
    var body: some View {
        Text("\(n)").font(.microApp).foregroundStyle(Color.mintDeep)
            .frame(width: 22, height: 22)
            .background(Color.mintTint, in: Circle())
    }
}

struct LabeledField: View {
    let label: String
    @Binding var text: String
    var prompt: String = ""
    var secure = false
    var error = false
    var axis: Axis = .horizontal

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.labelApp).foregroundStyle(Color.ink)
            Group {
                if secure {
                    SecureField(prompt, text: $text)
                } else {
                    TextField(prompt, text: $text, axis: axis)
                        .lineLimit(axis == .vertical ? 3...8 : 1...1)
                }
            }
            .font(.bodyApp)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, axis == .vertical ? 12 : 0)
            .frame(minHeight: 48)
            .background(Color.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(error ? Color.coralRing : Color.neutralStage, lineWidth: error ? 1.5 : 1))
        }
    }
}

struct ScreenScroll<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Layout.gap) { content }
                .padding(.horizontal, Layout.margin)
                .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(AppBackground())
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.bodyStrong).foregroundStyle(Color.ink)
            Text(message).font(.captionApp).foregroundStyle(Color.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .surfaceCard()
    }
}
