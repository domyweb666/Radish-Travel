// 「下雨，換成室內的」那一列。day 是要換的那一天。
// 兩個地方用：調整這天半頁（Sheets/DaySheet.swift，daySheet 給 true）、更多的「第 N 天」那一組
// （片 4 更多退場時，沒給 daySheet 的那一支一起拿掉）。分隔線由外面的 DomySection 畫。
// 使用者自己按，app 不查天氣。先列出換掉哪幾站，按了才換。
// 更多裡：這一天有戶外、還換得動的站才出現。調整這天裡：每天都在，那天沒有戶外的站，按了講一句實話，不動行程。
// 別的城市（trip.hasPack 是 false）沒有室內點的資料，兩邊都不出現。
// 規則在 RadishCore/RainSwap.swift。
import SwiftUI

/// 調整這天裡按了下雨那一列，那天沒有戶外的站時講的那一句。文案是先寫的，等多米看
private let RAIN_NO_OUTDOOR: String = "這天沒有戶外的站，不用換。"
/// 那天有戶外的站，但都換不動（rainStops 不拿的那幾種）。不能講成沒有戶外的站
private let RAIN_ALL_HELD: String = "這天戶外的站都換不動（鎖住、訂好、自己加的或已經過了），沒有動。"

struct RainRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let day: Int
    /// 放在調整這天半頁裡：每天都在，識別碼是 day-rain
    var daySheet: Bool = false
    @State private var asking: Bool = false
    /// 確認那張半頁收起來之後要換的。半頁還開著就改行程，兩個動畫會撞在一起
    @State private var going: [RainPick] = []

    var body: some View {
        let at: TripNow? = now
        let hasOutdoor: Bool = !rainStops(store.s, day, at).isEmpty
        if store.phase != Phase.done, store.s.trip?.hasPack == true, daySheet || hasOutdoor {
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

    /// 那一列。右邊（調整這天是標題下面）先講會換掉幾站，沒得換就不寫
    @ViewBuilder
    private func row(_ picks: [RainPick], _ hasOutdoor: Bool) -> some View {
        let count: String? = picks.isEmpty ? nil : "會換掉 \(picks.count) 站"
        if daySheet {
            StopMenuRow(title: "下雨，換成室內的", note: count) {
                tap(picks, hasOutdoor)
            }
            .accessibilityIdentifier("day-rain")
        } else {
            SettingsRow(title, value: count) {
                tap(picks, hasOutdoor)
            }
            .accessibilityIdentifier("more-rain")
        }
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

    /// 這一天還沒去的站裡有沒有戶外的（吃的不算，跟 rainStops 同一個認法），不管換不換得動
    private var anyOutdoor: Bool {
        guard let trip = store.s.trip else { return false }
        return dayStops(trip, day).contains { (x: Found) -> Bool in
            return outdoor(x.it) && x.it.c != .eat && x.it.status == .kept
        }
    }

    /// 旅途中的現在；出發前是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 更多裡那一列的標題：只有旅途中的今天才講「今天」
    private var title: String {
        if let n = now, n.day == day { return "今天下雨，換成室內的" }
        return "這天下雨，換成室內的"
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
