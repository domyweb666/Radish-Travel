// 更多的「重排這一天」那一列。day 是從哪一天打開更多的。
// 放在 MoreSheet 的「第 N 天」那一組裡，分隔線由外面的 DomySection 畫。
// 只換這一天，規則在 RadishCore/ReplanDay.swift。這天沒有還能排的時段（過了、都在路上）、已經回來了，就不出現。
import SwiftUI

struct ReplanDayRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let day: Int

    var body: some View {
        if let trip = store.s.trip, store.phase != Phase.done, canReplanDay(trip, day, now) {
            SettingsRow("這天重新排", value: "其他天不動") {
                replan()
            }
            .accessibilityIdentifier("more-replan-day")
        }
    }

    /// 旅途中的現在；出發前是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 先在複本上排：沒有別的可以換就只講原因，不多一步復原。換到了整份換上去，復原一次就回來
    private func replan() {
        var next: AppState = store.s
        let said: String? = replanDay(&next, day, now)
        let trip: Trip? = next.trip
        if trip == store.s.trip {
            if let said { store.say(said) }
            return
        }
        store.act(undoable: true, marking: .shuffle) { (d: inout AppState) -> String? in
            d.trip = trip
            return said
        }
        sheets.close()
    }
}
