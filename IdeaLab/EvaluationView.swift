import SwiftUI
import SwiftData

struct EvaluationView: View {
    let ideaID: UUID
    let fa: Bool
    @Query private var assessments: [Assessment]
    @State private var selected: Principle?

    private func assessment(_ p: Principle) -> Assessment? {
        assessments.first { $0.ideaID == ideaID && $0.principleID == p.id }
    }
    private var supported: Int {
        Principle.all.filter { assessment($0)?.status == .supported }.reduce(0) { $0 + $1.weight }
    }
    private var coverage: Int {
        Principle.all.filter { p in
            guard let item = assessment(p) else { return false }
            return item.status != .unknown
        }.reduce(0) { $0 + $1.weight }
    }

    var body: some View {
        List {
            Section { SectionHelp(topic: .evaluation, fa: fa) }
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Text(fa ? "وزن معیارهای دارای شاهد" : "Weight of supported criteria").font(.headline)
                    Text("\(supported) / 100").font(.largeTitle.bold().monospacedDigit())
                    ProgressView(value: Double(supported), total: 100).tint(.indigo)
                    Text(fa ? "پوشش ارزیابی: \(coverage)٪" : "Assessment coverage: \(coverage)%")
                    Text(fa ? "امتیاز، احتمال موفقیت نیست. معیار نامشخص ردشده محسوب نمی‌شود." : "This is not a probability of success. Unknown does not mean contradicted.")
                        .font(.caption).foregroundStyle(.secondary)
                    if Principle.all.contains(where: { $0.isCritical && assessment($0)?.status != .supported }) {
                        Label(fa ? "ابتدا برای واقعی بودن مشکل و شدت نیاز شاهد جمع کن." : "Gather evidence of reality and urgency first.", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }.padding(.vertical, 12)
            }
            Section(fa ? "معیارها" : "Criteria") {
                ForEach(Principle.all) { p in
                    Button { selected = p } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(fa ? p.fa : p.en).font(.headline).foregroundStyle(.primary)
                            Text("\(p.section) · \(p.weight)%").font(.caption).foregroundStyle(.secondary)
                            let status = assessment(p)?.status ?? .unknown
                            Text(status.name(fa)).font(.subheadline)
                            if let evidence = assessment(p)?.evidence, !evidence.isEmpty {
                                Text(evidence).font(.subheadline).foregroundStyle(.secondary).lineLimit(3)
                            }
                        }.padding(.vertical, 6)
                    }.buttonStyle(.plain)
                }
            }
        }
        .navigationTitle(fa ? "ارزیابی ایده" : "Idea evaluation")
        .sheet(item: $selected) { p in
            AssessmentEditor(ideaID: ideaID, principle: p, fa: fa, item: assessment(p))
        }
    }
}

struct AssessmentEditor: View {
    let ideaID: UUID
    let principle: Principle
    let fa: Bool
    let item: Assessment?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var status: EvidenceStatus
    @State private var evidence: String
    @State private var error: String?

    init(ideaID: UUID, principle: Principle, fa: Bool, item: Assessment?) {
        self.ideaID = ideaID
        self.principle = principle
        self.fa = fa
        self.item = item
        _status = State(initialValue: item?.status ?? .unknown)
        _evidence = State(initialValue: item?.evidence ?? "")
    }
    var body: some View {
        NavigationStack {
            Form {
                Section { SectionHelp(topic: .evaluation, fa: fa) }
                Text(fa ? principle.fa : principle.en).font(.headline)
                Picker(fa ? "وضعیت" : "Status", selection: $status) {
                    ForEach(EvidenceStatus.allCases) { s in Text(s.name(fa)).tag(s) }
                }
                Section(fa ? "شاهد، تاریخ یا منبع" : "Evidence, date or source") {
                    TextEditor(text: $evidence).frame(minHeight: 170)
                }
                Text(fa ? "برای تأیید یا رد باید شاهد ثبت شود؛ فرضیات را نامشخص نگه دار." : "Record evidence to support or contradict a claim. Keep assumptions unknown.")
                    .foregroundStyle(.secondary)
            }
            .navigationTitle(fa ? "ثبت ارزیابی" : "Record assessment")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(fa ? "انصراف" : "Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(fa ? "ذخیره" : "Save") { save() }
                        .disabled(status != .unknown && evidence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert(fa ? "خطای ذخیره" : "Save error", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
        }
    }
    private func save() {
        let record = item ?? Assessment(ideaID: ideaID, principleID: principle.id, status: status, evidence: evidence)
        if item == nil { context.insert(record) }
        record.statusRaw = status.rawValue
        record.evidence = evidence
        record.updatedAt = .now
        do { try context.save(); dismiss() } catch { context.rollback(); self.error = error.localizedDescription }
    }
}
