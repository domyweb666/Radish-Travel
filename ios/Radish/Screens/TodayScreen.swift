// 今日（分頁最上層）：只講今天。照現在幾點放一件最重要的事，下面再列今天的提醒。
// 2026-12-10 多米改版清單第 3 項：「需要有個今日，就是專門回答今天，然後給予提醒的，會依據時間提醒當前最重要的事或是目的。」
// 還沒出發：倒數、過期要再查的、還沒訂的、下一則提醒。旅途中：下一站卡（2026-12-15 起只放這裡，Components/TripNextStop.swift）、今天的站（Components/TodayPath.swift）、
// 今天要訂的、晚上看明天。最後一天：回程。回來之後：去過的。沒有這趟：一顆「開一趟」。現在幾點一律走 nowHour。
// 規則都是現成的（Remind.swift、Now.swift、Book.swift），這裡只挑今天的出來排。
// 2026-12-21（.uiux/09-出發前任務線）：前一天提入境卡、抵達那天列打了勾用得到的（Components/TodayReadyCard.swift）、最後一天講行李。規則在 JourneyPrep.swift。
// 2026-12-23：旅途中 18 點到凌晨 3 點，明天第一站下面多一行末班，點開看全部。什麼時候出現在 RadishCore/Hints.swift 的 nightHint。
// 2026-12-24 介面重新規劃片 1：去檢查這趟的幾顆按鈕改成切到準備分頁（Nav.showPrep）。要看整張清單、提醒開關的進檢查這趟那一頁，
// 講「接下來哪一件」的停在準備最上層（先辦這幾件在那裡）。回程須知從須知搬出去自己一頁（Push.back）。這一頁的版面片 8 才改。
import SwiftUI

/// 點開的末班清單。內容跟著打開那一下一起給，半頁才不會拿到舊的空清單
private struct NightOpen: Identifiable {
    let id: UUID = UUID()
    let lines: [NightLine]
}

struct TodayScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @State private var night: NightOpen? = nil

    var body: some View {
        Screen("今日", actions: { TopActions() }) {
            // 每分鐘重畫一次：時段（上午／下午／晚上）跟著現在走
            TimelineView(.periodic(from: Date(), by: 60)) { ctx in
                content(ctx.date)
            }
        }
        .sheet(item: $night) { (x: NightOpen) in
            NightSheet(lines: x.lines, onClose: { night = nil })
                .environment(store)
                .tint(C.accent)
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
        // 入境卡、K-ETA 是韓國的
        let late: [String] = trip.hasPack ? lateCheckLines(trip.start, store.s.checks) : []
        let unbooked: [Stop] = unbookedOf(trip, store.s.checks, today: store.today)
        // 全都還沒開賣的話，今天訂不了：改講最早哪天開賣
        let bookLine: String =
            notOnSaleLine(trip, store.s.checks, store.today, now: now) ?? "還有 \(unbooked.count) 站要先訂。"
        // 明天就到、入境卡還沒打勾（官網停用的那段時間是講填紙本）。前一天（抵達前 2 天）是下面的提醒在講，不重複
        let card: [String] = cardDueLine(trip, store.s.checks, store.today).map { (x: String) -> [String] in [x] } ?? []
        // 沒有要訂的了，接下來辦哪一件：今天辦得了的第一件。入境卡可以填的那天起排最前面，還不能填的不算
        let next: PrepStep? = prepTodayStep(prepSteps(trip, store.s.checks, store.today, now: now), store.today)
        Card(tone: .tint) {
            DomyText(daysToGo <= 1 ? "明天就出發" : "還有 \(daysToGo) 天出發", .title2)
                .accessibilityIdentifier("today-focus")
            if !late.isEmpty {
                urgent(late + card)
                if !unbooked.isEmpty {
                    DomyText(bookLine, .body)
                }
                DomyButton("去檢查這趟", fullWidth: true) {
                    nav.showPrep(.check)
                }
                .accessibilityIdentifier("today-open-check")
            } else if !unbooked.isEmpty {
                urgent(card + [bookLine])
                DomyButton("看要先訂的", fullWidth: true) {
                    nav.showPrep(.check)
                }
                .accessibilityIdentifier("today-open-check")
            } else if daysToGo <= 1 {
                urgent(card + ["行李和證件再看一次。"])
                DomyButton("去檢查這趟", fullWidth: true) {
                    nav.showPrep(.check)
                }
                .accessibilityIdentifier("today-open-check")
            } else if let next {
                DomyText(prepTodayLine(trip, next), .body)
                    .accessibilityIdentifier("today-next-step")
                DomyButton("去檢查這趟", variant: .secondary, fullWidth: true) {
                    // 接下來那一件列在準備最上層的先辦這幾件
                    nav.showPrep()
                }
                .accessibilityIdentifier("today-open-check")
            } else {
                DomyText(prepTodayIdle(trip), .body, tone: .secondary)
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
                // 回程須知是從韓國回來的
                if trip.hasPack {
                    DomyButton("看回程須知", variant: .secondary, fullWidth: true) {
                        nav.push(.back)
                    }
                    .accessibilityIdentifier("today-open-back")
                }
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
                    nav.showPrep(.check)
                }
                .accessibilityIdentifier("today-book")
            }
        }
        tonight(trip, day, chatClock(Phase.trip(day: day), now))
        remindSection(upcoming: false, now)
        DomyButton("問 AI 今天的事", variant: .secondary, fullWidth: true) {
            nav.show(.ask)
        }
        .accessibilityIdentifier("today-ask")
    }

    /// 晚上才有的：明天第一站那張卡，下面一行末班。兩個都沒有就不畫，不多佔一格間距
    @ViewBuilder
    private func tonight(_ trip: Trip, _ day: Int, _ at: ChatClock) -> some View {
        let next: Found? = at.hour >= 18 && day < trip.days ? tomorrowFirst(trip, day) : nil
        let hint: NightHint? = lastTrains(trip, day, at)
        if next != nil || hint != nil {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                if let next {
                    tomorrowCard(trip, next)
                }
                if let hint {
                    nightRow(hint)
                }
            }
        }
    }

    /// 讀 subwayReady：地鐵班表在背景讀好了要重畫，末班的時間才算得出來
    private func lastTrains(_ trip: Trip, _ day: Int, _ at: ChatClock) -> NightHint? {
        _ = store.subwayReady
        return nightHint(trip, store.s.settings, day, hour: at.hour, minute: at.minute)
    }

    /// 末班那一行：不另外放一張卡，點開看全部
    private func nightRow(_ hint: NightHint) -> some View {
        return Button {
            night = NightOpen(lines: hint.lines)
        } label: {
            HStack(alignment: .center, spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    ForEach(hint.tops, id: \.self) { (x: String) in
                        DomyText(x, .subheadline, tone: .secondary)
                    }
                }
                .fillLeading()
                Chevron()
            }
            .padding(.horizontal, T.Space.s4)
            .frame(minHeight: T.Size.touch)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("\(hint.tops.joined())看全部")
        .accessibilityIdentifier("today-night")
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
                    nav.showPrep(.check)
                }
                .accessibilityIdentifier("today-remind-open")
            }
        }
        .padding(.horizontal, T.Space.s4)
    }
}

/// 末班的全部（半頁）：每一條一列，只有二手來源的標出來，最下面寫來源
private struct NightSheet: View {
    let lines: [NightLine]
    let onClose: () -> Void

    private var footer: String {
        var names: [String] = []
        for x in lines {
            if let s = x.source, !s.isEmpty, !names.contains(s) { names.append(s) }
        }
        let head: String = "過節的時間會不一樣，搭之前用 Naver 再查一次。"
        return names.isEmpty ? head : head + "來源：\(names.joined(separator: "、"))。"
    }

    var body: some View {
        SheetScaffold("晚上怎麼回去", onClose: onClose) {
            DomySection(footer: footer) {
                ForEach(lines, id: \.name) { (x: NightLine) in
                    StopInfoRow(
                        label: x.name, text: fullStop(x.text),
                        tag: x.status == FactStatus.official ? nil : bookStatusWord(x.status))
                }
            }
        }
    }
}
