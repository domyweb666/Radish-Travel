// 更多的「今天下雨，換成室內的」那一列。day 是從哪一天打開更多的。
// 放在 MoreSheet 的「第 N 天」那一組裡，分隔線由外面的 DomySection 畫。
// 使用者自己按，app 不查天氣。這一天有戶外、還換得動的站才出現；先列出換掉哪幾站，按了才換。
// 規則在 RadishCore/RainSwap.swift。
import SwiftUI

struct RainRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let day: Int
    @State private var asking: Bool = false
    /// 確認那張半頁收起來之後要換的。半頁還開著就改行程，兩個動畫會撞在一起
    @State private var going: [RainPick] = []

    var body: some View {
        let at: TripNow? = now
        if store.phase != Phase.done, store.s.trip?.hasPack == true, !rainStops(store.s, day, at).isEmpty {
            let picks: [RainPick] = rainPlan(store.s, day, at)
            SettingsRow(title, value: picks.isEmpty ? nil : "會換掉 \(picks.count) 站") {
                if picks.isEmpty {
                    store.say(RAIN_NONE)
                } else {
                    asking = true
                }
            }
            .accessibilityIdentifier("more-rain")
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

    /// 旅途中的現在；出發前是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 只有旅途中的今天才講「今天」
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
