// 彈出卡的總管：畫面只要說「打開哪一張」，同一時間只會有一張。
// 對應 mobile/src/sheets/host.tsx。
// 用法：`@Environment(Sheets.self) private var sheets`，然後 `sheets.open(.map(day: 1))`、`sheets.close()`。一站、去過的那一趟、這趟的設定是推進頁，用 `nav.push`。
// 自己加一站：`sheets.open(.add(day: 2, part: nil))`；替沒有位置的站補位置：`sheets.open(.locate(id: it.id))`。
// 這趟的設定裡改一段：`sheets.open(.settings(part: .dates))`，一次只開表單的一段。
// 改這一站：`sheets.open(.stopMenu(id: it.id))`；裡面的換一個、這站不去、訂的時間也各有一張，可以直接開。
// 調整這天：`sheets.open(.daySheet(day: 3))`。裡面的「整趟換一版」按了是 `sheets.askShuffle()`，由這趟那一頁接手。
import Observation
import SwiftUI

/// 相簿那張卡要看哪一趟：現在這趟，或某一趟已經收起來的
enum AlbumSource: Hashable {
    case current
    case basket(id: String)
}

/// 表單的一段在 SheetReq.id 裡的字。段別換了，半頁要當成另一張
private func settingsPartKey(_ part: TripFormPart) -> String {
    switch part {
    case .dates: return "dates"
    case .ends: return "ends"
    case .stay: return "stay"
    case .people: return "people"
    case .who: return "who"
    case .wish: return "wish"
    case .drive: return "drive"
    case .busy: return "busy"
    case .style: return "style"
    case .look: return "look"
    }
}

/// 半頁。一站、去過的那一趟改成推進頁了（Nav.swift 的 Push），不在這裡
enum SheetReq: Identifiable, Hashable {
    /// 剛剛那一則（S05，線框 A3）：這一天或一站最下面講完一句，升起來的回覆
    case reply
    /// 這一天的路線（S12，線框 A8）
    case map(day: Int)
    /// 附近還有什麼（S10，線框 A12）
    case nearby(day: Int)
    /// 移到別的時段（S07，線框 A6）
    case move(id: String)
    /// 自己加一站。day 是從哪一天打開的，part 是想排的時段（沒指定是 nil）
    case add(day: Int, part: Part?)
    /// 替沒有位置的站補位置（查它在哪）。id 是那一站。跟自己加一站同一張半頁
    case locate(id: String)
    /// 改這趟的基本資料（Sheets/TripSettingsSheet.swift）。part 是表單的哪一段：這趟的設定每一列只開自己那一段
    case settings(part: TripFormPart)
    /// 這趟的回顧（Components/HarvestSheet.swift）。id 是收起來的那一趟；fresh 是剛按收起來打開的
    case harvest(id: String, fresh: Bool)
    /// 傳給旅伴看
    case shareTrip
    /// 貼上別處排好的行程。day 是從哪一天打開的
    case pasteTrip(day: Int)
    /// 改這一站（Sheets/StopMenuSheet.swift）：站列右邊的「⋯」、長按一站的列打開。id 是那一站
    case stopMenu(id: String)
    /// 換一個。從改這一站進來；片 10 把裡面換成三張牌，入口不變
    case stopSwap(id: String)
    /// 這站不去：問只這次還是以後不排
    case stopDrop(id: String)
    /// 訂好的站記自己訂的時間
    case bookTime(id: String)
    /// 調整這天（Sheets/DaySheet.swift）：這趟每天標題右邊那顆打開。day 是要調整的那一天
    case daySheet(day: Int)
    /// 排順序（Sheets/OrderDaySheet.swift）：從調整這天進來，一天的站一次排好
    case orderDay(day: Int)

    var id: String {
        switch self {
        case .reply: return "reply"
        case .map(let day): return "map-\(day)"
        case .nearby(let day): return "nearby-\(day)"
        case .move(let id): return "move-\(id)"
        case .add(let day, let part): return "add-\(day)-\(part?.rawValue ?? "any")"
        case .locate(let id): return "locate-\(id)"
        case .settings(let part): return "settings-\(settingsPartKey(part))"
        case .harvest(let id, _): return "harvest-\(id)"
        case .shareTrip: return "share-trip"
        case .pasteTrip(let day): return "paste-trip-\(day)"
        case .stopMenu(let id): return "stop-menu-\(id)"
        case .stopSwap(let id): return "stop-swap-\(id)"
        case .stopDrop(let id): return "stop-drop-\(id)"
        case .bookTime(let id): return "book-time-\(id)"
        case .daySheet(let day): return "day-sheet-\(day)"
        case .orderDay(let day): return "order-day-\(day)"
        }
    }
}

@MainActor
@Observable
final class Sheets {
    var req: SheetReq?
    /// 調整這天按了幾次「整趟換一版」。這趟那一頁（TripScreen）看到數字變了才換：
    /// 清單要翻一下再攤開的那份（PlanFlip）在它手上，而且要等半頁收起來才看得到翻
    private(set) var shuffleAsk: Int = 0
    /// 按了「整趟換一版」，等半頁收完
    @ObservationIgnored private var shuffleWaits: Bool = false
    /// 這趟的設定按了照新的重排、要請 AI 排，等半頁收完
    @ObservationIgnored private var wholeWaits: Bool = false

    func open(_ next: SheetReq) {
        shuffleWaits = false
        wholeWaits = false
        req = next
    }

    func close() {
        req = nil
    }

    /// 「整趟換一版」：先收掉半頁，收完（dismissed）才交給這趟那一頁去換
    func askShuffle() {
        shuffleWaits = true
        req = nil
    }

    /// 請 AI 重排：先收掉半頁，收完外殼才送（takeWhole），等待、同意、付費頁才不會跟半頁搶著升
    func askWhole() {
        wholeWaits = true
        req = nil
    }

    /// 半頁收完了，外殼問一次要不要請 AI 重排。問過就清掉
    func takeWhole() -> Bool {
        guard wholeWaits, req == nil else { return false }
        wholeWaits = false
        return true
    }

    /// 半頁收完了，外殼的 .sheet 叫的（RadishApp.swift）。這時候再開一張確認才開得出來，不用猜要等多久
    func dismissed() {
        guard shuffleWaits, req == nil else { return }
        shuffleWaits = false
        shuffleAsk += 1
    }
}

/// 照要求顯示對應的那一張卡。每張卡自己從環境拿 AppStore 和 Sheets
struct SheetRouter: View {
    let req: SheetReq

    var body: some View {
        switch req {
        case .reply:
            ReplySheet()
        case .map(let day):
            MapSheet(day: day)
        case .nearby(let day):
            NearbySheet(day: day)
        case .move(let id):
            MoveSheet(id: id)
        case .add(let day, let part):
            AddSheet(day: day, part: part)
        case .locate(let id):
            AddSheet(locate: id)
        case .settings(let part):
            TripSettingsSheet(parts: [part])
        case .harvest(let id, let fresh):
            HarvestSheet(id: id, fresh: fresh)
        case .shareTrip:
            ShareTripSheet()
        case .pasteTrip(let day):
            PasteTripSheet(day: day)
        case .stopMenu(let id):
            StopMenuSheet(id: id)
        case .stopSwap(let id):
            StopSwapSheet(id: id)
        case .stopDrop(let id):
            StopDropSheet(id: id)
        case .bookTime(let id):
            BookTimeSheet(id: id)
        case .daySheet(let day):
            DaySheet(day: day)
        case .orderDay(let day):
            OrderDaySheet(day: day)
        }
    }
}
