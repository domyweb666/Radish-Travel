// 這趟清單那一天碰到春節、中秋的一行（SeoulChecked 的 festival）。day 是第幾天。
// 放在 TripScreen 的 dayBlock，第幾天那一行下面。沒碰到就什麼都不畫。
// 哪天算連假、哪幾站是照公休規則推的，在 RadishCore/Hints.swift 的 festivalLine。
import SwiftUI

struct FestivalLine: View {
    @Environment(AppStore.self) private var store
    let day: Int

    var body: some View {
        if let trip = store.s.trip, let line = festivalLine(trip, day, store.phase) {
            DomyText(line, .subheadline, tone: .secondary)
                .accessibilityIdentifier("day-festival-\(day)")
        }
    }
}
