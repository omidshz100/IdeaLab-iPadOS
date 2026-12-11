import SwiftUI
import SwiftData

enum WorkspaceSection: String, CaseIterable, Identifiable {
    case overview, observation, problem, idea, interview, experiment, future, journal, knowledge
    var id: String { rawValue }
    var kind: EntryKind? { EntryKind(rawValue: rawValue) }
    func name(_ fa: Bool) -> String {
        if let kind { return kind.name(fa) }
        return self == .overview ? (fa ? "نمای کلی" : "Overview") : (fa ? "راهنمای ایده‌پردازی" : "Discovery guide")
    }
    var icon: String { kind?.icon ?? (self == .overview ? "square.grid.2x2" : "books.vertical") }
}

struct WorkspaceView: View {
    @AppStorage("persianUI") private var fa = true
    @Environment(\.modelContext) private var modelContext
    @State private var demoMessage: String?
    @Query(sort: \LabEntry.updatedAt, order: .reverse) private var entries: [LabEntry]
    @State private var section: WorkspaceSection? = .overview

    var body: some View {
        NavigationSplitView {
            List(selection: $section) {
                Section(fa ? "فضای کاری" : "Workspace") {
                    ForEach(WorkspaceSection.allCases) { item in
                        Label(item.name(fa), systemImage: item.icon).tag(item)
                    }
                }
                Section {
                    Toggle("فارسی", isOn: $fa)
                    Button {
                        importDemoData()
                    } label: {
                        Label(fa ? "افزودن داده نمونه" : "Load sample data", systemImage: "square.and.arrow.down")
                    }
                    Text(fa ? "داده‌های آموزشی ساختگی؛ اطلاعات موجود جایگزین نمی‌شوند." : "Fictional practice data; existing records are not replaced.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .listStyle(.sidebar)
            .navigationTitle(fa ? "آزمایشگاه ایده" : "Idea Lab")
        } detail: {
            if let section {
                if let kind = section.kind {
                    EntryList(kind: kind, fa: fa).id(kind)
                } else if section == .overview {
                    dashboard
                } else {
                    GuideView(fa: fa)
                }
            } else {
                ContentUnavailableView(fa ? "یک بخش را انتخاب کن" : "Select a section", systemImage: "sidebar.left")
            }
        }
        .environment(\.layoutDirection, fa ? .rightToLeft : .leftToRight)
        .tint(.indigo)
        .alert(fa ? "داده نمونه" : "Sample data", isPresented: Binding(get: { demoMessage != nil }, set: { if !$0 { demoMessage = nil } })) {
            Button(fa ? "باشه" : "OK") { demoMessage = nil }
        } message: { Text(demoMessage ?? "") }
    }

    private func importDemoData() {
        do {
            let result = try DemoData.insert(into: modelContext, persian: fa)
            if result.entries == 0 {
                demoMessage = fa ? "تمام نمونه‌ها از قبل وجود دارند." : "All samples already exist."
            } else {
                demoMessage = fa ? "\(result.entries) پرونده و \(result.assessments) ارزیابی نمونه اضافه شد." : "Added \(result.entries) sample entries and \(result.assessments) assessments."
            }
        } catch {
            demoMessage = error.localizedDescription
        }
    }

    private var dashboard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(fa ? "امروز چه چیزی کم است؟" : "What is missing today?")
                        .font(.largeTitle.bold())
                    Text(fa ? "ابتدا مشکل را ببین؛ قضاوت را به بعد موکول کن." : "Notice the problem first. Leave judgment for later.")
                        .foregroundStyle(.secondary)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 16) {
                    ForEach([EntryKind.observation, .problem, .idea, .experiment]) { kind in
                        Button {
                            section = WorkspaceSection(rawValue: kind.rawValue)
                        } label: {
                            VStack(alignment: .leading, spacing: 12) {
                                Image(systemName: kind.icon).foregroundStyle(.indigo)
                                Text(entries.filter { $0.kind == kind }.count.formatted()).font(.largeTitle.bold())
                                Text(kind.name(fa)).font(.subheadline)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(20)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                        }.buttonStyle(.plain)
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text(fa ? "تمرین امروز" : "Today's reflection").font(.title2.bold())
                    let index = Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 1
                    let prompt = DiscoveryPrompt.all[(index - 1) % DiscoveryPrompt.all.count]
                    Text(fa ? prompt.fa : prompt.en).font(.title3)
                    Button(fa ? "ثبت مشاهده" : "Capture an observation") { section = .observation }
                        .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
                .background(Color.indigo.opacity(0.10), in: RoundedRectangle(cornerRadius: 20))
                Text(fa ? "اصل راهنما: نیاز واقعی مهم‌تر از جذابیت ظاهری ایده است." : "Guiding principle: actual need matters more than a plausible idea.")
                    .foregroundStyle(.secondary)
            }.padding(28)
        }.navigationTitle(fa ? "نمای کلی" : "Overview")
    }
}

struct GuideView: View {
    let fa: Bool
    var body: some View {
        List {
            Section {
                Link(fa ? "مقاله اصلی پل گراهام" : "Paul Graham — original essay", destination: URL(string: "https://paulgraham.com/startupideas.html")!)
                Text(fa ? "این تمرین‌ها برداشت کاربردی از مقاله هستند، نه متن یا فرمول رسمی نویسنده." : "These exercises are an applied interpretation, not the author's official scoring system.")
                    .foregroundStyle(.secondary)
            }
            Section(fa ? "تمرین‌های کشف فرصت" : "Discovery exercises") {
                ForEach(DiscoveryPrompt.all) { prompt in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(fa ? prompt.fa : prompt.en)
                        Text(prompt.section).font(.caption).foregroundStyle(.secondary)
                    }.padding(.vertical, 5)
                }
            }
        }.navigationTitle(fa ? "راهنمای ایده‌پردازی" : "Discovery guide")
    }
}
