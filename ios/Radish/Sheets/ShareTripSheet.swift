// 傳給旅伴看（更多 → 傳給旅伴看，SheetReq.shareTrip）。
// 現在只有一顆「用文字傳」，傳的字跟原本一樣（RadishCore/TripActions.swift 的 shareText）。
import SwiftUI

struct ShareTripSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @State private var share: ShareItem?

    var body: some View {
        SheetScaffold("傳給旅伴看", onClose: { sheets.close() }) {
            if let trip = store.s.trip {
                DomySection {
                    SettingsRow("用文字傳") {
                        share = ShareItem(items: [shareText(trip)])
                    }
                    .accessibilityIdentifier("share-text")
                }
            } else {
                DomyText("現在沒有這趟，沒有東西可以傳。", .body, tone: .secondary)
            }
        }
        .sheet(item: $share) { (item: ShareItem) in
            ShareSheet(items: item.items)
        }
    }
}
