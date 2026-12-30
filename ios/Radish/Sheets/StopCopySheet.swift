// 別天也去（2026-12-30 客群模擬第三輪，.uiux/19-客群模擬第三輪-2026-12-30/5-滑雪二世谷.md 流程 1）：半頁。
// 同一個地方要去好幾天（雪場、潛水店、市場）：從「改這一站」的「別天也去」打開，一天一列，可以點好幾天，
// 按一次放到那幾天的同一個時段，一步做完、可以復原。放過去的是另外一站，各自能改、能拿掉。
// 原本那天、在路上、已經過了、那一格已經有同一站的不能選。規則在 RadishCore/OnTrip.swift 的 copyDayRows、copyStopToDays。
// 這一張疊在改這一站上面開（StopMenuSheet 自己的 .sheet），不走 sheets.open，放好之後兩張一起收。
import SwiftUI

struct StopCopySheet: View {
    @Environment(AppStore.self) private var store
    /// 點起來的那幾天
    @State private var picked: Set<Int> = []
    let id: String
    /// 關掉這一張。done 是 true：放好了，外面那張也收
    let onClose: (_ done: Bool) -> Void

    /// 旅途中的現在；出發前、回來後是 nil。它之前的時段不能選
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    var body: some View {
        Group {
            if let trip = store.s.trip, let found = findItem(trip, id) {
                page(trip, found)
            } else {
                SheetScaffold("別天也去", onClose: { onClose(false) }) {
                    DomyText("這一站不在這趟裡了，可能剛被拿掉或換掉。", .body, tone: .secondary)
                }
            }
        }
        .sheetHeights([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func page(_ trip: Trip, _ found: Found) -> some View {
        let rows: [CopyDayRow] = copyDayRows(trip, id, now)
        let chosen: [Int] = rows.filter { (r: CopyDayRow) -> Bool in r.open && picked.contains(r.day) }
            .map { (r: CopyDayRow) -> Int in r.day }
        let ask: String = "「\(found.it.n)」還要放到哪幾天的\(PART[need: found.s.part])？可以點好幾天。"
        return SheetScaffold("別天也去", onClose: { onClose(false) }) {
            DomyText(sentenceGlued(ask), .subheadline, tone: .secondary)
                .accessibilityLabel(ask)
                .accessibilityIdentifier("stop-copy-ask")
            DomySection(footer: "放過去的是另外一站，可以各自改、各自拿掉。") {
                ForEach(rows, id: \.day) { (row: CopyDayRow) in
                    dayRow(trip, found.it, row)
                }
            }
            DomyButton(
                chosen.isEmpty ? "先點要放的那幾天" : "放到這 \(chosen.count) 天", disabled: chosen.isEmpty, fullWidth: true
            ) {
                go(chosen)
            }
            .accessibilityIdentifier("stop-copy-go")
            DomyText("放了可以復原", .footnote, tone: .secondary, align: .center)
                .frame(maxWidth: .infinity)
        }
    }

    /// 那一天這一站開不開。只有資料包的站查得到；查不到不寫
    private func shutLine(_ trip: Trip, _ it: Stop, _ row: CopyDayRow) -> String? {
        guard row.open, let why = closedOnTripDay(trip.start, row.day, it.id, closedByFacts) else { return nil }
        return "這天\(kindWords(it.c).shut)：\(why)"
    }

    private func dayRow(_ trip: Trip, _ it: Stop, _ row: CopyDayRow) -> some View {
        let on: Bool = row.open && picked.contains(row.day)
        let head: String = "第 \(row.day) 天・\(tripDayLabel(trip, row.day))"
        let shut: String? = shutLine(trip, it, row)
        var spoken: String = "\(head)，\(row.note)"
        if let shut { spoken += "，\(shut)" }
        if !row.open { spoken += "，不能選" }
        return Button(action: steady { toggle(row) }) {
            HStack(spacing: T.Space.s3) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(T.TypeScale.body.font)
                    .foregroundStyle(on ? C.strong : C.chevron)
                    .opacity(row.open ? 1 : 0)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(head, .body, tone: row.open ? .primary : .disabled)
                    DomyText(row.note, .footnote, tone: row.open ? .secondary : .disabled, lines: 2)
                    if let shut {
                        DomyText(sentenceGlued(shut), .footnote, tone: .destructive)
                    }
                }
                .fillLeading()
            }
            .padding(.vertical, T.Space.s2)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .disabled(!row.open)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : [.isButton])
        .accessibilityIdentifier("stop-copy-day-\(row.day)")
    }

    private func toggle(_ row: CopyDayRow) {
        if !row.open { return }
        Haptic.select()
        if picked.contains(row.day) {
            picked.remove(row.day)
        } else {
            picked.insert(row.day)
        }
    }

    /// 放到選的那幾天：一步做完，提示條上能復原
    private func go(_ days: [Int]) {
        let stopId: String = id
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return copyStopToDays(&d, stopId, days, at)
        }
        onClose(true)
    }
}
