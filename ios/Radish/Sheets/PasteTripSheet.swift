// 貼上別處排好的行程（更多 → 貼上別處排好的行程，SheetReq.pasteTrip(day:)）。day 是從哪一天打開的。
// 現在是空殼：入口那一列（PasteTripRow）還沒畫，沒有地方會打開這一張。
import SwiftUI

struct PasteTripSheet: View {
    @Environment(Sheets.self) private var sheets
    let day: Int

    var body: some View {
        SheetScaffold("貼上別處排好的行程", onClose: { sheets.close() }) {
            EmptyView()
        }
    }
}
