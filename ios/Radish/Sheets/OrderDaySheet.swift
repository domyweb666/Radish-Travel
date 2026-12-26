// 排順序（多米 2026-12-26 點頭）：從調整這天（DaySheet.swift）的「排順序」打開，sheets.open(.orderDay(day:))。
// 這天的站分上午、下午、晚上列出來，按住右邊系統的拖拉把手排，可以拖到別的時段。整天放同一個 List、
// 時段的標題也是一列（不能拖），因為系統的 onMove 不能跨 Section。旁白用系統把手自己的調整動作。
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
        return SheetScaffold("排第 \(day) 天的順序", scroll: false, onClose: { sheets.close() }) {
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
            why ?? "按住右邊的三條線上下拖，也能拖到別的時段。", .subheadline, tone: why == nil ? .secondary : .destructive
        )
        .accessibilityIdentifier("order-hint")
    }

    private func stopList(_ trip: Trip, _ list: [OrderRow]) -> some View {
        let stops: [Found] = dayStops(trip, day)
        return List {
            ForEach(list) { (row: OrderRow) in
                rowView(trip, row, list, stops)
            }
            .onMove { (from: IndexSet, to: Int) in
                move(trip, list, from, to)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        // 編輯模式常開，把手一直在。沒有 onDelete，左邊不會有刪除的圓圈
        .environment(\.editMode, .constant(EditMode.active))
    }

    @ViewBuilder
    private func rowView(_ trip: Trip, _ row: OrderRow, _ list: [OrderRow], _ stops: [Found]) -> some View {
        switch row {
        case .head(let part):
            DomyText(headText(trip, part, list), .footnote, tone: .secondary)
                .fillLeading()
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(row.id)
                .listRowInsets(EdgeInsets(top: T.Space.s2, leading: T.Space.s1, bottom: T.Space.s1, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .moveDisabled(true)
        case .stop(let id):
            if let found = stops.first(where: { (x: Found) -> Bool in x.it.id == id }) {
                OrderStopRow(it: found.it, fixed: orderFixed(found, now))
                    .accessibilityIdentifier(row.id)
                    .listRowInsets(
                        EdgeInsets(top: T.Space.s3, leading: T.Space.s4, bottom: T.Space.s3, trailing: T.Space.s4)
                    )
                    .listRowBackground(
                        RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
                            .fill(C.surface)
                            .padding(.vertical, T.Space.s1 / 2)
                    )
                    .listRowSeparator(.hidden)
                    .moveDisabled(orderFixed(found, now))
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

    private func move(_ trip: Trip, _ list: [OrderRow], _ from: IndexSet, _ to: Int) {
        guard let at = from.first else { return }
        var next: [OrderRow] = list
        why = orderMove(&next, trip, day, at, to, now)
        if let why {
            // 列會彈回原位，畫面上看得到；旁白要另外講
            AccessibilityNotification.Announcement(why).post()
            return
        }
        rows = next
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

    private var tag: String? {
        if it.status == .pulled { return "去過了" }
        return stopLocked(it) ? "鎖住" : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            DomyText(it.n, .body, tone: fixed ? .secondary : .primary)
            if let tag {
                Tag(tag)
            }
        }
        .fillLeading()
        .accessibilityElement(children: .combine)
    }
}
