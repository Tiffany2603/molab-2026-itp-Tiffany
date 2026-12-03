import SwiftUI
import SwiftData

struct ExperienceLibraryView: View {
    @Query(sort: \ExperienceEntry.updatedAt, order: .reverse) private var entries: [ExperienceEntry]
    @State private var kindFilter: ExperienceKind?
    @State private var adding: AddMethod?
    @State private var showMissingOnly = false
    @State private var practicing = false

    enum AddMethod: String, Identifiable {
        case type, speak, file
        var id: String { rawValue }
    }

    private var missing: [ExperienceEntry] { entries.filter { !$0.missingFields.isEmpty } }
    private var visible: [ExperienceEntry] {
        entries
            .filter { kindFilter == nil || $0.kind == kindFilter }
            .filter { !showMissingOnly || !$0.missingFields.isEmpty }
    }

    var body: some View {
        ScreenScroll {
            HStack {
                Text("Experience").font(.largeTitleApp).tracking(-0.6).foregroundStyle(Color.ink)
                Spacer()
                Button { adding = .type } label: {
                    Image(systemName: "plus").font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44).background(Color.mintDeep, in: Circle())
                }
                .accessibilityLabel("Add experience")
            }
            .padding(.leading, 4).padding(.top, 8)

            HStack(spacing: 10) {
                methodTile(.type, icon: "pencil", title: "Type", subtitle: "Write it out")
                methodTile(.speak, icon: "mic", title: "Speak", subtitle: "Talk it through")
                methodTile(.file, icon: "doc.badge.arrow.up", title: "Import", subtitle: "PDF or text")
            }

            Button { practicing = true } label: {
                HStack(spacing: 12) {
                    Image(systemName: "bubble.left.and.text.bubble.right")
                        .font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.mintDeep, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Mock interview").font(.bodyStrong).foregroundStyle(Color.ink)
                        Text("Practice with questions from your library")
                            .font(.captionApp).foregroundStyle(Color.inkSecondary).lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
                }
                .padding(.leading, 14).padding(.trailing, 14).padding(.vertical, 12)
                .background(Color.mintTint.opacity(0.6), in: RoundedRectangle(cornerRadius: Layout.rowRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Layout.rowRadius, style: .continuous).strokeBorder(Color.mintRing.opacity(0.35)))
            }
            .buttonStyle(.plain)

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    FilterChip(title: "All \(entries.count)", selected: kindFilter == nil) { kindFilter = nil }
                    ForEach(ExperienceKind.allCases) { kind in
                        let n = entries.filter { $0.kind == kind }.count
                        if n > 0 {
                            FilterChip(title: "\(kind.title) \(n)", selected: kindFilter == kind) { kindFilter = kind }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()

            if !missing.isEmpty {
                Button { withAnimation(.snappy) { showMissingOnly.toggle() } } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(missing.count) \(missing.count == 1 ? "entry is" : "entries are") missing details")
                                .font(.bodyStrong).foregroundStyle(Color.ink)
                            Text("Add results so answers don’t guess").font(.captionApp).foregroundStyle(Color.coralTextSecondary)
                        }
                        Spacer()
                        Text(showMissingOnly ? "Show all" : "Review").font(.labelApp).foregroundStyle(Color.coralText)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(Color.coralSoft, in: RoundedRectangle(cornerRadius: Layout.rowRadius, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Layout.rowRadius, style: .continuous).strokeBorder(Color.coralSoftBorder))
                }
                .buttonStyle(.plain)
            }

            if entries.isEmpty {
                EmptyStateView(title: "Your library is empty", message: "Add your resume, a project or a skill. Interview answers are built from what’s here.")
            }

            LazyVStack(spacing: 10) {
                ForEach(visible) { entry in
                    NavigationLink(value: entry) { ExperienceRow(entry: entry) }.buttonStyle(.plain)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $practicing) { MockInterviewView() }
        .sheet(item: $adding) { method in
            switch method {
            case .type: ExperienceEditorView(entry: nil)
            case .speak: VoiceCaptureView()
            case .file: FileImportView()
            }
        }
    }

    private func methodTile(_ method: AddMethod, icon: String, title: String, subtitle: String) -> some View {
        Button { adding = method } label: {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon).font(.system(size: 18, weight: .medium)).foregroundStyle(Color.mintDeep)
                    .frame(width: 24, height: 24, alignment: .leading)
                Text(title).font(.bodyStrong).foregroundStyle(Color.ink)
                Text(subtitle).font(.captionApp).foregroundStyle(Color.inkSecondary).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 14).padding(.trailing, 10).padding(.vertical, 14)
            .surfaceCard()
        }
        .buttonStyle(.plain)
    }
}

struct ExperienceRow: View {
    let entry: ExperienceEntry
    @Query private var questions: [PrepQuestion]

    private var usedCount: Int { questions.filter { $0.usedExperienceTitles.contains(entry.title) }.count }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.title).font(.bodyStrong).foregroundStyle(Color.ink)
                Text([entry.kind.singular, entry.period].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.captionApp).foregroundStyle(Color.inkSecondary)
                if !entry.missingFields.isEmpty {
                    TagChip(text: "Missing \(entry.missingFields.first!.lowercased())", style: .coral)
                } else if usedCount > 0 {
                    TagChip(text: "Used in \(usedCount) answer\(usedCount == 1 ? "" : "s")", style: .mint)
                }
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
        }
        .padding(.leading, 16).padding(.trailing, 14).padding(.vertical, 13)
        .surfaceCard()
    }
}
