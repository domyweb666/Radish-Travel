// 「下雨，換成室內的」那一列。day 是要換的那一天。
// 放在調整這天半頁（Sheets/DaySheet.swift）最上面那張白卡裡，分隔線由外面的 DomySection 畫。
// 使用者自己按，app 不查天氣。先列出換掉哪幾站，按了才換。
// 每天都在：那天沒有下雨會想換掉的站（戶外的，和宮殿、老街，RadishCore 的 rainOut），按了講一句實話，不動行程。
// 別的城市（trip.hasPack 是 false）沒有室內點的資料，不出現。
// 規則在 RadishCore/RainSwap.swift。
import SwiftUI

/// 調整這天裡按了下雨那一列，那天沒有下雨會想換掉的站（rainOut）時講的那一句。多米 2026-12-25 定：只講 app 做了什麼，不判斷那站淋不淋雨
private let RAIN_NO_OUTDOOR: String = "這天沒有我會幫你換的站，行程沒動。"
/// 那天有下雨會想換掉的站（戶外的，或宮殿、老街），但都換不動（rainStops 不拿的那幾種）。不能講成沒有會換的站
private let RAIN_ALL_HELD: String = "這天戶外的站都換不動（鎖住、訂好、自己加的或已經過了），沒有動。"

struct RainRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let day: Int
    @State private var asking: Bool = false
    /// 確認那張半頁收起來之後要換的。半頁還開著就改行程，兩個動畫會撞在一起
    @State private var going: [RainPick] = []

    var body: some View {
        let at: TripNow? = now
        let hasOutdoor: Bool = !rainStops(store.s, day, at).isEmpty
        if store.phase != Phase.done, store.s.trip?.hasPack == true {
            let picks: [RainPick] = hasOutdoor ? rainPlan(store.s, day, at) : []
            row(picks, hasOutdoor)
                .sheet(isPresented: $asking, onDismiss: { swap() }) {
                    RainConfirmSheet(day: day, picks: picks, close: { asking = false }) {
                        going = picks
                        asking = false
                    }
                    .environment(store)
                    .tint(C.accent)
                }
        }
    }

    /// 那一列。標題下面先講會換掉幾站，沒得換就不寫
    private func row(_ picks: [RainPick], _ hasOutdoor: Bool) -> some View {
        let count: String? = picks.isEmpty ? nil : "會換掉 \(picks.count) 站"
        return StopMenuRow(title: "下雨，換成室內的", note: count) {
            tap(picks, hasOutdoor)
        }
        .accessibilityIdentifier("day-rain")
    }

    /// 有得換才開確認那一張；沒得換只講原因，行程不動，也不多一步復原
    private func tap(_ picks: [RainPick], _ hasOutdoor: Bool) {
        if !hasOutdoor {
            store.say(anyOutdoor ? RAIN_ALL_HELD : RAIN_NO_OUTDOOR)
        } else if picks.isEmpty {
            store.say(RAIN_NONE)
        } else {
            asking = true
        }
    }

    /// 這一天還沒去的站裡有沒有下雨會想換掉的（rainOut：戶外的，和宮殿、老街；吃的不算，跟 rainStops 同一個認法），不管換不換得動
    private var anyOutdoor: Bool {
        guard let trip = store.s.trip else { return false }
        return dayStops(trip, day).contains { (x: Found) -> Bool in
            return rainOut(x.it) && x.it.c != .eat && x.it.status == .kept
        }
    }

    /// 旅途中的現在；出發前是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    private func swap() {
        let picks: [RainPick] = going
        going = []
        if picks.isEmpty { return }
        let which: Int = day
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return applyRain(&d, which, picks)
        }
        sheets.close()
    }
}

/// 換之前先列出來：哪一站換成什麼
private struct RainConfirmSheet: View {
    let day: Int
    let picks: [RainPick]
    let close: () -> Void
    let go: () -> Void

    var body: some View {
        SheetScaffold("第 \(day) 天換成室內的", onClose: close) {
            DomySection {
                ForEach(picks, id: \.outId) { (p: RainPick) in
                    TextRow(p.place.n, note: "\(PART[need: p.part])・換掉「\(p.outName)」")
                }
            }
            DomyButton("換成這些", fullWidth: true) {
                go()
            }
            .accessibilityIdentifier("rain-go")
            DomyButton("先不要", variant: .secondary, fullWidth: true) {
                close()
            }
            .accessibilityIdentifier("rain-cancel")
        }
    }
}
