// 「這趟」分頁（S01，線框 A1、A2、A4、A9）。沒有行程時是開一趟。
// 右上角是這趟的設定（推進一頁，Screens/TripSettingsScreen.swift；原本的「更多」半頁退場了），跟標題同一排；
// 標題下面一行日期，再來是提醒條。行李箱那一頁、須知、代購在準備分頁，平常的我在「我」分頁。
// 2026-12-10 多米改版：「可以一路滑拿掉」。QC-0013 每一天連續排下去的做法拿掉，改回一次看一天：
// 地圖和天數分頁在上面，點分頁換一天、把地圖和天數捲到頂；點地圖開這一天的路線。
// 2026-12-15：下一站卡只放今日，這裡不放，清單裡下一站那一列加小標「下一站」（多米決定 2）；
// 天數分頁最前面多一格「整趟」，選了看每天一張小卡（決定 4）；旅途中第 2 天起打開這趟，地圖和天數捲到頂（照回 12/09 決定 3）。
// 最下面跟 AI 講的那一列拿掉了（#95：問 AI 有自己的分頁，手機螢幕放不下），一站頁的還在。
// 第一趟排好後的三步操作說明拿掉了（02-流程 1-4、❓38 建議刪，方向說明 A17「跟著 1-4 刪操作說明」）。
// 對應 mobile/src/screens/TripScreen.tsx。子元件（每天的分頁、地圖、一站的列、這天有站不開、整趟）在 TripScreenParts.swift，
// 下一站卡在 Components/TripNextStop.swift（今日用），剛排好那張卡在 Components/TripCards.swift，回來後那張卡在 Components/DoneCard.swift。
// 介面重新規劃片 3：每天標題右邊多一顆「調整這天」，打開 Sheets/DaySheet.swift；剛排好那張卡上的「換一版」搬進那張半頁最下面。
// 介面重新規劃片 5（2026-12-24，規格 Trip、TripAll）：上面幾行講的「地圖在上面」不再是這樣。一天一頁由上到下是
// 標題、日期副標、提醒條、天數切換、這天的標題列（右邊「地圖」「調整這天」），接著就是站；嵌在頁面裡的小地圖收成「地圖」那一顆。
// 「整趟」那一格是剛排好那張淡底卡加一張白卡（一天一列），剛排好的那一下這趟就停在這一格。
// 2026-12-25 多米定：「N 站要先訂」那條移到天數切換下面；整趟和單天互換時天數那一排停在原位（pickDay、pickAll、belowTabs）。
// 片 9 的輸入列（Components/TalkBar.swift）掛在這一頁的 Screen 外面、分頁列正上方，一天和整趟都有；接點看 tripBody 的註解。
import SwiftUI

/// 每一天那一塊的代號（換天時整塊換掉）
private func dayKey(_ d: Int) -> String {
    return "trip-day-\(d)"
}

/// 天數切換上面那一條 s4 空白的代號：點清單最後的下一天、旅途中打開時捲到這裡，天數那一排才不會貼著狀態列
private let pinKey: String = "trip-pin"

/// 捲過去之後多久把捲動的目標清掉。清掉了，下次點同一個地方才會再捲一次
private let scrollClear: Double = 0.6  // 等捲動跑完的時間，不是動畫

/// 旅途中打開這趟，等版面排好多久才捲（準則 4-9：太早指定位置，上面幾塊的高度還沒定）
private let openBeat: Double = 0.4  // 等版面排好的時間，不是動畫

/// 天數切換下面那一塊至少要多高：看得到的高度扣掉這些（天數那一排和它上下的空、頁底留的空）。
/// 這樣天數那一排捲到頂的時候，換到內容短的那一頁也撐得住，不會被拉回來往下跳
private let belowTabsTrim: CGFloat = T.Space.s4 + T.Size.touch + T.Space.s6 + tabBarClearance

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
                    // 標題先拿寬度（ScreenHeader），不定住會被壓到只剩一顆圓的寬，字切成半個
                    .fixedSize()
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
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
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
    /// 天數那一排現在是不是整排看得到。捲上去、被狀態列蓋到一點就是 false
    @State private var tabsSeen: Bool = true
    /// 狀態列下緣在螢幕上多高。天數那一排的上緣比它高就是被蓋到了
    @State private var pageTop: CGFloat = 0
    /// 按「整趟換一版」時，正在看的那一天翻一下再攤開
    @State private var flip: PlanFlip = PlanFlip()
    /// 整趟換一版、照新的設定重排：排好、等使用者看過會換掉哪幾站的那一份
    @State private var asking: WholeReplan? = nil
    /// 按了確定、等確認那張收起來才換的
    @State private var going: WholeReplan? = nil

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
                StartTrip()
            }
        }
        .pushPages(store.s.trip.map(tripTitle) ?? "開一趟")
        // 掛在最外面：從開一趟變成有這趟的那一下也要接到（那時候下面那一頁才剛出現）。
        // 打開 app 時本來就有的這趟不會叫到，照舊從一天看起
        .onChange(of: store.s.trip?.id) { (_: String?, _: String?) in
            // 剛排好的停在整趟，第一眼是「排好了，幾天幾站」；換到別趟回到一次看一天（看哪一天由外殼的 DayWatch 重設）
            showAll = landsOnAll()
        }
        .onChange(of: store.wholeStage) { (was: WholeStage, now: WholeStage) in
            landOnToday(was, now)
        }
        .onChange(of: nav.wantsWholeTrip, initial: true) { (_: Bool, now: Bool) in
            // 今日的「這趟」那一列：第一次打開這個分頁也要停在整趟，所以帶 initial
            if now {
                showAll = true
                nav.wantsWholeTrip = false
            }
        }
        .onChange(of: nav.tripDay) { (_: Int?, now: Int?) in
            // 別的地方指定要看第幾天（例：問 AI 的「到這趟看這天」）：停在整趟也切過去
            if now != nil && showAll {
                showAll = false
            }
        }
        .sheet(item: $asking, onDismiss: { confirmed() }) { (plan: WholeReplan) in
            ReplanConfirmSheet(
                title: replanCountText(gone: plan.gone.count, fresh: plan.fresh.count), gone: plan.gone, showsDay: true,
                note: "這幾站會從這趟拿掉，不會放進下次再來。換了可以復原。",
                close: { asking = nil }
            ) {
                going = plan
                asking = nil
            }
            .environment(store)
            .tint(C.accent)
        }
    }

    /// 剛排好的這趟（出發前、這一版還沒動過，剛排好那張卡還在）第一眼停在整趟（介面重新規劃片 5）。
    /// 沒資料的城市從空白開始，沒有那張卡，照舊看第 1 天
    private func landsOnAll() -> Bool {
        guard let trip = store.s.trip, trip.hasPack, case .plan? = store.phase else { return false }  // city-ok: 剛排好那張卡只有手機排的才有，手機只排得了首爾
        // AI 排的那一版最上面有自己的幾塊，從第 1 天看起；還沒有站的也沒有剛排好那張卡
        if trip.planNotes != nil || allItems(trip).isEmpty { return false }
        return PlannedSeen.fresh(trip)
    }

    /// 到的那天就是今天，AI 剛把整趟排好的那一下：切到「今日」，第一眼是現在要去哪（客群模擬第三輪 D5）。
    /// 只管第一次排（不是重排）、今天是第 1 天、人還在這個分頁最上層；沒排成、按了先不排的不切
    private func landOnToday(_ was: WholeStage, _ now: WholeStage) {
        guard case .waiting(since: _, redo: let redo, onTrip: _) = was, !redo, now == WholeStage.idle else { return }
        guard nav.tab == TabKey.trip, nav.trip.isEmpty, let trip = store.s.trip, !allItems(trip).isEmpty else { return }
        guard case .trip(let day)? = store.phase, day == 1 else { return }
        nav.show(.today)
    }

    /// 現在看的是第幾天：點了哪一天（記在 Nav，切分頁回來還在，問 AI 也照這個）；
    /// 還沒換過就跟著今天（旅途中）或第 1 天
    private func shownDay(_ trip: Trip) -> Int {
        return max(1, min(nav.tripDay ?? today ?? 1, trip.days))
    }

    /// 一次看一天（2026-12-10 多米：「可以一路滑拿掉」）。上面是天數切換，點了換一天；選「整趟」時下面是剛排好那張卡和一天一列的白卡。
    /// 片 9 的接點：輸入列要釘在分頁列正上方、不跟內容捲，所以加在這個 Screen 的外面（例：對回傳的這一整塊加
    /// safeAreaInset(edge: .bottom)），不要放進下面的內容裡；現在在講第幾天用 shownDay(trip)，在看整趟時 showAll 是 true。
    /// 回來後（Phase.done）這一頁只給看，輸入列放不放由片 9 決定
    private func tripBody(_ trip: Trip, _ phase: Phase) -> some View {
        let shown: Int = shownDay(trip)
        let coverEdge: CGFloat = pageTop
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
            }
            banners(trip, phase)
            wholeBlock(trip, phase)
            VStack(alignment: .leading, spacing: 0) {
                // 捲動的目標是這一條空白：捲到頂時天數切換上面留 s4，不會被狀態列下緣的淡出蓋到。
                // 要是真的一塊。代號掛在加了 padding 的天數切換上，scrollTo 不算那段 padding，天數會貼著狀態列（2026-12-25 CI 量到）
                Color.clear
                    .frame(height: T.Space.s4)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .id(pinKey)
                TripDayTabs(
                    trip: trip, value: shown, today: today, all: showAll,
                    alerts: troubleDays(trip, phase), onAll: { pickAll() }
                ) { (d: Int) in
                    pickDay(d, jump: false)
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("trip-pinned")
                // 用螢幕座標跟狀態列下緣比。scrollView 座標的 0 算不算狀態列那一段，文件沒寫清楚
                .onGeometryChange(for: Bool.self) { (g: GeometryProxy) -> Bool in
                    return g.frame(in: .global).minY >= coverEdge
                } action: { (now: Bool) in
                    tabsSeen = now
                }
            }
            // 上面那一條空白疊在區塊之間本來的間距裡，版面不變
            .padding(.top, -T.Space.s4)
            belowTabs(trip, phase, shown)
        }
        .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.frame(in: .global).minY } action: { (y: CGFloat) in
            pageTop = y
        }
        .task(id: today) {
            await openOnToday(trip)
        }
        .onChange(of: sheets.shuffleAsk) { (_: Int, _: Int) in
            shuffleAfterSheet()
        }
    }

    /// 天數切換下面的全部：要先訂的那一條、整趟或這一天、還沒核對的那一句。
    /// 後面墊一塊看不見的撐高度（belowTabsTrim），整趟和單天長短不同，天數那一排也不會跟著動
    private func belowTabs(_ trip: Trip, _ phase: Phase, _ shown: Int) -> some View {
        return ZStack(alignment: .topLeading) {
            Color.clear
                .containerRelativeFrame(.vertical) { (h: CGFloat, _: Axis) -> CGFloat in
                    return max(0, h - belowTabsTrim)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: T.Space.s6) {
                unbookedRow(trip, phase)
                planBlock(trip, shown)
                uncheckedNote(trip, phase)
            }
        }
    }

    /// 整趟，或正在看的那一天
    @ViewBuilder
    private func planBlock(_ trip: Trip, _ shown: Int) -> some View {
        if showAll {
            // 剛排好那張卡只放在整趟這一格（規格 TripAll）。卡和下面一天一列的白卡是同一組，隔 s3。
            // 沒資料的城市從空白開始，沒有剛排好的那一版；卡自己會看是不是出發前、這一版動過沒
            VStack(alignment: .leading, spacing: T.Space.s3) {
                // AI 排的那一版最上面有自己的幾塊（WholeNotesBlock），不放這張；還沒有站的也不放
                if trip.hasPack && trip.planNotes == nil && !allItems(trip).isEmpty {  // city-ok: 剛排好那張卡只有手機排的才有
                    PlannedCard(trip: trip)
                }
                TripAllDays(trip: trip, today: today) { (d: Int) in
                    // 天數那一排看得到就停在原位；整趟很長、捲下去才點的，捲回來才看得到那一天
                    pickDay(d, jump: !tabsSeen)
                }
            }
            .transition(.opacity)
        } else {
            dayBlock(trip, shown)
                .id(dayKey(shown))
                .transition(.opacity)
        }
    }

    /// 調整這天按了「整趟換一版」，半頁已經收完（Sheets 的 dismissed）：清單翻的那一下看得到，確認那張也開得出來
    private func shuffleAfterSheet() {
        let plan: WholeReplan = wholeReplan(store.s, shuffled: true)
        if plan.gone.isEmpty {
            shuffle(plan)
        } else {
            asking = plan
        }
    }

    /// 會換掉的站看過了、按了確定：換上列的那一份。等的時候行程變了就不換
    private func confirmed() {
        guard let plan = going else { return }
        going = nil
        if !wholeReplanStill(store.s, plan) {
            store.say(REPLAN_STALE)
        } else if plan.shuffled {
            shuffle(plan)
        } else {
            putReplan(plan)
        }
    }

    /// 照新的設定重排的那一份換上去，一步可以復原
    private func putReplan(_ plan: WholeReplan) {
        store.act(undoable: true) { (d: inout AppState) -> String? in
            putWholeReplan(&d, plan)
            return plan.said
        }
    }

    /// 同樣的條件整趟再排一版（原本是剛排好那張卡上的「換一版」）。可以復原。
    /// 換到了，正在看的那一天翻一下、震一次；排不出別的版本就不翻也不震，提示條會講。
    /// 在看整趟、開著「減少動態效果」就不翻，直接換
    private func shuffle(_ plan: WholeReplan) {
        guard let now = store.s.trip else { return }
        let day: Int? = (showAll || reduceMotion) ? nil : shownDay(now)
        let done: Bool = flip.run(now, store.marks, day: day) { () -> Bool in
            if plan.made.trip == now {
                // 排不出別的版本、有去過的站：只講原因，不留復原
                store.mutate { (d: inout AppState) -> Void in
                    putWholeReplan(&d, plan)
                }
                if let said = plan.said { store.say(said) }
                return false
            }
            store.act(undoable: true, marking: .shuffle) { (d: inout AppState) -> String? in
                putWholeReplan(&d, plan)
                return plan.said
            }
            return true
        }
        if done {
            Haptic.select()
        }
    }

    /// 點了某一天（天數分頁、整趟的小卡、清單最後的「下一天」）：換成那一天。
    /// jump 是要不要把天數那一排捲到頂。點天數的不捲：手指還停在那一排，它一動第二下就點到別的東西
    private func pickDay(_ d: Int, jump: Bool) {
        Haptic.select()
        withAnimation(Motion.transition) {
            showAll = false
            nav.tripDay = d
        }
        if jump {
            jumpToPin()
        }
    }

    /// 點了「整趟」。天數那一排停在原位，同 pickDay
    private func pickAll() {
        Haptic.select()
        withAnimation(Motion.transition) {
            showAll = true
        }
    }

    /// 把天數那一排捲到頂。Screen 看到 scrollTarget 變了才捲，所以捲完要清回 nil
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
            DomyText(sentenceGlued(line), .footnote, tone: .secondary, align: .center)
                .accessibilityLabel(line)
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
        let canNear: Bool = canEditDay(d) && d != today
        // 換一版剛按下去、清單還沒翻過去的那一下，這裡還是上一版
        let seen: Trip = flip.shown(trip, d)
        // 這天現在一樣都調整不了（已經回來、過去的天、整天在路上又沒別的可以動）就不放那顆
        let canAdjust: Bool = !dayAdjust(store.s, store.phase, d, canRedo: store.wholeCanRedo).isEmpty
        // 別的城市空白的那天沒有路線可看，不放「地圖」。已經回來、過去的天照樣看得到那天的路線
        let canMap: Bool = trip.hasPack || !dayStops(trip, d).isEmpty  // city-ok: 首爾沒有站也看得到住的那一帶
        return VStack(alignment: .leading, spacing: T.Space.s3) {
            if canMap || canAdjust {
                // 放得下就一行：標題在左，「地圖」「調整這天」在右。字級大、日期長到放不下，按鈕換到標題下面
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: T.Space.s3) {
                        TripDayHead(trip: trip, day: d, today: today)
                            .fillLeading()
                        headButtons(d, map: canMap, adjust: canAdjust)
                    }
                    // 按鈕自己上面還有 s1 的空，加起來跟標題隔 8
                    VStack(alignment: .leading, spacing: T.Space.s1) {
                        TripDayHead(trip: trip, day: d, today: today)
                        headButtons(d, map: canMap, adjust: canAdjust)
                    }
                }
            } else {
                TripDayHead(trip: trip, day: d, today: today)
            }
            FestivalLine(day: d)
            if let full = dayFullLine(seen, d, store.phase, store.s.settings) {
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
                    pickDay(d + 1, jump: true)
                }
            }
        }
    }

    /// 這天標題列右邊那一排：「地圖」「調整這天」（規格 Trip）。兩顆隔 s2，哪一顆現在用不到就不放
    private func headButtons(_ d: Int, map: Bool, adjust: Bool) -> some View {
        return HStack(spacing: T.Space.s2) {
            if map {
                mapButton(d)
            }
            if adjust {
                adjustButton(d)
            }
        }
    }

    /// 「地圖」：開這一天的路線（Sheets/MapSheet.swift）。原本嵌在頁面最上面的小地圖收成這一顆（介面重新規劃片 5），
    /// 這天的第一站才排得進螢幕上半。照字的完整寬度定住不給壓，放不下由外面的 ViewThatFits 換到標題下面
    private func mapButton(_ d: Int) -> some View {
        return DomyButton("地圖", variant: .secondary, size: .compact, label: "第 \(d) 天的地圖，看這天的路線") {
            sheets.open(.map(day: d))
        }
        .fixedSize()
        .accessibilityIdentifier("day-map-\(d)")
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

    /// 標題下面一行（規格 Trip、TripAll 的副標）：這趟哪幾天，首爾再接住哪一帶，「1/8（五）到 1/12（二）・住明洞一帶」；
    /// 回來後接「已經回來」。天數切換只寫第幾天，這趟的日期要在這裡看得到（介面重新規劃片 5）。
    /// 還有幾天出發在今日和準備；今天是第幾天看天數切換寫「今天」的那一格。住宿名字、這趟的調整在這趟的設定
    private func subtitle(_ trip: Trip, _ phase: Phase) -> String {
        let last: String = addDays(trip.start, max(trip.days, 1) - 1)
        let dates: String = trip.days > 1 ? "\(fmtDay(trip.start))到 \(fmtDay(last))" : fmtDay(trip.start)
        if phase == Phase.done {
            return "\(dates)・已經回來"
        }
        // 住哪一帶只有首爾有
        guard trip.hasPack else { return dates }  // city-ok: 住哪一帶只有首爾有分區
        let hotel: HotelPt = HOTEL[need: baseOf(trip, store.s.settings)]
        // 還沒決定住哪的，路程先照平常的我那一帶算，不能講成已經住那裡（跟開一趟那句同一個講法）
        return "\(dates)・\(trip.base == nil ? "先當作住" : "住")\(hotel.n)一帶"
    }

    /// 標題下面只留日期那一行，點了直接開「日期和天數」（跟這趟的設定那一列同一張）。行李箱那一頁、須知、代購在準備分頁
    @ViewBuilder
    private func header(_ trip: Trip, _ phase: Phase) -> some View {
        // 日期、住哪一帶各黏成一段，大字換行時不從中間斷。念的照原字
        Button {
            sheets.open(.settings(part: .dates))
        } label: {
            HStack(spacing: T.Space.s2) {
                DomyText(nameGlued(subtitle(trip, phase)), .subheadline, tone: .strong)
                Chevron(color: C.strong)
            }
            .frame(minHeight: T.Size.touch)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("\(subtitle(trip, phase))，改日期和天數")
        .accessibilityIdentifier("trip-dates")
        // 點擊範圍 44 高，上下縮回去，字的位置跟原本一樣。輔助大字的字本身就高，不縮
        .padding(.vertical, typeSize.isAccessibilitySize ? 0 : -T.Space.s3)
        .padding(.top, -T.Space.s4)
        .id("trip-top")
    }

    /// 要先訂、還沒在「行李箱」標訂好的有幾站。旅途中不算已經過去的那幾天（用這趟的今天，假裝現在是第幾天時也對）。
    /// 剛排好那張卡還在的時候回 0：那張卡裡自己有一行要先訂，不另外放一條。
    /// 那張卡片 5 起只放在整趟那一格；這一版還沒動過的這段時間，看一天時也不放這一條，那天的站自己有「要先訂」的小標
    private func unbookedCount(_ trip: Trip, _ phase: Phase) -> Int {
        var from: String? = nil
        switch phase {
        case .plan:
            if trip.hasPack && trip.planNotes == nil && PlannedSeen.fresh(trip) { return 0 }  // city-ok: 剛排好那張卡只有手機排的才有
        case .trip(let d):
            from = addDays(trip.start, d - 1)
        case .done:
            return 0
        }
        return unbookedOf(trip, store.s.checks, today: from).count
    }

    /// 天數切換下面那一條：要先訂、還沒標訂好的有幾站。整趟和單天都在同一個位置。
    /// 點了跳到準備分頁的行李箱那一頁，跟剛排好那張卡的「去看」、今日的「去行李箱」同一個去處（片 1 起那一頁住在準備）
    @ViewBuilder
    private func unbookedRow(_ trip: Trip, _ phase: Phase) -> some View {
        let unbooked: Int = unbookedCount(trip, phase)
        if unbooked > 0 {
            TripNoteRow("\(unbooked) 站要先訂，還沒標訂好") {
                nav.showPrep(.check)
            }
            .accessibilityIdentifier("trip-unbooked")
        }
    }

    /// 天數切換上面的幾條：過了期限要再查的事（各一列能點的，點了到行李箱那一頁），再來是平常的我改過了。整趟和單天都一樣
    @ViewBuilder
    private func banners(_ trip: Trip, _ phase: Phase) -> some View {
        let late: [String] = phase == Phase.done || !trip.hasPack ? [] : lateCheckLines(trip.start, store.s.checks)  // city-ok: 要再查一次期限的那幾條是韓國的
        if !late.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                ForEach(late, id: \.self) { (line: String) in
                    TripNoteRow(line, warn: true) {
                        nav.showPrep(.check)
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("trip-notes")
        }
        // 還是空的、已經回來的沒有東西可以重排，不提
        let dirty: Bool = store.s.settingsDirty && phase != Phase.done && !allItems(trip).isEmpty
        if dirty && tripVisited(trip) {
            // 有去過的站不整趟重排，跟行程設定一樣擋
            Banner(
                "「平常的我」改過了。這趟有去過的站，不整趟重排；想改哪一天，到「問 AI 旅程」說。",
                actionTitle: "知道了"
            ) {
                clearDirty()
            }
        } else if dirty && !store.wholeOn && !trip.hasPack {  // city-ok: 沒接 AI 又沒資料才講原因，接了 AI 每個城市都能重排
            // 手機沒有這個城市的資料，沒接 AI 就重排不了，不放一顆按了沒用的
            Banner("「平常的我」改過了，這趟還是照舊的排。現在沒接 AI，沒辦法照新的重排。", actionTitle: "知道了") {
                clearDirty()
            }
        } else if dirty {
            Banner("「平常的我」改過了，這趟還是照舊的排。", actionTitle: "照新的設定重排") {
                replan()
            }
        }
    }

    /// 「平常的我改過了」看到了，不重排
    private func clearDirty() {
        store.mutate { (d: inout AppState) -> Void in
            d.settingsDirty = false
        }
    }

    /// 請 AI 排整趟的那幾塊，放在天數切換上面（Components/WholePlanViews.swift）：
    /// 這趟還是空的、叫得到 AI 是「幫我排」那張；AI 排好的是「這趟要先知道的事」「排不進去的」（平常收著）和地圖查到哪。
    /// 有站、叫得到 AI 就有「請 AI 重排」，誰排的都一樣；叫不到 AI 兩樣都不會出現
    @ViewBuilder
    private func wholeBlock(_ trip: Trip, _ phase: Phase) -> some View {
        if store.wholeCanStart {
            WholeStartCard()
        } else if phase != Phase.done {
            WholeNotesBlock(trip: trip)
        }
    }

    /// 有去過的站就不重排，只講原因，不多一步復原。
    /// 叫得到 AI 的時候改成請 AI 重排：鎖住的、去過的、訂好的它不動（AppStore+WholePlan.swift）
    private func replan() {
        guard let trip = store.s.trip else { return }
        if store.wholeOn {
            store.wholeRedoFromBar()
            return
        }
        if tripVisited(trip) {
            store.say(NO_REGEN_VISITED)
            return
        }
        let plan: WholeReplan = wholeReplan(store.s, shuffled: false)
        if plan.gone.isEmpty {
            putReplan(plan)
        } else {
            asking = plan
        }
    }
}
