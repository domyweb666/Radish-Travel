// 改這一站（介面重新規劃片 2，.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 StopMenu）：半頁。
// 從這趟一站的列右邊的「⋯」、長按那一列打開：sheets.open(.stopMenu(id:))。片 7 的一站頁右上角、片 8 的下一站卡也開這一張。
// 白卡四列：換一個、移到別天或別的時段、要先訂或訂好了（每一站都能標，2026-12-29）、鎖住的開關；下面另一張卡「這站不去」。
// 每一列叫的都是原本就有的東西，動作照舊走 store.act(undoable: true)：
// 換一個 → StopSwapSheet（包 StopSwapPane，這一帶沒有牌時是 StopSwapElsePane）、移動 → MoveSheet、鎖住 → StopLockRow、不去 → StopDropSheet（包 StopDropPane）。
// 訂好的站可以記自己訂的時間（BookTimeSheet）：自己打的、選填，只拿來顯示，不拿去排順序，也不算趕不趕得上。
// 換一個每個城市都有，請 AI 找三個（StopSwapAskPane）。叫不到 AI：有資料包的（首爾）退回三張牌，別的城市講原因、附自己加一站。
// 2026-12-30：多一列「別天也去」，同一站一次放到好幾天（StopCopySheet，疊在這一張上面開）。只有一天的行程不放。
import SwiftUI

/// 半頁裡按下去就把這一站拿掉、換掉的那一下：這趟裡已經找不到它了，照按之前的樣子畫到半頁收完，
/// 才不會在收起來的半秒閃成「這一站不在這趟裡了」
private struct StopFreeze {
    let trip: Trip
    let found: Found
}

/// 這一站剛被拿掉或換掉了（例：用講的改掉了、按了復原）
private struct StopSheetGone: View {
    @Environment(Sheets.self) private var sheets
    let title: String

    var body: some View {
        SheetScaffold(title, onClose: { sheets.close() }) {
            DomyText("這一站不在這趟裡了，可能剛被拿掉或換掉。", .body, tone: .secondary)
        }
    }
}

/// 改這一站半頁每一列左邊的小圖示，鎖住那一列（StopLockRow）也用。
/// 那一格的寬跟著字級一起放大：定死的話，大字時圖示會凸到卡片左邊、貼到標題（2026-12-24）
struct MenuRowIcon: View {
    let icon: String
    @ScaledMetric(relativeTo: .body) private var width: CGFloat = T.Space.s6

    init(_ icon: String) {
        self.icon = icon
    }

    var body: some View {
        Image(systemName: icon)
            .font(T.TypeScale.body.font)
            .foregroundStyle(C.textPrimary)
            .frame(width: width)
            .accessibilityHidden(true)
    }
}

/// 改這一站半頁的一列：左邊小圖示、標題、下面一行灰字，右邊是往右的箭頭或幾個字。放在 DomySection 裡。
/// 調整這天半頁（DaySheet.swift、ReplanDayRow、RainRow）的列也用這一個，兩張半頁長得一樣
struct StopMenuRow: View {
    /// SF Symbol 的名字。沒給就不畫
    var icon: String? = nil
    let title: String
    var note: String? = nil
    /// 右邊那幾個字（例：改時間）。沒給是往右的箭頭
    var side: String? = nil
    var destructive: Bool = false
    let onTap: () -> Void

    private var spoken: String {
        var out: [String] = [title]
        if let note { out.append(note) }
        if let side { out.append(side) }
        return out.joined(separator: "，")
    }

    var body: some View {
        Button(action: steady(onTap)) {
            HStack(spacing: T.Space.s3) {
                if let icon {
                    MenuRowIcon(icon)
                }
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(
                        title, .body, tone: destructive ? .destructive : .primary,
                        weight: destructive ? .semibold : nil)
                    if let note {
                        DomyText(sentenceGlued(note), .footnote, tone: .secondary)
                    }
                }
                .fillLeading()
                if let side {
                    DomyText(side, .subheadline, tone: .strong, weight: .semibold, lines: 1)
                        .fixedSize()
                } else if !destructive {
                    Chevron()
                }
            }
            .padding(.vertical, T.Space.s2)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - 改這一站

struct StopMenuSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 按了「這站不去」直接拿掉的那一下
    @State private var freeze: StopFreeze? = nil
    /// 「別天也去」那一張開著
    @State private var copying: Bool = false
    private let id: String

    init(id: String) {
        self.id = id
    }

    private var live: StopFreeze? {
        if let freeze { return freeze }
        guard let trip = store.s.trip, let found = findItem(trip, id) else { return nil }
        return StopFreeze(trip: trip, found: found)
    }

    /// 輔助使用的大字：一開就是整張高，五列才看得完
    private var detents: Set<PresentationDetent> {
        if typeSize.isAccessibilitySize { return [.large] }
        return [.fraction(0.76), .large]  // domy-ignore: 規格的半頁約 500 高，多一句說明、多一列「別天也去」再加高，五列加「這站不去」要不用捲就看完
    }

    var body: some View {
        Group {
            if let live {
                page(live.trip, live.found)
            } else {
                StopSheetGone(title: "改這一站")
            }
        }
        .sheetHeights(detents)
        .sheet(isPresented: $copying) {
            StopCopySheet(id: id) { (done: Bool) -> Void in
                copying = false
                // 放好了：兩張一起收，回到行程看提示條
                if done { sheets.close() }
            }
            .environment(store)
            .environment(sheets)
            .tint(C.accent)
        }
    }

    /// 「第 3 天・1/10（日）晚上」
    private func whenLine(_ trip: Trip, _ slot: Slot) -> String {
        return "第 \(slot.day) 天・\(tripDayLabel(trip, slot.day))\(PART[need: slot.part])"
    }

    /// 鎖住有什麼用，寫給還沒重排過的人。標訂好的站那一列自己寫了會自動鎖住，這裡不再講
    private func lockHint(_ it: Stop) -> String? {
        if stopBooked(it, store.s.checks) { return nil }
        return "鎖住之後，按「調整這天」裡的「重排這一天」，這站不會動。"
    }

    private func page(_ trip: Trip, _ found: Found) -> some View {
        let it: Stop = found.it
        // 去過的站、已經回來的這趟不重排也不移，只講原因
        let canEdit: Bool = it.status == .kept && store.phase != Phase.done
        return SheetScaffold(it.n, onClose: { sheets.close() }) {
            DomyText(whenLine(trip, found.s), .subheadline, tone: .secondary)
                // 接在站名下面。不能往上縮：這是捲動區第一塊，負的留白會被捲動區的上緣切掉
                .accessibilityIdentifier("stop-menu-when")
            if canEdit {
                DomySection(footer: lockHint(it)) {
                    if swapAskable(trip, it) {
                        StopMenuRow(
                            icon: "arrow.triangle.2.circlepath", title: "換一個", note: swapNote(trip, it)
                        ) {
                            sheets.open(.stopSwap(id: id))
                        }
                        .accessibilityIdentifier("stop-menu-swap")
                    }
                    StopMenuRow(icon: "calendar", title: "移到別天或別的時段") {
                        sheets.open(.move(id: id))
                    }
                    .accessibilityIdentifier("stop-menu-move")
                    if trip.days > 1 {
                        StopMenuRow(icon: "plus.square.on.square", title: "別天也去", note: "同一站放到好幾天，一次點完") {
                            copying = true
                        }
                        .accessibilityIdentifier("stop-menu-copy")
                    }
                    bookRow(it)
                    StopLockRow(it: it, inCard: true, identifier: "stop-menu-lock")
                }
                DomySection {
                    StopMenuRow(title: "這站不去", note: dropNote(it), destructive: true) {
                        drop(trip, found)
                    }
                    .accessibilityIdentifier("stop-menu-drop")
                }
                // 規格兩張卡之間隔 24：外框每塊隔 16，這裡補 8
                .padding(.top, T.Space.s2)
            } else {
                DomyText("去過的站、已經回來的這趟，這裡沒有可以改的。", .body, tone: .secondary)
            }
        }
    }

    /// 這站不去下面那一行灰字。有「以後不排」可以選的，按了會再問一次（drop），選了就不會放進下次再來
    private func dropNote(_ it: Stop) -> String {
        if learnChoices(it, store.s.settings).isEmpty { return "會放進下次再來，可以復原" }
        return "下一步選只是這次，還是以後都不排，可以復原"
    }

    /// 換一個下面那一行灰字。首爾叫不到 AI 時打開是牌，照牌的寫；沒有記在哪一帶的不寫
    private func swapNote(_ trip: Trip, _ it: Stop) -> String? {
        if trip.hasPack && store.askOff(trip) != nil { return it.a == nil ? nil : "挑一張這一帶或隔壁的" }  // city-ok: 只換那一行字，換一個每個城市都有
        // 這支手機問不到、或 AI 答不了這一趟：不叫人去請 AI。沒網路和句數用完是一時的，照寫
        if let off = store.askOff(trip), off == .noAI || off == .notServed { return "現在問不到 AI，可以自己加" }
        return "請 AI 找三個附近的"
    }

    /// 不用先訂的站：按了自己標成要先訂，進行李箱「要先訂」那一塊，這一列接著變成下面那種。
    /// 要先訂的站，還沒標訂好：按了標成訂好了（跟行李箱那一頁的圓圈同一步，提示條上能復原）。
    /// 標了：下面寫自己記的時間，按了改時間。時間是使用者自己打的，畫面不寫成 app 確認過
    @ViewBuilder
    private func bookRow(_ it: Stop) -> some View {
        if !needsBook(it) {
            StopMenuRow(icon: "ticket", title: "這站要先訂", note: "會列進行李箱，訂好了再打勾", side: "標起來") {
                setNeed(true)
            }
            .accessibilityIdentifier("stop-menu-need")
        } else if stopBooked(it, store.s.checks) {
            let at: String? = bookedAt(it, store.s.checks)
            StopMenuRow(
                icon: "ticket", title: "訂好了", note: at ?? "可以記自己訂的時間",
                side: at == nil ? "填時間" : "改時間"
            ) {
                sheets.open(.bookTime(id: it.id))
            }
            .accessibilityIdentifier("stop-menu-book")
        } else {
            StopMenuRow(icon: "ticket", title: "要先訂", note: "還沒標訂好", side: "標訂好了") {
                store.markBooked(it.id, it.n)
            }
            .accessibilityIdentifier("stop-menu-book")
            if canUnneed(it) {
                StopMenuRow(icon: "ticket", title: "不用先訂", note: "從行李箱拿掉", side: "拿掉") {
                    setNeed(false)
                }
                .accessibilityIdentifier("stop-menu-unneed")
            }
        }
    }

    /// 自己標要先訂，或拿掉自己標的。能復原
    private func setNeed(_ on: Bool) {
        Haptic.select()
        let stopId: String = id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return setStopNeed(&d, stopId, on)
        }
    }

    /// 「這站不去」：有「以後不排」可以選就開那張半頁問；自己加的、AI 加的沒得選，直接放到下次再來，提示條上有復原
    private func drop(_ trip: Trip, _ found: Found) {
        if !learnChoices(found.it, store.s.settings).isEmpty {
            sheets.open(.stopDrop(id: id))
            return
        }
        Haptic.impact(.light)
        freeze = StopFreeze(trip: trip, found: found)
        let stopId: String = id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return dropStop(&d, stopId, nil)
        }
        sheets.close()
    }
}

// MARK: - 換一個

/// 換一個（半頁）。每個城市都是 StopSwapAskPane（請 AI 找三個）。
/// 有資料包的（首爾）叫不到 AI，或按了「用手機排」，換成 StopSwapPane 的三張牌：選一張、按「換成這張」才會叫到下面的 swap。
/// 這一帶和隔壁一張都發不出來的，改放 StopSwapElsePane：講為什麼沒有，下面一顆「看別帶的」。
/// AI 沒回好的不自動換成牌，免得以為那是 AI 找的
/// 外面一律用 sheets.open(.stopSwap(id:)) 打開
struct StopSwapSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    /// 挑了一個換上去的那一下
    @State private var freeze: StopFreeze? = nil
    /// 按了「用手機排」，或打開的時候就沒網路：這張半頁開著的期間都發牌，網路回來也不會挑到一半被換掉
    @State private var phone: Bool = false
    private let id: String

    init(id: String) {
        self.id = id
    }

    private var live: StopFreeze? {
        if let freeze { return freeze }
        guard let trip = store.s.trip, let found = findItem(trip, id) else { return nil }
        return StopFreeze(trip: trip, found: found)
    }

    /// 現在要不要發牌
    private func byPhone(_ trip: Trip) -> Bool {
        if !trip.hasPack { return false }  // city-ok: 發牌要有資料包，別的城市留在請 AI 那張
        if phone { return true }
        if store.askOff(trip) == nil { return false }
        let run: AskRun = store.askRun(store.swapKey(id))
        // 之前找到的還在就留著看；剛剛沒回好的先講清楚，由他自己按「用手機排」
        if !run.ideas.isEmpty || run.taking != nil { return false }
        switch run.stage {
        case .waiting, .failed: return false
        case .idle, .consent, .empty, .changed: return true
        }
    }

    /// 打開的時候就叫不到 AI。句數用完的不記住：買了通行證要換回請 AI 找
    private func opened(_ trip: Trip) {
        guard trip.hasPack, let off = store.askOff(trip), off != AskOff.quota else { return }  // city-ok: 同上，叫不到 AI 時只有首爾能發牌
        let run: AskRun = store.askRun(store.swapKey(id))
        if case .waiting = run.stage { return }
        if run.ideas.isEmpty { phone = true }
    }

    var body: some View {
        if let live {
            page(live)
                .onAppear { opened(live.trip) }
        } else {
            StopSheetGone(title: "換一個")
        }
    }

    private func page(_ live: StopFreeze) -> some View {
        Group {
            if !byPhone(live.trip) {
                StopSwapAskPane(
                    it: live.found.it, trip: live.trip,
                    onHold: { (on: Bool) -> Void in freeze = on ? live : nil },
                    onDone: { () -> Void in
                        // 查地圖的時候半頁可能已經關掉、開了別張，只收自己這一張
                        if sheets.req == SheetReq.stopSwap(id: id) { sheets.close() }
                    },
                    onPhone: live.trip.hasPack ? { () -> Void in phone = true } : nil,  // city-ok: 多一顆用手機排，請 AI 找每個城市都有
                    onOwn: live.trip.hasPack  // city-ok: 沒有牌可以發的才附自己加一站
                        ? nil
                        : { () -> Void in
                            sheets.open(.add(day: live.found.s.day, part: live.found.s.part))
                        },
                    onClose: { sheets.close() })
            } else if noneNear(live) {
                StopSwapElsePane(
                    it: live.found.it, trip: live.trip,
                    onPick: { (place: Place) -> Void in swap(live, place) },
                    onClose: { sheets.close() })
            } else {
                StopSwapPane(
                    it: live.found.it, trip: live.trip,
                    onPick: { (place: Place) -> Void in swap(live, place) },
                    onOwn: { () -> Void in
                        sheets.open(.add(day: live.found.s.day, part: live.found.s.part))
                    },
                    onClose: { sheets.close() })
            }
        }
    }

    /// 這一帶和隔壁沒有可以換的。換過三輪的不算：那是不能再換了，照舊由 StopSwapPane 講
    private func noneNear(_ at: StopFreeze) -> Bool {
        let it: Stop = at.found.it
        return it.swaps < 3 && alternativesAll(at.trip, store.s.settings, it).isEmpty
    }

    /// 換成選中的那一張。換完這一站的代號會變。能復原（提示條和這趟標題旁的「復原」）
    private func swap(_ at: StopFreeze, _ p: Place) {
        freeze = at
        let stopId: String = id
        let name: String = at.found.it.n
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let old: Stop? = findItem(trip, stopId)?.it
            let err: String? = replaceWith(&trip, stopId, p)
            d.trip = trip
            if err == nil, let old { returnSwapped(&d, old) }
            return err ?? "「\(name)」換成「\(p.n)」了。"
        }
        sheets.close()
    }
}

/// 這一帶沒有可以換的：照實講原因，按「看別帶的」才發別的區的牌（2026-12-25 多米定）。別帶也沒有就只講，不放按鈕。
/// 牌、按鈕和識別碼跟 StopSwapPane 同一套；每張都寫離上一站多久，不藏遠近
private struct StopSwapElsePane: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 按過「看別帶的」了
    @State private var opened: Bool = false
    /// 前面已經發過幾張
    @State private var dealt: Int = 0
    /// 自己點的那一張。還沒點、或不在這一手裡，選中的就是這一手第一張
    @State private var picked: String? = nil
    let it: Stop
    let trip: Trip
    let onPick: (Place) -> Void
    let onClose: () -> Void

    init(it: Stop, trip: Trip, onPick: @escaping (Place) -> Void, onClose: @escaping () -> Void) {
        self.it = it
        self.trip = trip
        self.onPick = onPick
        self.onClose = onClose
    }

    private var detents: Set<PresentationDetent> {
        if typeSize.isAccessibilitySize { return [.large] }
        return [.fraction(SWAP_SHEET_FRACTION), .large]
    }

    var body: some View {
        let all: [Place] = alternativesElsewhere(trip, store.s.settings, it)
        // 發過頭了（候選在半頁開著的時候變少）就從頭發，不留一手空的
        let skip: Int = dealt < all.count ? dealt : 0
        let hand: [Place] = Array(all.dropFirst(skip).prefix(SWAP_HAND))
        let chosen: Place? = hand.first(where: { (p: Place) -> Bool in p.id == picked }) ?? hand.first
        SheetScaffold("換掉\(it.n)", scroll: !opened || chosen == nil, onClose: onClose) {
            if opened, let chosen {
                SwapHandLayout {
                    DomyText(whenLine, .subheadline, tone: .secondary)
                        .accessibilityIdentifier("stop-swap-when")
                    SwapPhoneLine()
                    PlaceCardHand(hand, selected: chosen.id, idPrefix: "stop-swap") { (p: Place) -> Void in
                        Haptic.select()
                        picked = p.id
                    }
                    infoCard(chosen)
                } actions: {
                    DomyButton("換成這張", fullWidth: true) {
                        onPick(chosen)
                    }
                    .accessibilityIdentifier("stop-swap-confirm")
                    moreControl(total: all.count, skip: skip, shown: hand.count)
                    DomyText(undoLine, .footnote, tone: .secondary, align: .center)
                        .frame(maxWidth: .infinity)
                }
            } else {
                Card {
                    DomyText(swapNoneText(trip, store.s.settings, it))
                }
                .accessibilityIdentifier("stop-swap-none")
                SwapPhoneLine(cards: false)
                if !all.isEmpty {
                    DomyButton("看別帶的", fullWidth: true) {
                        withAnimation(Motion.change) {
                            opened = true
                        }
                    }
                    .accessibilityIdentifier("stop-swap-else")
                }
            }
        }
        .sheetHeights(detents)
    }

    /// 標題下面那一行：先講這幾張不在這一帶
    private var whenLine: String {
        let how: String = "這幾張不在這一帶，也不在隔壁"
        guard let at = findItem(trip, it.id)?.s else { return how }
        return "第 \(at.day) 天\(PART[need: at.part])・\(how)"
    }

    private var undoLine: String {
        return it.swaps == 2 ? "換了可以復原。一站最多換三輪，這是最後一輪。" : "換了可以復原"
    }

    /// 後面還有牌就再發一手；沒有了照實講，發過不只一手的給一顆從頭再看
    @ViewBuilder
    private func moreControl(total: Int, skip: Int, shown: Int) -> some View {
        let left: Int = total - skip - shown
        if left > 0 {
            DomyButton("都不要，再發\(cardCount(min(left, SWAP_HAND)))張", variant: .plain, fullWidth: true) {
                deal(skip + shown)
            }
            .accessibilityIdentifier("stop-swap-more")
        } else {
            DomyText(
                skip > 0 ? "\(total) 張都發完了，沒有別的了。" : "可以換的就這 \(total) 張，沒有別的了。",
                .subheadline, tone: .secondary, align: .center
            )
            .frame(maxWidth: .infinity)
            .padding(.vertical, T.Space.s2)
            .accessibilityIdentifier("stop-swap-end")
            if skip > 0 {
                DomyButton("從第一張再看一次", variant: .plain, fullWidth: true) {
                    deal(0)
                }
                .accessibilityIdentifier("stop-swap-again")
            }
        }
    }

    private func deal(_ from: Int) {
        withAnimation(Motion.change) {
            dealt = from
            picked = nil
        }
    }

    /// 選中那張牌的說明：全名、要先訂和花費、離上一站多久、在哪一帶和停留多久
    private func infoCard(_ p: Place) -> some View {
        return Card {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(nameGlued(p.n), .headline)
                    .accessibilityLabel(p.n)
                if let cost = swapCostLine(p) {
                    DomyText(sentenceGlued(cost), .subheadline, tone: .strong)
                        .accessibilityLabel(cost)
                }
                if let way = swapFromPrev(trip, store.s.settings, it.id, p) {
                    DomyText(legGlued(way), .subheadline)
                        .accessibilityLabel(way)
                }
                DomyText(sentenceGlued(detail(p)), .subheadline, tone: .secondary)
                    .accessibilityLabel(detail(p))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stop-swap-info")
    }

    /// 在哪一帶、建議停留。要先訂和花費在 swapCostLine
    private func detail(_ p: Place) -> String {
        return "在\(AREA[need: p.a])，建議停留\(suggestedStay(p))（估）。"
    }
}

// MARK: - 這站不去

/// 這站不去（半頁）：問只這次還是以後不排，裡面是 StopDropPane。用 sheets.open(.stopDrop(id:)) 打開
struct StopDropSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    /// 選了之後拿掉的那一下
    @State private var freeze: StopFreeze? = nil
    private let id: String

    init(id: String) {
        self.id = id
    }

    private var live: StopFreeze? {
        if let freeze { return freeze }
        guard let trip = store.s.trip, let found = findItem(trip, id) else { return nil }
        return StopFreeze(trip: trip, found: found)
    }

    var body: some View {
        if let live {
            StopDropPane(
                it: live.found.it, choices: learnChoices(live.found.it, store.s.settings),
                onPick: { (choice: LearnChoice?) -> Void in drop(live, choice) },
                onClose: { sheets.close() })
        } else {
            StopSheetGone(title: "這站不去")
        }
    }

    /// choice 有給的話，順便記成「以後都不排」；兩件事算同一步，可以一起復原（RadishCore/StopFix.swift 的 dropStop）
    private func drop(_ at: StopFreeze, _ choice: LearnChoice?) {
        Haptic.impact(.light)
        freeze = at
        let stopId: String = id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return dropStop(&d, stopId, choice)
        }
        sheets.close()
    }
}

// MARK: - 訂的時間

/// 訂好的站記自己訂的時間。只有標訂好了的站能填，選填，自己選的。
/// 只拿來顯示（這趟的列、改這一站），不拿去排順序，也不算趕不趕得上。用 sheets.open(.bookTime(id:)) 打開。
/// 2026-12-25：原本要自己打「18:30」，打錯會回看不懂；改成系統的時間滾輪，選不出錯的時間。
/// 存的字還是 parseBookAt 認好的那一種（「18:30」「9:05」），舊資料照讀
struct BookTimeSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    /// 滾輪停在哪。只看幾點幾分，日期是固定的一天
    @State private var picked: Date = BookTimeSheet.wheelDate(BookTimeSheet.noonMinutes)
    /// 原本記的時間放進滾輪了沒。只放一次，之後轉的不蓋掉
    @State private var loaded: Bool = false
    private let id: String

    /// 沒記過時間的站，滾輪先停在中午
    private static let noonMinutes: Int = 12 * 60

    init(id: String) {
        self.id = id
    }

    /// 那天第幾分鐘 → 滾輪用的時間。日期固定在沒有日光節約的一天，每個幾點幾分都存在
    private static func wheelDate(_ minutes: Int) -> Date {
        var bits: DateComponents = DateComponents()
        bits.year = 2001
        bits.month = 1
        bits.day = 1
        bits.hour = minutes / 60
        bits.minute = minutes % 60
        return Calendar.current.date(from: bits) ?? Date()
    }

    /// 滾輪停的時間 → 存的字（「18:30」）。走 parseBookAt，跟以前自己打的存成同一種
    private static func wheelClock(_ date: Date) -> String? {
        let bits: DateComponents = Calendar.current.dateComponents([.hour, .minute], from: date)
        guard let hour = bits.hour, let minute = bits.minute else { return nil }
        return parseBookAt(bookClock(hour * 60 + minute))
    }

    var body: some View {
        Group {
            if let trip = store.s.trip, let found = findItem(trip, id) {
                page(found.it)
            } else {
                StopSheetGone(title: "訂的時間")
            }
        }
        .onAppear {
            load()
        }
        // 滾輪加下面三顆按鈕，半高放不下；在滾輪上捲又會變成轉滾輪，所以直接開整頁
        .presentationDetents([.large])
    }

    private func load() {
        if loaded { return }
        loaded = true
        guard let trip = store.s.trip, let it = findItem(trip, id)?.it else { return }
        guard let at = bookedAt(it, store.s.checks), let minutes = bookMinutes(at) else { return }
        picked = BookTimeSheet.wheelDate(minutes)
    }

    @ViewBuilder
    private func page(_ it: Stop) -> some View {
        if stopBooked(it, store.s.checks) {
            SheetScaffold("訂的時間", onClose: { sheets.close() }) {
                let ask: String = "「\(it.n)」訂的是幾點？這是你自己記的時間，不會改動行程順序。"
                DomyText(sentenceGlued(ask), .body, tone: .secondary)
                    .accessibilityLabel(ask)
                // en_GB 只是要 24 小時制的兩個輪（幾點、幾分），輪上只有數字，不會出現英文
                DatePicker("幾點", selection: $picked, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "en_GB"))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .accessibilityIdentifier("book-time-wheel")
                DomyButton("存起來", fullWidth: true) {
                    save(it)
                }
                .accessibilityIdentifier("book-time-save")
                if it.bookAt != nil {
                    DomyButton("不記時間", variant: .plain, fullWidth: true) {
                        clear(it)
                    }
                    .accessibilityIdentifier("book-time-clear")
                }
                DomyButton("改回還沒標訂好", variant: .plain, fullWidth: true) {
                    store.markBooked(it.id, it.n)
                    sheets.close()
                }
                .accessibilityIdentifier("book-time-unbook")
            }
        } else {
            // 還沒標訂好的站不能填時間：先標，同一張半頁接著填
            SheetScaffold("訂的時間", onClose: { sheets.close() }) {
                DomyText("「\(it.n)」還沒標訂好。訂好了再記時間。", .body, tone: .secondary)
                if needsBook(it) {
                    DomyButton("標成訂好了", fullWidth: true) {
                        store.markBooked(it.id, it.n)
                    }
                    .accessibilityIdentifier("book-time-mark")
                }
            }
        }
    }

    /// 存起來：記下滾輪停的時間。不想記就按右上角關掉，記過的用下面「不記時間」拿掉
    private func save(_ it: Stop) {
        // 滾輪給的一定是 0 到 23 點、0 到 59 分，這裡不會是 nil；真的拿不到就不存、不關
        guard let at = BookTimeSheet.wheelClock(picked) else { return }
        // 時間沒變就不多記一步復原
        if bookedAt(it, store.s.checks) == at {
            sheets.close()
            return
        }
        let stopId: String = id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return setBookAt(&d, stopId, at)
        }
        sheets.close()
    }

    private func clear(_ it: Stop) {
        let stopId: String = id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return setBookAt(&d, stopId, nil)
        }
        sheets.close()
    }
}

/// 張數用國字
private func cardCount(_ n: Int) -> String {
    switch n {
    case 1: return "一"
    case 2: return "兩"
    case 3: return "三"
    default: return " \(n) "
    }
}
