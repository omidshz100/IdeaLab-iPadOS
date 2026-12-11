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
                SectionHelp(topic: .overview, fa: fa)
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
            Section {
                SectionHelp(topic: .knowledge, fa: fa)
            }
            Section(fa ? "راهنمای بخش‌های اپلیکیشن" : "App section guides") {
                ForEach(HelpTopic.allCases.filter { $0 != .knowledge }, id: \.self) { topic in
                    SectionHelp(topic: topic, fa: fa)
                }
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


// Local, bilingual usage guidance for each existing screen.
enum HelpTopic: String, CaseIterable {
    case overview, observation, problem, idea, interview, experiment, future, journal, knowledge, evaluation

    init(kind: EntryKind) {
        self = HelpTopic(rawValue: kind.rawValue) ?? .observation
    }

    func content(_ fa: Bool) -> GuideContent {
        switch self {
        case .overview:
            return GuideContent(title: fa ? "نمای کلی" : "Overview",
                                purpose: fa ? "نمای کلی مسیر کشف مشکل تا آزمایش ایده و تعداد پرونده‌های ثبت‌شده را نشان می‌دهد." : "See your discovery pipeline and the number of saved records.",
                                steps: fa ? ["از تمرین امروز شروع کن و بدون قضاوت به آن فکر کن.","برای مشاهده یک مشکل، گزینه ثبت مشاهده را بزن و سپس با علامت + پرونده بساز.","از کارت‌های آماری وارد بخش‌های مربوط شو. برای تمرین می‌توانی از منوی کناری داده نمونه را اضافه کنی."] : ["Start with today's reflection without judging the idea.","Tap Capture an observation, then + to create a record.","Use the count cards to open sections. Load sample data from the sidebar for practice."],
                                example: fa ? "امروز برای یافتن یک وسیله چند بار از دیگران سؤال کردم؛ آن را به عنوان مشاهده ثبت می‌کنم." : "Today I asked several people to locate a shared item; I record that as an observation.",
                                caution: fa ? "تعداد پرونده‌ها معیار موفقیت نیست. داده‌های نمونه ساختگی‌اند و نباید شواهد واقعی محسوب شوند." : "Record counts do not measure success. Sample data is fictional, not real evidence.")
        case .observation:
            return GuideContent(title: fa ? "مشاهدات" : "Observations",
                                purpose: fa ? "ثبت اتفاقات، نیازهای برآورده‌نشده و اصطکاک‌های روزمره پیش از فکر کردن به محصول." : "Capture events, unmet needs and everyday friction before thinking about products.",
                                steps: fa ? ["علامت + را بزن و عنوانی کوتاه درباره اتفاق بنویس.","در شرح بنویس دقیقاً چه دیدی، چه زمانی و کجا؛ افراد درگیر را در بخش زمینه مشخص کن.","ذخیره کن. اگر مشاهده ارزش بررسی دارد، در بانک مشکلات پرونده بساز و آن را به این مشاهده متصل کن."] : ["Tap + and give the event a short title.","Describe exactly what happened, when and where; identify the people involved in Context.","Save. If worth investigating, create a problem record and link it to this observation."],
                                example: fa ? "مسئول پذیرش در یک ساعت چند بار آدرس درمانگاه را برای تماس‌گیرندگان توضیح داد." : "A receptionist explained the clinic address to callers several times in one hour.",
                                caution: fa ? "فعلاً راه‌حل، اندازه بازار و درآمد را ارزیابی نکن. آنچه دیدی را از حدس خود جدا کن." : "Do not evaluate solutions, market size or revenue yet. Separate what you saw from what you inferred.")
        case .problem:
            return GuideContent(title: fa ? "بانک مشکلات" : "Problem bank",
                                purpose: fa ? "تبدیل مشاهدات خام به مشکل مشخص و قابل بررسی، بدون فرض گرفتن نیاز مشتری." : "Turn raw observations into specific, investigable problems without assuming customer demand.",
                                steps: fa ? ["با + یک مشکل ایجاد کن؛ شرح بده چه کاری سخت است و برای چه کسی.","در مورد مرتبط، مشاهده اصلی را انتخاب کن. در زمینه، کاربران، تکرار و اثر مشکل را ثبت کن.","در شواهد، اندازه‌گیری یا گفته واقعی کاربر و روش فعلی حل مشکل را بنویس؛ در اقدام بعدی یک سؤال یا آزمایش مشخص تعیین کن."] : ["Create a problem with +; describe what is difficult and for whom.","Link the original observation. Record users, frequency and impact in Context.","Record measurements or actual user statements and existing workarounds in Evidence; set a concrete question or test as the next action."],
                                example: fa ? "پاسخ‌گویی تکراری به سؤال آدرس، کار پذیرش را قطع می‌کند؛ باید زمان از دست‌رفته را اندازه بگیرم." : "Repeated address questions interrupt reception work; I need to measure the time lost.",
                                caution: fa ? "وجود مشکل را با شواهد بررسی کن؛ یک مشاهده به تنهایی شدت یا گستردگی نیاز را ثابت نمی‌کند." : "Investigate with evidence; one observation does not establish severity or prevalence.")
        case .idea:
            return GuideContent(title: fa ? "ایده‌ها" : "Ideas",
                                purpose: fa ? "ثبت راه‌حل‌های احتمالی برای مشکلات شناسایی‌شده و انتخاب گروه اولیه کاربران." : "Capture possible solutions to identified problems and choose an initial user group.",
                                steps: fa ? ["با + راه‌حل پیشنهادی را ثبت کن و در مورد مرتبط، مشکل را انتخاب کن.","در زمینه توضیح بده چه گروه کوچکی همین حالا به آن نیاز دارد، چرا روش فعلی کافی نیست و نسخه اولیه چه کاری می‌کند.","شواهد و اقدام بعدی را بنویس؛ پس از ذخیره، پرونده را باز کن و ارزیابی بر اساس اصول مقاله را انجام بده."] : ["Tap + to record a proposed solution and link the problem.","In Context, describe the small group that needs it now, why the current approach fails and what a first version does.","Record evidence and a next action; save, open the idea and select Evaluate against principles."],
                                example: fa ? "راهنمای ساده چندزبانه برای اطلاعات نوبت یک درمانگاه کوچک، نه دستیار عمومی برای همه کسب‌وکارها." : "A simple multilingual appointment guide for one small clinic, not a general assistant for every business.",
                                caution: fa ? "فناوری جذاب یا تعریف دیگران به معنای تقاضا نیست. ایده را به مشکل و رفتار واقعی کاربران متصل کن." : "Interesting technology or compliments do not establish demand. Connect the idea to problems and actual user behavior.")
        case .interview:
            return GuideContent(title: fa ? "مصاحبه‌ها" : "Interviews",
                                purpose: fa ? "شناخت رفتار و مشکلات واقعی کاربران و بررسی فرضیات با گفت‌وگو، نه تبلیغ ایده." : "Learn about real user behavior and problems, testing assumptions through conversation rather than pitching.",
                                steps: fa ? ["با + پرونده بساز و مشکل یا ایده مربوط را انتخاب کن.","در زمینه نقش فرد و زمان گفت‌وگو را ثبت کن؛ در شرح از آخرین تجربه واقعی، روش فعلی، هزینه و شدت مشکل بپرس.","در شواهد پاسخ‌ها و رفتارهای واقعی را جدا از برداشت خود بنویس و در اقدام بعدی سؤال حل‌نشده را مشخص کن."] : ["Create a record with + and link the problem or idea.","Record the person's role and interview date in Context; ask about their last real experience, workaround, cost and severity in the description.","Record actual answers and behaviors separately from your interpretation; identify an unresolved question as the next action."],
                                example: fa ? "آخرین بار چه زمانی برای پاسخ به یک سؤال تکراری کارت را متوقف کردی؟ اکنون چگونه آن را حل می‌کنی؟" : "When did you last interrupt your work to answer a repeated question? How do you handle it now?",
                                caution: fa ? "سؤال القایی مثل «اگر این اپ را بسازم می‌خری؟» کافی نیست. اطلاعات هویتی و محرمانه غیرضروری ثبت نکن." : "Leading questions such as 'Would you buy my app?' are insufficient. Avoid unnecessary identifying or confidential information.")
        case .experiment:
            return GuideContent(title: fa ? "آزمایش‌ها" : "Experiments",
                                purpose: fa ? "آزمودن یک فرضیه با معیار موفقیت از پیش تعیین‌شده و ثبت نتیجه واقعی پیش از سرمایه‌گذاری بیشتر." : "Test a hypothesis against a predefined success criterion and record the actual result before investing further.",
                                steps: fa ? ["با + یک آزمایش بساز؛ در شرح فرضیه قابل آزمون و در زمینه گروه یا شرایط آزمایش را بنویس.","در مورد مرتبط، مشکل یا ایده را انتخاب کن. در روش آزمایش و معیار موفقیت، روش، مدت، تعداد افراد و آستانه موفقیت را پیش از اجرا تعیین کن.","بعد از اجرا، پرونده را ویرایش کن و در نتیجه مشاهده‌شده، عدد واقعی، محدودیت‌ها و تصمیم ادامه، تغییر یا توقف را ثبت کن."] : ["Create an experiment with +; write a testable hypothesis and the test group or conditions.","Link the problem or idea. Set method, duration, participant count and success threshold before running the test.","After running it, edit the record and enter actual measurements, limitations and the decision to continue, change or stop."],
                                example: fa ? "فرضیه: ارسال راهنمای نوبت تماس‌های تکراری را ۳۰٪ کم می‌کند. ابتدا تعداد تماس‌ها را اندازه بگیر و سپس دو دوره مشابه را مقایسه کن." : "Hypothesis: an appointment guide reduces repeat calls by 30%. Measure the baseline and compare similar periods.",
                                caution: fa ? "۳۰٪ فقط معیار نمونه است. تا آزمایش انجام نشده نتیجه را نامشخص بگذار؛ نتیجه منفی را هم ثبت کن." : "30% is only an example threshold. Keep results unknown until the test runs; record negative results too.")
        case .future:
            return GuideContent(title: fa ? "رصد آینده" : "Future radar",
                                purpose: fa ? "شناخت تغییرات فناوری، رفتار و صنایع که امکان حل مشکلات قبلاً دشوار را فراهم می‌کنند." : "Notice changes in technology, behavior and industries that could make previously difficult problems solvable.",
                                steps: fa ? ["با + یک تغییر یا فناوری را ثبت کن؛ توضیح بده چه چیزی نسبت به قبل ممکن یا ارزان‌تر شده است.","در زمینه حوزه، کاربران و مشکلات احتمالی مرتبط را بنویس؛ در شواهد منبع، تاریخ و محدودیت‌ها را ثبت کن.","در اقدام بعدی یک تحقیق یا نمونه کوچک تعیین کن. اگر نیاز واقعی پیدا شد، آن را جداگانه در مشاهدات یا بانک مشکلات ثبت کن."] : ["Add a change or technology with +; describe what became possible or cheaper.","Record the domain, users and possible problems in Context; add source, date and limitations in Evidence.","Set a research task or small prototype as the next action. Record any real need separately in Observations or Problem bank."],
                                example: fa ? "ترجمه روی دستگاه شاید وابستگی به اینترنت را کاهش دهد؛ کیفیت و نیاز کاربران هنوز باید بررسی شود." : "On-device translation may reduce internet dependence; quality and user need still need testing.",
                                caution: fa ? "ترند فناوری به خودی خود ایده کسب‌وکار نیست. به عنوان کاربر یا سازنده آن را تجربه کن و دنبال خلأ واقعی بگرد." : "A technology trend is not a business idea by itself. Experience it as a user or builder and look for real gaps.")
        case .journal:
            return GuideContent(title: fa ? "دفتر روزانه" : "Journal",
                                purpose: fa ? "پرورش عادت دیدن فرصت‌ها و مرور تجربه‌ها بدون فشار برای تولید ایده استارتاپی." : "Develop the habit of noticing opportunities and reflecting on experience without pressure to invent startup ideas.",
                                steps: fa ? ["با + یک یادداشت با تاریخ یا عنوان روز بساز.","بنویس چه چیزی توجهت را جلب کرد، چه آموختی و چه فرضی را زیر سؤال بردی.","در پایان یک سؤال برای فردا بنویس؛ مشاهده خام ارزشمند را در بخش مشاهدات جداگانه ثبت کن."] : ["Add a dated or titled journal entry with +.","Record what caught your attention, what you learned and which assumption you questioned.","End with a question for tomorrow; record valuable raw observations separately in Observations."],
                                example: fa ? "امروز فهمیدم افراد ابزارهای موجود را به شکل متفاوتی استفاده می‌کنند؛ فردا دلیل آن را می‌پرسم." : "Today I noticed people using existing tools in unexpected ways; tomorrow I will ask why.",
                                caution: fa ? "لازم نیست هر روز ایده جدید پیدا کنی. پروژه‌های جانبی و کنجکاوی نیز بخشی از آماده‌سازی ذهن هستند." : "You do not need a new idea every day. Curiosity and side projects help prepare your mind.")
        case .knowledge:
            return GuideContent(title: fa ? "راهنمای ایده‌پردازی" : "Discovery guide",
                                purpose: fa ? "مجموعه تمرین‌های الهام‌گرفته از مقاله پل گراهام برای کشف خلأها از زوایای مختلف." : "A collection of exercises inspired by Paul Graham's essay for noticing gaps from different angles.",
                                steps: fa ? ["مقاله اصلی را از لینک بالای صفحه مطالعه کن؛ برای باز کردن لینک اینترنت لازم است.","یک تمرین مرتبط با شرایط فعلی انتخاب کن و به آن در محیط واقعی پاسخ بده.","پاسخ را در مشاهدات یا دفتر روزانه بنویس؛ اگر نیاز مشخص پیدا شد، فرایند بررسی مشکل را آغاز کن."] : ["Read the original essay from the link at the top; opening the link requires internet.","Choose an exercise relevant to your situation and answer it through real-world experience.","Record the answer in Observations or Journal; investigate any specific unmet need."],
                                example: fa ? "تمرین کارهای پردردسر: امروز کدام فرایند را فقط به دلیل خسته‌کننده بودن نادیده گرفتم؟" : "Difficult-work exercise: which process did I overlook today because it seemed tedious?",
                                caution: fa ? "تمرین‌ها برداشت کاربردی از مقاله‌اند؛ همه اصول نباید معیار امتیازدهی باشند." : "The exercises are an applied interpretation of the essay; not every principle is a scoring criterion.")
        case .evaluation:
            return GuideContent(title: fa ? "ارزیابی ایده" : "Idea evaluation",
                                purpose: fa ? "بررسی هشت معیار وزنی و ثبت شواهد موافق، مخالف و موارد نامشخص برای هر ایده." : "Review eight weighted criteria and record supporting, contrary and unknown evidence for each idea.",
                                steps: fa ? ["روی یک معیار بزن؛ وضعیت دارای شاهد، شاهد مخالف یا نامشخص را انتخاب کن.","برای وضعیت موافق یا مخالف، شاهد، تاریخ یا منبع را بنویس و ذخیره کن. برای فرضیات بدون شاهد، نامشخص را انتخاب کن.","عدد اول مجموع وزن معیارهای دارای شاهد است؛ پوشش ارزیابی مجموع وزن معیارهای دارای شاهد و شاهد مخالف است. برای معیارهای نامشخص اقدام بعدی تعریف کن."] : ["Tap a criterion; choose Supported, Contradicted or Unknown.","For supported or contradicted, record evidence, date or source and save. Keep untested assumptions Unknown.","The first number sums supported weights; coverage sums supported and contradicted weights. Plan next steps for unknown criteria."],
                                example: fa ? "اگر واقعی بودن مشکل با وزن ۲۰ تأیید و شدت نیاز با وزن ۲۰ رد شود، امتیاز ۲۰ و پوشش ۴۰ درصد است؛ سایر معیارها نامشخص فرض شده‌اند." : "If the 20-point reality criterion is supported and the 20-point urgency criterion contradicted, score is 20 and coverage 40%, assuming all others are unknown.",
                                caution: fa ? "امتیاز احتمال موفقیت نیست؛ نبود شاهد برای واقعی بودن و شدت نیاز را با امتیاز سایر معیارها جبران نکن. وزن‌ها فعلاً ثابت و پیشنهادی‌اند، نه فرمول رسمی مقاله." : "The score is not a probability of success. Other criteria cannot compensate for missing evidence of reality or urgency. Current weights are fixed design choices, not the essay's official formula.")
        }
    }
}

struct GuideContent {
    let title: String
    let purpose: String
    let steps: [String]
    let example: String
    let caution: String
}

struct SectionHelp: View {
    let topic: HelpTopic
    let fa: Bool
    @State private var expanded = false

    var body: some View {
        let guide = topic.content(fa)
        DisclosureGroup(isExpanded: $expanded) {
            VStack(alignment: .leading, spacing: 12) {
                Text(fa ? "این بخش چه کاری انجام می‌دهد؟" : "What is this section for?")
                    .font(.subheadline.bold())
                Text(guide.purpose)
                Text(fa ? "چگونه استفاده کنم؟" : "How to use it")
                    .font(.subheadline.bold())
                ForEach(Array(guide.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(index + 1).").foregroundStyle(.secondary)
                        Text(step).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                Text(fa ? "مثال آموزشی" : "Example")
                    .font(.subheadline.bold())
                Text(guide.example)
                Label(fa ? "نکته مهم" : "Important", systemImage: "info.circle")
                    .font(.subheadline.bold())
                Text(guide.caution).foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
            .textSelection(.enabled)
        } label: {
            Label(fa ? "راهنمای استفاده: \(guide.title)" : "How to use: \(guide.title)", systemImage: "questionmark.circle")
                .font(.subheadline.weight(.semibold))
        }
        .environment(\.layoutDirection, fa ? .rightToLeft : .leftToRight)
    }
}
