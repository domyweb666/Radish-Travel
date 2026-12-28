// 排順序（多米 2026-12-26 點頭）：從調整這天（DaySheet.swift）的「排順序」打開，sheets.open(.orderDay(day:))。
// 這天的站分上午、下午、晚上列出來，按住右邊系統的拖拉把手排，可以拖到別的時段。整天放同一個清單
// （OrderList.swift），時段的標題也是一列（不能拖）。旁白用系統把手自己的調整動作。
// 在路上、已經過了的時段放不進去，去過的站不能動：放了會彈回去，上面那行字講原因。鎖住的站可以動（跟移一站一樣）。
// 按「好」才一次套上去，一步復原；沒變就只關掉。規則在 RadishCore/PlanEdits.swift 的 orderMove、orderDay。
import Accessibility
import SwiftUI

struct OrderDaySheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    /// 正在排的順序。還沒拖過是 nil，照這趟現在的樣子
    @State private var rows: [OrderRow]? = nil
    /// 剛剛那一下放不下的原因
    @State private var why: String? = nil
    private let day: Int

    init(day: Int) {
        self.day = day
    }

    /// 旅途中的現在；出發前、回來後是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    var body: some View {
        Group {
            if let trip = store.s.trip, day >= 1, day <= trip.days {
                page(trip)
            } else {
                SheetScaffold("排順序", onClose: { sheets.close() }) {
                    DomyText("這一天不在這趟裡了。", .body, tone: .secondary)
                }
            }
        }
        .presentationDetents([.large])
    }

    private func page(_ trip: Trip) -> some View {
        let base: [OrderRow] = orderRows(trip, day)
        let list: [OrderRow] = rows ?? base
        return SheetScaffold("排順序・第 \(day) 天", scroll: false, onClose: { sheets.close() }) {
            hint
            stopList(trip, list)
            DomyButton("好", fullWidth: true) {
                save(list)
            }
            .accessibilityIdentifier("order-go")
        }
        // 排過還沒按好，不給往下滑關掉，拖的時候也不會不小心收起來
        .interactiveDismissDisabled(list != base)
        .onChange(of: base) { (_: [OrderRow], _: [OrderRow]) in
            // 開著的時候這天的站變了（按了提示條的復原）：照新的重來
            rows = nil
            why = nil
        }
    }

    private var hint: some View {
        DomyText(
            why ?? "按箭頭往前往後，或按住右邊的三條線拖。也能移到別的時段。", .subheadline, tone: why == nil ? .secondary : .destructive
        )
        .accessibilityIdentifier("order-hint")
    }

    private func stopList(_ trip: Trip, _ list: [OrderRow]) -> some View {
        let stops: [Found] = dayStops(trip, day)
        return OrderList(
            rows: list,
            canMove: { (row: OrderRow) -> Bool in
                guard case .stop(let id) = row,
                    let found = stops.first(where: { (x: Found) -> Bool in x.it.id == id })
                else { return false }
                return !orderFixed(found, now)
            },
            onMove: { (from: Int, to: Int) -> Bool in move(trip, list, from, to) },
            content: { (row: OrderRow) -> AnyView in AnyView(rowView(trip, row, list, stops)) }
        )
    }

    @ViewBuilder
    private func rowView(_ trip: Trip, _ row: OrderRow, _ list: [OrderRow], _ stops: [Found]) -> some View {
        switch row {
        case .head(let part):
            DomyText(headText(trip, part, list), .footnote, tone: .secondary)
                .fillLeading()
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(row.id)
                .padding(EdgeInsets(top: T.Space.s3, leading: T.Space.s1, bottom: T.Space.s1, trailing: 0))
        case .stop(let id):
            if let found = stops.first(where: { (x: Found) -> Bool in x.it.id == id }) {
                let fixed: Bool = orderFixed(found, now)
                let at: Int = list.firstIndex(of: row) ?? 0
                OrderStopRow(
                    it: found.it, fixed: fixed,
                    // 第一列是「上午」，沒有東西能放在它前面
                    up: fixed || at <= 1 ? nil : { step(trip, list, at, forward: false) },
                    down: fixed || at + 1 >= list.count ? nil : { step(trip, list, at, forward: true) }
                )
                    .accessibilityIdentifier(row.id)
                    .padding(.vertical, T.Space.s3)
                    .padding(.horizontal, T.Space.s4)
            }
        }
    }

    /// 「上午」「下午・在路上」「晚上・空著」
    private func headText(_ trip: Trip, _ part: Part, _ list: [OrderRow]) -> String {
        let name: String = PART[need: part]
        if slotAt(trip, day, part) == nil { return "\(name)・在路上" }
        if slotPast(now, day, part) { return "\(name)・已經過了" }
        guard let at = list.firstIndex(of: .head(part)), list.indices.contains(at + 1),
            case .stop = list[at + 1]
        else { return "\(name)・空著" }
        return name
    }

    /// 放不下回 false
    private func move(_ trip: Trip, _ list: [OrderRow], _ from: Int, _ to: Int) -> Bool {
        var next: [OrderRow] = list
        why = orderMove(&next, trip, day, from, to, now)
        if let why {
            // 列會彈回原位，畫面上看得到；旁白要另外講
            AccessibilityNotification.Announcement(why).post()
            return false
        }
        rows = next
        return true
    }

    /// 往前或往後一格：隔壁是時段的標題，就換到隔壁那個時段。跟拖的是同一條規則
    private func step(_ trip: Trip, _ list: [OrderRow], _ at: Int, forward: Bool) {
        guard list.indices.contains(at), case .stop(let id) = list[at] else { return }
        let to: Int = forward ? at + 2 : at - 1
        if to < 1 || to > list.count { return }
        if !move(trip, list, at, to) {
            Haptic.notify(.warning)
            return
        }
        Haptic.select()
        var next: [OrderRow] = list
        _ = orderMove(&next, trip, day, at, to, now)
        guard let spot = next.firstIndex(of: list[at]) else { return }
        // 移到哪裡用聽的也要知道
        var part: Part = .am
        var before: Int = 0
        for x in next[..<spot] {
            switch x {
            case .head(let p):
                part = p
                before = 0
            case .stop:
                before += 1
            }
        }
        let name: String = dayStops(trip, day).first { (x: Found) -> Bool in x.it.id == id }?.it.n ?? ""
        AccessibilityNotification.Announcement("\(name)，移到\(PART[need: part])第 \(before + 1) 站").post()
    }

    private func save(_ list: [OrderRow]) {
        guard let before = store.s.trip else { return }
        // 先在複本上套：套不上去就只講原因，不多一步復原
        var after: Trip = before
        if let no = orderDay(&after, day, list, now) {
            rows = nil
            why = no
            return
        }
        if after != before {
            let done: Trip = after
            let which: Int = day
            store.act(undoable: true) { (d: inout AppState) -> String? in
                d.trip = done
                // 換了時段，可能排到不開的時候
                return "第 \(which) 天的順序排好了。" + closedTail(before, done)
            }
        }
        sheets.close()
    }
}

/// 一站：站名，下面是去過了、鎖住的小標。右邊的把手是系統的，不能動的站沒有
private struct OrderStopRow: View {
    let it: Stop
    let fixed: Bool
    /// 往前、往後一格。到頭了、不能動的是 nil
    let up: (() -> Void)?
    let down: (() -> Void)?

    private var tag: String? {
        if it.status == .pulled { return "去過了" }
        return stopLocked(it) ? "鎖住" : nil
    }

    private var spoken: String {
        guard let tag else { return it.n }
        return "\(it.n)，\(tag)"
    }

    var body: some View {
        HStack(alignment: .center, spacing: T.Space.s1) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(it.n, .body, tone: fixed ? .secondary : .primary)
                if let tag {
                    Tag(tag)
                }
            }
            .fillLeading()
            if !fixed {
                arrow("chevron.up", up)
                arrow("chevron.down", down)
            }
        }
        // 用聽的一站是一個，往前往後放在動作裡，不用一顆一顆滑過去
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityActions {
            if let up {
                Button("往前一站", action: up)
            }
            if let down {
                Button("往後一站", action: down)
            }
        }
    }

    private func arrow(_ symbol: String, _ action: (() -> Void)?) -> some View {
        Button {
            action?()
        } label: {
            Image(systemName: symbol)
                .font(T.TypeScale.footnote.font.weight(.semibold))
                .foregroundStyle(action == nil ? C.textDisabled : C.strong)
                .frame(minWidth: T.Size.touch, minHeight: T.Size.touch)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
        // 點得到的範圍不變，列不會高一截
        .padding(.vertical, -T.Space.s3)
    }
}
