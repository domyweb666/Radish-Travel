// 成就：走到某個里程碑就亮起來。2026-12-10 多米：「加入成就系統」。
// 鐵則「不做成癮機制」：只有里程碑。沒有連續天數、沒有排行榜、沒有稀有度，也不會因為沒打開而掉什麼。
// 全部從存檔現有的資料算，不另外存，所以復原、刪掉一趟之後數字會跟著變，不會亮著騙人。
import Foundation

struct Milestone: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let detail: String  // 怎樣算達成
    let have: Int
    let goal: Int
    var done: Bool { have >= goal }
}

/// 這個人所有的站：現在這趟、放一邊的、收起來的（收起來的用 items，那是去過的）
private func allStops(_ s: AppState) -> [Stop] {
    var trips: [Trip] = s.shelf.map { (x: Shelved) -> Trip in x.trip }
    if let t = s.trip { trips.insert(t, at: 0) }
    return trips.flatMap { (t: Trip) -> [Stop] in allItems(t).map { $0.it } }
}

/// 有排出來的趟數：現在這趟、放一邊的、收起來的
func plannedCount(_ s: AppState) -> Int {
    (s.trip == nil ? 0 : 1) + s.shelf.count + s.baskets.count
}

func milestones(_ s: AppState) -> [Milestone] {
    let stops: [Stop] = allStops(s)
    let kept: [BasketItem] = s.baskets.flatMap { (b: Basket) -> [BasketItem] in b.items }
    let pulled: Int = stops.filter { $0.status == .pulled }.count + kept.count
    let said: Int =
        stops.filter { !($0.say ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count
        + kept.filter { !($0.say ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count
    let photos: Int =
        stops.reduce(0) { (n: Int, x: Stop) -> Int in n + (x.photos?.count ?? 0) }
        + kept.reduce(0) { (n: Int, x: BasketItem) -> Int in n + (x.photos?.count ?? 0) }
    var errandTrips: [Trip] = s.shelf.map { (x: Shelved) -> Trip in x.trip }
    if let t = s.trip { errandTrips.append(t) }
    errandTrips += s.baskets.compactMap { (b: Basket) -> Trip? in b.trip }
    let bought: Int = errandTrips.reduce(0) { (n: Int, t: Trip) -> Int in
        n + (t.errands ?? []).filter { $0.done }.count
    }
    let spent: Int = errandTrips.reduce(0) { (n: Int, t: Trip) -> Int in n + (t.spend?.count ?? 0) }
    let world: [WorldCountry] = worldOf(s)
    let cities: Int = world.reduce(0) { (n: Int, c: WorldCountry) -> Int in n + c.cities.count }

    // 名字講白話，比喻只留「收進行李箱」那一下（詞彙表）。「問 AI 20 句」2026-12-15 拿掉：那是在催人多問
    return [
        Milestone(id: "plan-1", title: "排好第一趟", detail: "排出一趟行程", have: plannedCount(s), goal: 1),
        Milestone(id: "pull-1", title: "去過第一站", detail: "旅途中去過一站，把它收進行李箱", have: pulled, goal: 1),
        Milestone(id: "pull-30", title: "去過 30 站", detail: "去過的站加起來 30 站", have: pulled, goal: 30),
        Milestone(id: "say-10", title: "寫了 10 句", detail: "10 站寫了那一句", have: said, goal: 10),
        Milestone(id: "photo-1", title: "第一張照片", detail: "在一站加一張照片", have: photos, goal: 1),
        Milestone(id: "photo-20", title: "20 張照片", detail: "照片加起來 20 張", have: photos, goal: 20),
        Milestone(id: "spend-1", title: "記第一筆花費", detail: "在花費裡記一筆", have: spent, goal: 1),
        Milestone(id: "errand-5", title: "代購買到 5 樣", detail: "代購清單勾了 5 樣買到了", have: bought, goal: 5),
        Milestone(id: "done-1", title: "去完第一趟", detail: "有去過的站的一趟收起來了", have: s.baskets.count, goal: 1),
        Milestone(id: "done-3", title: "去完 3 趟", detail: "去過、收起來的有 3 趟", have: s.baskets.count, goal: 3),
        // 哪個城市都能開一趟，所以這兩條一直都在（以前只有首爾，要等 app 裡有 3 個城市才放）
        Milestone(id: "city-3", title: "去過 3 個城市", detail: "去過的地方有 3 個城市", have: cities, goal: 3),
        Milestone(id: "country-3", title: "去過 3 個國家", detail: "去過的地方有 3 個國家", have: world.count, goal: 3),
    ]
}

/// 成就頁排牌的順序：達成的在前面，兩邊各自照原本的順序
func milestonesInOrder(_ list: [Milestone]) -> [Milestone] {
    return list.filter { $0.done } + list.filter { !$0.done }
}

/// 牌下面那一行：走到哪。例：3 / 10；達成的寫「達成了」，不寫超過多少
func milestoneProgress(_ m: Milestone) -> String {
    return m.done ? "達成了" : "\(m.have) / \(m.goal)"
}

/// 成就頁最上面那一行。只寫達成幾個，不寫總共幾個（寫了分母是在催人收集）。例：達成了 4 個
func milestoneLine(_ list: [Milestone]) -> String {
    let n: Int = list.filter { $0.done }.count
    return n == 0 ? "還沒有達成的" : "達成了 \(n) 個"
}

/// 「我」那一列右邊的字。例：4 個
func milestoneValue(_ list: [Milestone]) -> String {
    let n: Int = list.filter { $0.done }.count
    return n == 0 ? "還沒有" : "\(n) 個"
}
