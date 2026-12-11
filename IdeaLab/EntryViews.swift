import SwiftUI
import SwiftData

struct EntryList: View {
    let kind: EntryKind
    let fa: Bool
    @Environment(\.modelContext) private var context
    @Query(sort: \LabEntry.updatedAt, order: .reverse) private var entries: [LabEntry]
    @Query private var assessments: [Assessment]
    @State private var search = ""
    @State private var showNew = false
    @State private var pendingDelete: LabEntry?
    @State private var error: String?

    private var filtered: [LabEntry] {
        entries.filter { $0.kind == kind && (search.isEmpty || $0.title.localizedCaseInsensitiveContains(search) || $0.notes.localizedCaseInsensitiveContains(search)) }
    }
    var body: some View {
        NavigationStack {
            List {
                Section { SectionHelp(topic: HelpTopic(kind: kind), fa: fa) }
                if filtered.isEmpty {
                    ContentUnavailableView(fa ? "هنوز موردی ثبت نشده" : "No matching entries", systemImage: kind.icon)
                }
                ForEach(filtered) { entry in
                    NavigationLink {
                        EntryDetail(entry: entry, fa: fa)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(entry.title).font(.headline)
                            if !entry.notes.isEmpty {
                                Text(entry.notes).lineLimit(2).foregroundStyle(.secondary)
                            }
                            Text(entry.updatedAt, style: .date).font(.caption).foregroundStyle(.secondary)
                        }.padding(.vertical, 5)
                    }
                    .swipeActions { Button(role: .destructive) { pendingDelete = entry } label: { Label(fa ? "حذف" : "Delete", systemImage: "trash") } }
                }
            }
            .navigationTitle(kind.name(fa))
            .searchable(text: $search, prompt: fa ? "جست‌وجو" : "Search")
            .toolbar { Button { showNew = true } label: { Label(fa ? "ثبت جدید" : "New entry", systemImage: "plus") } }
            .sheet(isPresented: $showNew) { EntryEditor(kind: kind, fa: fa) }
            .confirmationDialog(fa ? "این مورد حذف شود؟" : "Delete this entry?", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }), titleVisibility: .visible) {
                Button(fa ? "حذف" : "Delete", role: .destructive) {
                    if let entry = pendingDelete { remove(entry) }
                    pendingDelete = nil
                }
            }
            .alert(fa ? "خطای ذخیره" : "Save error", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
        }
    }
    private func remove(_ entry: LabEntry) {
        for child in entries where child.parentID == entry.id { child.parentID = nil }
        for item in assessments where item.ideaID == entry.id { context.delete(item) }
        context.delete(entry)
        do { try context.save(); MediaStore.deleteEntry(entry.id) } catch { context.rollback(); self.error = error.localizedDescription }
    }
}

struct EntryDetail: View {
    let entry: LabEntry
    let fa: Bool
    @Query private var entries: [LabEntry]
    @State private var edit = false
    var body: some View {
        List {
            Section { SectionHelp(topic: HelpTopic(kind: entry.kind), fa: fa) }
            Section {
                Text(entry.title).font(.title.bold())
                if !entry.notes.isEmpty { Text(entry.notes).textSelection(.enabled) }
            }
            MediaDetailSection(entryID: entry.id, fa: fa)
            if !entry.context.isEmpty { Section(fa ? "زمینه / افراد درگیر" : "Context / people") { Text(entry.context).textSelection(.enabled) } }
            if !entry.evidence.isEmpty { Section(fa ? "شواهد" : "Evidence") { Text(entry.evidence).textSelection(.enabled) } }
            if !entry.outcome.isEmpty { Section(fa ? "نتیجه / اقدام بعدی" : "Outcome / next action") { Text(entry.outcome).textSelection(.enabled) } }
            if let parent = entries.first(where: { $0.id == entry.parentID }) {
                Section(fa ? "مورد مرتبط" : "Linked source") { Text(parent.title) }
            }
            let children = entries.filter { $0.parentID == entry.id }
            if !children.isEmpty {
                Section(fa ? "موارد وابسته" : "Related entries") {
                    ForEach(children) { child in
                        Label(child.title, systemImage: child.kind.icon)
                    }
                }
            }
            if entry.kind == .idea {
                Section { NavigationLink { EvaluationView(ideaID: entry.id, fa: fa) } label: { Label(fa ? "ارزیابی بر اساس اصول مقاله" : "Evaluate against principles", systemImage: "checklist") } }
            }
        }
        .navigationTitle(entry.title)
        .toolbar { Button(fa ? "ویرایش" : "Edit") { edit = true } }
        .sheet(isPresented: $edit) { EntryEditor(kind: entry.kind, fa: fa, entry: entry) }
    }
}

struct EntryEditor: View {
    let kind: EntryKind
    let fa: Bool
    let entry: LabEntry?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \LabEntry.updatedAt, order: .reverse) private var entries: [LabEntry]
    @StateObject private var media: MediaDraft
    @State private var title: String
    @State private var notes: String
    @State private var people: String
    @State private var evidence: String
    @State private var outcome: String
    @State private var parentID: UUID?
    @State private var error: String?

    init(kind: EntryKind, fa: Bool, entry: LabEntry? = nil) {
        self.kind = kind
        self.fa = fa
        self.entry = entry
        _media = StateObject(wrappedValue: MediaDraft(entryID: entry?.id))
        _title = State(initialValue: entry?.title ?? "")
        _notes = State(initialValue: entry?.notes ?? "")
        _people = State(initialValue: entry?.context ?? "")
        _evidence = State(initialValue: entry?.evidence ?? "")
        _outcome = State(initialValue: entry?.outcome ?? "")
        _parentID = State(initialValue: entry?.parentID)
    }
    var body: some View {
        NavigationStack {
            Form {
                Section { SectionHelp(topic: HelpTopic(kind: kind), fa: fa) }
                Section {
                    TextField(fa ? "عنوان" : "Title", text: $title)
                    TextEditor(text: $notes).frame(minHeight: 140)
                } header: {
                    Text(kind == .observation ? (fa ? "مشاهده خام، بدون راه‌حل یا قضاوت" : "Raw observation, without solution or judgment") : (fa ? "شرح" : "Description"))
                }
                MediaEditorSection(draft: media, fa: fa)
                Section(fa ? "زمینه و افراد درگیر" : "Context and people") {
                    TextEditor(text: $people).frame(minHeight: 72)
                }
                if !kind.parentKinds.isEmpty {
                    Section(fa ? "ارتباط با موارد قبلی" : "Link to earlier entries") {
                        Picker(fa ? "مورد مرتبط" : "Linked entry", selection: $parentID) {
                            Text(fa ? "بدون ارتباط" : "None").tag(nil as UUID?)
                            ForEach(entries.filter { kind.parentKinds.contains($0.kind) }) { item in
                                Text(item.title).tag(Optional(item.id))
                            }
                        }
                    }
                }
                if kind != .observation && kind != .journal {
                    Section(kind == .experiment ? (fa ? "روش آزمایش و معیار موفقیت" : "Test method and success criteria") : (fa ? "شواهد واقعی" : "Actual evidence")) {
                        TextEditor(text: $evidence).frame(minHeight: 90)
                    }
                    Section(kind == .experiment ? (fa ? "نتیجه مشاهده‌شده" : "Observed result") : (fa ? "اقدام بعدی" : "Next action")) {
                        TextEditor(text: $outcome).frame(minHeight: 90)
                    }
                }
            }
            .interactiveDismissDisabled(true)
            .navigationTitle(entry == nil ? (fa ? "ثبت جدید" : "New entry") : (fa ? "ویرایش" : "Edit"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(fa ? "انصراف" : "Cancel") { media.cancel(fa: fa); dismiss() }.disabled(media.busy || media.recordingSince != nil) }
                ToolbarItem(placement: .confirmationAction) {
                    Button(fa ? "ذخیره" : "Save", action: save)
                        .disabled(media.locked || (title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && media.attachments.isEmpty))
                }
            }
            .alert(fa ? "خطای ذخیره" : "Save error", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
        }
    }
    private func save() {
        guard !media.locked else { return }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let firstLine = notes.split(whereSeparator: \.isNewline).first.map { String($0.prefix(80)) } ?? ""
        let fallback = firstLine.isEmpty ? (fa ? "ثبت صوتی یا تصویری" : "Media entry") : firstLine
        let finalTitle = trimmed.isEmpty ? fallback : trimmed
        let item = entry ?? LabEntry(kind: kind, title: finalTitle)
        let copied: [URL]
        do { copied = try media.prepareSave(entryID: item.id) }
        catch { self.error = error.localizedDescription; return }
        if entry == nil { context.insert(item) }
        item.title = finalTitle
        item.notes = notes
        item.context = people
        item.evidence = evidence
        item.outcome = outcome
        item.parentID = parentID
        item.updatedAt = .now
        do {
            try context.save()
            media.finishSave()
            NotificationCenter.default.post(name: .entryMediaChanged, object: item.id)
            dismiss()
        } catch {
            context.rollback()
            for url in copied { try? FileManager.default.removeItem(at: url) }
            self.error = error.localizedDescription
        }
    }
}
