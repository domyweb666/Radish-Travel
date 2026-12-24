// 附近還有什麼（S10，線框 A12）：從這一天的下一站（或起點）算，這趟還沒排的地方照距離排，一次三個。
// 「排進來」排進這一天（store.act(undoable: true)，可以復原）：能排的時段不只一個時是選單，自己挑上午、下午、晚上
// （RadishCore/PlanEdits.swift 的 nearbyParts）；只有一個就是一顆；不能排時停用、字寫原因。「看那站」推進一站、「再看三個」、
// 「跟 AI 講條件」到問 AI 分頁。距離和怎麼去都是手機估的，規則在 Plan.swift 的 nearbyRanked、nearbyWay。
// iOS 版才有，mobile/ 沒有對應的 TS（Expo 版的順路可去只有名字，見 Plan.swift 的 nearbyPool）。
import SwiftUI

struct NearbySheet: View {
    let day: Int
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    /// 第幾組三個。關掉再打開從頭開始（被打斷不還原）
    @State private var page: Int = 0

    init(day: Int) {
        self.day = day
    }

    var body: some View {
        SheetScaffold("附近還有什麼", onClose: { sheets.close() }) {
            if let trip = store.s.trip {
                content(trip)
            } else {
                DomyText("現在沒有這趟。", .body, tone: .secondary)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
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

    @ViewBuilder
    private func content(_ trip: Trip) -> some View {
        // 地鐵班表在背景讀好了要重畫
        let _: Bool = store.subwayReady
        let origin: NearbyOrigin = nearbyOrigin(trip, store.s.settings, day)
        let ranked: [NearbyPick] = nearbyRanked(trip, store.s.settings, day)
        let part: Part? = nearbyPart(trip, day, origin, now)
        if trip.hasPack {
            DomyText(originLine(trip, origin), .footnote, tone: .secondary)
                .accessibilityIdentifier("nearby-origin")
        }
        if !trip.hasPack {
            // 入口都收起來了。半頁開著時換到別的城市那一趟才會看到
            DomyText("\(NO_PACK_TEXT)。", .body, tone: .secondary)
        } else if !origin.known {
            unknownState(origin)
        } else if ranked.isEmpty {
            emptyState
        } else {
            picks(trip, nearbyPage(ranked, page), origin, part != nil)
            moreRow(ranked.count)
            DomyText("手機算的，距離和星星都是估的。", .footnote, tone: .secondary)
        }
    }

    /// 第一次打開就寫清楚從哪裡算
    private func originLine(_ trip: Trip, _ o: NearbyOrigin) -> String {
        switch o.from {
        case .next:
            return "從\(o.name)算，這趟還沒排的，照距離排"
        case .pulled:
            return "這天的站都拔完了，從最後拔起來的\(o.name)算，這趟還沒排的，照距離排"
        case .home:
            let head: String = dayOnRoad(trip, day) ? "這天都在路上" : "這天還沒排站"
            return "\(head)，從\(o.name)算，這趟還沒排的，照距離排"
        }
    }

    /// left 是這天還有沒有能排的時段。有的話，每個地方再各自避開它不開的時段
    private func picks(_ trip: Trip, _ shown: [NearbyPick], _ origin: NearbyOrigin, _ left: Bool) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            ForEach(Array(shown.enumerated()), id: \.element.place.id) { i, pick in
                // 預設排進哪個時段（一顆的時候就是它），和全部能排的時段（選單）
                let part: Part? = nearbyPart(trip, day, origin, now, place: pick.place)
                let open: [Part] = nearbyParts(trip, day, now, place: pick.place)
                NearbyCard(
                    pick: pick, way: nearbyWay(trip, store.s.settings, day, origin, pick), index: i,
                    visit: trip.start.isEmpty ? store.today : addDays(trip.start, day - 1),
                    addTitle: addTitle(trip, part, left), canAdd: part != nil,
                    menuTitle: "排進\(dayWord)", parts: open,
                    onAdd: { (chosen: Part?) -> Void in
                        if let to = chosen ?? part { add(pick.place, to, origin) }
                    },
                    onOpen: { openStop(pick.place.id) })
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

    /// 能排的時段不只一個：選單；不然照舊一顆（不能排時停用，字寫原因）
    @ViewBuilder
    private var addControl: some View {
        if canAdd && parts.count > 1 {
            addMenu
        } else {
            DomyButton(addTitle, variant: .secondary, size: .compact, disabled: !canAdd, fullWidth: true) {
                onAdd(nil)
            }
            .accessibilityIdentifier("nearby-add-\(index)")
        }
    }

    /// 樣子照次要的小按鈕（DomyButton 的 secondary、compact），點了列出能排的時段
    private var addMenu: some View {
        Menu {
            ForEach(parts, id: \.self) { (p: Part) in
                Button(PART[need: p]) {
                    onAdd(p)
                }
                .accessibilityIdentifier("nearby-add-\(index)-\(p.rawValue)")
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
        .accessibilityIdentifier("nearby-add-\(index)")
    }

    private func openButton(_ wide: Bool) -> some View {
        DomyButton("看那站", variant: .plain, size: .compact, fullWidth: wide, action: onOpen)
            .accessibilityIdentifier("nearby-open-\(index)")
    }
}
