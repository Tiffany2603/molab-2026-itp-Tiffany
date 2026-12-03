import Foundation

/// Alert levels from Design_Language_Spec.md §7.
nonisolated enum AlertLevel: Int, Comparable {
    case l1 = 1   // due within 48 hours and not done
    case l2 = 2   // due within 7 days
    case none = 9

    static func < (a: AlertLevel, b: AlertLevel) -> Bool { a.rawValue < b.rawValue }

    static func of(_ task: AppTask, now: Date = .now) -> AlertLevel {
        guard task.state != .done, let due = task.dueAt else { return .none }
        let hours = due.timeIntervalSince(now) / 3600
        if hours <= 48 { return .l1 }
        if hours <= 24 * 7 { return .l2 }
        return .none
    }
}

/// Numbers for the Progress panel. Rings follow the funnel order:
/// replies → tasks → interviews, each out of all applications (§6.2).
nonisolated struct ProgressSummary {
    var total: Int
    var replies: Int
    var tasks: Int
    var interviews: Int
    var byStage: [Stage: Int]

    init(_ applications: [JobApplication]) {
        total = applications.count
        replies = applications.filter(\.hasReply).count
        tasks = applications.filter(\.hasTask).count
        interviews = applications.filter(\.reachedInterview).count
        var counts: [Stage: Int] = [:]
        for app in applications { counts[app.stage, default: 0] += 1 }
        byStage = counts
    }

    /// Segments of the stage bar in fixed order: waiting → tests → interview → closed.
    var barSegments: [(stage: Stage, count: Int)] {
        [(.waiting, byStage[.waiting] ?? 0),
         (.test, byStage[.test] ?? 0),
         (.interview, (byStage[.interview] ?? 0) + (byStage[.offer] ?? 0)),
         (.closed, byStage[.closed] ?? 0)]
    }

    /// The right-hand label above the bar: the largest segment.
    var largestSegmentText: String {
        guard let top = barSegments.max(by: { $0.count < $1.count }), top.count > 0 else { return "" }
        return "\(top.count) \(top.stage.title.lowercased())"
    }
}

nonisolated extension AppTask {
    /// "Due tomorrow, 6:00 PM"
    var dueText: String {
        guard let due = dueAt else { return "No deadline" }
        let cal = Calendar.current
        let time = due.formatted(date: .omitted, time: .shortened)
        if due < .now { return "Overdue since \(due.formatted(.dateTime.month(.abbreviated).day())), \(time)" }
        if cal.isDateInToday(due) { return "Due today, \(time)" }
        if cal.isDateInTomorrow(due) { return "Due tomorrow, \(time)" }
        return "Due \(due.formatted(.dateTime.weekday(.wide))), \(time)"
    }

    /// "27h left"
    var countdownText: String {
        guard let due = dueAt else { return "" }
        let hours = Int((due.timeIntervalSince(.now) / 3600).rounded(.down))
        if hours < 0 { return "Overdue" }
        if hours < 1 { return "<1h left" }
        if hours < 72 { return "\(hours)h left" }
        return "\(hours / 24)d left"
    }

    /// "Fri"
    var dueDayText: String {
        guard let due = dueAt else { return "" }
        return due.formatted(.dateTime.weekday(.abbreviated))
    }

    /// Why this task sits where it does on Home (Task Details "Why it's on top").
    var whyText: String {
        guard state != .done else { return "Done. It no longer counts toward your open tasks." }
        guard let due = dueAt else { return "It has no deadline, so it stays below tasks that do." }
        let hours = Int(due.timeIntervalSince(.now) / 3600)
        var text: String
        switch AlertLevel.of(self) {
        case .l1: text = hours < 0 ? "The deadline has passed and it isn't done yet." : "Due in \(hours) hours and not done yet."
        case .l2: text = "Due this week and not done yet."
        case .none: text = "Due later than this week."
        }
        if state == .acknowledged {
            text += " You've acknowledged it, so it stays on Home until you mark it done."
        } else if hours > 24 {
            text += " If it's still open, you'll get one more reminder a day before the deadline."
        }
        return text
    }
}
