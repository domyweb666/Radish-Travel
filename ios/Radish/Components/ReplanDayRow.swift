// 「重排這一天」那一列。day 是要重排的那一天。
// 放在調整這天半頁（Sheets/DaySheet.swift）自己一張白卡裡，標題下面一行講鎖住的站不會動。
// 只換這一天，規則在 RadishCore/ReplanDay.swift。這天沒有還能排的時段（過了、都在路上）、已經回來了，就不出現。
// 會拿掉目前行程裡的站時，先列出是哪幾站（ReplanConfirmSheet），按確定才換，換的就是列的那一版（多米 2026-12-26 點頭）。
// 這趟的設定改了要整趟重排（Sheets/TripSettingsSheet.swift）也用同一張確認。
import SwiftUI

struct ReplanDayRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let day: Int
    /// 排好、等使用者看過的那一版
    @State private var asking: ReplanReady? = nil
    /// 按了確定、等確認那張收起來才換的。兩個動畫不要撞在一起
    @State private var going: ReplanReady? = nil

    var body: some View {
        if let trip = store.s.trip, store.phase != Phase.done, canReplanDay(trip, day, now) {
            StopMenuRow(title: "重排這一天", note: "鎖住的站不會動，排完可以復原") {
                replan()
            }
            .accessibilityIdentifier("day-replan")
            .sheet(item: $asking, onDismiss: { confirmed() }) { (ready: ReplanReady) in
                ReplanConfirmSheet(
                    title: "第 \(day) 天會換掉 \(ready.gone.count) 站", gone: ready.gone, showsDay: false,
                    note: "這幾站會從這趟拿掉，不會放進下次再來。換了可以復原。",
                    close: { asking = nil }
                ) {
                    going = ready
                    asking = nil
                }
                .environment(store)
                .tint(C.accent)
            }
        }
    }

    /// 旅途中的現在；出發前是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 先在複本上排：沒有別的可以換就只講原因，不多一步復原。沒有站會被拿掉就直接換，有的話先列出來
    private func replan() {
        guard let before = store.s.trip else { return }
        let at: TripNow? = now
        var next: AppState = store.s
        let said: String? = replanDay(&next, day, at)
        guard let trip = next.trip, trip != before else {
            if let said { store.say(said) }
            return
        }
        let ready: ReplanReady = ReplanReady(
            before: before, checks: store.s.checks, at: at, next: trip, gone: replanGone(store.s, next), said: said)
        if ready.gone.isEmpty {
            swap(ready)
        } else {
            asking = ready
        }
    }

    private func confirmed() {
        guard let ready = going else { return }
        going = nil
        if replanStill(store.s, ready, now) {
            swap(ready)
        } else {
            store.say(REPLAN_STALE)
        }
    }

    /// 整份換上去，復原一次就回來
    private func swap(_ ready: ReplanReady) {
        store.act(undoable: true, marking: .shuffle) { (d: inout AppState) -> String? in
            d.trip = ready.next
            return ready.said
        }
        sheets.close()
    }
}

/// 重排之前先列出會換掉哪幾站。按「先不要」、往下滑關掉都是什麼都不變
struct ReplanConfirmSheet: View {
    let title: String
    let gone: [Found]
    /// 整趟重排要寫是第幾天的；只重排一天只寫時段
    let showsDay: Bool
    let note: String
    let close: () -> Void
    let go: () -> Void

    var body: some View {
        SheetScaffold(title, onClose: close) {
            DomyText(sentenceGlued(note), .subheadline, tone: .secondary)
                .accessibilityLabel(note)
                .accessibilityIdentifier("replan-note")
            DomySection {
                ForEach(gone, id: \.it.id) { (x: Found) in
                    TextRow(x.it.n, note: when(x))
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("replan-gone-\(x.it.id)")
                }
            }
            DomyButton("確定，重排", fullWidth: true) {
                go()
            }
            .accessibilityIdentifier("replan-go")
            DomyButton("先不要", variant: .secondary, fullWidth: true) {
                close()
            }
            .accessibilityIdentifier("replan-cancel")
        }
    }

    private func when(_ x: Found) -> String {
        let part: String = PART[need: x.s.part]
        return showsDay ? "第 \(x.s.day) 天\(part)" : part
    }
}
