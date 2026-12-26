// 「我」的資料那一組的「地點資料」那一列，寫資料是哪一天的。
// 放在 MeScreen 的 dataSection 裡，分隔線由外面的 DomySection 畫。
// 只顯示，不能按：抓到新的也只講下次開 app 換上（IO/PackUpdate.swift），不跳通知。
import SwiftUI

struct PackDateRow: View {
    private var text: String {
        return PackUpdate.shared.waiting ? "有新的，下次打開 app 換上" : "\(factYearDay(packMade())) 的"
    }

    var body: some View {
        SettingsRow("首爾的地點資料", value: text)
            .accessibilityIdentifier("me-row-pack")
    }
}
