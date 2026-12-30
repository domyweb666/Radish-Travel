// 旅途中的「下一站」卡：只放在今日分頁（多米 2026-12-15 決定 2；這趟分頁改成清單那一列掛小標「下一站」）。
// 2026-12-15 從 Screens/TripScreenParts.swift 搬過來。挑哪一站問 Now.swift 的 nextStopId：照現在幾點挑，時段已經過了的站不當下一站，
// 收成卡下面一行「上午排的 1 站還沒標去過」，點了才展開。卡最上面多一列剛去過的那一站；
// 今天開放、要先訂那兩行有上限（快關了或有最後入場才寫開放；還沒標訂好才寫要先訂），收起來才留在第一屏。
// 對應 mobile/src/screens/TripScreen.tsx 裡的 NextStop。
// 2026-12-24 介面重新規劃片 8（畫面規格的 TodayTrip）：右上角的「這站不去」換成「⋯」，開改這一站半頁（Sheets/StopMenuSheet.swift），
// 這張卡自己不再開不去的半頁；站名放大；卡下面「之後」那一列寫訂好了沒，再下面並排「記一筆」「附近還有什麼」。
// 記一筆開的是一站頁那一張（StopSpendBlock），記在下一站；今天都去過了記在最後去的那一站，今天沒有站就到花費頁。
// 2026-12-26（多米定）：右上角沒有字的「⋯」換成「改」，跟這趟站列右邊那顆一樣。
// 2026-12-30：時段過了還沒去的那一塊，展開後多兩顆「都移到下午」「這幾站不去了」。
import SwiftUI

/// 剛收起來的那一站
private struct PulledStop: Identifiable {
    let id: UUID = UUID()
    let name: String
    let line: String
    let card: VisitedCard
    let earlier: [VisitedCard]
}

/// 記一筆要記在哪一站
private struct SpendAt: Identifiable {
    let id: String
}

/// 核對狀態短的說法，放在下一站卡那一行後面：「看過官方頁」「二手資料」「未核對」。日期在一站頁
private func sourceWord(_ s: FactStatus) -> String {
    switch s {
    case .official: return "看過官方頁"
    case .second: return "二手資料"
    case .none: return "未核對"
    }
}

/// 旅途中的下一站卡（線框 A2，改版研究 2026-11-28 第 4 項）。右上角的「改」開改這一站，這站不去、換一個、移動都在那一張裡；
/// 字放到輔助大小、沒有修法時，收起來提到站名下面（2026-12-22）。
/// 點站名進一站；再來是今天開放、要先訂（都是有才畫）、須知（帶核對狀態，沒有不畫）、交通、給司機看和找路兩顆，最下面是收起來。
/// 那天或那個時段不開、手機又算得出移到哪裡時，找路下面多一塊淡紅區（共用的 FixBlock）：狀況、修法為什麼可行、移過去那一顆當主鈕，
/// 收起來退成次要（多米 2026-12-09 決定 1）。卡外面是時段已過還沒標去過的站、之後那一站和附近還有什麼
struct TripNextStop: View {
    let trip: Trip
    let day: Int
    /// 現在這一刻。今日每分鐘傳新的進來，過了中午、過了傍晚這張卡才會跟著換下一站；沒給就用畫的那一刻
    var at: Date? = nil

    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    // 剛收起來的那一站。有值的時候整個畫面是收一張牌的那一下
    @State private var pulled: PulledStop? = nil
    /// 給司機看的那一站。有值的時候是全螢幕的韓文名稱
    @State private var driver: Stop? = nil
    /// 記一筆的半頁要記在哪一站。有值的時候半頁開著
    @State private var spending: SpendAt? = nil
    /// 在記一筆的半頁按了「換算和整趟花費」：半頁收起來之後才推進花費頁
    @State private var toCost: Bool = false
    /// 時段已過、還沒標去過的那幾站有沒有展開。平常收成一行
    @State private var showPast: Bool = false

    /// 現在幾點，全 app 同一個時鐘
    private var clock: ChatClock? {
        let moment: Date = at ?? Date()
        return store.phase(at: moment).map { (p: Phase) -> ChatClock in chatClock(p, moment) }
    }

    /// 旅途中的現在。修法不放已經過了的時段，按下去移站時 moveItem 也照這個擋
    private var now: TripNow? {
        return tripNow(clock)
    }

    /// 下一站在這天清單裡的位置。挑哪一站問 nextStopId（Now.swift），這張卡自己不挑
    private func nextIndex(_ all: [Found]) -> Int? {
        guard let id = nextStopId(trip, now) else { return nil }
        return all.firstIndex { (x: Found) -> Bool in x.it.id == id }
    }

    /// 這趟的今天（YYYY-MM-DD）。用「假裝現在是第幾天」時 store.today 還是真的日期，所以從這趟第幾天算
    private var dayISO: String {
        return addDays(trip.start, day - 1)
    }

    var body: some View {
        let all: [Found] = dayStops(trip, day)
        let at: Int? = nextIndex(all)
        let next: Found? = at.map { (i: Int) -> Found in all[i] }
        let past: [Found] = pastStops(trip, now)
        let just: Found? = justVisited(trip, now)
        // 卡外面「之後」那一列：下一站後面第一個還沒去的
        let after: Found? = at.flatMap { (i: Int) -> Found? in
            all[(i + 1)...].first { (x: Found) -> Bool in x.it.status == .kept }
        }
        // 記一筆記在哪：下一站；今天都去過了就是最後去的那一站
        let spendOn: Found? = next ?? all.last { (x: Found) -> Bool in x.it.status == .pulled }
        return VStack(alignment: .leading, spacing: T.Space.s3) {
            Card {
                if let just {
                    // 下一站右上角的「改」往上多佔 8，補 4 才隔得到 12
                    justRow(just)
                        .padding(.bottom, next == nil ? 0 : T.Space.s1)
                }
                if let next {
                    nextStop(next, all)
                } else if all.isEmpty && dayOnRoad(trip, day) {
                    DomyText("今天都在路上", .title2)
                    DomyText("抵達前、離開後的時段不排東西。", .body, tone: .secondary)
                } else if all.isEmpty {
                    // 一站都沒排，沒有東西可以收，不能說都去過了
                    DomyText("今天沒有排站", .title2)
                    DomyText("時間是你的。想找地方，看看下面「附近還有什麼」。", .body, tone: .secondary)
                } else if !past.isEmpty {
                    // 還有站沒標去過，只是排的時段都過了。不說都去過了
                    DomyText("今天排的都過了", .title2)
                        .accessibilityIdentifier("next-all-past")
                    DomyText("剩下的時間是你的。", .body, tone: .secondary)
                } else {
                    DomyText("今天排的都去過了", .title2)
                    DomyText("剩下的時間是你的。", .body, tone: .secondary)
                }
            }
            .fullScreenCover(item: $driver) { (it: Stop) in
                DriverView(
                    name: it.n, kr: it.kr, addr: factOf(it.id)?.addr, city: trip.cityNow,
                    wheelchair: store.s.settings.body.contains(.wheelchair))
            }
            if !past.isEmpty {
                pastBlock(past)
            }
            if let after {
                afterRow(after)
            }
            PairLayout(spacing: T.Space.s3) {
                DomyButton("記一筆", variant: .secondary, size: .compact, fullWidth: true) {
                    openSpend(spendOn)
                }
                .accessibilityIdentifier("next-spend")
                DomyButton("附近還有什麼", variant: .secondary, size: .compact, fullWidth: true) {
                    sheets.open(.nearby(day: day))
                }
                .accessibilityIdentifier("next-nearby")
            }
        }
        .sheet(item: $spending, onDismiss: afterSpend) { (at: SpendAt) in
            spendSheet(at)
                // 有輸入框和數字鍵盤，開整頁才不會把記一筆擠到鍵盤後面（跟一站頁那一張一樣）
                .presentationDetents([.large])
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
        }
        .fullScreenCover(item: $pulled) { (p: PulledStop) in
            PullMoment(name: p.name, line: p.line, card: p.card, earlier: p.earlier) {
                setPulled(nil)
            }
            .presentationBackground(Color.clear)
        }
    }

    /// 收一張牌那一下自己淡入淡出，所以開和關都不要系統的滑入動畫
    private func setPulled(_ next: PulledStop?) {
        var quiet: Transaction = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            pulled = next
        }
    }

    @ViewBuilder
    private func nextStop(_ next: Found, _ all: [Found]) -> some View {
        let it: Stop = next.it
        let fix: StopFix? = stopFix(trip, it.id, now)
        HStack(alignment: .center, spacing: T.Space.s2) {
            DomyText("下一站・\(PART[need: next.s.part])・\(stopFromText(it, ai: vetStopTag(it, store.vetRun)))", .caption, tone: .secondary)
                .fillLeading()
            // 「改」開改這一站：換一個、移到別天、訂好了、鎖住、這站不去都在那一張，跟這趟站列右邊那顆同一張
            // 字只放到輔助大字第一級，跟站列那顆一樣
            DomyButton("改", variant: .secondary, size: .compact, label: "改這一站：\(it.n)") {
                sheets.open(.stopMenu(id: it.id))
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .fixedSize(horizontal: true, vertical: false)
            // 不把這一排撐高：點得到的範圍還是 44。輔助大字時膠囊本身就高，不縮
            .padding(.vertical, typeSize.isAccessibilitySize ? 0 : -T.Space.s2)
            .accessibilityIdentifier("next-more")
        }
        // 字放到輔助大小時，開放、須知、交通、找路加起來超過一屏，「去過了，收起來」要捲才看得到。
        // 這時候把它提到站名下面，其他照原本的順序排在後面（多米 2026-12-22）。有修法的時候不提：移過去那一顆才是主鈕
        let pullFirst: Bool = typeSize.isAccessibilitySize && fix == nil
        titleButton(it)
        warns(next, fixed: fix != nil)
        if pullFirst {
            pullButton(it, primary: true)
        }
        openLine(it)
        bookLine(it)
        tipLine(it)
        let leg: String = legText(next, all)
        // 大字時「2 站」「（估）」不會自己掉到下一行。念的照原字
        DomyText(wayGlued(leg), .subheadline, tone: .secondary)
            .accessibilityLabel(leg)
        if !it.kr.isEmpty {
            // 給司機看在左、找路在右，跟一站頁同一個順序（多米 2026-12-09 決定 7）。字級放大時兩顆放不下，改成一顆一列
            PairLayout(spacing: T.Space.s2) {
                DomyButton("給司機看", variant: .secondary, size: .compact, fullWidth: true) {
                    driver = it
                }
                .accessibilityIdentifier("next-driver")
                FindRouteButton(it: it, pack: trip.hasPack, naverId: "next-naver")  // city-ok: 找路都有，只差開 Naver 還是 Apple 地圖
            }
        } else if it.lat != nil && it.lng != nil {
            // 有位置、沒查到韓文地址的站（自己加的）：沒有韓文可以給司機看，只留找路（整合補的）
            FindRouteButton(it: it, pack: trip.hasPack, naverId: "next-naver")  // city-ok: 找路都有，只差開 Naver 還是 Apple 地圖
        }
        if let fix {
            fixBlock(next, fix)
        }
        if !pullFirst {
            pullButton(it, primary: fix == nil)
        }
    }

    private func pullButton(_ it: Stop, primary: Bool) -> some View {
        // 收完一站，這顆會接著變成下一站的：念的時候帶站名，才知道收的是哪一站
        return DomyButton(
            "去過了，收起來", variant: primary ? .primary : .secondary, fullWidth: true, haptic: false,
            label: "\(it.n)，去過了，收起來"
        ) {
            pull(it)
        }
        .accessibilityIdentifier("next-pull")
    }

    /// 今天去不了的原因；去得了的話，排的時段不開、今天要注意的，各一行疊在一起。
    /// 算得出修法的時候，不開的那句改寫在下面的淡紅區，這裡只留要注意的
    @ViewBuilder
    private func warns(_ next: Found, fixed: Bool) -> some View {
        let it: Stop = next.it
        let shut: StopShut? = fixed ? nil : stopShut(trip, it, next.s.day, store.phase)
        let partShut: String? = fixed ? nil : stopPartShut(trip, it, next.s, store.phase)
        let caution: String? = stopCaution(trip, it, next.s.day, store.phase)
        if let shut {
            WarnTag(shut.gone ? shut.why : "今天\(kindWords(it.c).shut)：\(shut.why)")
                .accessibilityIdentifier("next-closed")
        } else if partShut != nil || caution != nil {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                if let partShut {
                    WarnTag(partShut)
                        .accessibilityIdentifier("next-part-closed")
                }
                if let caution {
                    WarnTag("今天要注意：\(caution)")
                        .accessibilityIdentifier("next-caution")
                }
            }
        }
    }

    /// 一句話加右邊的核對狀態。輔助大字時狀態換到下一行，不跟那句話搶寬度（2026-12-25）
    private var sourceRow: AnyLayout {
        if typeSize.isAccessibilitySize {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: T.Space.s1))
        }
        return AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: T.Space.s2))
    }

    /// 今天開放那一行，帶核對狀態。只在 2 小時內要關、或今天有最後入場時間才畫（todayOpenLine，Now.swift）；
    /// 今天不開、算不出開到幾點、沒有核對資料都不畫
    @ViewBuilder
    private func openLine(_ it: Stop) -> some View {
        if let fact = factOf(it.id), let clock,
            let line = todayOpenLine(fact, dayISO, clock)
        {
            sourceRow {
                // 輔助大小時不限行數，不然最後入場那半句會被截掉（2026-12-23）
                DomyText(sentenceGlued(line), .subheadline, lines: typeSize.isAccessibilitySize ? nil : 3)
                    .fillLeading()
                    .accessibilityLabel(line)
                DomyText(sourceWord(fact.status), .caption, tone: .secondary, lines: 1)
                    .fixedSize()
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("next-open")
        }
    }

    /// 要先訂、還沒標訂好才畫：一句狀況（有網路票賣到哪天就接在後面），右邊小字鈕「標訂好」。
    /// 標訂好走 store.markBooked，提示條上能復原。標了之後同一個位置換成票券圖示和「訂好了」（2026-12-21）
    @ViewBuilder
    private func bookLine(_ it: Stop) -> some View {
        if needsBook(it) && store.s.checks[bookKey(it.id)] != true {
            if let at = it.clock {
                DomyText("你寫的時間 \(at)", .subheadline, tone: .strong)
                    .accessibilityIdentifier("next-clock")
            }
            HStack(alignment: .center, spacing: T.Space.s2) {
                DomyText(sentenceGlued(bookText(it)), .subheadline, lines: typeSize.isAccessibilitySize ? nil : 3)
                    .fillLeading()
                    .accessibilityLabel(bookText(it))
                    .accessibilityIdentifier("next-book")
                Button {
                    store.markBooked(it.id, it.n)
                } label: {
                    DomyText("標訂好", .subheadline, tone: .strong, lines: 1)
                        .frame(minHeight: T.Size.touch)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // 只縮按鈕的高度，跟右上「這站不去」同一個做法：點得到的範圍不變，卡不會多高一截
                .padding(.vertical, -T.Space.s2)
                .accessibilityLabel("\(it.n)，標成訂好了")
                .accessibilityIdentifier("next-booked")
            }
        } else if stopBooked(it, store.s.checks) {
            // 有記時間就接在後面：「訂好了 18:30」，過了再接「時間過了」（bookedText，Book.swift）。
            // 時間是使用者自己打的，不寫成 app 確認過
            let booked: String? = bookedAt(it, store.s.checks)
            let late: Bool = bookedPast(trip, it, store.s.checks, clock)
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
                Image(systemName: suitcaseSymbol(.ticket))
                    .font(T.TypeScale.subheadline.font)
                    .foregroundStyle(C.strong)
                DomyText(sentenceGlued(bookedText(trip, it, store.s.checks, clock)), .subheadline, tone: .strong)
                    .fillLeading()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                booked.map { (x: String) -> String in "你標了訂好了，自己記的時間 \(x)" + (late ? "，時間過了" : "") }
                    ?? "你標了訂好了")
            .accessibilityIdentifier("next-ready")
        } else if let at = it.clock {
            // 自己寫的幾點到（貼行程讀到的也在這裡）
            DomyText("你寫的時間 \(at)", .subheadline, tone: .strong)
                .accessibilityIdentifier("next-clock")
        }
    }

    private func bookText(_ it: Stop) -> String {
        let head: String = "要先訂，還沒標訂好"
        // 過了現場起賣的時間，那句要換
        let minute: Int? = clock.map { (c: ChatClock) -> Int in clockAt(c) }
        let last: [String] = dayOpen(it.id, dayISO)?.last ?? []
        guard let book = factOf(it.id)?.book,
            let say = bookOnlineSay(book, dayISO, dayISO, at: minute, last: last)
        else {
            return head
        }
        return "\(head)。\(say)"
    }

    /// 須知一行，放在交通上面，後面帶核對到哪裡（改版研究 R07）。一般字級最多三行，輔助大字不限行數，
    /// 不然重要的那半句會被截掉（2026-12-24）；沒有須知不畫
    @ViewBuilder
    private func tipLine(_ it: Stop) -> some View {
        if let tip = tipOf(it, on: dayISO) {
            sourceRow {
                DomyText(sentenceGlued(tip.text), .subheadline, lines: typeSize.isAccessibilitySize ? nil : 3)
                    .fillLeading()
                    .accessibilityLabel(tip.text)
                DomyText(sourceWord(tip.status), .caption, tone: .secondary, lines: 1)
                    .fixedSize()
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("next-tip")
        }
    }

    /// 出狀況時的淡紅區（共用的 FixBlock）：第一行狀況，第二行修法為什麼可行，核對狀態自己一行帶日期，
    /// 下面是移過去那一顆（主鈕）和「手機算的」。移站本來就能復原，不加確認框
    private func fixBlock(_ next: Found, _ fix: StopFix) -> some View {
        let it: Stop = next.it
        let shut: StopShut? = stopShut(trip, it, next.s.day, store.phase)
        let what: String =
            shut.map { (s: StopShut) -> String in "今天\(kindWords(it.c).shut)：\(s.why)" }
            ?? stopPartShut(trip, it, next.s, store.phase) ?? ""
        return FixBlock(
            title: what, why: "\(fix.why)\n\(factLabel(factOf(it.id)))", source: "手機算的",
            actionTitle: fix.title, action: { applyFix(it, fix) }, primary: true,
            identifier: "next-fix-block", titleId: shut == nil ? "next-part-closed" : "next-closed",
            whyId: "next-fix-why", actionId: "next-fix",
            icon: shut == nil ? "clock" : "calendar"
        )
    }

    /// 剛去過的那一站（justVisited，Now.swift），放在卡最上面：點了進那一站寫一句、加照片。
    /// 寫了、收了下一站、隔天就不出現
    private func justRow(_ x: Found) -> some View {
        Button {
            nav.push(.stop(id: x.it.id))
        } label: {
            HStack(spacing: T.Space.s3) {
                DomyText("剛去過・\(nameGlued(x.it.n))　寫一句、加照片", .subheadline)
                    .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s2)
            .padding(.horizontal, T.Space.s3)
            .frame(minHeight: T.Size.touch)
            .background(C.surfaceMuted, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("剛去過，\(x.it.n)，寫一句、加照片")
        .accessibilityIdentifier("next-just")
    }

    /// 時段已過、還沒標去過的站。平常一行「上午排的 1 站還沒標去過」，點了展開；
    /// 展開後一站一列「上午排的廣藏市場，去了嗎？」，整列點進那一站，右邊只有一顆「去過了」。
    /// 每一列不放「這站不去」，不跟去過了並排。展開後最下面另外有兩顆一次做完的（pastActions，2026-12-30）
    @ViewBuilder
    private func pastBlock(_ past: [Found]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(Motion.expand) {
                    showPast.toggle()
                }
            } label: {
                HStack(spacing: T.Space.s3) {
                    DomyText(pastTitle(past), .subheadline)
                        .fillLeading()
                    Image(systemName: showPast ? "chevron.up" : "chevron.down")
                        .font(T.TypeScale.footnote.font.weight(.semibold))
                        .foregroundStyle(C.chevron)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, T.Space.s3)
                .frame(minHeight: T.Size.touch)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityHint(showPast ? "收起來" : "展開看是哪幾站")
            .accessibilityIdentifier("next-past")
            if showPast {
                ForEach(past, id: \.it.id) { (x: Found) in
                    pastRow(x)
                }
                pastActions(past)
            }
        }
        .padding(.horizontal, T.Space.s4)
        .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
    }

    /// 展開後最下面兩顆（2026-12-30 客群模擬第三輪，睡過頭那天）：還沒去的一次移到下一段，或一次收進下次再來。
    /// 各一下做完，提示條上能復原。後面沒有能排的時段（都在路上、他說沒空）就只剩不去那一顆
    private func pastActions(_ past: [Found]) -> some View {
        let to: Part? = pastMoveTarget(trip, now)
        return PairLayout(spacing: T.Space.s2) {
            if let to {
                DomyButton("都移到\(PART[need: to])", variant: .secondary, size: .compact, fullWidth: true) {
                    movePast()
                }
                .accessibilityIdentifier("next-past-move")
            }
            DomyButton(
                past.count == 1 ? "這站不去了" : "這幾站不去了", variant: .secondary, size: .compact, fullWidth: true
            ) {
                dropPast()
            }
            .accessibilityIdentifier("next-past-drop")
        }
        .padding(.bottom, T.Space.s3)
    }

    /// 還沒去的都移到下一段。規則在 RadishCore/OnTrip.swift 的 pastMoveAll
    private func movePast() {
        let at: TripNow? = now
        showPast = false
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return pastMoveAll(&d, at)
        }
    }

    /// 還沒去的都收進下次再來（pastDropAll）
    private func dropPast() {
        let at: TripNow? = now
        showPast = false
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return pastDropAll(&d, at)
        }
    }

    /// 「上午排的 1 站還沒標去過」；跨了兩個時段寫「前面排的 3 站還沒標去過」
    private func pastTitle(_ past: [Found]) -> String {
        var parts: [Part] = []
        for x in past where !parts.contains(x.s.part) {
            parts.append(x.s.part)
        }
        let when: String = parts.count == 1 ? PART[need: parts[0]] : "前面"
        return "\(when)排的 \(past.count) 站還沒標去過"
    }

    private func pastRow(_ x: Found) -> some View {
        let it: Stop = x.it
        return HStack(alignment: .center, spacing: T.Space.s3) {
            Button {
                nav.push(.stop(id: it.id))
            } label: {
                HStack(spacing: T.Space.s2) {
                    DomyText("\(PART[need: x.s.part])排的\(nameGlued(it.n))，去了嗎？", .subheadline)
                        .fillLeading()
                    Chevron()
                }
                .frame(minHeight: T.Size.touch)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("\(PART[need: x.s.part])排的\(it.n)，去了嗎？看這一站")
            .accessibilityIdentifier("next-past-\(it.id)")
            DomyButton("去過了", variant: .secondary, size: .compact, haptic: false, label: "\(it.n)，去過了") {
                pull(it)
            }
            .accessibilityIdentifier("next-past-went-\(it.id)")
        }
        .padding(.bottom, T.Space.s3)
    }

    /// 站名那一塊，點了進一站（S06）
    private func titleButton(_ it: Stop) -> some View {
        Button {
            nav.push(.stop(id: it.id))
        } label: {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(nameGlued(it.n), .title1)
                    if let local = otherName(it.kr, than: it.n) {
                        DomyText(local, .body, tone: .secondary)
                    }
                }
                .fillLeading()
                Chevron()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("下一站，\(it.n)，看這一站")
        .accessibilityIdentifier("next-detail")
    }

    /// 從上一站（第一站是從住的地方）過來怎麼去、大概多久，跟清單、一站頁同一份：AI 估的還算數就寫它的，不然是手機算的。
    /// 一律帶（估）。第 1 天第一站寫先到住的地方，不寫得像人已經在飯店
    private func legText(_ next: Found, _ all: [Found]) -> String {
        _ = store.subwayReady  // 地鐵班表在背景讀好了要重畫
        let legs: [RoadLeg] = roadLegs(trip, store.s.settings, day)
        let found: Int? = all.firstIndex { (x: Found) -> Bool in x.it.id == next.it.id }
        let at: Int = found ?? 0
        let from: String? = at == 0 ? nil : all[at - 1].it.n
        if at < legs.count, let line = roadFromLine(legs[at], day: day, from: from) {
            return line
        }
        return wayUnknownText(tripAt(trip, day, .start), from: from, to: next.it)
    }

    /// 下一站之後的那一站，點了進一站。左邊小字「之後」，中間站名，下面一行寫哪個時段、訂好了沒
    private func afterRow(_ x: Found) -> some View {
        let note: String = afterNote(x)
        return Button {
            nav.push(.stop(id: x.it.id))
        } label: {
            HStack(alignment: .center, spacing: T.Space.s3) {
                DomyText("之後", .footnote, tone: .secondary, lines: 1)
                    .fixedSize()
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(nameGlued(x.it.n), .headline)
                    DomyText(sentenceGlued(note), .footnote, tone: .secondary)
                }
                .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s2)
            .padding(.horizontal, T.Space.s4)
            .frame(minHeight: T.Size.row + T.Space.s2)
            .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("之後，\(x.it.n)，\(note)，看這一站")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("next-after")
    }

    /// 「晚上・訂好了 18:30」「晚上・要先訂，還沒標訂好」「下午」。訂的時間是使用者自己記的，只照著寫
    private func afterNote(_ x: Found) -> String {
        let part: String = PART[need: x.s.part]
        if stopBooked(x.it, store.s.checks) {
            return "\(part)・\(bookedText(trip, x.it, store.s.checks, clock))"
        }
        // 還沒標訂好、自己寫了幾點到的，時間照寫
        let when: String = x.it.clock.map { (c: String) -> String in "\(part) \(c)" } ?? part
        return needsBook(x.it) ? "\(when)・要先訂，還沒標訂好" : when
    }

    /* ---------- 記一筆 ---------- */

    /// 今日的「記一筆」：開一站頁記花費的那一張，記在那一站。今天沒有站可以記就到花費頁（那裡記的不分站）
    private func openSpend(_ on: Found?) {
        guard let on else {
            nav.push(.cost)
            return
        }
        spending = SpendAt(id: on.it.id)
    }

    /// 半頁開著的時候那一站可能被拿掉、換掉（按了提示條的復原），每次都照現在的這趟找
    @ViewBuilder
    private func spendSheet(_ at: SpendAt) -> some View {
        if let live = store.s.trip, let found = findItem(live, at.id) {
            SheetScaffold("在「\(found.it.n)」花的", onClose: { spending = nil }) {
                StopSpendBlock(
                    id: at.id, it: found.it, trip: live, day: found.s.day, heading: nil,
                    onCost: {
                        toCost = true
                        spending = nil
                    })
            }
        } else {
            SheetScaffold("記一筆", onClose: { spending = nil }) {
                DomyText("這一站不在這趟裡了，可能剛被拿掉或換掉。", .body, tone: .secondary)
            }
        }
    }

    /// 花費頁推進今日這個分頁，返回就回到今日
    private func afterSpend() {
        if toCost {
            toCost = false
            nav.push(.cost)
        }
    }

    private func pull(_ it: Stop) {
        let id: String = it.id
        let name: String = it.n
        let line: String = PULL_LINES.randomElement() ?? ""
        setPulled(
            PulledStop(name: name, line: line, card: VisitedCard(it, trip), earlier: cardsInCase(trip, except: id)))
        store.act(undoable: true, animated: false) { (d: inout AppState) -> String? in
            if var trip = d.trip, let x = findItem(trip, id) {
                trip.slots[x.si].items[x.ii].status = .pulled
                d.trip = trip
            }
            return "「\(name)」收起來了。"
        }
    }

    /// 照算好的修法移過去。跟移到別的時段同一條規則（moveItem），按下那一刻的時段過了就不移，講原因
    private func applyFix(_ it: Stop, _ fix: StopFix) {
        let id: String = it.id
        let name: String = it.n
        let day: Int = fix.day
        let part: Part = fix.part
        let title: String = fix.title
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let err: String? = moveItem(&trip, id, day, part, at)
            d.trip = trip
            if let err { return err }
            return "「\(name)」\(title)了。"
        }
    }
}
