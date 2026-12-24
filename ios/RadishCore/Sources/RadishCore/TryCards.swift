// 今天試試看（2026-12-24 介面重新規劃片 11，.uiux/13-介面重新規劃-2026-12-23/實作分工.md）：旅途中翻一張小事來做的牌。
// 牌庫在 Resources/trycards.json，包在 app 裡，沒網路照樣翻。牌的字照試玩稿（.uiux/11-旅途牌-2026-12-23/index.html）原文搬，
// 48 張都在檔裡，第一版實際出 28 張，扣掉的兩種在 tryCardsFor：
//   帶韓文句子的 9 張：韓文和念法還沒請人核對，不出。核對完、畫面補上韓文那一塊才放。
//   公園、住的地方兩個場合的 11 張：規格只畫了六個場合，不出。
// 牌上寫的是建議，不是保證，所以牌沒有等級、不計張數、不留相簿。只記今天翻過哪幾張（AppState.tryToday），隔天就從頭來。
// 純函式，不碰畫面。SwiftUI 版才有，mobile/ 沒有對應的 TS。
import Foundation

/// 人在哪。存的字跟試玩稿一樣
enum TryPlace: String, Codable, CaseIterable, Sendable {
    case market, eat, street, ride, cafe, park, queue, room
}

/// 第一版畫面上的六個場合，照規格的順序。公園、住的地方先不出
let TRY_PLACES: [TryPlace] = [.market, .street, .eat, .cafe, .ride, .queue]

/// 場合在膠囊上的字
func tryPlaceName(_ at: TryPlace) -> String {
    switch at {
    case .market: return "市場"
    case .eat: return "餐廳"
    case .street: return "街上"
    case .ride: return "車上"
    case .cafe: return "咖啡廳"
    case .park: return "公園"
    case .queue: return "排隊中"
    case .room: return "住的地方"
    }
}

/// 牌上的韓文句子：韓文、念法、意思。還沒核對過，帶這個的牌第一版不出
struct TryKorean: Codable, Hashable, Sendable {
    var text: String
    var say: String
    var mean: String
}

/// 一張牌。欄位名字跟試玩稿一樣（at 在哪、sc 哪張場景圖、t 標題、how 怎麼做）
struct TryCard: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var at: TryPlace
    var sc: String  // 場景圖的代號。app 還沒有場景圖，先留著
    var t: String
    var how: String
    var two: Bool?  // 兩個人才有
    var seoul: Bool?  // 只在有整理好資料的城市出（現在只有首爾）
    var kr: TryKorean?
    var tw: String?  // 不在首爾時「怎麼做」換成這一句
}

enum TryDeck {
    /// 打包在 app 裡的整副牌。讀不到就是空的，今日那一列不出現，不讓 app 開不起來
    static let all: [TryCard] = load()

    private static func load() -> [TryCard] {
        #if SWIFT_PACKAGE
            let bundle = Bundle.module
        #else
            let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: "trycards", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let cards = try? JSONDecoder().decode([TryCard].self, from: data)
        else { return [] }
        return cards
    }
}

/// 這趟會出的牌。帶韓文的、六個場合以外的不出；只在首爾出的看 hasPack；兩個人的牌看這趟的幾個人
func tryCardsFor(_ trip: Trip, _ all: [TryCard] = TryDeck.all) -> [TryCard] {
    let pack: Bool = trip.hasPack
    let people: Int = trip.people
    return all.filter { (k: TryCard) -> Bool in
        if k.kr != nil { return false }
        if !TRY_PLACES.contains(k.at) { return false }
        if k.seoul == true && !pack { return false }
        if k.two == true && people < 2 { return false }
        return true
    }
}

/// 牌上「怎麼做」那一句。不在首爾、牌又有另外寫的就用那一句
func tryHow(_ k: TryCard, _ trip: Trip) -> String {
    if !trip.hasPack, let tw = k.tw { return tw }
    return k.how
}

/// 今天翻過哪幾張。只記這趟的這一天，隔天就當成沒有；沒有張數、沒有累積
struct TryToday: Codable, Hashable, Sendable {
    var on: String  // 這趟的哪一天，YYYY-MM-DD
    var trip: String?  // 哪一趟（Trip.id）
    var at: TryPlace?  // 上次選的場合
    var seen: [String] = []  // 今天看過的牌，抽的時候排後面
    var done: [String] = []  // 今天按了「做了」的，今天不再出
    var later: String?  // 按了「等一下再做」的那一張，下次打開先出它
}

/// 這趟今天的紀錄。存的不是這一趟、不是這一天就從頭來
func tryTodayOf(_ s: AppState, _ trip: Trip, _ day: String) -> TryToday {
    if let x = s.tryToday, x.on == day, x.trip == trip.id { return x }
    return TryToday(on: day, trip: trip.id)
}

/// 這個場合今天還能出的牌：做了的不再出
func tryPool(_ cards: [TryCard], _ at: TryPlace, _ today: TryToday) -> [TryCard] {
    return cards.filter { (k: TryCard) -> Bool in
        k.at == at && !today.done.contains(k.id)
    }
}

/// 抽一張。last 是現在手上那張，換一張時不會再抽到它。沒看過的先出；這個場合都看過了就重洗（看過的紀錄清掉）。
/// 兩個人以上時，兩個人的牌多出一點（試玩稿的規則）。沒有別張可以出回 nil。
/// roll 拿到幾張候選，回 0 到那個數減一：平常是亂數，測試給固定的
func tryDraw(
    _ cards: [TryCard], _ at: TryPlace, _ today: inout TryToday, last: String?, people: Int,
    roll: (Int) -> Int
) -> TryCard? {
    let pool: [TryCard] = tryPool(cards, at, today)
    let rest: [TryCard] = pool.filter { (k: TryCard) -> Bool in k.id != last }
    var fresh: [TryCard] = rest.filter { (k: TryCard) -> Bool in !today.seen.contains(k.id) }
    if fresh.isEmpty {
        let here: [String] = pool.map { (k: TryCard) -> String in k.id }
        today.seen.removeAll { (id: String) -> Bool in here.contains(id) }
        fresh = rest
    }
    var bag: [TryCard] = []
    for k in fresh {
        bag.append(k)
        if people >= 2 && k.two == true {
            bag.append(k)
            bag.append(k)
        }
    }
    if bag.isEmpty { return nil }
    let i: Int = max(0, min(bag.count - 1, roll(bag.count)))
    return bag[i]
}

/// 這張翻開看過了
func trySeen(_ today: inout TryToday, _ id: String) {
    if !today.seen.contains(id) { today.seen.append(id) }
}

/// 做了：收掉這張，今天不再出。等一下再做留的是它也一起清掉
func tryDone(_ today: inout TryToday, _ id: String) {
    if !today.done.contains(id) { today.done.append(id) }
    if today.later == id { today.later = nil }
}

/// 等一下再做留著的那一張。牌不在這趟會出的裡面、或今天做過了，就當成沒有
func tryHeld(_ cards: [TryCard], _ today: TryToday) -> TryCard? {
    guard let id = today.later, !today.done.contains(id) else { return nil }
    return cards.first { (k: TryCard) -> Bool in k.id == id }
}
