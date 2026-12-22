// 更多的「貼上別處排好的行程」那一列，點了開 sheets.open(.pasteTrip(day:))。
// 放在 MoreSheet 的「這趟」那一組裡，分隔線由外面的 DomySection 畫。
// 現在是空殼，什麼都不畫：外面已經放好了，內容填在這個檔就會出現。
import SwiftUI

struct PasteTripRow: View {
    let day: Int

    var body: some View {
        EmptyView()
    }
}
