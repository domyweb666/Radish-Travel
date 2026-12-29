// 出發前先辦哪幾件、哪天前；辦好的東西在旅途中哪一天用得到（2026-12-21，.uiux/09-出發前任務線-2026-12-21/規格.md）。
// 日期只用 Book.swift、Remind.swift 已經算得出來的，算不出來的寫「出發前」，不編。
// 勾是使用者自己打的，app 沒有查證：只講打了勾的用得到，不講成確認過；沒打勾的在旅途中不提。
// 畫面在 PrepBefore.swift、TodayScreen.swift、TodayReadyCard.swift、TripNextStop.swift。
import Foundation

/* ---------- 出發前：先辦哪幾件 ---------- */

/// 行李箱那一頁最上面列幾件
let PREP_STEPS_SHOWN: Int = 3

/// 還沒辦的一件。id 是存勾的鍵（b_p6、c1）
struct PrepStep: Identifiable, Equatable, Sendable {
    var id: String
    /// 做什麼：訂「昌德宮與後苑」、填電子入境卡、看一下護照到期日
    var title: String
    /// 哪天：12/18（五）9:00 開賣（台灣時間）、12/20（日）填就來得及。沒有日期的是「出發前」
    var when: String
    /// 這一件的日期：開賣、網路賣到、去的那天、入境卡哪天可以填。算不出來是 nil。今日用它挑今天辦得了的（prepTodayStep）
    var on: String?
}

/// 沒有日期的那幾件寫的字
let PREP_NO_DATE: String = "出發前"

/// 這趟還沒辦的，現在辦得了的排前面：
/// 1. 電子入境卡，到了可以填的那天才排最前面
/// 2. 要先訂的站，跟下面「這趟要先訂的」同一個順序（bookUrgent）：已經開賣的、還沒開賣的、不知道哪天開賣的
/// 3. 要辦的、行李，照檢查表的順序
/// 4. 還不能填的電子入境卡
/// 只是說明的（入境卡要填紙本的那段時間也算）、過了公告期限要再查的（lateChecks）不列：後面那種行李箱那一頁最上面已經整段講了
func prepSteps(
    _ trip: Trip, _ checks: [String: Bool], _ today: String, now: Date? = nil,
    _ c: SeoulChecked = SeoulChecked.shared, list: [CheckItem]? = nil,
    fact: (String) -> PlaceFact? = factOf
) -> [PrepStep] {
    let list: [CheckItem] = list ?? checklistOf(trip)
    var out: [PrepStep] = []
    var seen: Set<String> = []
    let rows: [BookRow] = bookPlan(trip, checks, today, now: now, fact: fact).filter { (r: BookRow) -> Bool in
        return !r.checked && r.stop.status == StopStatus.kept && r.visit >= today
    }
    for r in bookUrgent(rows, today) {
        guard seen.insert(r.stop.id).inserted else { continue }
        out.append(bookStep(r, today))
    }
    let late: Set<String> = Set(lateChecks(trip.start, checks, c).map { (x: LateCheck) -> String in x.id })
    let todo: [CheckItem] = list.filter { (r: CheckItem) -> Bool in r.group == .todo }
    let pack: [CheckItem] = list.filter { (r: CheckItem) -> Bool in r.group == .pack }
    var card: PrepStep? = nil
    // 可辦可不辦的不催
    for r in todo + pack where checks[r.id] != true && r.opt != true {
        if late.contains(r.id) || checkInfoOnly(r.id, trip.start, c) { continue }
        if r.id == CARD_ID {
            card = cardStep(trip.start, today, c)
            continue
        }
        out.append(PrepStep(id: r.id, title: checkTitle(r), when: PREP_NO_DATE, on: nil))
    }
    guard let card else { return out }
    return cardOpen(trip.start, today, c) ? [card] + out : out + [card]
}

/// 「今天」或「12/18（五）」，太遠的帶年份
private func stepDay(_ on: String, _ today: String) -> String {
    return on == today ? "今天" : fmtDayFar(on, today: today)
}

/// 要先訂的一站。還沒開賣的寫哪天開賣；開賣了的寫網路賣到哪天，沒有分網路和現場的寫哪天去。
/// 不知道哪天開賣的沒有日期。免費取消到哪天是取消的期限，跟哪天前要訂沒有關係，這裡不寫
private func bookStep(_ r: BookRow, _ today: String) -> PrepStep {
    var step: PrepStep = PrepStep(
        id: bookKey(r.stop.id), title: "訂「\(suitcaseStopName(r.stop.n))」", when: PREP_NO_DATE, on: nil)
    if r.stage == BookStage.notYet {
        guard let on = r.openOn else { return step }
        step.on = on
        step.when = bookOpenText(r, today)
        return step
    }
    guard r.stage == BookStage.open else { return step }
    if let on = r.onlineUntil, on >= today {
        step.on = on
        step.when = "網路賣到\(gap(on, today))"
    } else {
        step.on = r.visit
        step.when = "\(bookOpenText(r, today))，\(stepDay(r.visit, today))要去"
    }
    return step
}

/// 接在中文後面的日期：「今天」不空格，數字開頭的空一格
private func gap(_ on: String, _ today: String) -> String {
    return on == today ? "今天" : " " + stepDay(on, today)
}

/// 電子入境卡可以填了沒。跟提醒同一天（cardFillDay）
private func cardOpen(_ start: String, _ today: String, _ c: SeoulChecked) -> Bool {
    return cardFillDay(start, c) <= today
}

/// 電子入境卡：還不能填的寫哪天填就來得及（那天填，不管幾點到都在 72 小時內），可以填了換一句。
/// 官網停用剛結束那幾天到的，多講一句不能填就填紙本
private func cardStep(_ start: String, _ today: String, _ c: SeoulChecked) -> PrepStep {
    let from: String = cardFillDay(start, c)
    let open: Bool = cardOpen(start, today, c)
    if cardMode(start, c) == .retry {
        let day: String = open ? "現在" : stepDay(from, today)
        return PrepStep(
            id: CARD_ID, title: "填電子入境卡", when: "\(day)再試線上填，還不能填就填紙本", on: open ? today : from)
    }
    if open {
        return PrepStep(id: CARD_ID, title: "填電子入境卡", when: "現在可以填，抵達前填好", on: today)
    }
    return PrepStep(id: CARD_ID, title: "填電子入境卡", when: "\(stepDay(from, today))填就來得及", on: from)
}

/// 檢查表那一條在「先辦這幾件」和今日叫什麼：一句短的、接得進句子的話（做法同 Suitcase.swift 的 suitcaseLook）。
/// 清單多了一條、這裡還沒配的，用原句第一個標點前面那段
private func checkTitle(_ r: CheckItem) -> String {
    switch r.id {
    case "c1": return "填電子入境卡"
    case "c2": return "查 K-ETA 要不要辦"
    case "c3": return "看一下護照到期日"
    case "c4": return "帶轉接頭"
    case "c5": return "買好 eSIM 或網卡"
    case "c6": return "保好旅遊險"
    case "c7": return "換一點韓元"
    case "c8": return "準備交通卡"
    case "c9": return "帶行動電源和暖暖包"
    case "c10": return "裝好 Naver 地圖"
    case "c11": return "把訂房和機票的確認信存在手機"
    case "c12": return "帶常用藥"
    case "c13": return "看天氣決定衣服"
    case "c14": return "在台灣先註冊 Kakao T"
    default:
        let marks: CharacterSet = CharacterSet(charactersIn: "：。，")
        let head: String = r.text.components(separatedBy: marks).first ?? r.text
        return head.isEmpty ? r.text : head
    }
}

/// 這趟有沒有要先訂的站。沒有的話不說「都訂好了」，沒有的事不講成做完了
private func prepHasBooks(_ trip: Trip) -> Bool {
    return allItems(trip).contains { (x: Found) -> Bool in needsBook(x.it) }
}

/// 今日、還沒出發、沒有要訂的了：今天辦得了的第一件。還不能填的入境卡不算，可以填的那天下面的提醒會講
func prepTodayStep(_ steps: [PrepStep], _ today: String) -> PrepStep? {
    return steps.first { (x: PrepStep) -> Bool in
        guard let on = x.on else { return true }
        return on <= today
    }
}

/// 今日那一句：接下來辦哪一件。沒有日期的寫出發前弄好就行；有日期的（入境卡可以填了）用那一件自己的話。
/// 這趟本來就沒有要先訂的，就不說都訂好了
func prepTodayLine(_ trip: Trip, _ step: PrepStep) -> String {
    let head: String = prepHasBooks(trip) ? "要先訂的都訂好了。" : ""
    let tail: String = step.on == nil ? "出發前弄好就行" : step.when
    return "\(head)接下來：\(step.title)，\(tail)。"
}

/// 今日、還沒出發、今天一件都沒有：這趟本來就沒有要先訂的，一樣不說都訂好了
func prepTodayIdle(_ trip: Trip) -> String {
    return prepHasBooks(trip) ? "要先訂的都訂好了，今天沒有要做的。" : "今天沒有要做的。"
}

/// 明天就到、電子入境卡還沒打勾：今日最要緊多這一句。其他日子、打了勾是 nil。
/// 官網停用要填紙本的，打過勾也講：那個勾是線上填的，用不到
func cardDueLine(
    _ trip: Trip, _ checks: [String: Bool], _ today: String, _ c: SeoulChecked = SeoulChecked.shared
) -> String? {
    guard trip.hasPack, diffDays(today, trip.start) == 1 else { return nil }
    let end: String = cardPauseEnd(c) ?? ""
    switch cardMode(trip.start, c) {
    case .paper:
        return "電子入境卡官網公告維護到 \(end)，在機上或抵達後填紙本就好。"
    case .retry:
        if checks[CARD_ID] == true { return nil }
        return "電子入境卡 \(end)後再試線上填，還不能填就在機上或抵達後填紙本。"
    case .online:
        return checks[CARD_ID] == true ? nil : "電子入境卡還沒打勾，抵達前要線上填好。"
    }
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

/// 人已經入境了：走完了、旅途中第 2 天起、第 1 天去過一站。入境要填的、官方頁那幾條用不到了。
/// 第 1 天還沒去過任何一站的可能還在路上，留著
func entryOver(_ t: Trip, _ phase: Phase?) -> Bool {
    switch phase {
    case .done?: return true
    case .trip(let day)?:
        return day > 1 || dayStops(t, day).contains { (x: Found) -> Bool in x.it.status == .pulled }
    case .plan?, nil: return false
    }
}

/// 最後一天收行李容易忘在房間的。行動電源另外講
private let HOME_BAG: [String] = ["c4", "c12"]
private let POWER_BANK_ID: String = "c9"

/// 抵達那天，打了勾用得到的。入境卡要填紙本的那段時間，以前打的勾不算（suitcaseOf 不放）。不是第 1 天、一個都沒勾是空的。人已經在市區了就收掉：
/// 今天去過一站，或是上午就到、現在已經晚上（第一站排在晚上、或沒有按去過了的，不會掛一整天）。
/// 上午到的下午還留著：班機中午前落地，過海關、買票進市區常常過了中午。hour 是 ChatClock 的小時，過了半夜是 24 到 27
func arrivalReady(
    _ trip: Trip, _ checks: [String: Bool], _ phase: Phase?, hour: Int,
    _ c: SeoulChecked = SeoulChecked.shared, list: [CheckItem]? = nil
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
    list: [CheckItem]? = nil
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
