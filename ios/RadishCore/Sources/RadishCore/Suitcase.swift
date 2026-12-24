// 出發前的行李箱（2026-12-20 手感修正第 2 項）：行李箱那一頁上面做好的事，一件一件放進箱子。
// 這裡只算箱子裡有什麼、做完了沒，畫面在 Components/SuitcaseCard.swift。
// 來源是現有的三種勾：標訂好的要先訂的站、打勾的要辦的事、打勾的行李。清單上沒有的不會出現。
// 只數放進去的：不給總數、不給還差幾件。
import Foundation

/// 箱子裡那樣東西畫哪個圖示
enum SuitcaseKind: String, CaseIterable, Sendable {
    case ticket, meal
    case card, passport, sim, insurance, money, transit, map, mail, taxi
    case plug, battery, medicine, clothes
    /// 清單以後多了一條、還沒配圖示的
    case other
}

/// 箱子裡的一樣東西。id 就是存勾的鍵（b_p6、c1），打勾前後不會變
struct SuitcaseItem: Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var kind: SuitcaseKind
}

/// 箱子現在的樣子
struct Suitcase: Equatable, Sendable {
    /// 放進去的。順序固定：要先訂的站照行程，再來要辦的、行李照清單
    var items: [SuitcaseItem]
    /// 這趟有沒有要先訂的站。沒有的話，空箱子那句不提標訂好
    var hasBooks: Bool
    /// 要先訂的站都標訂好了。這趟沒有要先訂的站時是 false，沒有的事不講成做完了
    var booksDone: Bool
    /// 清單上的都做完了
    var allDone: Bool
}

/// 照這趟和打的勾算出箱子。件數的算法跟 checkLeft 一樣：只是說明的那條（checkInfoOnly）不算，
/// 入境卡要填紙本的那段時間，以前打的勾也不放進來。
/// list 是檢查表，平常照這趟的城市（checklistOf），測試可以換掉
func suitcaseOf(
    _ trip: Trip, _ checks: [String: Bool], _ c: SeoulChecked = SeoulChecked.shared,
    list: [CheckItem]? = nil
) -> Suitcase {
    let list: [CheckItem] = list ?? checklistOf(trip)
    var items: [SuitcaseItem] = []
    var seen: Set<String> = []
    var hasBooks: Bool = false
    for x in allItems(trip) where needsBook(x.it) {
        hasBooks = true
        let key: String = bookKey(x.it.id)
        // 同一站排了兩次，勾是同一個，只放一件
        guard checks[key] == true, seen.insert(key).inserted else { continue }
        let eat: Bool = x.it.c == .eat || x.it.c == .cafe
        items.append(SuitcaseItem(id: key, name: suitcaseStopName(x.it.n), kind: eat ? .meal : .ticket))
    }
    let booked: Bool = !items.isEmpty
    let todo: [CheckItem] = list.filter { (r: CheckItem) -> Bool in r.group == .todo }
    let pack: [CheckItem] = list.filter { (r: CheckItem) -> Bool in r.group == .pack }
    for r in todo + pack where checks[r.id] == true && !checkInfoOnly(r.id, trip.start, c) {
        let look: (name: String, kind: SuitcaseKind) = suitcaseLook(r)
        items.append(SuitcaseItem(id: r.id, name: look.name, kind: look.kind))
    }
    let left: CheckLeft = checkLeft(trip, checks, c, list: list)
    return Suitcase(
        items: items, hasBooks: hasBooks,
        booksDone: booked && left.stops == 0,
        allDone: !items.isEmpty && left.stops == 0 && left.todo == 0 && left.pack == 0)
}

/// 箱子畫得下幾樣就回幾樣，順序不變。剛放進去的那一樣（latest）排在後面畫不到時，換掉最後一格，打了勾才看得到它進去
func suitcaseShown(_ items: [SuitcaseItem], _ limit: Int, latest: String?) -> [SuitcaseItem] {
    guard limit > 0 else { return [] }
    if items.count <= limit { return items }
    var out: [SuitcaseItem] = Array(items.prefix(limit))
    guard let latest, !out.contains(where: { (x: SuitcaseItem) -> Bool in x.id == latest }) else { return out }
    if let one = items.first(where: { (x: SuitcaseItem) -> Bool in x.id == latest }) {
        out[limit - 1] = one
    }
    return out
}

/// VoiceOver 念的那一句
func suitcaseSpoken(_ s: Suitcase) -> String {
    if s.items.isEmpty { return "行李箱，還沒放東西。" + suitcaseHint(s) }
    let names: [String] = s.items.map { (x: SuitcaseItem) -> String in x.name }
    return "行李箱，放進 \(s.items.count) 件：\(names.joined(separator: "、"))"
}

/// 空箱子裡那一句：怎麼放進去
func suitcaseHint(_ s: Suitcase) -> String {
    return s.hasBooks ? "在下面打勾、標訂好，東西就會放進來。" : "在下面打勾，東西就會放進來。"
}

/// 站名後面括號裡的說明不寫進箱子：「明洞的名店韓定食（挑一間）」只留前面
func suitcaseStopName(_ name: String) -> String {
    let head: String = name.components(separatedBy: "（").first ?? name
    return head.isEmpty ? name : head
}

/// 檢查表那一條在箱子裡叫什麼、畫什麼。名字都是那一條原句裡有的字（SuitcaseTests 會對）。
/// 清單多了一條、這裡還沒配的，用原句第一個標點前面那段
private func suitcaseLook(_ r: CheckItem) -> (name: String, kind: SuitcaseKind) {
    switch r.id {
    case "c1": return (name: "電子入境卡", kind: .card)
    case "c2": return (name: "K-ETA", kind: .card)
    case "c3": return (name: "護照", kind: .passport)
    case "c4": return (name: "轉接頭", kind: .plug)
    case "c5": return (name: "網卡", kind: .sim)
    case "c6": return (name: "旅遊險", kind: .insurance)
    case "c7": return (name: "韓元", kind: .money)
    case "c8": return (name: "交通卡", kind: .transit)
    case "c9": return (name: "行動電源", kind: .battery)
    case "c10": return (name: "Naver 地圖", kind: .map)
    case "c11": return (name: "確認信", kind: .mail)
    case "c12": return (name: "常用藥", kind: .medicine)
    case "c13": return (name: "衣服", kind: .clothes)
    case "c14": return (name: "Kakao T", kind: .taxi)
    default:
        let marks: CharacterSet = CharacterSet(charactersIn: "：，。、（")
        let head: String = r.text.components(separatedBy: marks).first ?? r.text
        return (name: head.isEmpty ? r.text : head, kind: .other)
    }
}
