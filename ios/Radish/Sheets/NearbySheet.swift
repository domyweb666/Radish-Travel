// 附近還有什麼（S10，線框 A12）：從這一天的下一站（或起點）算，這趟還沒排的地方照距離排，一次三個。
// 「排進來」排進這一天（store.act(undoable: true)，可以復原）：能排的時段不只一個時是選單，自己挑上午、下午、晚上
// （RadishCore/PlanEdits.swift 的 nearbyParts）；只有一個就是一顆；不能排時停用、字寫原因。「看那站」推進一站、「再看三個」、
// 「跟 AI 講條件」到問 AI 分頁。距離和怎麼去都是手機估的，規則在 Plan.swift 的 nearbyRanked、nearbyWay。
// 2026-12-26 起每個城市都有：下面一塊請 AI 找三個，按了才送（App/AppStore+NearbyAsk.swift、RadishCore/NearbyAsk.swift）。
// 有資料包的（首爾）上面照舊先列手機算的，叫不到 AI 也看得到；別的城市叫不到就講原因，附自己加一站。
// iOS 版才有，mobile/ 沒有對應的 TS（Expo 版的順路可去只有名字，見 Plan.swift 的 nearbyPool）。
// 2026-12-30（客群模擬第三輪）：看的是今天、有下一站時，每張卡多一顆「換掉〈下一站〉」（店沒開的時候不用先加再拿掉）；
// 原本那站是他自己放的就收進下次再來（RadishCore/OnTrip.swift）。今天的起點改成下一站卡那一站，時段過了還沒去的不算。
import SwiftUI
import UIKit

struct NearbySheet: View {
    let day: Int
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    /// 第幾組三個。關掉再打開從頭開始（被打斷不還原）
    @State private var page: Int = 0
    /// 挑了 AI 找的一個、正在排進去：照按之前的這趟畫到半頁收完，起點才不會突然換掉
    @State private var frozen: Trip? = nil

    init(day: Int) {
        self.day = day
    }

    var body: some View {
        let trip: Trip? = frozen ?? store.s.trip
        let key: String = store.nearbyKey(trip, day)
        let run: AskRun = store.askRun(key)
        SheetScaffold("附近還有什麼", onClose: { sheets.close() }) {
            if let trip {
                if case .consent(let dest, let moved) = run.stage {
                    AskConsentBlock(
                        key: key, dest: dest, moved: moved,
                        what: "從哪一站找附近的。自己加的站只送站名，住的地方只送大概在哪一帶", prefix: "nearby-ai"
                    ) {
                        store.nearbyAsk(day)
                    }
                } else {
                    content(trip, run, key)
                }
            } else {
                DomyText("現在沒有這趟。", .body, tone: .secondary)
            }
        }
        .sheetHeights([.medium, .large])
        .presentationDragIndicator(.visible)
        // 沒按同意就滑掉：當成先不要
        .onDisappear { store.askDecline(key) }
        .onChange(of: run.stage) { (old: AskStage, now: AskStage) in
            announce(old, now, key)
        }
    }

    /// 找好了、沒找到，用聽的也要知道
    private func announce(_ old: AskStage, _ now: AskStage, _ key: String) {
        guard case .waiting = old else { return }
        var text: String = "找好了"
        switch now {
        case .empty: text = store.askRun(key).lost ? ASK_MAP_NONE : NEARBY_ASK_NONE
        case .failed: text = "AI 沒有回好，這趟沒有動。"
        case .changed: text = ASK_CHANGED
        case .idle, .consent, .waiting: break
        }
        // 回到 idle 但沒有候選、或句數用完：不是找好了
        if now == AskStage.idle && (store.askRun(key).ideas.isEmpty || store.talkHold == TalkHold.quota) { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    /// 旅途中的現在；出發前、回來後是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 看的這一天是不是今天
    private var isToday: Bool {
        if case .trip(let d)? = store.phase { return d == day }
        return false
    }

    /// 今天的下一站（下一站卡那一站）：附近找到的可以直接換掉它。不是今天、沒有下一站是 nil
    private func swapTarget(_ trip: Trip) -> Found? {
        guard isToday, let id = nextStopId(trip, now) else { return nil }
        return findItem(trip, id)
    }

    @ViewBuilder
    private func content(_ trip: Trip, _ run: AskRun, _ key: String) -> some View {
        // 地鐵班表在背景讀好了要重畫
        let _: Bool = store.subwayReady
        let origin: NearbyOrigin = nearbyOrigin(trip, store.s.settings, day, now)
        let part: Part? = nearbyPart(trip, day, origin, now)
        // 排不進去的時候下面不列候選，這一行也就不講它們
        let shown: [SwapIdea] = part == nil ? [] : nearbyShown(run.ideas, trip, origin, part)
        let from: String = trip.hasPack ? originLine(trip, origin) : nearbyAskOrigin(trip, day, origin, shown)  // city-ok: 只換從哪裡算那一行怎麼寫
        if nearbyOriginShown(trip, store.askOff(trip), shown) {
            placeText(from, .footnote, tone: .secondary)
                .accessibilityIdentifier("nearby-origin")
        }
        if trip.hasPack {  // city-ok: 首爾多列手機算的，下面請 AI 找每個城市都有
            phonePicks(trip, origin, part)
        }
        aiBlock(trip, run, key, origin, part)
    }

    /// 手機算的那幾個，有資料包的城市才有
    @ViewBuilder
    private func phonePicks(_ trip: Trip, _ origin: NearbyOrigin, _ part: Part?) -> some View {
        let ranked: [NearbyPick] = nearbyRanked(trip, store.s.settings, day, now: now)
        if !origin.known {
            unknownState(origin)
        } else if ranked.isEmpty {
            emptyState
        } else {
            picks(trip, nearbyPage(ranked, page), origin, part != nil)
            moreRow(ranked.count)
            sentenceText("手機算的，沒有問 AI。距離和星星都是估的。", .footnote, tone: .secondary)
                .accessibilityIdentifier("nearby-phone")
        }
    }

    /* ---------- 請 AI 找三個 ---------- */

    @ViewBuilder
    private func aiBlock(
        _ trip: Trip, _ run: AskRun, _ key: String, _ origin: NearbyOrigin, _ part: Part?
    ) -> some View {
        let ideas: [SwapIdea] = nearbyShown(run.ideas, trip, origin, part)
        if part == nil {
            // 排不進去還去問，會白用一句
            DomyText(addTitle(trip, nil, false), .subheadline, tone: .secondary)
                .accessibilityIdentifier("nearby-ai-full")
        } else {
            if !ideas.isEmpty {
                ideaCards(trip, ideas, run, origin, part)
            }
            if let note = run.note {
                DomyText(note, .subheadline)
                    .accessibilityIdentifier("nearby-ai-note")
            }
            if case .waiting(let since) = run.stage {
                AskWaitCard(since: since, prefix: "nearby-ai")
            } else {
                AskStatusCard(
                    stage: run.stage, none: run.lost ? ASK_MAP_NONE : NEARBY_ASK_NONE, failed: "AI 沒有回好，這趟沒有動。",
                    prefix: "nearby-ai")
                AskGoBlock(
                    key: key, trip: trip, title: "請 AI 找三個", again: "都不要，再找三個", has: !ideas.isEmpty,
                    prefix: "nearby-ai", onOwn: trip.hasPack ? nil : { () -> Void in sheets.open(.add(day: day, part: nil)) }  // city-ok: 沒有手機算的才附自己加一站
                ) {
                    store.nearbyAsk(day)
                }
            }
        }
    }

    private func ideaCards(
        _ trip: Trip, _ ideas: [SwapIdea], _ run: AskRun, _ origin: NearbyOrigin, _ dayPart: Part?
    ) -> some View {
        var busy: Bool = run.taking != nil
        if case .waiting = run.stage { busy = true }
        let target: Found? = swapTarget(trip)
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText("AI 找的", .title3)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(ideas.enumerated()), id: \.element.id) { i, idea in
                let place: Place? = idea.packId.flatMap { (id: String) -> Place? in placeOf(id, trip) }
                let part: Part? = nearbyPart(trip, day, origin, now, place: place)
                NearbyIdeaCard(
                    idea: idea, about: idea.packId == nil ? idea.place.tip : askPackLine(idea, trip),
                    late: nearbyLate(idea, dayPart), index: i, taking: run.taking == idea.id, busy: busy,
                    addTitle: addTitle(trip, part, true), canAdd: part != nil, menuTitle: "排進\(dayWord)",
                    parts: nearbyParts(trip, day, now, place: place),
                    onAdd: { (chosen: Part?) -> Void in
                        if let to = chosen ?? part { take(trip, idea, to) }
                    },
                    swapTitle: target.map { (x: Found) -> String in "換掉\(x.it.n)" },
                    onSwap: {
                        if let target { swapIdea(trip, idea, target) }
                    })
            }
            DomyText(
                "標「未核對」的，app 沒有查證過。去之前自己查一下有沒有開。排進去、換掉都可以復原。", .footnote,
                tone: .secondary)
            if let warn = nearbyAllergyText(ideas, store.s.settings, trip: store.s.trip) {
                DomyText(warn, .footnote, tone: .destructive)
                    .accessibilityIdentifier("nearby-ai-allergy")
            }
        }
    }

    private func take(_ trip: Trip, _ idea: SwapIdea, _ part: Part) {
        let app: AppStore = store
        let d0: Int = day
        frozen = trip
        Task { @MainActor in
            if await app.nearbyTake(d0, idea, part) {
                // 查地圖的時候半頁可能已經關掉、開了別張，只收自己這一張
                if sheets.req == SheetReq.nearby(day: d0) { sheets.close() }
            } else {
                frozen = nil
            }
        }
    }

    /// AI 找的那一個換掉下一站：查地圖、換上去。原本那站是自己放的會收進下次再來，提示條上可以復原
    private func swapIdea(_ trip: Trip, _ idea: SwapIdea, _ target: Found) {
        let app: AppStore = store
        let d0: Int = day
        let stopId: String = target.it.id
        frozen = trip
        Task { @MainActor in
            if await app.nearbySwapTake(d0, idea, stopId) {
                if sheets.req == SheetReq.nearby(day: d0) { sheets.close() }
            } else {
                frozen = nil
            }
        }
    }

    /// 手機算的那一個換掉下一站，一步做完、可以復原
    private func swapPlace(_ p: Place, _ target: Found) {
        let stopId: String = target.it.id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return nearbySwapPlace(&d, stopId, p).said
        }
        sheets.close()
    }

    /// 第一次打開就寫清楚從哪裡算
    private func originLine(_ trip: Trip, _ o: NearbyOrigin) -> String {
        switch o.from {
        case .next:
            return "從\(o.name)算，這趟還沒排的，照距離排"
        case .pulled:
            return "這天的站都去過了，從最後去的\(o.name)算，這趟還沒排的，照距離排"
        case .home:
            let head: String = dayOnRoad(trip, day) ? "這天都在路上" : "這天還沒排站"
            return "\(head)，從\(o.name)算，這趟還沒排的，照距離排"
        }
    }

    /// left 是這天還有沒有能排的時段。有的話，每個地方再各自避開它不開的時段
    private func picks(_ trip: Trip, _ shown: [NearbyPick], _ origin: NearbyOrigin, _ left: Bool) -> some View {
        let target: Found? = swapTarget(trip)
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            ForEach(Array(shown.enumerated()), id: \.element.place.id) { i, pick in
                // 預設排進哪個時段（一顆的時候就是它），和全部能排的時段（選單）
                let part: Part? = nearbyPart(trip, day, origin, now, place: pick.place)
                let open: [Part] = nearbyParts(trip, day, now, place: pick.place)
                // 下一站那個時段它有開，才給換掉那一顆
                let swap: Found? = target.flatMap { (x: Found) -> Found? in open.contains(x.s.part) ? x : nil }
                NearbyCard(
                    pick: pick, way: nearbyWay(trip, store.s.settings, day, origin, pick), index: i,
                    visit: trip.start.isEmpty ? store.today : addDays(trip.start, day - 1),
                    addTitle: addTitle(trip, part, left), canAdd: part != nil,
                    menuTitle: "排進\(dayWord)", parts: open,
                    onAdd: { (chosen: Part?) -> Void in
                        if let to = chosen ?? part { add(pick.place, to, origin) }
                    },
                    onOpen: { openStop(pick.place.id) },
                    swapTitle: swap.map { (x: Found) -> String in "換掉\(x.it.n)" },
                    onSwap: {
                        if let swap { swapPlace(pick.place, swap) }
                    })
            }
        }
    }

    /// 「今天」；不是今天就寫第幾天
    private var dayWord: String {
        return isToday ? "今天" : "第 \(day) 天"
    }

    /// 「排進今天下午」；不是今天就寫第幾天；整天在路上、能排的時段都過了、能排的時段它都不開，就不能按
    private func addTitle(_ trip: Trip, _ part: Part?, _ left: Bool) -> String {
        guard let part else {
            if left { return "能排的時段它都不開" }
            return dayOnRoad(trip, day) ? "這天都在路上" : "能排的時段都過了"
        }
        return "排進\(dayWord)\(PART[need: part])"
    }

    private func moreRow(_ count: Int) -> some View {
        // 字級放大時兩顆放不下，改成一顆一列
        PairLayout(spacing: T.Space.s2) {
            if count > NEARBY_PAGE {
                DomyButton("再看三個", variant: .plain, fullWidth: true) {
                    page += 1
                }
                .accessibilityIdentifier("nearby-more")
            }
            askButton
        }
    }

    private var askButton: some View {
        DomyButton("跟 AI 講條件", variant: .plain, fullWidth: true) {
            goAsk()
        }
        .accessibilityIdentifier("nearby-ask")
    }

    /// 起點不明：自己加的、AI 加的站沒有位置，手機算不出離它多遠
    private func unknownState(_ o: NearbyOrigin) -> some View {
        DomyEmptyState(
            icon: IconPaths.sprout, title: "算不出附近",
            message: "「\(o.name)」沒有位置資料，手機算不出離它多遠。可以跟 AI 講你在哪一帶。",
            actionTitle: "跟 AI 講條件"
        ) {
            goAsk()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("nearby-unknown")
    }

    /// 空：附近都排過了，或這趟不排的
    private var emptyState: some View {
        DomyEmptyState(
            icon: IconPaths.sprout, title: "附近沒有還沒排的地方",
            message: "離這裡 \(Int(NEARBY_MAX_KM)) 公里內（估），資料包裡的地方都排進這趟了、這天不開，或是你說過不排的。",
            actionTitle: "跟 AI 講條件"
        ) {
            goAsk()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("nearby-empty")
    }

    /// 排進這一天。跟起點同一個時段的話排在起點那一站後面。排好關掉這張，提示條上可以復原
    private func add(_ p: Place, _ part: Part, _ origin: NearbyOrigin) {
        let d0: Int = day
        let after: String? = origin.part == part ? origin.stopId : nil
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            if let err = addNearby(&trip, p, d0, part, after) { return err }
            d.trip = trip
            return "「\(p.n)」排進第 \(d0) 天\(PART[need: part])了"
        }
        sheets.close()
    }

    private func openStop(_ id: String) {
        sheets.close()
        nav.push(.stop(id: id))
    }

    private func goAsk() {
        sheets.close()
        nav.show(.ask)
    }
}

/// 附近的一個地方：名字、要先訂、怎麼去（估）、須知，下面排進來和看那站
private struct NearbyCard: View {
    let pick: NearbyPick
    /// 從起點怎麼去
    let way: Leg
    let index: Int
    /// 看的這一天（YYYY-MM-DD）。有期限的須知，過了就不寫
    let visit: String
    /// 只有一個時段能排、或不能排時那一顆的字
    let addTitle: String
    let canAdd: Bool
    /// 能排的時段不只一個時，選單那一顆的字：「排進今天」
    let menuTitle: String
    /// 能排的時段，照上午、下午、晚上
    let parts: [Part]
    /// nil 是照預設的那個時段
    let onAdd: (Part?) -> Void
    let onOpen: () -> Void
    /// 「換掉〈下一站〉」。不是今天、沒有下一站、那個時段它不開是 nil，不畫
    var swapTitle: String? = nil
    var onSwap: () -> Void = {}

    /// 須知照站查，先換成一站
    private var asStop: Stop {
        return planToStop(pick.place, "")
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(nameGlued(pick.place.n), .headline)
                    .accessibilityLabel(pick.place.n)
                // 估的觀光熱門程度（Stars.swift），排序還是照遠近。字變長了，標籤自己一排、放不下會換行（R22）
                TagRow {
                    Tag(starTag(starOf(pick.place)))
                        .accessibilityLabel(starSpoken(starOf(pick.place)))
                    if pick.place.b == true {
                        Tag("要先訂")
                    }
                }
                DomyText(legGlued(nearbyWayText(way)), .footnote)
                    .accessibilityLabel(nearbyWayText(way))
                if let tip = tipOf(asStop, on: visit) {
                    let say: String = "須知：\(tip.text)（\(tipSourceLabel(asStop, on: visit))）"
                    DomyText(sentenceGlued(say), .footnote, tone: .secondary)
                        .accessibilityLabel(say)
                }
            }
            buttons
            if let swapTitle {
                DomyButton(swapTitle, variant: .plain, size: .compact, fullWidth: true, action: onSwap)
                    .accessibilityIdentifier("nearby-swap-\(index)")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("nearby-pick-\(index)")
    }

    private var buttons: some View {
        // 字級放大時一列放不下，改成一顆一列
        ViewThatFits(in: .horizontal) {
            HStack(spacing: T.Space.s2) {
                addControl
                openButton(false)
            }
            VStack(spacing: T.Space.s2) {
                addControl
                openButton(true)
            }
        }
    }

    private var addControl: some View {
        NearbyAddControl(
            id: "nearby-add-\(index)", title: addTitle, canAdd: canAdd, menuTitle: menuTitle, parts: parts, onAdd: onAdd)
    }

    private func openButton(_ wide: Bool) -> some View {
        DomyButton("看那站", variant: .plain, size: .compact, fullWidth: wide, action: onOpen)
            .accessibilityIdentifier("nearby-open-\(index)")
    }
}

/// AI 找的一個：名字、當地名稱、一句話、多遠、核對到哪裡，下面是排進來
private struct NearbyIdeaCard: View {
    let idea: SwapIdea
    let about: String?
    /// 晚上可能沒開
    let late: Bool
    let index: Int
    /// 正在查地圖、要排進去的是這一個
    let taking: Bool
    /// 正在找、或正在排別的一個：先不能按
    let busy: Bool
    let addTitle: String
    let canAdd: Bool
    let menuTitle: String
    let parts: [Part]
    let onAdd: (Part?) -> Void
    /// 「換掉〈下一站〉」。不是今天、沒有下一站是 nil，不畫
    var swapTitle: String? = nil
    var onSwap: () -> Void = {}

    private var line: String {
        var out: [String] = [nearbyAwayText(idea.away)]
        if late { out.append(NEARBY_LATE_TEXT) }
        out.append(nearbyIdeaTag(idea))
        return out.joined(separator: "・")
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(nameGlued(idea.place.n), .headline)
                    .accessibilityLabel(idea.place.n)
                if let kr = otherName(idea.place.kr, than: idea.place.n) {
                    DomyText(kr, .footnote, tone: .secondary)
                }
                if let about, !about.isEmpty {
                    DomyText(about, .subheadline)
                }
                placeText(line, .footnote, tone: .secondary)
                    .accessibilityIdentifier("nearby-idea-line-\(index)")
            }
            NearbyAddControl(
                id: "nearby-idea-add-\(index)", title: buttonTitle, canAdd: canAdd && !busy, menuTitle: menuTitle,
                parts: parts, onAdd: onAdd)
            if let swapTitle {
                DomyButton(swapTitle, variant: .plain, size: .compact, disabled: busy, fullWidth: true, action: onSwap)
                    .accessibilityIdentifier("nearby-idea-swap-\(index)")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("nearby-idea-\(index)")
    }

    private var buttonTitle: String {
        if taking { return "在地圖上查一下…" }
        return busy && parts.count > 1 ? menuTitle : addTitle
    }
}

/// 排進來那一顆，手機算的和 AI 找的共用。能排的時段不只一個：選單；不然一顆（不能排時停用，字寫原因）
private struct NearbyAddControl: View {
    let id: String
    let title: String
    let canAdd: Bool
    let menuTitle: String
    let parts: [Part]
    /// nil 是照預設的那個時段
    let onAdd: (Part?) -> Void

    var body: some View {
        if canAdd && parts.count > 1 {
            menu
        } else {
            DomyButton(title, variant: .secondary, size: .compact, disabled: !canAdd, fullWidth: true) {
                onAdd(nil)
            }
            .accessibilityIdentifier(id)
        }
    }

    /// 樣子照次要的小按鈕（DomyButton 的 secondary、compact），點了列出能排的時段
    private var menu: some View {
        Menu {
            ForEach(parts, id: \.self) { (p: Part) in
                Button(PART[need: p]) {
                    onAdd(p)
                }
                .accessibilityIdentifier("\(id)-\(p.rawValue)")
            }
        } label: {
            HStack(spacing: T.Space.s1) {
                DomyText(menuTitle, .callout, lines: 1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(T.TypeScale.caption.font)
                    .foregroundStyle(C.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, T.Space.s4)
            .frame(maxWidth: .infinity)
            .controlPad()
            .frame(minHeight: T.Size.buttonCompact)
            .background(C.surfaceMuted, in: Capsule())
            .controlFrame(Capsule())
            .padding(.vertical, T.Space.s1)
            .frame(minHeight: T.Size.touch)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(menuTitle)，選上午、下午或晚上")
        .accessibilityIdentifier(id)
    }
}
