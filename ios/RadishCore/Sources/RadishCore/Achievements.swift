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
    let asked: Int = s.aiLog.values.reduce(0, +)
    var errandTrips: [Trip] = s.shelf.map { (x: Shelved) -> Trip in x.trip }
    if let t = s.trip { errandTrips.append(t) }
    errandTrips += s.baskets.compactMap { (b: Basket) -> Trip? in b.trip }
    let bought: Int = errandTrips.reduce(0) { (n: Int, t: Trip) -> Int in
        n + (t.errands ?? []).filter { $0.done }.count
    }
    let spent: Int = errandTrips.reduce(0) { (n: Int, t: Trip) -> Int in n + (t.spend?.count ?? 0) }
    let world: [WorldCountry] = worldOf(s)
    let cities: Int = world.reduce(0) { (n: Int, c: WorldCountry) -> Int in n + c.cities.count }

    return [
        Milestone(id: "plan-1", title: "排好第一趟", detail: "排出一趟行程", have: plannedCount(s), goal: 1),
        Milestone(id: "pull-1", title: "拔起第一根", detail: "在行程裡拔起一站，算去過了", have: pulled, goal: 1),
        Milestone(id: "pull-30", title: "走過 30 站", detail: "拔起來的站加起來 30 站", have: pulled, goal: 30),
        Milestone(id: "say-10", title: "留下 10 句", detail: "10 站寫了那一句", have: said, goal: 10),
        Milestone(id: "photo-1", title: "第一張照片", detail: "在一站加一張照片", have: photos, goal: 1),
        Milestone(id: "photo-20", title: "20 張照片", detail: "照片加起來 20 張", have: photos, goal: 20),
        Milestone(id: "ask-20", title: "問 AI 20 句", detail: "問 AI 而且有回的，加起來 20 句", have: asked, goal: 20),
        Milestone(id: "spend-1", title: "記第一筆花費", detail: "在花費裡記一筆", have: spent, goal: 1),
        Milestone(id: "errand-5", title: "幫買到 5 樣", detail: "代購清單勾了 5 樣買到了", have: bought, goal: 5),
        Milestone(id: "done-1", title: "收起第一趟", detail: "把一趟收進去過的旅行", have: s.baskets.count, goal: 1),
        Milestone(id: "done-3", title: "收起三趟", detail: "去過的旅行有 3 趟", have: s.baskets.count, goal: 3),
        Milestone(id: "city-3", title: "去過 3 個城市", detail: "去過的地方有 3 個城市", have: cities, goal: 3),
        Milestone(id: "country-3", title: "去過 3 個國家", detail: "去過的地方有 3 個國家", have: world.count, goal: 3),
    ]
}

/// 例：已達成 4 / 13
func milestoneLine(_ list: [Milestone]) -> String {
    "已達成 \(list.filter { $0.done }.count) / \(list.count)"
}
