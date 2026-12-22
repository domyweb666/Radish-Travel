// 一站頁的小提醒列：從哪出來、電梯、現場怎麼排（PlaceFact 的 exit、lift、queue）。
// 緊接在 StopInfoSection 下面，自己一塊。不在這趟裡的站（StopPreview）也會畫到這裡。
// 哪一列什麼時候出現在 RadishCore/Hints.swift 的 stopHints；一列都沒有就整塊不畫。
import SwiftUI

struct StopHintRows: View {
    @Environment(AppStore.self) private var store
    let it: Stop

    var body: some View {
        let hints: [StopHint] = stopHints(store.s, it)
        if !hints.isEmpty {
            DomySection {
                ForEach(hints, id: \.id) { (h: StopHint) in
                    StopInfoRow(label: h.label, text: fullStop(h.text))
                        .accessibilityIdentifier("stop-hint-\(h.id)")
                }
            }
        }
    }
}
