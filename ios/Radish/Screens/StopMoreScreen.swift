// 一站頁的第二層（介面重新規劃片 7，.uiux/13-介面重新規劃-2026-12-23/實作分工.md）：推進頁。
// 從一站頁第一屏最下面那一列「記一筆、照片、來源」進來：nav.push(.stopMore(id:))。
// 第一屏收成一屏之後，還沒去的站不是當下要按的東西都搬到這裡：在這裡花的（記一筆）、照片、來源、你貼的連結、
// 小提醒（須知、預估花費、出口電梯排隊、過敏）、其他地圖（給司機看、找路、用別的地圖開）、全年的開放時間、訂之前要知道的。
// 每一塊都是原本一站頁上的同一個元件，動作照舊走 store.act(undoable: true)；沒資料的塊不畫。
import SwiftUI

struct StopMoreScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    private let id: String

    init(id: String) {
        self.id = id
    }

    var body: some View {
        let trip: Trip? = store.s.trip
        let found: Found? = trip.flatMap { (t: Trip) -> Found? in findItem(t, id) }
        if let trip, let found {
            StopMorePage(id: id, trip: trip, found: found)
        } else {
            // 這一站剛被拿掉或換掉了（例：用講的改掉了、按了復原）。下面那一頁（一站頁）會自己回上一頁
            Screen("這一站") {
                DomyEmptyState(
                    icon: IconPaths.sprout,
                    title: "這一站已經不在這趟了",
                    message: "可能剛被拿掉或換掉了。拿掉的站會在「下次再來」，可以排回來。",
                    actionTitle: "回上一頁",
                    action: { dismiss() }
                )
            }
        }
    }
}

private struct StopMorePage: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let id: String
    let trip: Trip
    let found: Found

    @State private var allergy: Bool = false
    @State private var driver: Bool = false

    private var it: Stop { found.it }

    /// 這一站那天去不了（休館、歇業）。去得了、去過了是 nil
    private var shut: StopShut? {
        stopShut(trip, it, found.s.day, store.phase)
    }

    /// 去這一站的那天，YYYY-MM-DD
    private var visit: String {
        addDays(trip.start, found.s.day - 1)
    }

    /// 有韓文名或有位置，找路才用得上。都沒有的站，「查它在哪」在第一屏
    private var hasPlace: Bool {
        return !it.kr.isEmpty || (it.lat != nil && it.lng != nil)
    }

    var body: some View {
        Screen(stopMoreTitle(it)) {
            // 大標題講的是這一頁放什麼，下面一行寫是哪一站
            DomyText(nameGlued(it.n), .subheadline, tone: .secondary)
                .accessibilityLabel(it.n)
                .padding(.top, -T.Space.s4)
                .accessibilityIdentifier("stop-detail-name")
            StopSpendLine(id: id, it: it, trip: trip, day: found.s.day)
            StopPhotoBlock(id: id, it: it, tripId: trip.id)
            if let f = factOf(it.id), !f.src.isEmpty {
                StopSourceEntry(fact: f, dated: true)
            }
            StopLinkRow(it: it)
            // 營業時間、怎麼訂沒查到的那一句，第一屏的開放那一列和要先訂的卡講過了，這裡不再講
            StopInfoSection(it: it, hasOpen: true, noBook: false, withStay: false)
            StopHintRows(it: it)
            StopAllergyEntry(it: it, trip: trip) {
                allergy = true
            }
            if hasPlace {
                VStack(alignment: .leading, spacing: T.Space.s3) {
                    StopRouteButtons(it: it) {
                        driver = true
                    }
                    StopOtherMaps(it: it)
                }
            }
            StopYearSection(it: it, shut: shut)
            StopBookDetail(it: it, shut: shut, visit: visit)
        }
        .sheet(isPresented: $allergy) {
            SheetScaffold("過敏告知卡", onClose: { allergy = false }) {
                AllergyCardView(list: tripSettings(store.s.settings, trip.tweaks).allergy)
            }
            .presentationDetents([.fraction(0.75), .large])  // domy-ignore: 半頁高度照 A13
            .environment(store)
            .environment(sheets)
            .environment(nav)
            .tint(C.accent)
        }
        .fullScreenCover(isPresented: $driver) {
            DriverView(name: it.n, kr: it.kr, addr: factOf(it.id)?.addr, city: trip.cityNow)
        }
    }
}
