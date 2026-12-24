// 「鎖住，重排時不動它」的開關。只有還沒去的站會畫到這裡。
// 兩個地方用：改這一站半頁（Sheets/StopMenuSheet.swift，在白卡裡，inCard 給 true）、
// 一站頁「想改這一站」那一組（StopEditBlock，兩顆按鈕下面，外面沒有卡片底；片 7 會拿掉）。
// 打開後換一版、整趟重排、重排這一天、AI 都不動這一站（RadishCore/ReplanDay.swift），清單那一列有鎖的小標。
// 標訂好的站重排本來就不動（dayHeld），所以開關顯示成開的、不能關，下面寫「訂好了的會自動鎖住」。
// 回來之後不會再重排，這一列不出現。
import SwiftUI

struct StopLockRow: View {
    @Environment(AppStore.self) private var store
    let it: Stop
    /// 放在白卡裡當一列：左右不另外留空，前面多一個鎖的圖示
    var inCard: Bool = false
    /// 測試認的識別碼。一站頁沿用 stop-lock，改這一站半頁用 stop-menu-lock
    var identifier: String = "stop-lock"

    /// 標訂好了：重排不會動它，不用另外鎖
    private var booked: Bool {
        return stopBooked(it, store.s.checks)
    }

    var body: some View {
        if store.phase != Phase.done {
            Toggle(isOn: locked) {
                HStack(spacing: T.Space.s3) {
                    if inCard {
                        Image(systemName: "lock")
                            .font(T.TypeScale.body.font)
                            .foregroundStyle(C.textPrimary)
                            .frame(width: T.Space.s6)
                            .accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                        DomyText("鎖住，重排時不動它", .body)
                        if booked {
                            DomyText("訂好了的會自動鎖住", .footnote, tone: .secondary)
                        }
                    }
                }
            }
            .tint(C.accent)
            .disabled(booked)
            .padding(.vertical, T.Space.s2)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, inCard ? 0 : T.Space.s1)
            .accessibilityIdentifier(identifier)
        }
    }

    private var locked: Binding<Bool> {
        let id: String = it.id
        let now: Bool = stopLocked(it) || booked
        return Binding<Bool>(
            get: { () -> Bool in now },
            set: { (on: Bool) -> Void in
                store.act(undoable: true) { (d: inout AppState) -> String? in
                    return setStopLock(&d, id, on)
                }
            })
    }
}
