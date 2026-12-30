// 我的旅行（從「我」推進來；原本是「旅行」分頁 S19，線框 .uiux/03-線框/線框/A15-Trips.dc.html）。
// 只放還在排的：現在這趟、其他排好的（有才出現）、開新的一趟；可以同時排好幾趟，點一下就切過去。
// 2026-12-25：其他排好的每一列右邊多一顆「收起來」，不用先切過去再進這趟的設定。
// 2026-12-15：分段拿掉。去過的趟只在「我」的去過的地方（WorldScreen）；「下次再來」自己一頁（TripsLaterScreen，Push.later）。
// 去過的地方找不到的趟（一站去過的都沒有的舊資料）才留在這一頁最下面，不讓它不見。
// 去過的那一趟是推進頁（VisitedScreen），從這裡的「看這趟去過的站」進去。
// 對應 mobile/src/screens/TripsScreen.tsx。
import SwiftUI

/// 一組：小標題、白卡。線框的小標題是小灰字，不是 DomySection 的大標題
private struct TripsGroup<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(title, .footnote, tone: .secondary)
                .padding(.horizontal, T.Space.s1)
                .accessibilityAddTraits(.isHeader)
            DomySection {
                content
            }
        }
    }
}

/// 一趟一列：有封面照就放在左邊，右邊是箭頭。
/// 給了 onArchive（其他排好的、還沒收起來的）右邊改放一顆有字的小鈕「收起來」，不畫箭頭；點列本身照舊是切到那一趟。
/// 按鈕裡不能再包按鈕，所以列和那一顆並排，各有各的識別碼
private struct TripRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    let title: String
    let meta: String
    let cover: String?
    let testId: String
    /// 「收起來」那一顆的識別碼。放在 action 前面：最後一個參數要留給 action，呼叫的地方才能用尾隨的大括號
    var archiveId: String = ""
    /// 按「收起來」做的事。沒給就沒有那一顆
    var onArchive: (() -> Void)? = nil
    let action: () -> Void

    private var row: some View {
        HStack(spacing: T.Space.s3) {
            if let cover {
                TripCover(ref: cover)
            }
            VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                DomyText(title, .headline, lines: 2)
                DomyText(meta, .footnote, tone: .secondary)
            }
            .fillLeading()
            if onArchive == nil {
                Chevron()
            }
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
        .padding(.horizontal, T.Space.s4)
        .contentShape(Rectangle())
    }

    private var main: some View {
        Button(action: action) { row }
            .buttonStyle(RowPressStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(title)，\(meta)")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(testId)
    }

    /// 有字的小鈕，點擊範圍高 44。VoiceOver 念「收起來」加哪一趟，連著幾列才分得出來
    private func archiveButton(_ onArchive: @escaping () -> Void) -> some View {
        DomyButton("收起來", variant: .secondary, size: .compact, label: "收起來：\(title)", action: onArchive)
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityIdentifier(archiveId)
    }

    var body: some View {
        Group {
            if let onArchive {
                // 輔助使用的大字：並排的話名字和日期會被擠成直的一條，那一顆改放到下面
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 0) {
                        main
                        archiveButton(onArchive)
                            .padding(.horizontal, T.Space.s4)
                            .padding(.bottom, T.Space.s2)
                    }
                } else {
                    HStack(spacing: 0) {
                        main
                        archiveButton(onArchive)
                            .padding(.trailing, T.Space.s4)
                    }
                }
            } else {
                main
            }
        }
        .padding(.horizontal, -T.Space.s4)
    }
}

/// 封面照：方的一小張。檔案讀不到時顯示灰底，不讓版面跳掉
private struct TripCover: View {
    let ref: String

    var body: some View {
        // 線框 A15 的封面是 80 點的方塊：一列高 52 加 24 加 4
        let edge: CGFloat = T.Size.row + T.Space.s6 + T.Space.s1
        let shape = RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
        PhotoImage(ref: ref, edge: edge)
            .frame(width: edge, height: edge)
            .background(C.surfaceMuted)
            .clipShape(shape)
            .accessibilityHidden(true)
    }
}

/* ---------- 開新的一趟（「我」根頁和這一頁共用） ---------- */

extension AppStore {
    /// 按「開新的一趟」要不要先問：現在這趟還沒走完才問。沒有這趟、已經走完的直接開
    var asksBeforeNewTrip: Bool {
        return s.trip != nil && phase != Phase.done
    }

    /// 開新的一趟之前把現在這趟讓出來，可以復原。所有「開新的一趟」入口都走這裡（RadishCore/TripActions.swift 的 clearForNewTrip）：
    /// 已經走完的照收起來那一套，有去過的站收進去過的地方；還沒走完的原樣放到其他排好的，在我的旅行找得回來。
    /// 回要升回顧的那一趟（Basket.id）：走完、有去過的站才有。剛收好的那一趟還沒有地方看過回顧，所以都給
    @discardableResult
    func makeRoomForNewTrip() -> String? {
        guard let trip = s.trip else { return nil }
        let done: Bool = phase == Phase.done
        let recap: Bool = done && !visitedOf(trip).isEmpty
        // 有回顧時同一下還要升起半頁，換狀態就不包動畫（理由在 AppStore 的 act）
        act(undoable: true, animated: !recap) { (d: inout AppState) -> String? in
            return clearForNewTrip(&d, done: done)
        }
        // 收好了的那一趟放在最前面（archiveTrip）
        guard recap, s.trip == nil, let basket = s.baskets.first else { return nil }
        return basket.id
    }

    /// 開新的一趟：先把現在這趟讓出來，go 切到這趟分頁（那裡就是開一趟），走完的那一趟再升起回顧。
    /// 問不問（asksBeforeNewTrip）由按的地方先處理
    func startNewTrip(_ sheets: Sheets, go: () -> Void) {
        let recap: String? = makeRoomForNewTrip()
        go()
        if let recap {
            sheets.open(.harvest(id: recap, fresh: true))
        }
    }

    /// 今天正在走的那一趟放在其他排好的、現在這趟不是：換回那一趟，提示條講一聲、可以復原。有換回 true。
    /// 規則在 RadishCore/TripActions.swift 的 shelvedLive。等 AI 回覆、等 AI 排整趟的時候不換，免得那一次白等
    @discardableResult
    func backToLiveTrip() -> Bool {
        guard ready, !talkBusy else { return false }
        if case .waiting = wholeStage { return false }
        let day: String = todayISO()
        let hour: Int = nowHour()
        guard shelvedLive(s, today: day, hour: hour) != nil else { return false }
        act(undoable: true) { (d: inout AppState) -> String? in
            return openLive(&d, today: day, hour: hour)
        }
        return true
    }
}

/// 掛在今日頁：今日出現、app 回到前景時看一次，今天正在走的那一趟要是放在一邊就換回來（AppStore.backToLiveTrip）。
/// 換回來之後按了復原、又自己切回去看的，這次打開就不再換；下次回到前景才再看一次
struct BackToLiveTrip: ViewModifier {
    @Environment(AppStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase: ScenePhase
    /// 這次打開已經自己換回過的那一趟（Trip.id）
    @State private var done: String? = nil

    func body(content: Content) -> some View {
        content
            .onAppear {
                check(again: false)
            }
            .onChange(of: scenePhase) { (_: ScenePhase, next: ScenePhase) in
                if next == ScenePhase.active { check(again: true) }
            }
    }

    private func check(again: Bool) {
        let day: String = todayISO()
        let hour: Int = nowHour()
        guard let id = shelvedLive(store.s, today: day, hour: hour) else { return }
        let live: Shelved? = store.s.shelf.first { (x: Shelved) -> Bool in x.id == id }
        let tripId: String? = live?.trip.id
        if !again, let tripId, tripId == done { return }
        if store.backToLiveTrip() {
            done = tripId
        }
    }
}

/// 開新的一趟之前問的那個框：講現在這趟會放到哪。按「先不要」什麼都不變，按「開新的一趟」才跑 start
struct NewTripAsk: ViewModifier {
    @Environment(AppStore.self) private var store
    @Binding var asking: Bool
    let start: () -> Void

    private var name: String {
        return store.s.trip.map { (t: Trip) -> String in "「\(tripTitle(t))」" } ?? ""
    }

    func body(content: Content) -> some View {
        content.alert("要開新的一趟嗎？", isPresented: $asking) {
            Button("開新的一趟") { start() }
            Button("先不要", role: .cancel) {}
        } message: {
            Text("現在這趟\(name)會放到「我的旅行」的「其他排好的」，不會不見，點一下就能切回來。")
        }
    }
}

struct TripsScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets
    /// 按了開新的一趟、現在這趟還沒走完：先問一次
    @State private var askNewTrip: Bool = false
    private let goTrip: () -> Void

    init(goTrip: @escaping () -> Void) {
        self.goTrip = goTrip
    }

    private var curPulled: Int {
        guard let cur = store.s.trip else { return 0 }
        return visitedOf(cur).count
    }

    private func range(_ start: String, _ days: Int) -> String {
        return "\(fmtDay(start))到 \(fmtDay(addDays(start, days - 1)))"
    }

    private func when(_ t: Trip, _ debugDay: Int?) -> String {
        let p: Phase = store.phaseIn(t, debugDay)
        switch p {
        case .plan(let daysToGo):
            return daysToGo <= 0 ? daysLeftText(daysToGo) : "還有 \(daysToGo) 天"
        case .trip(let day):
            return "旅途中，第 \(day) 天"
        case .done:
            return "已經回來了"
        }
    }

    /// 去過的地方找不到的趟（World.swift 的 basketsOutsideWorld）。平常是空的
    private var strays: [Basket] { basketsOutsideWorld(store.s) }

    private var empty: Bool {
        return store.s.trip == nil && store.s.shelf.isEmpty && strays.isEmpty
    }

    var body: some View {
        Screen("我的旅行") {
            if empty {
                DomyEmptyState(
                    icon: IconPaths.tabTrips,
                    title: "還沒有排好的旅行",
                    message: "排好的每一趟都會列在這裡，可以同時排好幾趟。",
                    actionTitle: "開一趟"
                ) {
                    goTrip()
                }
            } else {
                if let cur = store.s.trip {
                    currentSection(cur)
                }
                if !store.s.shelf.isEmpty {
                    shelfSection
                }
                newTripButton
                if !strays.isEmpty {
                    straysSection
                }
            }
        }
        .modifier(NewTripAsk(asking: $askNewTrip, start: { startNewTrip() }))
    }

    /// 跟「我」根頁、回來後的今日同一條（AppStore.startNewTrip）：走完的那趟收進去過的地方、升回顧
    private func startNewTrip() {
        store.startNewTrip(sheets, go: goTrip)
    }

    private func currentSection(_ cur: Trip) -> some View {
        let pulled: Int = curPulled
        return TripsGroup("現在這趟") {
            TripRow(
                title: tripTitle(cur),
                meta: "\(range(cur.start, cur.days))・\(when(cur, store.s.debugDay))",
                cover: cur.cover,
                testId: "trip-card-current"
            ) {
                goTrip()
            }
            if pulled > 0 {
                DomyListRow(meta: "到目前為止去過 \(pulled) 站", title: "看這趟去過的站") {
                    nav.push(.visited(.current))
                }
                .accessibilityIdentifier("trips-album-current")
            }
        }
    }

    /// 把其他排好的某一趟收起來，不用先切過去。跟這趟的設定最下面那一列同一套（RadishCore/TripActions.swift 的 archiveShelved）：
    /// 有去過的站收進去過的地方，一站都沒去過留在這裡、寫「收起來了」。可以復原，提示條講收到哪
    private func archive(_ id: String) {
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return archiveShelved(&d, id)
        }
    }

    /// 有其他排好的才畫。點一下切到那一趟，現在這趟原樣留著（可以復原）。
    /// 還沒收起來的右邊有「收起來」：原本只有切過去、進這趟的設定才收得掉（2026-12-25 新手走查）
    private var shelfSection: some View {
        TripsGroup("其他排好的") {
            ForEach(store.s.shelf, id: \.id) { (x: Shelved) in
                let shelfId: String = x.id
                let closed: Bool = x.shut == true
                // 已經收起來的不用再收一次，那一顆不放
                let onArchive: (() -> Void)? = closed ? nil : { archive(shelfId) }
                TripRow(
                    title: tripTitle(x.trip),
                    // 收起來的不去了，不寫還有幾天
                    meta: "\(range(x.trip.start, x.trip.days))・"
                        + (closed ? "收起來了" : when(x.trip, x.debugDay)),
                    cover: x.trip.cover,
                    testId: "trip-card-\(x.id)",
                    archiveId: "trip-archive-\(x.id)",
                    onArchive: onArchive
                ) {
                    let id: String = x.id
                    store.act(undoable: true) { (d: inout AppState) -> String? in
                        return openShelved(&d, id)
                    }
                    goTrip()
                }
            }
        }
    }

    /// 線框 A15：有這趟時是次要按鈕（主要的是現在這趟），沒有這趟時是主要按鈕
    private var newTripButton: some View {
        let hasCur: Bool = store.s.trip != nil
        return DomyButton("開新的一趟", variant: hasCur ? .secondary : .primary, fullWidth: true) {
            if store.asksBeforeNewTrip {
                askNewTrip = true
            } else {
                startNewTrip()
            }
        }
        .accessibilityIdentifier("trips-new")
    }

    private func basketMeta(_ b: Basket) -> String {
        if let start = b.start, !start.isEmpty, let days = b.days, days != 0 {
            return range(start, days)
        }
        return "沒有去過的站"
    }

    /// 收起來了、但去過的地方找不到的趟：留在這裡，點了照樣打開那一趟
    private var straysSection: some View {
        TripsGroup("收起來的") {
            ForEach(strays, id: \.id) { (b: Basket) in
                TripRow(
                    title: basketName(b),
                    meta: basketMeta(b),
                    cover: b.cover,
                    testId: "basket-card-\(b.id)"
                ) {
                    nav.push(.visited(.basket(id: b.id)))
                }
            }
        }
    }
}

/// 下次再來自己一頁（Push.later），從「我」的「下次再來」那一列進來（有東西才有那一列）
struct TripsLaterScreen: View {
    var body: some View {
        Screen("下次再來") {
            LaterList()
        }
    }
}

/// 下次再來的清單：拿掉的、排不進去的地方，每列可以排回這趟。只有 TripsLaterScreen 用
private struct LaterList: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        if !store.s.seeds.isEmpty {
            DomySection(footer: "下次開一趟會先排這些地方，排不進去的留在這裡。你自己加的、AI 加的、以前去過的，要自己排回去。") {
                ForEach(store.s.seeds, id: \.id) { (seed: Seed) in
                    seedRow(seed)
                }
            }
        } else {
            DomyEmptyState(
                icon: IconPaths.sprout,
                title: "這裡現在是空的",
                message: "拿掉的、排不進去的地方會放在這裡，之後可以排回來。"
            )
        }
    }

    private func seedRow(_ seed: Seed) -> some View {
        HStack(spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(nameGlued(seed.n), .body)
                    .accessibilityLabel(seed.n)
                DomyText("\(seed.a)・\(seed.why)", .footnote, tone: .secondary)
            }
            .fillLeading()
            // 別的城市的站排不進這趟，不放按鈕
            if let trip = store.s.trip, seedFits(seed, trip) {
                DomyButton("排回這趟", variant: .secondary, size: .compact) {
                    restore(seed.id)
                }
                .accessibilityIdentifier("seed-restore-\(seed.id)")
            }
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
    }

    /// 排回這趟。沒排成（這趟已經有了、能排的時段都過了）就只講原因，不多一步復原
    private func restore(_ seedId: String) {
        guard var trip = store.s.trip, let phase = store.phase else { return }
        var seeds: [Seed] = store.s.seeds
        let before: Int = seeds.count
        let message: String = restoreSeed(&trip, &seeds, seedId, tripNow(chatClock(phase)))
        if seeds.count == before {
            store.say(message)
            return
        }
        let nextTrip: Trip = trip
        let nextSeeds: [Seed] = seeds
        store.act(undoable: true) { (d: inout AppState) -> String? in
            d.trip = nextTrip
            d.seeds = nextSeeds
            return message
        }
    }
}
