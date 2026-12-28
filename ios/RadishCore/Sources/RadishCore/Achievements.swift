// 成就：走到一個，行李箱上就多一張貼紙。2026-12-10 多米：「加入成就系統」；2026-12-28 他選了行李箱貼紙，換成這 22 個。
// 清單和字照 .uiux/16-成就重做-2026-12-28/成就清單.md。貼紙的圖叫 Stickers/<id>，畫面在 app 的 Screens/AchievementsScreen.swift。
// 鐵則「不做成癮機制」：沒有連續天數、排行、稀有、限時，花錢也不會多拿到。
// 數到多少全部從存檔現有的行程算，復原、刪掉一趟，數字跟著變。
// 只有「哪天拿到、看過了沒」多存一筆（AppState.stickers），由 syncStickers 跟著數字補上或拿掉。
import Foundation

/// 成就頁分的五類，照畫面的順序
enum StickerGroup: String, CaseIterable, Sendable {
    case been, play, kept, before, secret

    var title: String {
        switch self {
        case .been: return "走到哪"
        case .play: return "吃喝玩"
        case .kept: return "留下來的"
        case .before: return "出門前"
        case .secret: return "秘密"
        }
    }
}

struct Milestone: Identifiable, Hashable, Sendable {
    let id: String
    let group: StickerGroup
    let title: String
    let detail: String  // 怎樣拿到
    let have: Int
    let goal: Int
    var done: Bool { have >= goal }
    /// 秘密的，拿到之前不講是什麼
    var hidden: Bool { group == .secret && !done }
}

/// 一張拿到的貼紙，存在 AppState.stickers，用成就的代號記
struct StickerMark: Codable, Hashable, Sendable {
    var on: String?  // 拿到那天，YYYY-MM-DD。更新上來之前就達成的不知道是哪天，不寫
    var n: Int  // 第幾個拿到的，行李箱上照這個排
    var seen: Bool  // 點開看過了
}

/* ---------- 數到多少 ---------- */

/// 去過的一站。現在這趟、放一邊的從行程拿，收起來的從 items 拿，不會重複
private struct Visit {
    let c: Cat
    let day: Int?
}

/// 還在排的：現在這趟、放一邊的
private func openTrips(_ s: AppState) -> [Trip] {
    var trips: [Trip] = s.shelf.map { (x: Shelved) -> Trip in x.trip }
    if let t = s.trip { trips.insert(t, at: 0) }
    return trips
}

/// 每一趟去過的站，一趟一包
private func visitsByTrip(_ s: AppState) -> [[Visit]] {
    let open: [[Visit]] = openTrips(s).map { (t: Trip) -> [Visit] in
        let been: [Found] = allItems(t).filter { (x: Found) -> Bool in x.it.status == .pulled }
        return been.map { (x: Found) -> Visit in Visit(c: x.it.c, day: x.s.day) }
    }
    let kept: [[Visit]] = s.baskets.map { (b: Basket) -> [Visit] in
        b.items.map { (x: BasketItem) -> Visit in Visit(c: x.c, day: x.day) }
    }
    return open + kept
}

private func hasWords(_ say: String?) -> Bool {
    return !(say ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
}

/// 站上的照片幾張、幾站寫了那一句。收起來的趟，去過的站看 items，沒去的站看留著的那份行程
private func notesOf(_ s: AppState) -> (photos: Int, said: Int) {
    var photos: Int = 0
    var said: Int = 0
    func add(_ list: [String]?, _ say: String?) {
        photos += list?.count ?? 0
        if hasWords(say) { said += 1 }
    }
    for t in openTrips(s) {
        for x in allItems(t) { add(x.it.photos, x.it.say) }
    }
    for b in s.baskets {
        for x in b.items { add(x.photos, x.say) }
        for x in basketLeft(b) { add(x.it.photos, x.it.say) }
    }
    return (photos: photos, said: said)
}

/// 有排出來的趟數：現在這趟、放一邊的、收起來的。開好了、一站都還沒有的不算排出來
func plannedCount(_ s: AppState) -> Int {
    let open: Int = openTrips(s).filter { (t: Trip) -> Bool in !allItems(t).isEmpty }.count
    return open + s.baskets.count
}

/// 同一天去過最多幾站。一趟一趟分開數
private func bestDay(_ trips: [[Visit]]) -> Int {
    var best: Int = 0
    for list in trips {
        var byDay: [Int: Int] = [:]
        for x in list {
            guard let day = x.day else { continue }
            byDay[day, default: 0] += 1
        }
        best = max(best, byDay.values.max() ?? 0)
    }
    return best
}

/// 收起來、有去過的站的趟裡，最長的一趟幾天
private func longestTrip(_ s: AppState) -> Int {
    let days: [Int] = s.baskets.filter { (b: Basket) -> Bool in !b.items.isEmpty }
        .map { (b: Basket) -> Int in b.days ?? b.trip?.days ?? 0 }
    return days.max() ?? 0
}

/// 同一個城市收起來過幾趟，最多的那個
private func sameCity(_ world: [WorldCountry]) -> Int {
    var best: Int = 0
    for country in world {
        for city in country.cities {
            let kept: Int = city.trips.filter { (t: WorldTrip) -> Bool in t.basketId != nil }.count
            best = max(best, kept)
        }
    }
    return best
}

/// 旅行牌五題答了幾題。四種旅行各一副，看答最多的那一副
private func cardsPicked(_ s: AppState) -> Int {
    var decks: [TravelPicks] = [travelPicks(s)]
    for (kind, st) in s.kindSettings { decks.append(travelPicks(from: st, kind: kind)) }
    let counts: [Int] = decks.map { (p: TravelPicks) -> Int in
        let answered: [Bool] = [p.who != nil, p.why != nil, p.food != nil, p.stay != nil, p.pace != nil]
        return answered.filter { (yes: Bool) -> Bool in yes }.count
    }
    return counts.max() ?? 0
}

func milestones(_ s: AppState) -> [Milestone] {
    let trips: [[Visit]] = visitsByTrip(s)
    let been: [Visit] = trips.flatMap { (list: [Visit]) -> [Visit] in list }
    let pulled: Int = been.count
    var cats: [Cat: Int] = [:]
    for x in been { cats[x.c, default: 0] += 1 }

    let notes: (photos: Int, said: Int) = notesOf(s)
    // 花費和代購都在行程裡，收起來的看留著的那份行程
    let books: [Trip] = openTrips(s) + s.baskets.compactMap { (b: Basket) -> Trip? in b.trip }
    let bought: Int = books.reduce(0) { (n: Int, t: Trip) -> Int in
        n + (t.errands ?? []).filter { (e: Errand) -> Bool in e.done }.count
    }
    let spent: Int = books.reduce(0) { (n: Int, t: Trip) -> Int in n + (t.spend?.count ?? 0) }
    let world: [WorldCountry] = worldOf(s)
    let cities: Int = world.reduce(0) { (n: Int, c: WorldCountry) -> Int in n + c.cities.count }

    var out: [Milestone] = []
    func add(_ group: StickerGroup, _ id: String, _ title: String, _ detail: String, _ have: Int, _ goal: Int) {
        out.append(Milestone(id: id, group: group, title: title, detail: detail, have: have, goal: goal))
    }
    add(.been, "pull-1", "第一站", "去過 1 站", pulled, 1)
    add(.been, "pull-30", "腿好痠", "去過 30 站", pulled, 30)
    add(.been, "pull-100", "鞋底磨平", "去過 100 站", pulled, 100)
    add(.been, "city-3", "三座城市", "去過 3 個城市", cities, 3)
    add(.been, "country-3", "出國三次", "去過 3 個國家", world.count, 3)
    add(.been, "again-2", "又來了", "同一個城市去 2 趟", sameCity(world), 2)
    add(.been, "long-7", "放長假", "一趟玩滿 7 天", longestTrip(s), 7)

    add(.play, "eat-10", "吃貨", "去過 10 個吃的地方", cats[.eat] ?? 0, 10)
    add(.play, "cafe-5", "續命咖啡", "去過 5 家咖啡店", cats[.cafe] ?? 0, 5)
    add(.play, "nature-5", "有山有海", "去過 5 個看自然的地方", cats[.nature] ?? 0, 5)
    add(.play, "art-5", "看展的人", "去過 5 個看展的地方", cats[.art] ?? 0, 5)
    add(.play, "night-5", "還不想睡", "去過 5 個晚上去的地方", cats[.night] ?? 0, 5)
    add(.play, "shop-5", "逛到腳軟", "去過 5 個買東西的地方", cats[.shop] ?? 0, 5)

    add(.kept, "photo-1", "第一張照片", "在一站放 1 張照片", notes.photos, 1)
    add(.kept, "photo-50", "相簿滿了", "放了 50 張照片", notes.photos, 50)
    add(.kept, "say-30", "寫了 30 句", "30 站寫了那一句", notes.said, 30)
    add(.kept, "spend-20", "都有記帳", "記了 20 筆花費", spent, 20)
    add(.kept, "errand-5", "替人跑腿", "代購買到 5 樣", bought, 5)

    add(.before, "plan-1", "排好第一趟", "排出 1 趟行程", plannedCount(s), 1)
    add(.before, "card-5", "我的旅行牌", "選好五張旅行牌", cardsPicked(s), 5)

    add(.secret, "later-5", "留一點下次", "「下次再來」放了 5 站", s.seeds.count, 5)
    add(.secret, "day-5", "一天跑五站", "同一天去過 5 站", bestDay(trips), 5)
    return out
}

/* ---------- 拿到那天、看過了沒 ---------- */

/// 存檔變動之後比對一次：新達成的記下來，變成沒達成的（復原、刪掉一趟）整筆拿掉。回這次新拿到的代號，照清單的順序。
/// - quiet 是安靜補記：讀檔、換回備份、復原時用。不算新拿到，也不知道是哪天，所以不寫日期。
///   從來沒記過的（stickers 是 nil，更新上來的人）一律照這個做
/// - lost 是這次打開 app 之後拿掉的那幾筆。按復原又達成的放回原本那一筆，日期才不會變
@discardableResult
func syncStickers(
    _ d: inout AppState, today: String, quiet: Bool, lost: inout [String: StickerMark]
) -> [String] {
    let hush: Bool = quiet || d.stickers == nil
    let got: [String] = milestones(d).filter { (m: Milestone) -> Bool in m.done }.map { (m: Milestone) -> String in m.id }
    var marks: [String: StickerMark] = d.stickers ?? [:]
    for id in Array(marks.keys) where !got.contains(id) {
        lost[id] = marks[id]
        marks[id] = nil
    }
    let used: [Int] = (Array(marks.values) + Array(lost.values)).map { (m: StickerMark) -> Int in m.n }
    var next: Int = (used.max() ?? 0) + 1
    var fresh: [String] = []
    for id in got where marks[id] == nil {
        let old: StickerMark? = lost.removeValue(forKey: id)
        if hush, let old {
            marks[id] = old
            continue
        }
        marks[id] = StickerMark(on: hush ? nil : today, n: next, seen: hush)
        next += 1
        if !hush { fresh.append(id) }
    }
    if d.stickers != marks { d.stickers = marks }
    return fresh
}

/// 貼在行李箱上的：拿到的，先拿到的在前面
func stickersOnCase(_ list: [Milestone], _ marks: [String: StickerMark]?) -> [Milestone] {
    let got: [(at: Int, m: Milestone)] = list.enumerated().compactMap {
        (i: Int, m: Milestone) -> (at: Int, m: Milestone)? in
        guard m.done else { return nil }
        // 沒記到的排最後，照清單的順序
        return (at: (marks?[m.id]?.n ?? 10_000) * 100 + i, m: m)
    }
    return got.sorted { (a, b) -> Bool in a.at < b.at }.map { (x) -> Milestone in x.m }
}

/// 拿到了還沒點開看過
func stickerIsNew(_ m: Milestone, _ marks: [String: StickerMark]?) -> Bool {
    guard m.done, let mark = marks?[m.id] else { return false }
    return !mark.seen
}

/* ---------- 畫面上的字 ---------- */

/// 名稱。秘密的拿到之前不講
func stickerTitle(_ m: Milestone) -> String {
    return m.hidden ? "？？？" : m.title
}

/// 怎樣拿到。秘密的拿到之前不講
func stickerHow(_ m: Milestone) -> String {
    return m.hidden ? "先不說" : m.detail
}

/// 走到哪。例：12 / 30。拿到的、秘密的、只要一個的不寫
func stickerCount(_ m: Milestone) -> String? {
    if m.done || m.hidden || m.goal <= 1 { return nil }
    return "\(m.have) / \(m.goal)"
}

/// 一格下面那一行：拿到的寫怎樣拿到，沒拿到的寫走到哪
func stickerNote(_ m: Milestone) -> String {
    return stickerCount(m) ?? stickerHow(m)
}

/// 拿到那天。例：2026/12/28 拿到。不知道是哪天的不寫
func stickerDay(_ mark: StickerMark?) -> String? {
    guard let on = mark?.on else { return nil }
    return "\(on.replacingOccurrences(of: "-", with: "/")) 拿到"
}

/// 念給 VoiceOver 的。例：腿好痠，去過 30 站，還沒拿到，現在 12 / 30
func stickerSpoken(_ m: Milestone, _ mark: StickerMark?) -> String {
    var parts: [String] = [stickerTitle(m), stickerHow(m)]
    if m.done {
        parts.append(stickerDay(mark) ?? "拿到了")
    } else {
        parts.append("還沒拿到")
        if let count = stickerCount(m) { parts.append("現在 \(count)") }
    }
    return parts.joined(separator: "，")
}

/// 成就頁標題下面那一行。只寫貼了幾張，不寫總共幾張（寫了分母是在催人收集）
func milestoneLine(_ list: [Milestone]) -> String {
    let n: Int = list.filter { (m: Milestone) -> Bool in m.done }.count
    return n == 0 ? "行李箱上還沒有貼紙" : "行李箱上貼了 \(n) 張"
}

/// 「我」那一列右邊的字。例：7 張。有還沒看過的：7 張・有新的
func milestoneValue(_ list: [Milestone], _ marks: [String: StickerMark]?) -> String {
    let n: Int = list.filter { (m: Milestone) -> Bool in m.done }.count
    if n == 0 { return "還沒有" }
    let fresh: Bool = list.contains { (m: Milestone) -> Bool in stickerIsNew(m, marks) }
    return fresh ? "\(n) 張・有新的" : "\(n) 張"
}

/// 上面滑下來那一條。例：拿到新貼紙：腿好痠
func stickerNews(_ list: [Milestone]) -> String {
    if list.count == 1, let one = list.first { return "拿到新貼紙：\(one.title)" }
    return "拿到 \(list.count) 張新貼紙"
}
