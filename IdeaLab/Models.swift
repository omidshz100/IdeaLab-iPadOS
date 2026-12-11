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


// Fictional practice data. Explicit import only; existing records are never overwritten.
@MainActor
enum DemoData {
    struct Result {
        let entries: Int
        let assessments: Int
    }

    private static func id(_ number: Int) -> UUID {
        UUID(uuid: (0x49, 0x44, 0x45, 0x41, 0x4C, 0x41, 0x42, 0x44, 0x45, 0x4D, 0x4F, 0, 0, 0, 0, UInt8(number)))
    }

    static func insert(into context: ModelContext, persian fa: Bool) throws -> Result {
        let existing = Set(try context.fetch(FetchDescriptor<LabEntry>()).map { $0.id })
        var inserted = Set<UUID>()
        var count = 0
        var assessmentCount = 0
        func language(_ f: String, _ e: String) -> String { fa ? f : e }
        let prefix = language("[نمونه] ", "[DEMO] ")
        let fictional = language("داده آموزشی ساختگی؛ نتیجه واقعی تحقیقات بازار نیست. ", "Fictional practice data, not real market research. ")

        func add(_ n: Int, _ kind: EntryKind, _ f: String, _ e: String,
                 _ notes: String, people: String = "", evidence: String = "",
                 outcome: String = "", parent: Int? = nil) {
            let uid = id(n)
            guard !existing.contains(uid), !inserted.contains(uid) else { return }
            let entry = LabEntry(kind: kind, title: prefix + language(f, e),
                                 notes: fictional + notes, context: people,
                                 evidence: evidence.isEmpty ? "" : fictional + evidence,
                                 outcome: outcome, parentID: parent.map { id($0) })
            entry.id = uid
            context.insert(entry)
            inserted.insert(uid)
            count += 1
        }

        func assess(_ idea: Int, _ principle: String, _ status: EvidenceStatus, _ evidence: String) {
            // Only assess freshly imported ideas, preserving user-edited assessments.
            guard inserted.contains(id(idea)) else { return }
            context.insert(Assessment(ideaID: id(idea), principleID: principle,
                                      status: status, evidence: fictional + evidence))
            assessmentCount += 1
        }

        // Scenario A: a narrow customer group with a recurring operational problem.
        add(1, .observation, "تماس‌های تکراری درباره نوبت", "Repeated appointment calls",
            language("در یک صبح فرضی، مسئول پذیرش ۶ بار ساعت و آدرس نوبت را توضیح داد.", "During a fictional morning, a receptionist repeated appointment time and address details six times."),
            people: language("پذیرش یک درمانگاه کوچک", "Small clinic reception"))
        add(2, .problem, "اتلاف وقت پذیرش برای پاسخ‌های تکراری", "Reception time lost to repeated questions",
            language("کارکنان بین تماس‌ها و کارهای حضوری جابه‌جا می‌شوند. مسئله اولیه صرفاً اطلاعات نوبت است، نه تشخیص یا درمان.", "Staff switch between calls and in-person work. The initial scope is appointment information, not diagnosis or treatment."),
            people: language("مدیر و کارکنان پذیرش درمانگاه‌های کوچک", "Managers and reception staff at small clinics"),
            evidence: language("مشاهده آموزشی شماره ۱؛ تکرار پرسش‌ها در یک صبح فرضی.", "Demo observation 1: repeated questions in a fictional morning."),
            outcome: language("فراوانی و زمان صرف‌شده را در یک هفته واقعی اندازه بگیر.", "Measure frequency and time spent during a real week."), parent: 1)
        add(3, .idea, "راهنمای چندزبانه اطلاعات نوبت", "Multilingual appointment information guide",
            language("یک راهنمای ساده برای ساعت، آدرس و تغییر نوبت؛ پاسخ از اطلاعات تأییدشده و ارجاع به پذیرش در موارد نامشخص.", "A simple guide for time, address and rescheduling; answers use approved information and uncertain cases go to reception."),
            people: language("ابتدا یک درمانگاه کوچک با تماس‌های پرتکرار", "Start with one small clinic with frequent calls"),
            evidence: language("نیاز و امکان استفاده اولیه در سناریوی آموزشی دیده شده‌اند؛ پرداخت و مقیاس هنوز نامشخص‌اند.", "Need and early adoption appear in the fictional scenario; payment and scale remain unknown."),
            outcome: language("یک نمونه دستی با پذیرش آزمایش شود.", "Trial a manual prototype with reception."), parent: 2)
        add(4, .interview, "گفت‌وگو با مسئول پذیرش", "Receptionist interview",
            language("پرسش: آخرین بار این مشکل چه زمانی رخ داد؟ پاسخ فرضی: امروز صبح، هنگام ثبت مراجعه‌کننده حضوری.", "Question: when did this last happen? Fictional answer: this morning while checking in a visitor."),
            evidence: language("پاسخ فرضی: حاضر است نسخه محدود را آزمایش کند، اما اختیار خرید ندارد.", "Fictional answer: willing to test a limited version but has no purchasing authority."),
            outcome: language("با مدیر دارای اختیار خرید مصاحبه کن.", "Interview the purchasing decision-maker."), parent: 3)
        add(5, .experiment, "آزمایش دستی پیش از ساخت", "Manual test before building",
            language("فرضیه: ارسال راهنمای تأییدشده، پرسش‌های تکراری را کاهش می‌دهد.", "Hypothesis: sending an approved guide reduces repeated questions."),
            evidence: language("روش پیشنهادی: مقایسه دو دوره مشابه؛ معیار پیشنهادی کاهش ۳۰٪ تماس تکراری بدون افت کیفیت پاسخ.", "Proposed method: compare two similar periods; target a 30% reduction in repeated calls without reducing answer quality."),
            outcome: language("هنوز اجرا نشده؛ نتیجه نامشخص است.", "Not yet run; result unknown."), parent: 3)
        add(6, .future, "دسترسی به ترجمه روی دستگاه", "On-device translation opportunity",
            language("بررسی کن آیا ترجمه محلی می‌تواند هزینه یا وابستگی به اینترنت را کاهش دهد؛ کیفیت هنوز باید آزمایش شود.", "Explore whether local translation could reduce cost or internet dependency; quality still needs testing."))
        add(7, .journal, "از ابزار جذاب تا نیاز واقعی", "From interesting technology to actual need",
            language("به جای ساخت یک دستیار عمومی، ابتدا یک پرسش پرتکرار و یک کاربر مشخص را پیدا کن.", "Instead of building a general assistant, find one repeated question and one specific user first."))

        // Scenario B: a mundane neglected problem with untested demand.
        add(8, .observation, "جست‌وجوی تجهیزات آزمایشگاه", "Searching for lab equipment",
            language("در سناریوی فرضی، دانشجویی برای یافتن کابل و آداپتور از سه نفر پرس‌وجو کرد.", "In a fictional scenario, a student asked three people to find a cable and adapter."))
        add(9, .problem, "نامشخص بودن محل تجهیزات مشترک", "Unclear location of shared equipment",
            language("محل تجهیزات و مسئول تحویل آن‌ها در پیام‌های پراکنده ثبت می‌شود.", "Equipment location and borrowers are tracked in scattered messages."),
            people: language("دانشجویان و مسئول یک آزمایشگاه", "Students and one lab coordinator"),
            outcome: language("بررسی کن چند بار در ماه اتفاق می‌افتد.", "Check how often it happens each month."), parent: 8)
        add(10, .idea, "دفتر امانت تجهیزات با کد QR", "QR equipment checkout",
            language("یک دفتر ساده برای ثبت تحویل، بازگشت و محل تجهیزات با کد QR.", "A small checkout log for borrowing, returns and equipment location using QR codes."),
            people: language("یک آزمایشگاه دانشگاهی", "One university lab"),
            outcome: language("ابتدا با برچسب و فرم ساده بدون ساخت اپ آزمایش کن.", "Start with labels and a simple form before building an app."), parent: 9)
        add(11, .interview, "مصاحبه با مسئول آزمایشگاه", "Lab coordinator interview",
            language("پاسخ فرضی: مشکل وجود دارد، اما شاید فقط در شروع ترم جدی باشد.", "Fictional answer: the issue exists, but may be serious only at the start of term."),
            evidence: language("شدت و تکرار مشکل نامشخص است.", "Severity and frequency are unknown."), parent: 10)
        add(12, .experiment, "آزمایش فرم امانت", "Checkout form trial",
            language("فرضیه: ثبت یک‌مرحله‌ای باعث کاهش زمان جست‌وجو می‌شود.", "Hypothesis: one-step checkout reduces search time."),
            evidence: language("پیشنهاد: آزمایش یک هفته‌ای با ۱۰ قلم تجهیز و ثبت زمان جست‌وجو.", "Proposed one-week trial with ten items and search-time measurement."),
            outcome: language("در انتظار اجرا.", "Awaiting execution."), parent: 10)
        add(13, .future, "برچسب‌های ارزان برای وسایل مشترک", "Low-cost labels for shared equipment",
            language("بررسی کن ترکیب برچسب قابل اسکن و ابزارهای موجود چه کاری را ساده‌تر می‌کند.", "Investigate what scanning labels and existing tools can simplify."))
        add(14, .journal, "مشکلات خسته‌کننده را حذف نکن", "Don't dismiss boring problems",
            language("کسی که به دنبال یک ایده هیجان‌انگیز است ممکن است نیازهای روزمره آزمایشگاه را نبیند.", "Someone seeking an exciting idea may overlook everyday lab needs."))

        // Scenario C: plausible sounding idea with contrary evidence.
        add(15, .observation, "گفت‌وگوهای پراکنده درباره حیوانات خانگی", "Scattered pet-owner conversations",
            language("در سناریوی فرضی، چند دوست درباره حیوانات خود در گروه پیام‌رسان صحبت کردند.", "In a fictional scenario, friends discussed pets in an existing messaging group."))
        add(16, .problem, "فرضیه وجود نیاز به جامعه مستقل", "Hypothesized need for a separate community",
            language("آیا صحبت درباره حیوانات واقعاً نیاز به یک سرویس جداگانه ایجاد می‌کند؟ هنوز شواهد کافی نداریم.", "Does talking about pets actually require a separate service? Evidence is insufficient."), parent: 15)
        add(17, .idea, "شبکه اجتماعی صاحبان حیوانات خانگی", "Social network for pet owners",
            language("نمونه ایده ظاهراً منطقی مقاله؛ تعداد زیاد افراد علاقه‌مند به معنی نیاز فوری نیست.", "The essay's example of a plausible-sounding idea: many interested people do not necessarily imply urgent need."),
            outcome: language("پیش از ساخت، رفتار واقعی و تعهد کاربران را بررسی کن.", "Check actual behavior and commitment before building."), parent: 16)
        add(18, .interview, "بررسی علاقه در برابر نیاز", "Interest versus actual need",
            language("در گفت‌وگوی فرضی، افراد ایده را جالب دانستند اما گفتند از گروه فعلی راضی‌اند.", "In a fictional interview, people liked the idea but were satisfied with their existing group."),
            evidence: language("علاقه کلامی بدون قصد تغییر ابزار.", "Verbal interest without intent to switch."), parent: 17)
        add(19, .experiment, "آزمایش تعهد به استفاده", "Adoption commitment test",
            language("فرضیه: دست‌کم ۳ نفر از ۱۰ نفر حاضرند همین هفته به نمونه اولیه بپیوندند.", "Hypothesis: at least three out of ten people will join a prototype this week."),
            evidence: language("نتیجه شبیه‌سازی‌شده: هیچ‌یک از ۱۰ نفر تعهد به استفاده ندادند.", "Simulated result: none of ten people committed to use."),
            outcome: language("معیار موفقیت برآورده نشد؛ این فقط نتیجه ساختگی برای تمرین است.", "Success criterion not met; this is only a fictional exercise."), parent: 17)
        add(20, .journal, "تعریف یک ایده کافی نیست", "Compliments are not enough",
            language("بین «جالب است» و «همین حالا به آن نیاز دارم» تفاوت وجود دارد.", "There is a difference between 'interesting' and 'I need it now.'"))

        assess(3, "reality", .supported, language("مشاهده و مصاحبه فرضی ۱ و ۴.", "Fictional observation and interview 1 and 4."))
        assess(3, "urgency", .supported, language("کاربر فرضی حاضر است نسخه محدود را آزمایش کند.", "Fictional user is willing to try a limited version."))
        assess(3, "payment", .unknown, language("با مسئول خرید هنوز مصاحبه نشده است.", "Purchasing decision-maker not interviewed."))
        assess(3, "build", .unknown, language("آزمایش فنی انجام نشده است.", "Technical test not run."))
        assess(3, "expansion", .unknown, language("فقط یک درمانگاه فرضی بررسی شده است.", "Only one fictional clinic considered."))
        assess(10, "reality", .supported, language("مشاهده فرضی ۸ و مصاحبه ۱۱.", "Fictional observation 8 and interview 11."))
        assess(10, "urgency", .unknown, language("تکرار و شدت مشکل نیازمند اندازه‌گیری است.", "Frequency and severity need measurement."))
        assess(10, "payment", .unknown, language("خریدار و بودجه مشخص نیست.", "Buyer and budget unknown."))
        assess(17, "reality", .unknown, language("گفت‌وگو درباره حیوانات دلیل کافی برای وجود مشکل نیست.", "Pet conversations do not establish an unmet need."))
        assess(17, "urgency", .contradicted, language("در آزمایش ساختگی ۱۹ هیچ تعهدی ثبت نشد.", "No commitment in fictional experiment 19."))
        assess(17, "payment", .unknown, language("تمایل به پرداخت آزمایش نشده است.", "Willingness to pay has not been tested."))
        assess(17, "gap", .contradicted, language("کاربران فرضی از راه‌حل فعلی راضی‌اند.", "Fictional users are satisfied with their current solution."))

        do {
            try context.save()
            return Result(entries: count, assessments: assessmentCount)
        } catch {
            context.rollback()
            throw error
        }
    }
}
