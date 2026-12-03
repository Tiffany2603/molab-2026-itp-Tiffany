import Foundation
import SwiftData

/// Demo data matching the Figma prototype: 24 applications,
/// 10 replies → 5 with tasks → 3 interviews; 14 waiting, 2 tests, 3 interview, 5 closed.
enum SampleData {
    static func loadIfEmpty(_ context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<JobApplication>())) ?? 0
        guard count == 0 else { return }
        load(into: context)
    }

    static func reset(_ context: ModelContext) {
        // Delete object by object so cascade rules run; a batch delete can fail on relationships.
        func wipe<T: PersistentModel>(_ type: T.Type) {
            for object in (try? context.fetch(FetchDescriptor<T>())) ?? [] { context.delete(object) }
        }
        wipe(AppTask.self)
        wipe(ApplicationUpdate.self)
        wipe(PrepQuestion.self)
        wipe(JobApplication.self)
        wipe(ExperienceEntry.self)
        wipe(MailAccount.self)
        try? context.save()
        load(into: context)
    }

    private static func day(_ offset: Int, hour: Int = 9, minute: Int = 0) -> Date {
        let cal = Calendar.current
        let base = cal.date(byAdding: .day, value: offset, to: .now) ?? .now
        return cal.date(bySettingHour: hour, minute: minute, second: 0, of: base) ?? base
    }

    static func load(into context: ModelContext) {
        // MARK: Tests (2)
        let parallel = JobApplication(company: "Parallel Labs", role: "Product Designer", stage: .test, source: "LinkedIn",
                                      appliedAt: day(-13), repliedAt: day(-6, hour: 9, minute: 12),
                                      jobDescription: "Design end-to-end mobile flows for a collaboration product. Work closely with research and engineering. Portfolio with shipped mobile work required.")
        parallel.updates = [
            ApplicationUpdate(date: day(-13, hour: 18), kind: .confirmation, title: "Application received", summary: "Confirmation from Parallel Labs"),
            ApplicationUpdate(date: day(-9, hour: 11), kind: .reply, title: "Recruiter replied",
                              summary: "“Your portfolio stood out. We’d like you to try a short exercise.”",
                              originalText: "Hi Alex,\n\nThanks for applying. Your portfolio stood out to the team, and we’d like you to try a short design exercise as the next step. Details will follow this week.\n\nBest,\nParallel Labs Recruiting",
                              provider: .gmail, messageLink: "https://mail.google.com/mail/u/0/#inbox"),
            ApplicationUpdate(date: day(-6, hour: 9, minute: 12), kind: .assessment, title: "Take-home assignment received",
                              summary: "Due tomorrow, 6:00 PM",
                              originalText: "Hi Alex,\n\nAs promised, here is the take-home exercise. Please design a mobile onboarding flow (3–5 screens), add a short write-up of your decisions, and submit the Figma link in the Greenhouse portal by tomorrow 6:00 PM.\n\nGood luck!\nParallel Labs Recruiting",
                              provider: .gmail, messageLink: "https://mail.google.com/mail/u/0/#inbox"),
        ]
        let takeHome = AppTask(title: "Finish the take-home design exercise", details: "Submit in the Greenhouse portal",
                               steps: ["Design a mobile onboarding flow, 3–5 screens", "Add a short write-up of your decisions", "Submit the Figma link in the Greenhouse portal"],
                               dueAt: day(1, hour: 18), kind: .assessment,
                               sourceSender: "Parallel Labs Recruiting", sourceDate: day(-6, hour: 9, minute: 12), sourceProvider: .gmail,
                               sourceOriginalText: parallel.updates[2].originalText)
        parallel.tasks = [takeHome]
        parallel.questions = []

        let lumen = JobApplication(company: "Lumen Health", role: "UX Designer", stage: .test, source: "Company site",
                                   appliedAt: day(-18), repliedAt: day(-8))
        lumen.updates = [
            ApplicationUpdate(date: day(-18, hour: 20), kind: .confirmation, title: "Application received"),
            ApplicationUpdate(date: day(-8), kind: .assessment, title: "Online assessment sent", summary: "Completed Dec 1",
                              originalText: "Please complete the 45-minute UX assessment within 5 days.", provider: .mail163),
        ]
        let assessment = AppTask(title: "Complete the UX assessment", dueAt: day(-3, hour: 23, minute: 59), kind: .assessment,
                                 sourceSender: "Lumen Health Talent", sourceDate: day(-8), sourceProvider: .mail163,
                                 sourceOriginalText: "Please complete the 45-minute UX assessment within 5 days.")
        assessment.state = .done
        assessment.completedAt = day(-4)
        lumen.tasks = [assessment]

        // MARK: Interviews (3)
        let halcyon = JobApplication(company: "Halcyon Health", role: "UX Designer", stage: .interview, source: "Referral",
                                     appliedAt: day(-15), repliedAt: day(-2),
                                     jobDescription: "Improve patient-facing scheduling and check-in. Comfortable running interviews and usability tests.")
        halcyon.updates = [
            ApplicationUpdate(date: day(-15), kind: .confirmation, title: "Application received"),
            ApplicationUpdate(date: day(-2, hour: 15), kind: .invitation, title: "Interview invitation",
                              summary: "Pick a time for a 45-minute call",
                              originalText: "Hi Alex, we’d love to talk. Please choose a slot for a 45-minute video interview using the link below.",
                              provider: .gmail, messageLink: "https://mail.google.com/mail/u/0/#inbox"),
        ]
        halcyon.tasks = [AppTask(title: "Choose an interview time", details: "Pick a slot in the scheduling link",
                                 steps: ["Open the scheduling link in the email", "Pick a slot that leaves time to prepare"],
                                 dueAt: day(4, hour: 17), kind: .scheduling,
                                 sourceSender: "Halcyon Health Recruiting", sourceDate: day(-2, hour: 15), sourceProvider: .gmail,
                                 sourceOriginalText: halcyon.updates[1].originalText)]

        let monarch = JobApplication(company: "Monarch Bank", role: "Product Designer", stage: .interview, source: "LinkedIn",
                                     appliedAt: day(-20), repliedAt: day(-7),
                                     jobDescription: "Design digital banking experiences for first-time customers. Strong research and prototyping skills. Experience simplifying complex forms is a plus.",
                                     interviewAt: day(1, hour: 10), interviewDetail: "Video call")
        monarch.updates = [
            ApplicationUpdate(date: day(-20), kind: .confirmation, title: "Application received"),
            ApplicationUpdate(date: day(-7), kind: .invitation, title: "Interview scheduled", summary: "Video call",
                              originalText: "Your interview is confirmed. We’ll send a video link the day before.", provider: .mail163),
        ]
        let monarchTask = AppTask(title: "Confirm the interview time", dueAt: day(-6), kind: .scheduling,
                                  sourceSender: "Monarch Bank Careers", sourceDate: day(-7), sourceProvider: .mail163,
                                  sourceOriginalText: "Please confirm your availability.")
        monarchTask.state = .done
        monarchTask.completedAt = day(-6)
        monarch.tasks = [monarchTask]
        monarch.questions = [
            PrepQuestion(question: "Tell me about a time research changed your design.",
                         draft: "In my clinic check-in project, I first assumed patients wanted a faster form. Five interviews showed the real problem was not knowing what to bring. I moved a short checklist to the reminder message and cut the form to one screen.",
                         usedExperienceTitles: ["Clinic check-in redesign", "Design intern, Lumen Health"],
                         missingNote: "Your library has no result for this project. Add one, or the answer will leave it out."),
            PrepQuestion(question: "Why do you want to work in banking?"),
        ]

        let northwind = JobApplication(company: "Northwind Studio", role: "Visual Designer", stage: .interview, source: "Dribbble",
                                       appliedAt: day(-10), repliedAt: Date.now.addingTimeInterval(-3600))
        northwind.updates = [
            ApplicationUpdate(date: day(-10), kind: .confirmation, title: "Application received"),
            ApplicationUpdate(date: Date.now.addingTimeInterval(-3600), kind: .invitation, title: "Recruiter replied",
                              summary: "“Could you share your availability next week?”",
                              originalText: "Hi Alex, loved your work. Could you share your availability next week for a first conversation?",
                              provider: .mail163),
        ]
        northwind.tasks = [AppTask(title: "Reply with your availability", dueAt: day(9, hour: 12), kind: .reply,
                                   sourceSender: "Northwind Studio", sourceDate: Date.now.addingTimeInterval(-3600), sourceProvider: .mail163,
                                   sourceOriginalText: northwind.updates[1].originalText)]

        // MARK: Closed (5): replies without tasks
        let closed: [(String, String, Int)] = [("Ferro Mobility", "Interaction Designer", -4), ("Atlas Grocers", "Product Designer", -9),
                                               ("Brightline Media", "UX Writer", -11), ("Orbit Finance", "Product Designer", -12),
                                               ("Cedar & Co", "Design Intern", -16)]
        var apps = [parallel, lumen, halcyon, monarch, northwind]
        for (company, role, d) in closed {
            let app = JobApplication(company: company, role: role, stage: .closed, source: "LinkedIn", appliedAt: day(d - 10), repliedAt: day(d))
            app.updates = [ApplicationUpdate(date: day(d - 10), kind: .confirmation, title: "Application received"),
                           ApplicationUpdate(date: day(d), kind: .rejection, title: "Not moving forward",
                                             summary: "Standard rejection email", originalText: "Thank you for your interest. We’ve decided to move forward with other candidates.")]
            apps.append(app)
        }

        // MARK: Waiting (14)
        let waiting: [(String, String)] = [("Kestrel Learning", "Learning Designer"), ("Juniper Health", "Product Designer"),
                                          ("Harbor Transit", "UX Designer"), ("Pinecone Labs", "Design Engineer"),
                                          ("Solstice Energy", "Product Designer"), ("Meridian Books", "UX Designer"),
                                          ("Quarry Analytics", "Product Designer"), ("Willow Care", "Service Designer"),
                                          ("Tandem Bikes", "Visual Designer"), ("Nimbus Weather", "Product Designer"),
                                          ("Glasshouse", "UX Researcher"), ("Fable Kids", "Interaction Designer"),
                                          ("Ridge Outdoor", "Product Designer"), ("Lantern Civic", "UX Designer")]
        for (i, (company, role)) in waiting.enumerated() {
            let applied = day(-(i + 1))
            let app = JobApplication(company: company, role: role, stage: .waiting, source: i % 2 == 0 ? "LinkedIn" : "Company site", appliedAt: applied)
            app.updates = [ApplicationUpdate(date: applied.addingTimeInterval(3600), kind: .confirmation, title: "Application received")]
            apps.append(app)
        }
        apps.forEach(context.insert)

        // MARK: Experience library
        let entries: [ExperienceEntry] = [
            ExperienceEntry(title: "Clinic check-in redesign", kind: .project, period: "Spring 2026",
                            background: "Patients at a campus clinic often arrived without the documents they needed, so check-in took a long time.",
                            role: "Lead designer on a team of three.",
                            actions: "Interviewed five patients and two front-desk staff, mapped the check-in journey, moved a short checklist into the reminder message, and cut the form to one screen.",
                            result: ""),
            ExperienceEntry(title: "Design intern, Lumen Health", kind: .work, period: "Jun–Aug 2025",
                            background: "Lumen’s appointment booking had a high drop-off on mobile.",
                            role: "Product design intern on the patient app team.",
                            actions: "Ran usability tests with eight users and redesigned the time-picker and confirmation steps.",
                            result: "Booking completion rose from 61% to 74% in the following month."),
            ExperienceEntry(title: "Campus app accessibility audit", kind: .project, period: "Fall 2025",
                            background: "The campus app had never been checked against accessibility guidelines.",
                            role: "Ran the audit and wrote recommendations.",
                            actions: "Tested with VoiceOver and Dynamic Type, logged 37 issues, and prioritized them with the dev team.",
                            result: ""),
            ExperienceEntry(title: "Prototyping and user interviews", kind: .skills,
                            actions: "Figma, SwiftUI prototypes, interview guides, usability testing, affinity mapping, journey maps"),
            ExperienceEntry(title: "MPS, NYU ITP", kind: .education, period: "2025–2027",
                            actions: "Courses in mobile app development, physical computing, and design for accessibility."),
        ]
        entries.forEach(context.insert)
        context.insert(MailAccount(provider: .gmail, address: "alex.chen@gmail.com"))
        if let gmail = try? context.fetch(FetchDescriptor<MailAccount>()).first {
            gmail.lastCheckedAt = Date.now.addingTimeInterval(-4 * 60)
        }
        try? context.save()
    }
}
