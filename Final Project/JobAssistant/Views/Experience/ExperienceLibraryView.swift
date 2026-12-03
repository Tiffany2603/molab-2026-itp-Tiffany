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

            Button { practicing = true } label: {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        Image(systemName: "bubble.left.and.text.bubble.right")
                            .font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        Spacer()
                        Image(systemName: "arrow.right").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.mintDeep)
                            .frame(width: 36, height: 36).background(Color.white, in: Circle())
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Mock interview").font(.titleL1).foregroundStyle(.white)
                        Text(practiceLine).font(.captionApp).foregroundStyle(.white.opacity(0.82))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(Color.mintDeep, in: RoundedRectangle(cornerRadius: Layout.l1Radius, style: .continuous))
                .shadow(color: Color.mintDeep.opacity(0.25), radius: 14, y: 6)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Start mock interview")

            VStack(alignment: .leading, spacing: 8) {
                Text("Add to library").font(.labelApp).foregroundStyle(Color.inkSecondary).padding(.leading, 4)
                HStack(spacing: 8) {
                    methodTile(.type, icon: "pencil", title: "Type")
                    methodTile(.speak, icon: "mic", title: "Speak")
                    methodTile(.file, icon: "doc.badge.arrow.up", title: "Import")
                }
            }
            .padding(.top, 4)

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    FilterChip(title: "All \(entries.count)", selected: kindFilter == nil && !showMissingOnly) {
                        kindFilter = nil; showMissingOnly = false
                    }
                    if !missing.isEmpty {
                        FilterChip(title: "Incomplete \(missing.count)", selected: showMissingOnly, icon: "circle.lefthalf.filled") {
                            kindFilter = nil; showMissingOnly = true
                        }
                    }
                    ForEach(ExperienceKind.allCases) { kind in
                        let n = entries.filter { $0.kind == kind }.count
                        if n > 0 {
                            FilterChip(title: "\(kind.title) \(n)", selected: kindFilter == kind) {
                                kindFilter = kind; showMissingOnly = false
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()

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

    private var practiceLine: String {
        let n = entries.filter { $0.kind == .work || $0.kind == .project || $0.kind == .example }.count
        return n == 0 ? "Add an experience first, then practise answering" : "Questions drawn from your \(n) experience\(n == 1 ? "" : "s")"
    }

    private func methodTile(_ method: AddMethod, icon: String, title: String) -> some View {
        Button { adding = method } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 14, weight: .medium))
                Text(title).font(.labelApp)
            }
            .foregroundStyle(Color.inkSecondary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Color.white.opacity(0.45), in: RoundedRectangle(cornerRadius: Layout.tileRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Layout.tileRadius, style: .continuous).strokeBorder(Color.neutralStage, lineWidth: 1))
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
                if entry.kind == .work || entry.kind == .project || entry.kind == .example || usedCount > 0 {
                    HStack(spacing: 12) {
                        if entry.kind == .work || entry.kind == .project || entry.kind == .example {
                            CompletenessMarker(missing: entry.missingFields)
                        }
                        if usedCount > 0 {
                            Label("\(usedCount)", systemImage: "text.bubble")
                                .font(.microApp).foregroundStyle(Color.inkSecondary)
                                .labelStyle(.titleAndIcon)
                                .accessibilityLabel("Used in \(usedCount) answer\(usedCount == 1 ? "" : "s")")
                        }
                    }
                    .padding(.top, 3)
                }
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkSecondary)
        }
        .padding(.leading, 16).padding(.trailing, 14).padding(.vertical, 13)
        .surfaceCard()
    }
}

/// Four segments for background, role, what you did and result. A hollow one is a part still to fill in.
struct CompletenessMarker: View {
    let missing: [String]
    private static let parts = ["Background", "Your role", "What you did", "Result"]

    var body: some View {
        let filled = Self.parts.count - missing.count
        HStack(spacing: 6) {
            HStack(spacing: 3) {
                ForEach(Self.parts, id: \.self) { part in
                    Capsule()
                        .fill(missing.contains(part) ? Color.clear : Color.mintRing)
                        .overlay(Capsule().strokeBorder(missing.contains(part) ? Color.neutralStage : .clear, lineWidth: 1))
                        .frame(width: 12, height: 5)
                }
            }
            Text("\(filled)/\(Self.parts.count)").font(.microApp).monospacedDigit()
                .foregroundStyle(Color.inkSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(missing.isEmpty ? "All 4 parts filled" : "\(filled) of 4 parts filled. Missing \(missing.joined(separator: ", "))")
    }
}
