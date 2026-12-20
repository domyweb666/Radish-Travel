// 今日（分頁最上層）：只講今天。照現在幾點放一件最重要的事，下面再列今天的提醒。
// 2026-12-10 多米改版清單第 3 項：「需要有個今日，就是專門回答今天，然後給予提醒的，會依據時間提醒當前最重要的事或是目的。」
// 還沒出發：倒數、過期要再查的、還沒訂的、下一則提醒。旅途中：下一站卡（2026-12-15 起只放這裡，Components/TripNextStop.swift）、今天的站（Components/TodayPath.swift）、
// 今天要訂的、晚上看明天。最後一天：回程。回來之後：去過的。沒有這趟：一顆「開一趟」。現在幾點一律走 nowHour。
// 規則都是現成的（Remind.swift、Now.swift、Book.swift），這裡只挑今天的出來排。
// 2026-12-21（.uiux/09-出發前任務線）：前一天提入境卡、抵達那天列打了勾用得到的（Components/TodayReadyCard.swift）、最後一天講行李。規則在 JourneyPrep.swift。
import SwiftUI

struct TodayScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav

    var body: some View {
        Screen("今日", actions: { TopActions() }) {
            // 每分鐘重畫一次：時段（上午／下午／晚上）跟著現在走
            TimelineView(.periodic(from: Date(), by: 60)) { ctx in
                content(ctx.date)
            }
        }
    }

    @ViewBuilder
    private func content(_ now: Date) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s6) {
            if let trip = store.s.trip, let phase = store.phase {
                switch phase {
                case .plan(let daysToGo):
                    dateRow(now)
                    planToday(trip, daysToGo, now)
                case .trip(let day):
                    tripToday(trip, day, now)
                case .done:
                    dateRow(now)
                    doneToday(trip)
                }
            } else {
                dateRow(now)
                // 沒有這趟：一顆「開一趟」直接切到這趟分頁（那裡就是開一趟的表單）
                DomyEmptyState(
                    icon: IconPaths.tabTrip,
                    title: "還沒有這趟",
                    message: "排好一趟之後，這裡每天告訴你今天最重要的事。",
                    actionTitle: "開一趟",
                    action: { nav.show(.trip) }
                )
            }
        }
    }

    /// 日期那一行（還沒出發、回來之後、沒有這趟）。旅途中是「第 2 天・12/11（五）下午 2:05」，兩種同一個樣子（topLine）
    private func dateRow(_ now: Date) -> some View {
        topLine("\(fmtDay(store.today))\(clockText(now))", id: "today-date")
    }

    /// 標題下面那一行：今天幾號、現在幾點
    private func topLine(_ text: String, id: String) -> some View {
        DomyText(text, .headline)
            .padding(.top, -T.Space.s4)
            .accessibilityIdentifier(id)
    }

    /// 例：晚上 8:05。小時走 nowHour（UI 測試可以固定），分鐘照手機
    private func clockText(_ now: Date) -> String {
        let c: DateComponents = Calendar.current.dateComponents([.minute], from: now)
        let h: Int = nowHour(now)
        let m: Int = c.minute ?? 0
        let half: Int = h > 12 ? h - 12 : h
        let mm: String = m < 10 ? "0\(m)" : "\(m)"
        return "\(clockPart(h)) \(half):\(mm)"
    }

    private func clockPart(_ h: Int) -> String {
        if h < 5 { return "凌晨" }
        if h < 12 { return "早上" }
        if h < 13 { return "中午" }
        return h < 18 ? "下午" : "晚上"
    }

    /* ---------- 還沒出發 ---------- */

    /// 最要緊的事：先講過了公告期限、要再查的（lateCheckLines，資料原句），再講要先訂的
    @ViewBuilder
    private func planToday(_ trip: Trip, _ daysToGo: Int, _ now: Date) -> some View {
        let late: [String] = lateCheckLines(trip.start, store.s.checks)
        let unbooked: [Stop] = unbookedOf(trip, store.s.checks, today: store.today)
        // 全都還沒開賣的話，今天訂不了：改講最早哪天開賣
        let bookLine: String =
            notOnSaleLine(trip, store.s.checks, store.today, now: now) ?? "還有 \(unbooked.count) 站要先訂。"
        // 明天就到、入境卡還沒打勾。前一天（抵達前 2 天）是下面的提醒在講，不重複
        let card: [String] = cardDueLine(trip, store.s.checks, store.today).map { (x: String) -> [String] in [x] } ?? []
        // 要先訂的都好了，接下來辦哪一件。有日期的下面的提醒會列，這裡只挑沒有日期的
        let next: PrepStep? = prepSteps(trip, store.s.checks, store.today, now: now).first { (x: PrepStep) -> Bool in
            x.on == nil
        }
        Card(tone: .tint) {
            DomyText(daysToGo <= 1 ? "明天就出發" : "還有 \(daysToGo) 天出發", .title2)
                .accessibilityIdentifier("today-focus")
            if !late.isEmpty {
                urgent(late + card)
                if !unbooked.isEmpty {
                    DomyText(bookLine, .body)
                }
                DomyButton("去檢查這趟", fullWidth: true) {
                    nav.push(.check)
                }
                .accessibilityIdentifier("today-open-check")
            } else if !unbooked.isEmpty {
                urgent(card + [bookLine])
                DomyButton("看要先訂的", fullWidth: true) {
                    nav.push(.check)
                }
                .accessibilityIdentifier("today-open-check")
            } else if daysToGo <= 1 {
                urgent(card + ["行李和證件再看一次。"])
                DomyButton("去檢查這趟", fullWidth: true) {
                    nav.push(.check)
                }
                .accessibilityIdentifier("today-open-check")
            } else if let next {
                DomyText(prepTodayLine(trip, next), .body)
                    .accessibilityIdentifier("today-next-step")
                DomyButton("去檢查這趟", variant: .secondary, fullWidth: true) {
                    nav.push(.check)
                }
                .accessibilityIdentifier("today-open-check")
            } else {
                DomyText("要先訂的都訂好了，今天沒有要做的。", .body, tone: .secondary)
            }
        }
        remindSection(upcoming: true, now)
    }

    /// 「最要緊」自己一行，下面才是那幾句（句子裡常常已經有冒號）
    private func urgent(_ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            DomyText("最要緊", .subheadline, tone: .secondary)
            ForEach(lines.indices, id: \.self) { (i: Int) in
                DomyText(lines[i], .body)
            }
        }
        .fillLeading()
    }

    /* ---------- 旅途中 ---------- */

    @ViewBuilder
    private func tripToday(_ trip: Trip, _ day: Int, _ now: Date) -> some View {
        let hour: Int = nowHour(now)
        let last: Bool = day >= trip.days
        // 這趟的今天。用「假裝現在是第幾天」時 store.today 還是真的日期，所以從這趟第幾天算
        let dayISO: String = addDays(trip.start, day - 1)
        // 下一站卡已經講了那一站要先訂，這裡不重複列
        let clock: TripNow? = tripNow(chatClock(Phase.trip(day: day), now))
        let nextId: String? = nextStopId(trip, clock)
        let todayBook: [Stop] = unbookedOf(trip, store.s.checks, today: dayISO).filter { (it: Stop) -> Bool in
            it.id != nextId && dayStops(trip, day).contains { (x: Found) -> Bool in x.it.id == it.id }
        }
        topLine("第 \(day) 天・\(fmtDay(dayISO))\(clockText(now))", id: "today-focus")
        let ready: [ReadyItem] = arrivalReady(trip, store.s.checks, Phase.trip(day: day), hour: hour)
        if !ready.isEmpty {
            TodayReadyCard(items: ready)
        }
        if last {
            Card(tone: .tint) {
                DomyText("今天回家", .title2)
                DomyText("記得退房，去機場的時間留寬一點。", .body)
                if let bag = homeBagLine(trip, store.s.checks, Phase.trip(day: day)) {
                    DomyText(bag, .body)
                        .accessibilityIdentifier("today-home-bag")
                }
                DomyButton("看回程須知", variant: .secondary, fullWidth: true) {
                    nav.push(.notes)
                }
                .accessibilityIdentifier("today-open-back")
            }
        }
        TripNextStop(trip: trip, day: day, at: now)
        // 今天的站排成一條小路（Components/TodayPath.swift）。今天沒有站可以畫時它自己不出現
        TodayPath(trip: trip, now: clock)
        if !todayBook.isEmpty {
            Card {
                DomyText("今天要去、還沒標訂好的", .headline)
                ForEach(todayBook, id: \.id) { (it: Stop) in
                    DomyText(it.n, .body)
                }
                DomyButton("去標訂好", variant: .secondary, size: .compact) {
                    nav.push(.check)
                }
                .accessibilityIdentifier("today-book")
            }
        }
        if hour >= 18 && !last, let next = tomorrowFirst(trip, day) {
            tomorrowCard(trip, next)
        }
        remindSection(upcoming: false, now)
        DomyButton("問 AI 今天的事", variant: .secondary, fullWidth: true) {
            nav.show(.ask)
        }
        .accessibilityIdentifier("today-ask")
    }

    private func tomorrowFirst(_ trip: Trip, _ day: Int) -> Found? {
        return dayStops(trip, day + 1).first { (x: Found) -> Bool in x.it.status == .kept }
    }

    /// 明天第一站：整張能點，進那一站。多一行狀況：明天不開、那個時段不開、要注意、要先訂還沒標，都沒有就寫明天開到幾點（算得出才寫）
    private func tomorrowCard(_ trip: Trip, _ next: Found) -> some View {
        let note: (text: String, warn: Bool)? = tomorrowNote(trip, next)
        return Button {
            nav.push(.stop(id: next.it.id))
        } label: {
            Card {
                HStack(alignment: .center, spacing: T.Space.s3) {
                    VStack(alignment: .leading, spacing: T.Space.s1) {
                        DomyText("明天第一站・\(PART[need: next.s.part])", .footnote, tone: .secondary)
                        DomyText(next.it.n, .headline)
                        if let note {
                            DomyText(note.text, .subheadline, tone: note.warn ? .destructive : .secondary)
                        }
                    }
                    .fillLeading()
                    Chevron()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("明天第一站，\(next.it.n)，\(note?.text ?? PART[need: next.s.part])，看這一站")
        .accessibilityIdentifier("today-tomorrow")
    }

    /// 明天那一站的一行狀況。warn 是要注意的（紅字）
    private func tomorrowNote(_ trip: Trip, _ x: Found) -> (text: String, warn: Bool)? {
        let it: Stop = x.it
        if let shut = stopShut(trip, it, x.s.day, store.phase) {
            return (text: shut.gone ? shut.why : "明天\(kindWords(it.c).shut)：\(shut.why)", warn: true)
        }
        if let part = stopPartShut(trip, it, x.s, store.phase) {
            return (text: part, warn: true)
        }
        if let caution = stopCaution(trip, it, x.s.day, store.phase) {
            return (text: "明天要注意：\(caution)", warn: true)
        }
        if needsBook(it) && store.s.checks[bookKey(it.id)] != true {
            return (text: "要先訂，還沒標訂好", warn: true)
        }
        if let open = dayOpen(it.id, addDays(trip.start, x.s.day - 1)) {
            return (text: "明天 \(open.hours)", warn: false)
        }
        return nil
    }

    /* ---------- 回來之後 ---------- */

    @ViewBuilder
    private func doneToday(_ trip: Trip) -> some View {
        Card(tone: .tint) {
            DomyText("這趟已經回來了", .title2)
                .accessibilityIdentifier("today-focus")
            DomyText("去過的站和照片都收在這一趟裡。", .body, tone: .secondary)
            if !visitedOf(trip).isEmpty {
                DomyButton("看這趟去過的站", variant: .secondary, fullWidth: true) {
                    nav.push(.visited(.current))
                }
                .accessibilityIdentifier("today-visited")
            }
        }
    }

    /* ---------- 提醒 ---------- */

    /// 今天的提醒。還沒出發時改列接下來的三則。每列第二行寫什麼時候：「12/14（一）早上 9 點提醒你」。
    /// 提醒沒開的話列上只寫時間，卡片下面講一次還沒開，放一顆去開的
    @ViewBuilder
    private func remindSection(upcoming: Bool, _ now: Date) -> some View {
        // 跟手機真的會通知的同一份：收起來的趟不列
        let all: [Reminder] = remindersOf(remindState(store.s), store.today)
        let list: [Reminder] = upcoming
            ? Array(all.prefix(3))
            : all.filter { (r: Reminder) -> Bool in r.on == store.today }
        // 提醒的開關沒開（檢查這趟的「到時候提醒我」）手機不會通知，不能寫成「提醒你」（整合補的）
        let on: Bool = store.s.remind
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s3) {
                DomySection(upcoming ? "接下來的提醒" : "今天的提醒") {
                    ForEach(list, id: \.id) { (r: Reminder) in
                        TextRow(r.title, note: remindWhen(r, store.today) + (on ? "提醒你" : ""))
                    }
                }
                .accessibilityIdentifier("today-reminders")
                if !on {
                    remindOff(now)
                }
            }
        }
    }

    /// 提醒還沒開。開關在檢查這趟，現在這趟還有沒到的提醒時那裡才有（PrepBefore 的 firstReminder），沒有就不放按鈕
    private func remindOff(_ now: Date) -> some View {
        // 編號 0 開頭的是現在這趟（remindersOf）
        let hasSwitch: Bool = remindersOf(remindState(store.s), store.today, now: now).contains { (r: Reminder) -> Bool in
            r.id.hasPrefix("0-")
        }
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(
                hasSwitch ? "提醒還沒開，在檢查這趟打開「到時候提醒我」。" : "提醒還沒開。", .footnote, tone: .secondary
            )
            .accessibilityIdentifier("today-remind-off")
            if hasSwitch {
                DomyButton("去打開提醒", variant: .secondary, size: .compact) {
                    nav.push(.check)
                }
                .accessibilityIdentifier("today-remind-open")
            }
        }
        .padding(.horizontal, T.Space.s4)
    }
}
