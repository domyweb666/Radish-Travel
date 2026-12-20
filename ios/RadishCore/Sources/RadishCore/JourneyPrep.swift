// 出發前先辦哪幾件、哪天前；辦好的東西在旅途中哪一天用得到（2026-12-21，.uiux/09-出發前任務線-2026-12-21/規格.md）。
// 日期只用 Book.swift、Remind.swift 已經算得出來的，算不出來的寫「出發前」，不編。
// 勾是使用者自己打的，app 沒有查證：只講打了勾的用得到，不講成確認過；沒打勾的在旅途中不提。
// 畫面在 PrepBefore.swift、TodayScreen.swift、TodayReadyCard.swift、TripNextStop.swift。
import Foundation

/* ---------- 出發前：先辦哪幾件 ---------- */

/// 檢查這趟最上面列幾件
let PREP_STEPS_SHOWN: Int = 3

/// 還沒辦的一件。id 是存勾的鍵（b_p6、c1）
struct PrepStep: Identifiable, Equatable, Sendable {
    var id: String
    /// 做什麼：訂「昌德宮與後苑」、填電子入境卡、看一下護照到期日
    var title: String
    /// 哪天：12/18（五）9:00 開賣（台灣時間）。沒有日期的是「出發前」
    var when: String
    /// 排先後用的日期。算不出來是 nil
    var on: String?
}

/// 沒有日期的那幾件寫的字
let PREP_NO_DATE: String = "出發前"

/// 這趟還沒辦的，有日期的照日期排在前面，沒有日期的照原本的順序（要先訂的、要辦的、行李）接在後面。
/// 只是說明的、過了公告期限要再查的（lateChecks）不列：後面那種檢查這趟最上面已經整段講了
func prepSteps(
    _ trip: Trip, _ checks: [String: Bool], _ today: String, now: Date? = nil,
    _ c: SeoulChecked = SeoulChecked.shared, list: [CheckItem] = CHECKLIST,
    fact: (String) -> PlaceFact? = factOf
) -> [PrepStep] {
    var out: [PrepStep] = []
    var seen: Set<String> = []
    for r in bookPlan(trip, checks, today, now: now, fact: fact) {
        if r.checked || r.stop.status != StopStatus.kept || r.visit < today { continue }
        guard seen.insert(r.stop.id).inserted else { continue }
        out.append(bookStep(r, today))
    }
    let late: Set<String> = Set(lateChecks(trip.start, checks, c).map { (x: LateCheck) -> String in x.id })
    let todo: [CheckItem] = list.filter { (r: CheckItem) -> Bool in r.group == .todo }
    let pack: [CheckItem] = list.filter { (r: CheckItem) -> Bool in r.group == .pack }
    for r in todo + pack where checks[r.id] != true {
        if late.contains(r.id) || checkInfoOnly(r.id, trip.start, c) { continue }
        out.append(r.id == CARD_ID ? cardStep(trip.start, today) : PrepStep(
            id: r.id, title: checkHead(r.text), when: PREP_NO_DATE, on: nil))
    }
    let order: [Int] = Array(out.indices).sorted { (a: Int, b: Int) -> Bool in
        switch (out[a].on, out[b].on) {
        case (let x?, let y?): return x == y ? a < b : x < y
        case (_?, nil): return true
        case (nil, _?): return false
        case (nil, nil): return a < b
        }
    }
    return order.map { (i: Int) -> PrepStep in out[i] }
}

/// 「今天」或「12/18（五）」，太遠的帶年份
private func stepDay(_ on: String, _ today: String) -> String {
    return on == today ? "今天" : fmtDayFar(on, today: today)
}

/// 要先訂的一站。還沒開賣的看哪天開賣；開賣了的看網路賣到哪天、免費取消到哪天，先到的先講；
/// 都沒有就看哪天去。不知道哪天開賣、也沒有期限的沒有日期
private func bookStep(_ r: BookRow, _ today: String) -> PrepStep {
    var step: PrepStep = PrepStep(
        id: bookKey(r.stop.id), title: "訂「\(suitcaseStopName(r.stop.n))」", when: PREP_NO_DATE, on: nil)
    if r.stage == BookStage.notYet {
        guard let on = r.openOn else { return step }
        step.on = on
        step.when = bookOpenText(r, today)
        return step
    }
    var due: [(on: String, text: String)] = []
    if let on = r.onlineUntil, on >= today { due.append((on: on, text: "網路賣到\(gap(on, today))")) }
    if let on = r.decideOn, on >= today { due.append((on: on, text: "免費取消到\(gap(on, today))")) }
    var first: (on: String, text: String)? = nil
    for x in due {
        if let f = first, f.on <= x.on { continue }
        first = x
    }
    if let first {
        step.on = first.on
        step.when = first.text
    } else if r.stage == BookStage.open {
        step.on = r.visit
        step.when = "\(bookOpenText(r, today))，\(stepDay(r.visit, today))要去"
    }
    return step
}

/// 接在中文後面的日期：「今天」不空格，數字開頭的空一格
private func gap(_ on: String, _ today: String) -> String {
    return on == today ? "今天" : " " + stepDay(on, today)
}

/// 電子入境卡：哪天起可以填。跟提醒同一天（抵達前 2 天，不管幾點到都在 72 小時內）
private func cardStep(_ start: String, _ today: String) -> PrepStep {
    let from: String = addDays(start, -CARD_AHEAD)
    if from > today {
        return PrepStep(id: CARD_ID, title: "填電子入境卡", when: "\(stepDay(from, today))起可以填", on: from)
    }
    return PrepStep(id: CARD_ID, title: "填電子入境卡", when: "現在可以填，抵達前填好", on: today)
}

/// 檢查表那一條第一個標點前面那段：「換錢：先帶少量韓元…」→ 換錢
private func checkHead(_ text: String) -> String {
    let head: String = text.components(separatedBy: CharacterSet(charactersIn: "：。，")).first ?? text
    return head.isEmpty ? text : head
}

/// 今日、還沒出發、沒有要訂的了：接下來辦哪一件。這趟本來就沒有要先訂的，就不說都訂好了
func prepTodayLine(_ trip: Trip, _ step: PrepStep) -> String {
    let hasBooks: Bool = allItems(trip).contains { (x: Found) -> Bool in needsBook(x.it) }
    return "\(hasBooks ? "要先訂的都訂好了。" : "")接下來：\(step.title)，出發前弄好就行。"
}

/// 明天就到、電子入境卡還沒打勾：今日最要緊多這一句。其他日子、打了勾是 nil
func cardDueLine(_ trip: Trip, _ checks: [String: Bool], _ today: String) -> String? {
    guard diffDays(today, trip.start) == 1, checks[CARD_ID] != true else { return nil }
    return "電子入境卡還沒打勾，抵達前要線上填好。"
}

/* ---------- 旅途中：辦好的用得到的那一天 ---------- */

/// 打了勾、今天用得到的一樣
struct ReadyItem: Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var kind: SuitcaseKind
    /// 用在哪裡
    var use: String
}

/// 抵達那天用得到的，照用到的先後
private let ARRIVAL_USES: [(id: String, use: String)] = [
    (id: CARD_ID, use: "入境時要用"),
    (id: "c5", use: "落地後上網用"),
    (id: "c7", use: "第一天付交通費"),
    (id: "c8", use: "搭公車、地鐵用"),
]

/// 最後一天收行李容易忘在房間的。行動電源另外講
private let HOME_BAG: [String] = ["c4", "c12"]
private let POWER_BANK_ID: String = "c9"

/// 抵達那天，打了勾用得到的。不是第 1 天、一個都沒勾是空的。人已經在市區了就收掉：
/// 今天去過一站，或是上午就到、現在已經晚上（第一站排在晚上、或沒有按去過了的，不會掛一整天）。
/// 上午到的下午還留著：班機中午前落地，過海關、買票進市區常常過了中午。hour 是現在幾點（nowHour）
func arrivalReady(
    _ trip: Trip, _ checks: [String: Bool], _ phase: Phase?, hour: Int,
    _ c: SeoulChecked = SeoulChecked.shared, list: [CheckItem] = CHECKLIST
) -> [ReadyItem] {
    guard case .trip(let day)? = phase, day == 1 else { return [] }
    if trip.arrive == .am && partAt(hour) == .eve { return [] }
    let been: Bool = dayStops(trip, day).contains { (x: Found) -> Bool in x.it.status == .pulled }
    if been { return [] }
    let packed: [SuitcaseItem] = suitcaseOf(trip, checks, c, list: list).items
    var out: [ReadyItem] = []
    for u in ARRIVAL_USES {
        guard let x = packed.first(where: { (p: SuitcaseItem) -> Bool in p.id == u.id }) else { continue }
        out.append(ReadyItem(id: x.id, name: x.name, kind: x.kind, use: u.use))
    }
    return out
}

/// 最後一天那張卡的行李那一行：「收行李時看一眼：轉接頭、常用藥。行動電源要手提，不能託運。」
/// 只講打了勾（帶來了）的。不是最後一天、都沒勾是 nil
func homeBagLine(
    _ trip: Trip, _ checks: [String: Bool], _ phase: Phase?, _ c: SeoulChecked = SeoulChecked.shared,
    list: [CheckItem] = CHECKLIST
) -> String? {
    guard case .trip(let day)? = phase, day >= trip.days else { return nil }
    let packed: [SuitcaseItem] = suitcaseOf(trip, checks, c, list: list).items
    let names: [String] = packed.filter { (x: SuitcaseItem) -> Bool in HOME_BAG.contains(x.id) }
        .map { (x: SuitcaseItem) -> String in x.name }
    var line: String = names.isEmpty ? "" : "收行李時看一眼：\(names.joined(separator: "、"))。"
    if packed.contains(where: { (x: SuitcaseItem) -> Bool in x.id == POWER_BANK_ID }) {
        line += "行動電源要手提，不能託運。"
    }
    return line.isEmpty ? nil : line
}

/// 要先訂、而且使用者標訂好了的站。不用先訂的，就算留著以前的勾也不算
func stopBooked(_ it: Stop, _ checks: [String: Bool]) -> Bool {
    return needsBook(it) && checks[bookKey(it.id)] == true
}
