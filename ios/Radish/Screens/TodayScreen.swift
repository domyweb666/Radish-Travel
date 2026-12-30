// 今日（分頁最上層）：只講今天。照現在幾點放一件最重要的事，下面再列今天的提醒。
// 2026-12-10 多米改版清單第 3 項：「需要有個今日，就是專門回答今天，然後給予提醒的，會依據時間提醒當前最重要的事或是目的。」
// 還沒出發：倒數、過期要再查的、還沒訂的、下一則提醒。旅途中：下一站卡（2026-12-15 起只放這裡，Components/TripNextStop.swift）、今天的站（Components/TodayPath.swift）、
// 今天要訂的、晚上看明天。最後一天：回程。回來之後：去過的。沒有這趟：一顆「開一趟」。現在幾點一律走 nowHour。
// 規則都是現成的（Remind.swift、Now.swift、Book.swift），這裡只挑今天的出來排。
// 2026-12-21（.uiux/09-出發前任務線）：前一天提入境卡、抵達那天列打了勾用得到的（Components/TodayReadyCard.swift）、最後一天講行李。規則在 JourneyPrep.swift。
// 2026-12-29：旅途中過了半夜到 4 點前，整頁都算前一晚（第幾天、日期、下一站、今晚、提醒），規則在 RadishCore/TripFixes.swift 的 phaseNow。
// 2026-12-23：旅途中 18 點起，明天第一站下面多一行末班，點開看全部。什麼時候出現在 RadishCore/Hints.swift 的 nightHint。
// 2026-12-24 介面重新規劃片 1：去行李箱那一頁的幾顆按鈕改成切到準備分頁（Nav.showPrep）。要看整張清單、提醒開關的進行李箱那一頁，
// 講「接下來哪一件」的停在準備最上層（先辦這幾件在那裡）。回程須知從須知搬出去自己一頁（Push.back）。
// 2026-12-24 介面重新規劃片 8（畫面規格的 TodayBefore、TodayTrip）：
// 還沒出發：標題下面寫今天幾號、還有幾天出發；淡底卡「下一件要辦的」（跟準備的先辦這幾件同一份，prepStepsNow）、「之後」兩列、「這趟」一列。
// 不數還有幾站要訂。「開賣前會提醒你」只有提醒開著、而且那一站真的排得出開賣提醒才寫；沒開就放「到時候提醒我」。
// 旅途中：下一站卡照新版面（Components/TripNextStop.swift），卡片之間隔 12；今晚那一列收成一張白卡。
// 規格沒畫的抵達日小卡、今天回家、小路、今天要訂的、今天的提醒先留著（實作分工第 7 節）。回來之後不動。
// 留給後面的接點：tripToday 裡標了「片 9」「片 11」的兩處。
import SwiftUI

/// 點開的末班清單。內容跟著打開那一下一起給，半頁才不會拿到舊的空清單
private struct NightOpen: Identifiable {
    let id: UUID = UUID()
    var title: String = "晚上怎麼回去"
    let lines: [NightLine]
}

struct TodayScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @State private var night: NightOpen? = nil

    var body: some View {
        Screen("今日", actions: { TopActions() }) {
            // 每分鐘整分重畫一次：時段（上午／下午／晚上）跟著現在走，4 點一到換成新的一天
            TimelineView(.everyMinute) { ctx in
                content(ctx.date)
            }
        }
        // 今天正在走的那一趟放在其他排好的：今日出現、回到前景時換回來（TripsScreen.swift 的 BackToLiveTrip）
        .modifier(BackToLiveTrip())
        .sheet(item: $night) { (x: NightOpen) in
            NightSheet(title: x.title, lines: x.lines, onClose: { night = nil })
                .environment(store)
                .tint(C.accent)
        }
    }

    @ViewBuilder
    private func content(_ now: Date) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s6) {
            if let trip = store.s.trip, let phase = store.phase(at: now) {
                switch phase {
                case .plan(let daysToGo):
                    // 日期那一行在 planToday 裡，跟還有幾天出發寫在一起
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

    /// 日期那一行（回來之後、沒有這趟）。還沒出發是「12/23（三）・還有 16 天出發」，旅途中是「第 2 天・12/11（五）下午 2:05」，都是同一個樣子（topLine）
    private func dateRow(_ now: Date) -> some View {
        topLine("\(fmtDay(store.today))\(clockText(now))", id: "today-date")
    }

    /// 標題下面那一行：今天幾號、現在幾點
    private func topLine(_ text: String, id: String) -> some View {
        DomyText(topGlued(text), .subheadline, tone: .secondary)
            .accessibilityLabel(text)
            .padding(.top, -T.Space.s4)
            .accessibilityIdentifier(id)
    }

    /// 大字換行時「還有 11 天出發」「早上 9:43」「1/6（三）」各自整段往下，不從中間斷。只給畫面用
    private func topGlued(_ text: String) -> String {
        let heads: [String] = ["還有", "深夜", "凌晨", "早上", "中午", "下午", "晚上"]
        return heads.reduce(prepGlued(text)) { (line: String, head: String) -> String in
            return line.replacingOccurrences(of: nameGlued(head) + " ", with: nameGlued(head) + "\u{00A0}")
        }
    }

    /// 例：晚上 8:05。小時走 nowHour（UI 測試可以固定），分鐘照手機。
    /// late 是旅途中過了半夜、前面寫的還是前一天的日期：寫「深夜 1:05」，寫凌晨會看成那天一早
    private func clockText(_ now: Date, late: Bool = false) -> String {
        let minutes: Int = nowMinute(now)
        let h: Int = minutes / 60
        let m: Int = minutes % 60
        let half: Int = h > 12 ? h - 12 : h
        let mm: String = m < 10 ? "0\(m)" : "\(m)"
        return "\(late ? "深夜" : clockPart(h)) \(half):\(mm)"
    }

    private func clockPart(_ h: Int) -> String {
        if h < 5 { return "凌晨" }
        if h < 12 { return "早上" }
        if h < 13 { return "中午" }
        return h < 18 ? "下午" : "晚上"
    }

    /* ---------- 還沒出發 ---------- */

    /// 標題下面一行今天幾號、還有幾天出發；再來是過期要再查的、明天就到的入境卡（有才畫）、下一件要辦的、之後、這趟
    @ViewBuilder
    private func planToday(_ trip: Trip, _ daysToGo: Int, _ now: Date) -> some View {
        // 跟準備最上層「先辦這幾件」同一份、同一個順序
        let steps: [PrepStep] = prepStepsNow(store, trip)
        // 明天就到、入境卡還沒打勾（官網停用的那段時間是講填紙本）
        // 出發日的凌晨（0 天）還沒到，跟前一晚講一樣的
        let eve: String = daysToGo <= 0 ? addDays(trip.start, -1) : store.today
        let card: String? = cardDueLine(trip, store.s.checks, eve)
        let left: String = daysLeftText(daysToGo)
        topLine("\(fmtDay(store.today))・\(left)", id: "today-focus")
        // 過了公告期限、要再查的最急（先辦這幾件不列這幾條），跟準備最上層同一張
        PrepLateBanners(trip: trip)
        if let card {
            Banner(card, actionTitle: "去行李箱") {
                nav.showPrep(.check)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("today-card-due")
        }
        if let first = steps.first {
            nextCard(trip, first, now)
        } else {
            idleCard(trip, daysToGo)
        }
        laterSection(Array(steps.dropFirst()))
        tripRow(trip)
    }

    /// 這一件是要先訂的站的話，是哪一站。要辦的事、行李是 nil
    private func bookStop(_ trip: Trip, _ x: PrepStep) -> Stop? {
        return allItems(trip).first { (f: Found) -> Bool in bookKey(f.it.id) == x.id }?.it
    }

    /// 這一站排得出來的開賣提醒：還沒開賣、知道哪天開賣才有（Remind.swift 的 openReminder，編號 0 開頭是現在這趟）。
    /// 提醒的開關沒開時也算得出來，開了才真的會通知。沒有整理好資料的城市沒有開賣日，不講提醒
    private func openRemind(_ trip: Trip, _ stop: Stop?, _ now: Date) -> Reminder? {
        guard let stop, trip.hasPack else { return nil }  // city-ok: 開賣日只有核對過的資料有
        let tail: String = "-\(stop.id)"
        return remindersOf(remindState(store.s), store.today, now: now).first { (r: Reminder) -> Bool in
            r.id.hasPrefix("0-open-") && r.id.hasSuffix(tail)
        }
    }

    /// 淡底卡「下一件要辦的」：做什麼、哪天（prepSteps 寫好的那一句，算不出日期的是「出發前」）、核對到哪裡，
    /// 下面一顆到那一站看怎麼訂。不是要先訂的站（入境卡、行李）就到準備
    private func nextCard(_ trip: Trip, _ step: PrepStep, _ now: Date) -> some View {
        let stop: Stop? = bookStop(trip, step)
        // 有日期的那一句是照核對資料算的，旁邊寫核對到哪裡、哪一天；沒有整理好資料的城市不查
        let fact: PlaceFact? = trip.hasPack ? stop.flatMap { (it: Stop) -> PlaceFact? in factOf(it.id) } : nil  // city-ok: 核對到哪裡只有首爾有資料
        let source: String? = (stop != nil && step.on != nil && trip.hasPack) ? factLabel(fact) : nil  // city-ok: 核對到哪裡只有首爾有資料
        let remind: Reminder? = openRemind(trip, stop, now)
        return Card(tone: .tint) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText("下一件要辦的", .caption, tone: .secondary)
                DomyText(step.title, .title2)
                    .accessibilityIdentifier("today-next-step")
                DomyText(step.when, .subheadline, tone: .secondary)
                    .accessibilityIdentifier("today-next-when")
                if let source {
                    DomyText(source, .footnote, tone: .secondary)
                        .accessibilityIdentifier("today-next-source")
                }
                // 提醒開著才講會提醒；沒開的時候不先講，下面放一顆去開
                if let stop, remind != nil, store.s.remind {
                    DomyText("\(bookWords(stop.c).open)前會提醒你。", .subheadline, tone: .secondary)
                        .accessibilityIdentifier("today-next-remind")
                }
            }
            .fillLeading()
            ChipRow {
                if let stop {
                    DomyButton(fact?.book == nil ? "看這一站" : "看要怎麼訂", variant: .secondary, size: .compact) {
                        nav.push(.stop(id: stop.id))
                    }
                    .accessibilityIdentifier("today-next-how")
                } else {
                    DomyButton("到準備看", variant: .secondary, size: .compact) {
                        // 這一件列在準備最上層的先辦這幾件
                        nav.showPrep()
                    }
                    .accessibilityIdentifier("today-open-check")
                }
                if remind != nil, !store.s.remind {
                    DomyButton("到時候提醒我", variant: .secondary, size: .compact) {
                        turnOnRemind()
                    }
                    .accessibilityIdentifier("today-remind-on")
                }
            }
        }
    }

    /// 打開提醒：跟行李箱那一頁的「到時候提醒我」同一個開關，按了才問通知權限。通知沒開就不打開，講去哪裡開
    private func turnOnRemind() {
        Task { @MainActor in
            let r: AskResult = await askReminders()
            if r == .granted {
                store.act { (d: inout AppState) -> String? in
                    d.remind = true
                    return "好，到時候會提醒你。"
                }
            } else {
                store.say("通知沒有開。到 iPhone 的「設定」打開黑桃旅行的通知，再回來開一次。")
            }
        }
    }

    /// 一件要辦的都沒有了。明天就出發多講一句行李和證件
    private func idleCard(_ trip: Trip, _ daysToGo: Int) -> some View {
        return Card(tone: .tint) {
            DomyText(daysToGo <= 1 ? "行李和證件再看一次。" : prepTodayIdle(trip), .body)
                .accessibilityIdentifier("today-idle")
            DomyButton("去行李箱", variant: .secondary, size: .compact) {
                nav.showPrep(.check)
            }
            .accessibilityIdentifier("today-open-check")
        }
    }

    /// 小標：之後、這趟
    private func smallHead(_ text: String) -> some View {
        return DomyText(text, .footnote, tone: .secondary)
            .padding(.horizontal, T.Space.s1)
            .accessibilityAddTraits(.isHeader)
    }

    /// 「之後」：下一件後面的兩件，只是看的。哪天那一句有長有短（網路賣到哪天、哪天要去），放在標題下面一行，不另外切成日期欄。
    /// 還有更多只講在準備裡，不講幾件
    @ViewBuilder
    private func laterSection(_ rest: [PrepStep]) -> some View {
        let shown: [PrepStep] = Array(rest.prefix(2))
        if !shown.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                smallHead("之後")
                DomySection(footer: rest.count > shown.count ? "其他的在「準備」裡。" : nil) {
                    ForEach(shown, id: \.id) { (x: PrepStep) in
                        TextRow(x.title, note: x.when)
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("today-later-\(x.id)")
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("today-later")
        }
    }

    /// 「這趟」：一列到這趟分頁。下面一行是有排站的第一天
    private func tripRow(_ trip: Trip) -> some View {
        let title: String = tripTitle(trip)
        let line: String? = firstDayLine(trip)
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            smallHead("這趟")
            Button {
                nav.showWholeTrip()
            } label: {
                Card {
                    HStack(alignment: .center, spacing: T.Space.s3) {
                        VStack(alignment: .leading, spacing: T.Space.s1) {
                            DomyText(title, .headline)
                            if let line {
                                DomyText(firstDayLine(trip, glued: true) ?? line, .subheadline, tone: .secondary, lines: 2)
                            }
                        }
                        .fillLeading()
                        Chevron()
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(line.map { (x: String) -> String in "\(title)，\(x)，看這趟" } ?? "\(title)，看這趟")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("today-trip")
        }
    }

    /// 「第 1 天：明洞街頭 → N 首爾塔 → 明洞餃子」。第 1 天沒排站（晚上才到）就寫有排站的第一天；整趟都沒排是 nil。
    /// glued 是給畫面用的：站名不從中間斷，箭頭留在上一行的尾巴，下一站從箭頭後面換行。念的照原字
    private func firstDayLine(_ trip: Trip, glued: Bool = false) -> String? {
        var day: Int = 1
        while day <= trip.days {
            let names: [String] = dayStops(trip, day).map { (x: Found) -> String in x.it.n }
            if !names.isEmpty {
                if glued {
                    let shown: [String] = names.map { (n: String) -> String in nameGlued(n) }
                    return "第 \(day) 天：\(shown.joined(separator: "\u{00A0}→ "))"
                }
                return "第 \(day) 天：\(names.joined(separator: " → "))"
            }
            day += 1
        }
        return nil
    }

    /* ---------- 旅途中 ---------- */

    @ViewBuilder
    private func tripToday(_ trip: Trip, _ day: Int, _ now: Date) -> some View {
        let last: Bool = day >= trip.days
        // 這趟的今天。用「假裝現在是第幾天」時 store.today 還是真的日期，所以從這趟第幾天算
        let dayISO: String = addDays(trip.start, day - 1)
        // 過了半夜還是這一天，at.hour 是 24 到 27：下面照晚上那一套，只有回住的地方要移到最上面（late）
        let at: ChatClock = chatClock(Phase.trip(day: day), now)
        let clock: TripNow? = tripNow(at)
        // 下一站卡已經講了那一站要先訂，這裡不重複列
        let nextId: String? = nextStopId(trip, clock)
        let todayBook: [Stop] = unbookedOf(trip, store.s.checks, today: dayISO).filter { (it: Stop) -> Bool in
            it.id != nextId && dayStops(trip, day).contains { (x: Found) -> Bool in x.it.id == it.id }
        }
        topLine("第 \(day) 天・\(fmtDay(dayISO))\(clockText(now, late: at.hour >= 24))", id: "today-focus")
        let landing: LandingHint? = landingNow(trip, day, at)
        let home: ShareStay? = homePlace(trip, day, .end)
        let stopsNow: [Found] = dayStops(trip, day)
        let allDone: Bool = !stopsNow.isEmpty && stopsNow.allSatisfy { (x: Found) -> Bool in x.it.status == .pulled }
        let bigHome: Bool = !last && landing == nil && (allDone || at.hour >= 18)
        // 過了半夜、天還沒亮，人還在外面：先講怎麼回住的地方，其他的都排在後面
        let late: Bool = homeOnTop(trip, at)
        let ready: [ReadyItem] = arrivalReady(trip, store.s.checks, Phase.trip(day: day), hour: at.hour)
        // 旅途中卡片之間隔 12（規格 TodayTrip），不照外框的 24；跟標題下面那一行隔 16
        VStack(alignment: .leading, spacing: T.Space.s3) {
            if late {
                homeBlock(home, open: true, landing: landing != nil)
                tonight(trip, day, at, landing: landing != nil)
            }
            if !ready.isEmpty {
                TodayReadyCard(items: ready)
            }
            // 第 1 天第一站之前：先講怎麼從機場或車站到住的地方
            if let landing {
                LandingCard(trip: trip, hint: landing) {
                    night = NightOpen(title: "從機場怎麼過去", lines: landing.lines)
                }
                // 只有一天的行程（轉機、當天來回）不住，不叫他填住的地方
                if home == nil && trip.days > 1 {
                    StayFillRow(more: !(trip.stays ?? []).isEmpty)
                }
            }
            // 填了飛機或車的時間：最後一天整天放著，一早就要走的前一晚先講
            if let go = departToday(trip, day, minute: at.hour * 60 + at.minute) {
                departCard(go)
            }
            if last {
                lastDayCard(trip, day)
                departRow(trip, day, at)
            }
            // 下一站卡、時段已過的站、之後那一列、記一筆和附近還有什麼
            TripNextStop(trip: trip, day: day, at: now)
            if !late {
                // 今天的站都去完、或到了晚上：回住的地方攤開放在這裡。其他時候收成一列，在下面。上面那張有同樣兩顆就不重複
                if bigHome {
                    homeBlock(home, open: true, landing: landing != nil)
                }
                tonight(trip, day, at, landing: landing != nil)
            }
            // 片 11：「今天試試看」那一列（Components/TryCardRow.swift）。白天沒有「今晚」，就直接接在記一筆下面。只有旅途中有
            TryCardRow(trip: trip)
            // 今天的站排成一條小路（Components/TodayPath.swift）。今天沒有站可以畫時它自己不出現。有自己的標題，上面多留一點
            TodayPath(trip: trip, now: clock)
                .padding(.top, T.Space.s2)
            if !todayBook.isEmpty {
                Card {
                    DomyText(sentenceGlued("今天要去、還沒標訂好的"), .headline)
                        .accessibilityLabel("今天要去、還沒標訂好的")
                    ForEach(todayBook, id: \.id) { (it: Stop) in
                        DomyText(nameGlued(it.n), .body)
                            .accessibilityLabel(it.n)
                    }
                    DomyButton("去標訂好", variant: .secondary, size: .compact) {
                        nav.showPrep(.check)
                    }
                    .accessibilityIdentifier("today-book")
                }
            }
            remindSection(now)
            if !bigHome && (home != nil || !last) {
                homeBlock(home, open: false, landing: landing != nil)
            } else if last, home == nil, let d = trip.depart, let place = d.from {
                // 要走的那天沒有住的地方可以回（一天的行程、沒填住處）：這個位置改成去那個機場或車站找路
                departGoCard(trip, place)
            }
            // 片 9：這一顆拿掉，換成釘在分頁列上方的輸入列（TalkBar），字是「今天想改什麼，用講的」
            DomyButton("問 AI 今天的事", variant: .secondary, fullWidth: true) {
                // 一律問今天：不帶「這趟」分頁上次看的那一天（2026-12-30）
                nav.tripDay = day
                nav.show(.ask)
            }
            .accessibilityIdentifier("today-ask")
        }
        .padding(.top, -T.Space.s2)
    }

    /// 回住的地方。還沒填就放一列去填。上面有從機場過來那張的時候不重複放
    @ViewBuilder
    private func homeBlock(_ home: ShareStay?, open: Bool, landing: Bool) -> some View {
        if !landing {
            if let home {
                GoHomeCard(place: home, open: open)
            } else {
                StayFillRow(more: !(store.s.trip?.stays ?? []).isEmpty)
            }
        }
    }

    /// 去他寫的那個機場、車站或港口找路。查到位置的（Trip.departWay）帶座標，沒查到就照名字找
    private func departGoCard(_ trip: Trip, _ place: String) -> some View {
        let spot: DepartWay? = trip.departWayNow
        let it: Stop = Stop(id: "depart", n: place, kr: "", s: .S, c: .sight, lat: spot?.lat, lng: spot?.lng)
        let pack: Bool = trip.hasPack  // city-ok: 找路都有，只差開 Naver 還是 Apple 地圖
        return Card {
            DomyText(sentenceGlued("去\(place)"), .headline)
                .accessibilityLabel("去\(place)")
                .accessibilityAddTraits(.isHeader)
            FindRouteButton(it: it, pack: pack, naverId: "depart-route", appleId: "depart-route")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("today-depart-go")
    }

    /// 幾點前要出發去搭飛機或車（估）。RadishCore 的 departToday
    private func departCard(_ go: DepartToday) -> some View {
        Card {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                sentenceText(go.title, .headline)
                sentenceText(go.text, .subheadline, tone: .secondary)
            }
            .fillLeading()
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("today-leave-by")
        // 舊的行程還沒查過路上多久：看到這張時查一次（AppStore+DepartWay.swift），查過的馬上回來
        .task(id: store.s.trip?.departWayKeyNow) {
            store.departWayWake()
        }
    }

    /// 最後一天那張：退房、行李、回程
    private func lastDayCard(_ trip: Trip, _ day: Int) -> some View {
        let byRoad: Bool = trip.depart.map { (d: TripDepart) -> Bool in departKind(d) == .road } ?? false
        // 當天來回、沒寫住哪：沒有房可以退
        let room: String = oneDayNoStay(trip) ? "" : "記得退房，"
        return Card(tone: .tint) {
            DomyText("今天回家", .title2)
            DomyText(byRoad ? "\(room)去搭車的時間留寬一點。" : "\(room)去機場的時間留寬一點。", .body)
            if let bag = homeBagLine(trip, store.s.checks, Phase.trip(day: day)) {
                DomyText(bag, .body)
                    .accessibilityIdentifier("today-home-bag")
            }
            // 回程和退稅講的是從韓國回來。按鈕跟點進去的標題、準備那一列同名（2026-12-25 多米定）
            if trip.hasPack {  // city-ok: 回程和退稅講的是韓國
                DomyButton("看回程和退稅", variant: .secondary, fullWidth: true) {
                    nav.push(.back)
                }
                .accessibilityIdentifier("today-open-back")
            }
        }
    }

    /// 最後一天怎麼去機場，早上就看得到。晚上六點後改由末班那一張講（nightHint）
    @ViewBuilder
    private func departRow(_ trip: Trip, _ day: Int, _ at: ChatClock) -> some View {
        if let hint = departNow(trip, day, at) {
            hintRow(hint, head: "去機場", title: "怎麼去機場", id: "today-depart")
        }
    }

    private func departNow(_ trip: Trip, _ day: Int, _ at: ChatClock) -> NightHint? {
        _ = store.subwayReady
        return departHint(trip, store.s.settings, day, hour: at.hour, minute: at.minute)
    }

    /// 晚上才有的：明天第一站那張卡，下面一行末班。兩個都沒有就不畫，不多佔一格間距
    @ViewBuilder
    private func tonight(_ trip: Trip, _ day: Int, _ at: ChatClock, landing: Bool) -> some View {
        let next: Found? = at.hour >= 18 && day < trip.days ? tomorrowFirst(trip, day) : nil
        // 晚上才到的那天，機場線那句上面那張已經講了
        let hint: NightHint? = landing && trip.arrive == .eve ? nil : lastTrains(trip, day, at)
        if next != nil || hint != nil {
            VStack(alignment: .leading, spacing: T.Space.s3) {
                if let next {
                    tomorrowCard(trip, next)
                }
                if let hint {
                    nightRow(hint)
                }
            }
        }
    }

    /// 從機場或車站到住的地方那張。讀 subwayReady：班表讀好了才寫得出機場線大概多久
    private func landingNow(_ trip: Trip, _ day: Int, _ at: ChatClock) -> LandingHint? {
        _ = store.subwayReady
        return landingHint(trip, store.s.settings, day, hour: at.hour, minute: at.minute)
    }

    /// 讀 subwayReady：地鐵班表在背景讀好了要重畫，末班的時間才算得出來
    private func lastTrains(_ trip: Trip, _ day: Int, _ at: ChatClock) -> NightHint? {
        _ = store.subwayReady
        return nightHint(trip, store.s.settings, day, hour: at.hour, minute: at.minute)
    }

    /// 「今晚」那一張白卡：末班那幾行，點開看全部
    private func nightRow(_ hint: NightHint) -> some View {
        return hintRow(hint, head: "今晚", title: "晚上怎麼回去", id: "today-night")
    }

    /// 沒有清單可以看的（從金浦走）只放字，不能點
    @ViewBuilder
    private func hintRow(_ hint: NightHint, head: String, title: String, id: String) -> some View {
        if hint.lines.isEmpty {
            hintBody(hint, head: head, opens: false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(head)，\(hint.tops.joined())")
                .accessibilityIdentifier(id)
        } else {
            Button {
                night = NightOpen(title: title, lines: hint.lines)
            } label: {
                hintBody(hint, head: head, opens: true)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("\(head)，\(hint.tops.joined())看全部")
            .accessibilityIdentifier(id)
        }
    }

    private func hintBody(_ hint: NightHint, head: String, opens: Bool) -> some View {
        HStack(alignment: .center, spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(head, .caption, tone: .secondary)
                ForEach(hint.tops, id: \.self) { (x: String) in
                    DomyText(sentenceGlued(x), .body)
                }
            }
            .fillLeading()
            if opens {
                Chevron()
            }
        }
        .padding(.vertical, T.Space.s3)
        .padding(.horizontal, T.Space.s4)
        .frame(minHeight: T.Size.touch)
        .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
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
                        DomyText(nameGlued(next.it.n), .headline)
                        if let note {
                            DomyText(sentenceGlued(note.text), .subheadline, tone: note.warn ? .destructive : .secondary)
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
            if visitedOf(trip).isEmpty {
                // 旅途中忘了按很正常：照實說還沒標，讓他回這趟補（2026-12-25 多米定）
                DomyText("這趟還沒有標去過的站。", .body, tone: .secondary)
                    .accessibilityIdentifier("today-unmarked")
                // 一站都沒排的話，過去也沒有東西可以標
                if !allItems(trip).isEmpty {
                    DomyButton("去補標", variant: .secondary, fullWidth: true) {
                        nav.show(.trip)
                    }
                    .accessibilityIdentifier("today-mark")
                }
            } else {
                DomyText("去過的站和照片都收在這一趟裡。", .body, tone: .secondary)
                DomyButton("看這趟去過的站", variant: .secondary, fullWidth: true) {
                    nav.push(.visited(.current))
                }
                .accessibilityIdentifier("today-visited")
            }
            // 開下一趟：這趟收進去過的地方、升回顧、接開一趟，跟這趟走完那張卡同一條（Components/DoneCard.swift）
            NextTripButton()
        }
    }

    /* ---------- 提醒 ---------- */

    /// 旅途中今天的提醒（有才畫）。每列第二行寫什麼時候：「12/14（一）早上 9 點提醒你」。
    /// 提醒沒開的話列上只寫時間，卡片下面講一次還沒開，放一顆去開的。還沒出發不列這一塊：下一件要辦的、之後已經講了
    @ViewBuilder
    private func remindSection(_ now: Date) -> some View {
        // 跟手機真的會通知的同一份：收起來的趟不列
        // 過了半夜還列前一晚那天的（remindDay），跟上面的第幾天同一天
        let today: String = nightDay(todayISO(now), hour: nowHour(now))
        let list: [Reminder] = remindersOf(remindState(store.s), today).filter { (r: Reminder) -> Bool in
            remindDay(r) == today
        }
        // 提醒的開關沒開（行李箱那一頁的「到時候提醒我」）手機不會通知，不能寫成「提醒你」（整合補的）
        let on: Bool = store.s.remind
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s3) {
                DomySection("今天的提醒") {
                    ForEach(list, id: \.id) { (r: Reminder) in
                        TextRow(r.title, note: remindWhen(r, today) + (on ? "提醒你" : ""))
                    }
                }
                .accessibilityIdentifier("today-reminders")
                if !on {
                    remindOff(now)
                }
            }
            // 有自己的標題，跟上面那一張多留一點
            .padding(.top, T.Space.s2)
        }
    }

    /// 提醒還沒開。開關在行李箱那一頁，現在這趟還有沒到的提醒時那裡才有（PrepBefore 的 firstReminder），沒有就不放按鈕
    private func remindOff(_ now: Date) -> some View {
        // 編號 0 開頭的是現在這趟（remindersOf）
        let hasSwitch: Bool = remindersOf(remindState(store.s), store.today, now: now).contains { (r: Reminder) -> Bool in
            r.id.hasPrefix("0-")
        }
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(
                hasSwitch ? "提醒還沒開，到準備的「行李箱」打開「到時候提醒我」。" : "提醒還沒開。", .footnote, tone: .secondary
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

/// 末班的全部（半頁）：每一條一列，只有二手來源的標出來，最下面寫來源。第 1 天從機場過來的那幾條也用這張
private struct NightSheet: View {
    let title: String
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
        SheetScaffold(title, onClose: onClose) {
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
