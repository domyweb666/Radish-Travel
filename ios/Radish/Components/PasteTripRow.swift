// 更多的「貼上別處排好的行程」那一列，點了開 sheets.open(.pasteTrip(day:))。
// 放在 MoreSheet 的「這趟」那一組裡，分隔線由外面的 DomySection 畫。
// day 是從哪一天打開更多的，貼的字沒寫第幾天就從這一天放。已經回來了就不出現。
import SwiftUI

struct PasteTripRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let day: Int

    var body: some View {
        if store.s.trip != nil, store.phase != Phase.done {
            SettingsRow("貼上別處排好的行程") {
                sheets.open(.pasteTrip(day: day))
            }
            .accessibilityIdentifier("more-paste")
        }
    }
}
