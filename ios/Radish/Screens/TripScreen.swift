// 「這趟」分頁（S01，線框 A1、A2、A4、A9）。沒有行程時是開一趟。
// 右上角是這趟的設定（推進一頁，Screens/TripSettingsScreen.swift；原本的「更多」半頁退場了），跟標題同一排；
// 標題下面一行日期，再來是提醒條。檢查這趟、須知、代購在準備分頁，平常的我在「我」分頁。
// 2026-12-10 多米改版：「可以一路滑拿掉」。QC-0013 每一天連續排下去的做法拿掉，改回一次看一天：
// 地圖和天數分頁在上面，點分頁換一天、把地圖和天數捲到頂；點地圖開這一天的路線。
// 2026-12-15：下一站卡只放今日，這裡不放，清單裡下一站那一列加小標「下一站」（多米決定 2）；
// 天數分頁最前面多一格「整趟」，選了看每天一張小卡（決定 4）；旅途中第 2 天起打開這趟，地圖和天數捲到頂（照回 12/09 決定 3）。
// 最下面跟 AI 講的那一列拿掉了（#95：問 AI 有自己的分頁，手機螢幕放不下），一站頁的還在。
// 第一趟排好後的三步操作說明拿掉了（02-流程 1-4、❓38 建議刪，方向說明 A17「跟著 1-4 刪操作說明」）。
// 對應 mobile/src/screens/TripScreen.tsx。子元件（每天的分頁、地圖、一站的列、這天有站不開、整趟）在 TripScreenParts.swift，
// 下一站卡在 Components/TripNextStop.swift（今日用），剛排好那張卡在 Components/TripCards.swift，回來後那張卡在 Components/DoneCard.swift。
// 介面重新規劃片 3：每天標題右邊多一顆「調整這天」，打開 Sheets/DaySheet.swift；剛排好那張卡上的「換一版」搬進那張半頁最下面。
import SwiftUI

/// 每一天那一塊的代號（換天時整塊換掉）
private func dayKey(_ d: Int) -> String {
    return "trip-day-\(d)"
}

/// 地圖和天數分頁那一塊的代號：點天數、旅途中打開時捲到這裡。上面留了 s4，捲到頂時地圖不會貼著狀態列
private let pinKey: String = "trip-pin"

/// 捲過去之後多久把捲動的目標清掉。清掉了，下次點同一個地方才會再捲一次
private let scrollClear: Double = 0.6  // 等捲動跑完的時間，不是動畫

/// 旅途中打開這趟，等版面排好多久才捲（準則 4-9：太早指定位置，上面幾塊的高度還沒定）
private let openBeat: Double = 0.4  // 等版面排好的時間，不是動畫

/// 調整這天按了「整趟換一版」，等半頁收起來多久才換。半頁還蓋著就換，清單翻的那一下看不到
private let sheetBeat: Double = 0.4  // 等半頁收完的時間，不是動畫

/// 這趟標題右邊那一排：「復原」（有得復原才出現，介面重新規劃片 2）和這趟的設定（片 4，取代原本的更多）。
/// 提示條幾秒就收掉，「復原」這一顆一直在，改錯了隨時退得回去。
/// 這一排不是空的，外框（Screen）才認得這是分頁最上層：再點一次分頁會捲回頁頂
private struct TripTopActions: View {
    let canUndo: Bool
    let onUndo: () -> Void
    let onSettings: () -> Void

    var body: some View {
        HStack(spacing: T.Space.s2) {
            if canUndo {
                DomyIconButton(title: "復原", label: "復原上一步", neutral: true, action: onUndo)
                    .accessibilityIdentifier("trip-undo")
                    .transition(.opacity)
            }
            DomyIconButton(icon: IconPaths.settings, label: "這趟的設定", neutral: true, action: onSettings)
                .accessibilityIdentifier("open-settings")
        }
        .animation(Motion.transition, value: canUndo)
    }
}

struct TripScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    /// 這一天每一站在畫面上的位置。原本給操作說明照亮第一站用，說明拿掉了，TripDayCard 還要這個參數
    @State private var frames: SpotFrames = SpotFrames()
    /// 天數分頁標的是最前面那一格「整趟」。點了某一天、換了一趟就回到一次看一天
    @State private var showAll: Bool = false
    /// 要整頁捲到哪一塊（傳給 Screen 的 scrollTo）。捲完清回 nil
    @State private var scrollTarget: String? = nil
    /// 旅途中打開這趟，已經替第幾天捲過了。同一天只捲一次，從一站頁退回來、切分頁回來都不再拉
    @State private var openedFor: Int? = nil
    /// 這次打開之後手指捲過了。等版面的那一下使用者自己捲了，就不拉回去
    @State private var touched: Bool = false
    /// 按「整趟換一版」時，正在看的那一天翻一下再攤開
    @State private var flip: PlanFlip = PlanFlip()

    init() {}

    /// 旅途中的今天是第幾天。不在旅途中就是 nil
    private var today: Int? {
        if case .trip(let d)? = store.phase { return d }
        return nil
    }

    var body: some View {
        Group {
            if let trip = store.s.trip, let phase = store.phase {
                tripBody(trip, phase)
            } else {
                StartTrip(goSettings: {
                    // 「我」最上層是短清單（2026-12-15），平常的我在裡面那一頁：切過去再推進
                    nav.show(.me)
                    nav.push(.me)
                })
            }
        }
        .pushPages(store.s.trip.map(tripTitle) ?? "開一趟")
    }

    /// 現在看的是第幾天：點了哪一天（記在 Nav，切分頁回來還在，問 AI 也照這個）；
    /// 還沒換過就跟著今天（旅途中）或第 1 天
    private func shownDay(_ trip: Trip) -> Int {
        return max(1, min(nav.tripDay ?? today ?? 1, trip.days))
    }

    /// 一次看一天（2026-12-10 多米：「可以一路滑拿掉」）。上面地圖和天數分頁，點分頁換一天；選「整趟」時不放地圖，下面是每天一張小卡
    private func tripBody(_ trip: Trip, _ phase: Phase) -> some View {
        let shown: Int = shownDay(trip)
        return Screen(
            tripTitle(trip), scrollTo: scrollTarget, scrollAnchor: .top,
            onScrollPhase: { (now: ScrollPhase) in
                if now == .interacting && !touched {
                    touched = true
                }
            },
            actions: {
                TripTopActions(
                    canUndo: store.canUndo,
                    onUndo: {
                        // 跟提示條上那顆「復原」同一步：先收掉還在的提示條，再退回上一步
                        store.dismissNotice()
                        store.undo()
                    },
                    onSettings: { nav.push(.tripSettings) })
            }
        ) {
            header(trip, phase)
            if phase == Phase.done {
                DoneCard(trip: trip)
            } else if trip.hasPack {
                // 沒資料的城市從空白開始，沒有剛排好的那一版
                PlannedCard(trip: trip)
            }
            banners(trip, phase)
            VStack(alignment: .leading, spacing: T.Space.s3) {
                if !showAll {
                    TripDayMap(trip: trip, day: shown)
                }
                TripDayTabs(
                    trip: trip, value: shown, today: today, all: showAll,
                    alerts: troubleDays(trip, phase), onAll: { pickAll() }
                ) { (d: Int) in
                    pickDay(d)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("trip-pinned")
            // 捲動的目標比這一塊高出 s4：捲到頂時地圖上面留一點空，不會被狀態列下緣的淡出蓋到。外面再收回來，版面不變
            .padding(.top, T.Space.s4)
            .id(pinKey)
            .padding(.top, -T.Space.s4)
            if showAll {
                TripAllDays(trip: trip, today: today) { (d: Int) in
                    pickDay(d)
                }
                .transition(.opacity)
            } else {
                dayBlock(trip, shown)
                    .id(dayKey(shown))
                    .transition(.opacity)
            }
            uncheckedNote(trip, phase)
        }
        .task(id: today) {
            await openOnToday(trip)
        }
        .onChange(of: trip.id) { (_: String?, _: String?) in
            // 換了一趟：回到一次看一天（看哪一天由外殼的 DayWatch 重設）
            showAll = false
        }
        .onChange(of: sheets.shuffleAsk) { (_: Int, _: Int) in
            shuffleAfterSheet()
        }
    }

    /// 調整這天按了「整趟換一版」（Sheets 的 askShuffle）：等半頁收完再換，清單翻的那一下才看得到
    private func shuffleAfterSheet() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(sheetBeat))
            shuffle()
        }
    }

    /// 同樣的條件整趟再排一版（原本是剛排好那張卡上的「換一版」）。可以復原。
    /// 換到了，正在看的那一天翻一下、震一次；排不出別的版本就不翻也不震，提示條會講。
    /// 在看整趟、開著「減少動態效果」就不翻，直接換
    private func shuffle() {
        guard let now = store.s.trip else { return }
        let day: Int? = (showAll || reduceMotion) ? nil : shownDay(now)
        let done: Bool = flip.run(now, store.marks, day: day) { () -> Bool in
            return store.shufflePlan()
        }
        if done {
            Haptic.select()
        }
    }

    /// 點了某一天（天數分頁、整趟的小卡、清單最後的「下一天」）：換成那一天，地圖和天數捲到頂
    private func pickDay(_ d: Int) {
        Haptic.select()
        withAnimation(Motion.transition) {
            showAll = false
            nav.tripDay = d
        }
        jumpToPin()
    }

    /// 點了「整趟」
    private func pickAll() {
        Haptic.select()
        withAnimation(Motion.transition) {
            showAll = true
        }
        jumpToPin()
    }

    /// 把地圖和天數那一塊捲到頂。Screen 看到 scrollTarget 變了才捲，所以捲完要清回 nil
    private func jumpToPin() {
        scrollTarget = pinKey
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(scrollClear))
            scrollTarget = nil
        }
    }

    /// 旅途中第 2 天起打開這趟：地圖和天數捲到頂，第一屏就是今天排了什麼。第 1 天、出發前、回來後停在頁頂
    /// （2026-12-09 決定 3；12/10 改成一次看一天時這段不見了，2026-12-15 照回來）。
    /// 同一天只做一次；在看別天、在看整趟、這一下使用者自己捲了，都不拉
    private func openOnToday(_ trip: Trip) async {
        guard let today, today >= 2, openedFor != today else { return }
        touched = false
        try? await Task.sleep(for: .seconds(openBeat))
        if Task.isCancelled { return }
        openedFor = today
        if touched || showAll || shownDay(trip) != today { return }
        jumpToPin()
    }

    /// 這趟還有幾站沒核對。都核對過、已經回來就不講
    @ViewBuilder
    private func uncheckedNote(_ trip: Trip, _ phase: Phase) -> some View {
        if phase != Phase.done, let line = uncheckedLine(trip) {
            DomyText(line, .footnote, tone: .secondary, align: .center)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("trip-unchecked")
        }
    }

    /// 這一天還能不能加東西、找附近：已經回來、旅途中已經過去的天不放
    private func canEditDay(_ d: Int) -> Bool {
        if store.phase == Phase.done { return false }
        if let today, d < today { return false }
        return true
    }

    /// 一天：第 N 天・日期，排太滿的那一句，這天有站不開的那一塊，這一天的清單，下面加一站、這天附近還有什麼，最後一列是下一天
    private func dayBlock(_ trip: Trip, _ d: Int) -> some View {
        let canAdd: Bool = canEditDay(d) && !dayOnRoad(trip, d)
        // 今天的附近在今日分頁的下一站卡下面，這裡只放別天的
        let canNear: Bool = canEditDay(d) && d != today && trip.hasPack
        // 換一版剛按下去、清單還沒翻過去的那一下，這裡還是上一版
        let seen: Trip = flip.shown(trip, d)
        // 這天現在一樣都調整不了（已經回來、過去的天、整天在路上又沒別的可以動）就不放那顆
        let canAdjust: Bool = !dayAdjust(store.s, store.phase, d).isEmpty
        return VStack(alignment: .leading, spacing: T.Space.s3) {
            if canAdjust {
                // 放得下就一行：標題在左、「調整這天」在右。字級大到放不下，按鈕換到標題下面
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: T.Space.s3) {
                        TripDayHead(trip: trip, day: d, today: today)
                            .fillLeading()
                        adjustButton(d)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        TripDayHead(trip: trip, day: d, today: today)
                        adjustButton(d)
                    }
                }
            } else {
                TripDayHead(trip: trip, day: d, today: today)
            }
            FestivalLine(day: d)
            if let full = dayFullLine(seen, d, store.phase) {
                DomyText(full, .subheadline, tone: .secondary)
                    .accessibilityIdentifier("day-full-\(d)")
            }
            DayFixBanner(trip: seen, day: d)
            TripDayCard(trip: seen, day: d, frames: frames, flip: flip)
            if canAdd || canNear {
                PairLayout(spacing: T.Space.s2) {
                    if canAdd {
                        DomyButton("＋ 在這天加一站", variant: .secondary, size: .compact, fullWidth: true) {
                            sheets.open(.add(day: d, part: nil))
                        }
                        .accessibilityIdentifier("day-add-\(d)")
                    }
                    if canNear {
                        DomyButton("這天附近還有什麼", variant: .secondary, size: .compact, fullWidth: true) {
                            sheets.open(.nearby(day: d))
                        }
                        .accessibilityIdentifier("day-nearby-\(d)")
                    }
                }
            }
            if store.phase == Phase.done {
                DomyText("有去過但沒按到的，點那一站可以補。", .footnote, tone: .secondary)
            }
            if d < trip.days {
                TripNextDayRow(trip: trip, day: d) {
                    pickDay(d + 1)
                }
            }
        }
    }

    /// 每天標題右邊那顆「調整這天」：打開半頁（Sheets/DaySheet.swift），動的是這一天，不是今天。
    /// 照字的完整寬度定住不給壓，放不下由外面的 ViewThatFits 換到標題下面
    private func adjustButton(_ d: Int) -> some View {
        return DomyButton("調整這天", variant: .secondary, size: .compact, label: "調整第 \(d) 天") {
            sheets.open(.daySheet(day: d))
        }
        .fixedSize()
        .accessibilityIdentifier("day-adjust-\(d)")
    }

    /// 標題下面一行，短：出發前「還有 24 天出發・住明洞一帶」、旅途中「今天第 2 天・住明洞一帶」、回來後「已經回來」。
    /// 住宿名字、這趟的調整在這趟的設定
    private func subtitle(_ trip: Trip, _ phase: Phase) -> String {
        // 住哪一帶只有首爾有
        let hotel: HotelPt = HOTEL[need: baseOf(trip, store.s.settings)]
        let stay: String = trip.hasPack ? "・住\(hotel.n)一帶" : ""
        switch phase {
        case .plan(let daysToGo):
            return "還有 \(daysToGo) 天出發\(stay)"
        case .trip(let d):
            return "今天第 \(d) 天\(stay)"
        case .done:
            return "已經回來"
        }
    }

    /// 標題下面只留日期那一行。檢查這趟、須知、代購搬到旅程須知分頁（2026-12-10 改版）
    @ViewBuilder
    private func header(_ trip: Trip, _ phase: Phase) -> some View {
        DomyText(subtitle(trip, phase), .subheadline, tone: .secondary)
            .padding(.top, -T.Space.s4)
            .id("trip-top")
    }

    /// 要先訂、還沒在「檢查這趟」標訂好的有幾站。旅途中不算已經過去的那幾天（用這趟的今天，假裝現在是第幾天時也對）。
    /// 剛排好那張卡還在的時候回 0：那張卡裡自己有一行要先訂，不另外放一條
    private func unbookedCount(_ trip: Trip, _ phase: Phase) -> Int {
        var from: String? = nil
        switch phase {
        case .plan:
            if trip.hasPack && PlannedSeen.fresh(trip) { return 0 }
        case .trip(let d):
            from = addDays(trip.start, d - 1)
        case .done:
            return 0
        }
        return unbookedOf(trip, store.s.checks, today: from).count
    }

    /// 地圖上面的幾條：過了期限要再查的事、要先訂還沒標訂好的（各一列能點的），再來是平常的我改過了。
    /// 點了跳到準備分頁的檢查這趟，跟剛排好那張卡的「看要先訂的」、今日的「去檢查這趟」同一個去處（片 1 起檢查這趟住在準備）
    @ViewBuilder
    private func banners(_ trip: Trip, _ phase: Phase) -> some View {
        let late: [String] = phase == Phase.done || !trip.hasPack ? [] : lateCheckLines(trip.start, store.s.checks)
        let unbooked: Int = unbookedCount(trip, phase)
        if !late.isEmpty || unbooked > 0 {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                ForEach(late, id: \.self) { (line: String) in
                    TripNoteRow(line, warn: true) {
                        nav.showPrep(.check)
                    }
                }
                if unbooked > 0 {
                    TripNoteRow("\(unbooked) 站要先訂，還沒標訂好") {
                        nav.showPrep(.check)
                    }
                    .accessibilityIdentifier("trip-unbooked")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("trip-notes")
        }
        // 沒資料的城市排的是使用者自己的站，跟平常的我無關，不提
        let dirty: Bool = store.s.settingsDirty && trip.hasPack
        if dirty && tripVisited(trip) {
            // 有去過的站不整趟重排，跟行程設定一樣擋
            Banner(
                "「平常的我」改過了。這趟有去過的站，不整趟重排；想改哪一天，到「問 AI 旅程」說。",
                actionTitle: "知道了"
            ) {
                store.mutate { (d: inout AppState) -> Void in
                    d.settingsDirty = false
                }
            }
        } else if dirty {
            Banner("「平常的我」改過了，這趟還是照舊的排。", actionTitle: "照新的設定重排") {
                replan()
            }
        }
    }

    /// 有去過的站就不重排，只講原因，不多一步復原
    private func replan() {
        guard let trip = store.s.trip else { return }
        if tripVisited(trip) {
            store.say(NO_REGEN_VISITED)
            return
        }
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return replanCurrent(&d)
        }
    }
}
