import Foundation

// Local, rule-based stand-ins used while AI is not connected.
// They never invent facts: they only rearrange what the user wrote.

struct OfflineEmailAnalyzer: EmailAnalyzing {
    func analyze(_ email: IncomingEmail) async throws -> EmailAnalysis {
        let text = (email.subject + " " + email.body).lowercased()
        func has(_ words: [String]) -> Bool { words.contains { text.contains($0) } }

        let kind: UpdateKind
        var action: String?
        if has(["unfortunately", "move forward with other", "not moving forward", "other candidates"]) {
            kind = .rejection
        } else if has(["take-home", "assessment", "assignment", "exercise", "coding challenge"]) {
            kind = .assessment; action = "Complete the assignment"
        } else if has(["interview", "schedule", "availability", "choose a time", "calendly"]) {
            kind = .invitation; action = "Choose an interview time"
        } else if has(["received your application", "thank you for applying", "application received"]) {
            kind = .confirmation
        } else if has(["portfolio", "resume", "cv", "your experience", "your application"]) {
            kind = .reply
        } else {
            kind = .unclear
        }

        let deadline = Self.findDeadline(in: email.body, after: email.receivedAt)
        let company = Self.companyName(fromSender: email.from)
        return EmailAnalysis(isJobRelated: kind != .unclear || has(["job", "role", "position", "recruit"]),
                             company: company?.isEmpty == false ? company : nil,
                             role: nil,
                             updateKind: kind,
                             summary: email.subject,
                             requiredAction: action,
                             deadline: deadline,
                             needsUserCheck: kind == .unclear || (action != nil && deadline == nil))
    }

    /// Finds a date like "tomorrow 6:00 PM", "Friday" or "Dec 12" in the text.
    /// A day with no time counts as due at 5:00 PM that day.
    static func findDeadline(in body: String, after date: Date) -> Date? {
        let cal = Calendar.current
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) {
            let matches = detector.matches(in: body, range: NSRange(body.startIndex..., in: body))
            if let found = matches.compactMap(\.date).first(where: { $0 > date }) { return found }
        }
        if body.lowercased().contains("tomorrow"), let next = cal.date(byAdding: .day, value: 1, to: date) {
            return cal.date(bySettingHour: 17, minute: 0, second: 0, of: next)
        }
        return nil
    }

    /// "Parallel Labs Recruiting <jobs@…>" → "Parallel Labs".
    static func companyName(fromSender from: String) -> String? {
        var name = (from.components(separatedBy: "<").first ?? from).trimmed
            .trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
        let suffixes = ["talent acquisition", "recruiting team", "hiring team", "recruiting", "recruitment",
                        "careers", "talent", "hiring", "hr", "jobs", "team"]
        var changed = true
        while changed {
            changed = false
            for suffix in suffixes where name.lowercased().hasSuffix(" " + suffix) {
                name = String(name.dropLast(suffix.count + 1)).trimmed
                    .trimmingCharacters(in: CharacterSet(charactersIn: "-–·|,"))
                    .trimmed
                changed = true
            }
        }
        if name.lowercased().hasPrefix("the ") { name = String(name.dropFirst(4)) }
        return name.isEmpty || name.contains("@") ? nil : name
    }
}

struct OfflineExperienceOrganizer: ExperienceOrganizing {
    func organize(_ text: String) async throws -> OrganizedExperience {
        let sentences = text.replacingOccurrences(of: "\n", with: " ")
            .split(whereSeparator: { ".!?。！？".contains($0) })
            .map { String($0).trimmed }
            .filter { !$0.isEmpty }
        func pick(_ words: [String]) -> String {
            sentences.filter { s in words.contains { s.lowercased().contains($0) } }.joined(separator: ". ")
        }
        let role = pick(["i was", "my role", "i led", "as the", "intern", "lead"])
        let result = pick(["%", "increased", "reduced", "improved", "result", "grew", "cut", "saved"])
        let actions = pick(["i designed", "i built", "i ran", "interviewed", "tested", "created", "redesigned", "wrote"])
        let background = sentences.first ?? ""
        let title = sentences.first.map { String($0.prefix(40)) } ?? "New experience"
        return OrganizedExperience(title: title, kind: .project, background: background,
                                   role: role, actions: actions.isEmpty ? text.trimmed : actions, result: result)
    }
}

struct OfflineAnswerDrafter: AnswerDrafting {
    func draft(_ request: AnswerRequest) async throws -> AnswerDraft {
        guard let main = request.experiences.first else {
            return AnswerDraft(text: "", usedExperienceTitles: [],
                               missingNote: "Your library has nothing that matches this question yet. Add an experience first.",
                               generatedOffline: true)
        }
        var parts: [String] = []
        if !main.background.isEmpty { parts.append("\(main.title): \(main.background)") }
        if !main.role.isEmpty { parts.append("My role: \(main.role)") }
        if !main.actions.isEmpty { parts.append(main.actions) }
        if !main.result.isEmpty { parts.append(main.result) }
        if let second = request.experiences.dropFirst().first, !second.result.isEmpty {
            parts.append("Something similar from \(second.title): \(second.result)")
        }
        if request.options.length == "About 30 sec" { parts = Array(parts.prefix(2)) }
        var text = parts.map { $0.hasSuffix(".") ? $0 : $0 + "." }.joined(separator: " ")
        if !request.company.isEmpty, request.options.length == "About 2 min" {
            text += " That’s the kind of work I’d bring to \(request.company)."
        }
        let missing = main.result.trimmed.isEmpty
            ? "Your library has no result for \(main.title). Add one, or the answer will leave it out."
            : ""
        return AnswerDraft(text: text, usedExperienceTitles: request.experiences.prefix(2).map(\.title),
                           missingNote: missing, generatedOffline: true)
    }
}

/// Finds the most relevant experiences for a question and job description.
/// Simple word-overlap scoring; a real embedding search can replace it later.
enum ExperienceRetriever {
    static func rank(_ entries: [ExperienceEntry], question: String, jobDescription: String, limit: Int = 2) -> [ExperienceEntry] {
        let stop: Set<String> = ["the", "a", "an", "and", "or", "to", "of", "in", "for", "on", "with", "your", "you",
                                 "me", "tell", "about", "time", "when", "what", "how", "why", "did", "do", "i", "my", "is", "are"]
        func words(_ s: String) -> Set<String> {
            Set(s.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init).filter { $0.count > 2 && !stop.contains($0) })
        }
        let q = words(question)
        let jd = words(jobDescription)
        let scored = entries
            .filter { $0.kind == .project || $0.kind == .work || $0.kind == .example }
            .map { entry -> (ExperienceEntry, Double) in
                let w = words(entry.searchableText)
                let score = Double(w.intersection(q).count) * 2 + Double(w.intersection(jd).count)
                    + (entry.result.isEmpty ? 0 : 0.5)
                return (entry, score)
            }
            .sorted { $0.1 > $1.1 }
        return scored.prefix(limit).map(\.0)
    }
}

extension ExperienceEntry {
    var snippet: ExperienceSnippet {
        ExperienceSnippet(title: title, background: background, role: role, actions: actions, result: result)
    }
}

/// Rule-based practice questions and answer checks, used while AI isn't connected.
struct OfflineInterviewCoach: InterviewCoaching {
    func questions(for request: MockInterviewRequest) async throws -> [MockQuestion] {
        var list: [MockQuestion] = []
        let target = request.company.isEmpty ? "this kind of role" : "the \(request.role) role at \(request.company)"
        list.append(MockQuestion(text: "Tell me about yourself and why you want \(target).", category: .roleFit))
        for e in request.experiences {
            if e.result.isEmpty {
                list.append(MockQuestion(text: "Walk me through “\(e.title)”. What did you do, and what changed because of it?",
                                         category: .project, basedOn: e.title))
            } else {
                list.append(MockQuestion(text: "About “\(e.title)”: how did you decide what to do, and how did you know it worked?",
                                         category: .project, basedOn: e.title))
            }
        }
        list += [
            MockQuestion(text: "Tell me about a time you got feedback you disagreed with. What did you do?", category: .behavioral),
            MockQuestion(text: "Describe a time you had to deliver under a tight deadline.", category: .behavioral),
            MockQuestion(text: "Which of your skills would help most in your first three months here?", category: .skills),
        ]
        if !request.company.isEmpty {
            list.append(MockQuestion(text: "What do you know about \(request.company), and what would you want to work on first?",
                                     category: .roleFit))
        }
        // Keep the opener, then mix the rest.
        let opener = list.removeFirst()
        return Array(([opener] + list.shuffled()).prefix(max(1, request.count)))
    }

    func review(answer: String, to question: MockQuestion, experiences: [ExperienceSnippet]) async throws -> AnswerFeedback {
        let text = answer.trimmed
        let lower = text.lowercased()
        let words = text.split(whereSeparator: \.isWhitespace).count
        var good: [String] = []
        var better: [String] = []

        if words < 60 { better.append("It’s short (\(words) words). Aim for about 120–180 words for a one-minute answer.") }
        else if words > 260 { better.append("It’s long (\(words) words). Cut to the situation, what you did, and the result.") }
        else { good.append("Good length for about a minute (\(words) words).") }

        if text.rangeOfCharacter(from: .decimalDigits) != nil { good.append("You used a number, which makes the result concrete.") }
        else { better.append("Add a number if you have one: a percentage, time saved, or how many people it reached.") }

        let ownership = [" i ", "i led", "i designed", "i ran", "i built", "i decided", "my role"]
        if ownership.contains(where: { (" " + lower).contains($0) }) { good.append("It’s clear what you did yourself.") }
        else { better.append("Say what you did with “I”, not only what the team did.") }

        let resultWords = ["result", "increased", "reduced", "improved", "rose", "dropped", "led to", "so that"]
        if resultWords.contains(where: lower.contains) { good.append("You ended with an outcome.") }
        else { better.append("End with what changed because of your work.") }

        if let source = experiences.first(where: { $0.title == question.basedOn }), !source.result.isEmpty,
           !lower.contains(source.result.lowercased().prefix(12)) {
            better.append("Your library has a result for \(source.title) that isn’t in this answer: “\(source.result)”.")
        }
        return AnswerFeedback(strengths: good, improvements: better, generatedOffline: true)
    }
}
