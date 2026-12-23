// 一站頁「想改這一站」那一組的「重排時不要動它」開關。只有還沒去的站會畫到這裡。
// 放在 StopEditBlock 的兩顆按鈕下面，外面沒有卡片底。
// 打開後換一版、整趟重排、重排這一天、AI 都不動這一站（RadishCore/ReplanDay.swift），清單那一列有小標「不動」。
// 回來之後不會再重排，這一列不出現。
import SwiftUI

struct StopLockRow: View {
    @Environment(AppStore.self) private var store
    let it: Stop

    var body: some View {
        if store.phase != Phase.done {
            ToggleRow("重排時不要動它", isOn: locked)
                .padding(.horizontal, T.Space.s1)
                .accessibilityIdentifier("stop-lock")
        }
    }

    private var locked: Binding<Bool> {
        let id: String = it.id
        let now: Bool = stopLocked(it)
        return Binding<Bool>(
            get: { () -> Bool in now },
            set: { (on: Bool) -> Void in
                store.act(undoable: true) { (d: inout AppState) -> String? in
                    return setStopLock(&d, id, on)
                }
            })
    }
}
