import Foundation
import SwiftData

enum EntryKind: String, CaseIterable, Identifiable {
    case observation, problem, idea, interview, experiment, future, journal
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .observation: return "eye"
        case .problem: return "tray.full"
        case .idea: return "lightbulb"
        case .interview: return "bubble.left.and.bubble.right"
        case .experiment: return "testtube.2"
        case .future: return "sparkle.magnifyingglass"
        case .journal: return "book"
        }
    }
    func name(_ fa: Bool) -> String {
        switch self {
        case .observation: return fa ? "مشاهدات" : "Observations"
        case .problem: return fa ? "بانک مشکلات" : "Problem bank"
        case .idea: return fa ? "ایده‌ها" : "Ideas"
        case .interview: return fa ? "مصاحبه‌ها" : "Interviews"
        case .experiment: return fa ? "آزمایش‌ها" : "Experiments"
        case .future: return fa ? "رصد آینده" : "Future radar"
        case .journal: return fa ? "دفتر روزانه" : "Journal"
        }
    }
    var parentKinds: [EntryKind] {
        switch self {
        case .problem: return [.observation]
        case .idea: return [.problem]
        case .interview, .experiment: return [.problem, .idea]
        default: return []
        }
    }
}

@Model
final class LabEntry {
    @Attribute(.unique) var id: UUID
    var kindRaw: String
    var title: String
    var notes: String
    var context: String
    var evidence: String
    var outcome: String
    var parentID: UUID?
    var createdAt: Date
    var updatedAt: Date

    init(kind: EntryKind, title: String, notes: String = "", context: String = "", evidence: String = "", outcome: String = "", parentID: UUID? = nil) {
        id = UUID()
        kindRaw = kind.rawValue
        self.title = title
        self.notes = notes
        self.context = context
        self.evidence = evidence
        self.outcome = outcome
        self.parentID = parentID
        createdAt = .now
        updatedAt = .now
    }

    var kind: EntryKind { EntryKind(rawValue: kindRaw) ?? .observation }
}

enum EvidenceStatus: String, CaseIterable, Identifiable {
    case unknown, supported, contradicted
    var id: String { rawValue }
    func name(_ fa: Bool) -> String {
        switch self {
        case .unknown: return fa ? "نامشخص" : "Unknown"
        case .supported: return fa ? "دارای شاهد" : "Supported"
        case .contradicted: return fa ? "شاهد مخالف" : "Contradicted"
        }
    }
}

@Model
final class Assessment {
    var ideaID: UUID
    var principleID: String
    var statusRaw: String
    var evidence: String
    var updatedAt: Date

    init(ideaID: UUID, principleID: String, status: EvidenceStatus, evidence: String) {
        self.ideaID = ideaID
        self.principleID = principleID
        self.statusRaw = status.rawValue
        self.evidence = evidence
        updatedAt = .now
    }
    var status: EvidenceStatus { EvidenceStatus(rawValue: statusRaw) ?? .unknown }
}

struct Principle: Identifiable {
    let id: String
    let en: String
    let fa: String
    let section: String
    let weight: Int
    var isCritical: Bool { id == "reality" || id == "urgency" }

    static let all: [Principle] = [
        .init(id: "reality", en: "Is there a real, observed problem?", fa: "آیا مشکل واقعی و مشاهده‌شده است؟", section: "Problems", weight: 20),
        .init(id: "urgency", en: "Who urgently needs a solution now?", fa: "چه کسی همین حالا نیاز فوری به راه‌حل دارد؟", section: "Well", weight: 20),
        .init(id: "payment", en: "Is there evidence of willingness to pay or adopt?", fa: "آیا شواهدی از تمایل به پرداخت یا استفاده وجود دارد؟", section: "Recipes / Notes", weight: 15),
        .init(id: "expertise", en: "Do I understand this domain and its users?", fa: "آیا حوزه و کاربران آن را می‌شناسم؟", section: "Self / Recipes", weight: 10),
        .init(id: "build", en: "Can I build a useful first version?", fa: "آیا توان ساخت نسخه اولیه مفید را دارم؟", section: "Self", weight: 10),
        .init(id: "gap", en: "What specific need are alternatives overlooking?", fa: "راه‌حل‌های فعلی چه نیاز مشخصی را نادیده گرفته‌اند؟", section: "Competition", weight: 10),
        .init(id: "expansion", en: "Is there a plausible path beyond the first niche?", fa: "آیا مسیر احتمالی برای گسترش بازار اولیه وجود دارد؟", section: "Well", weight: 10),
        .init(id: "future", en: "Do relevant changes make the opportunity stronger?", fa: "آیا تغییرات آینده این فرصت را تقویت می‌کنند؟", section: "Organic / Recipes", weight: 5)
    ]
}

struct DiscoveryPrompt: Identifiable {
    let id: String
    let en: String
    let fa: String
    let section: String
    static let all: [DiscoveryPrompt] = [
        .init(id: "01", en: "What frustrated you today? Record only the raw gap.", fa: "امروز چه چیزی آزارت داد؟ فقط خلأ خام را ثبت کن.", section: "Noticing"),
        .init(id: "02", en: "What would you pay for right now if someone made it?", fa: "اگر کسی چه چیزی را بسازد، همین حالا برایش پول می‌دهی؟", section: "Recipes"),
        .init(id: "03", en: "What work is tedious, manual or needlessly complicated?", fa: "چه کاری خسته‌کننده، دستی یا بی‌دلیل پیچیده است؟", section: "Filters"),
        .init(id: "04", en: "What do people in another domain struggle with?", fa: "افراد یک حوزه متفاوت با چه مشکلی درگیر هستند؟", section: "School"),
        .init(id: "05", en: "What need emerged while building a previous project?", fa: "در پروژه قبلی با چه نیاز تازه‌ای مواجه شدی؟", section: "Recipes"),
        .init(id: "06", en: "What does a neglected group need urgently?", fa: "یک گروه نادیده‌گرفته‌شده به چه چیزی نیاز فوری دارد؟", section: "Well / Recipes"),
        .init(id: "07", en: "What has become possible because technology changed?", fa: "با تغییر فناوری چه کاری تازه امکان‌پذیر شده است؟", section: "Self / Organic"),
        .init(id: "08", en: "Which boring or difficult opportunity have you dismissed?", fa: "کدام فرصت را فقط به دلیل سختی یا غیرجذاب بودن کنار گذاشته‌ای؟", section: "Filters"),
        .init(id: "09", en: "If you were a consultant for one user, what would you solve?", fa: "اگر مشاور یک کاربر بودی، چه مشکلی را برایش حل می‌کردی؟", section: "Recipes"),
        .init(id: "10", en: "What interesting side project could teach you something?", fa: "چه پروژه جانبی جذابی می‌تواند چیزی به تو بیاموزد؟", section: "School / Organic"),
        .init(id: "11", en: "What is treated as normal but should be questioned?", fa: "چه چیزی طبیعی فرض شده که باید زیر سؤال برود؟", section: "Noticing"),
        .init(id: "12", en: "Which function of an inefficient industry could change?", fa: "کدام کارکرد یک صنعت ناکارآمد می‌تواند تغییر کند؟", section: "Recipes"),
        .init(id: "13", en: "What can a specific user do with even a rough first version?", fa: "یک کاربر مشخص با نسخه اولیه و ناقص چه کاری می‌تواند انجام دهد؟", section: "Well"),
        .init(id: "14", en: "Would you use your own product if someone else built it?", fa: "اگر شخص دیگری محصولت را می‌ساخت، از آن استفاده می‌کردی؟", section: "Notes"),
        .init(id: "15", en: "What have you learned from an actual user about existing solutions?", fa: "از یک کاربر واقعی درباره راه‌حل‌های موجود چه آموختی؟", section: "Competition"),
        .init(id: "16", en: "Can you test commitment before spending time building?", fa: "آیا می‌توانی پیش از ساخت، تعهد واقعی مشتری را آزمایش کنی؟", section: "Notes"),
        .init(id: "17", en: "Which distinctive personal circumstance gives you a different need?", fa: "کدام ویژگی خاص زندگی‌ات نیاز متفاوتی ایجاد کرده است؟", section: "Recipes")
    ]
}
