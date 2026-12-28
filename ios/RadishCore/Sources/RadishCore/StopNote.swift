// 使用者自己寫在一站上的：幾點到（Stop.clock）、備註（Stop.memo）、要不要先訂（Stop.mustBook）。2026-12-29 客群模擬的卡點。
// 時間只拿來顯示，不排順序、不算趕不趕得上。移到別的時段、別天就清掉（withoutClock），不留過期的時間。
import Foundation

/// 備註最多打幾個字。貼行程讀進來的不截
let STOP_MEMO_MAX: Int = 500

/// 換到別的時段或別天的那一站：自己寫的幾點到不算數了
func withoutClock(_ it: Stop) -> Stop {
    var out: Stop = it
    out.clock = nil
    return out
}

/// 自己寫的時間是那天第幾分鐘，給滾輪停在哪用：「17:00」「10:00–11:30」看開頭那個。看不出來是 nil
func stopClockMinutes(_ clock: String) -> Int? {
    let rule: String = "[0-9]{1,2}:[0-5][0-9]"
    var found: Int? = nil
    if let hit = clock.range(of: rule, options: .regularExpression) {
        found = bookMinutes(String(clock[hit]))
    } else if let hit = clock.range(of: "[0-9]{1,2}(?=\\s*點)", options: .regularExpression), let h = Int(clock[hit]) {
        found = h < 24 ? h * 60 + (clock.contains("半") ? 30 : 0) : nil
    }
    guard let minutes = found else { return nil }
    let low: String = clock.lowercased()
    let late: Bool = ["下午", "傍晚", "晚上", "pm"].contains { (w: String) -> Bool in low.contains(w) }
    return late && minutes < 12 * 60 ? minutes + 12 * 60 : minutes
}

/// 記下幾點到和備註，空的就是清掉。回提示條那一句；找不到那一站是 nil。呼叫端用 act(undoable: true) 包起來
func setStopNote(_ d: inout AppState, _ id: String, clock: String?, memo: String) -> String? {
    guard var trip = d.trip, let x = findItem(trip, id) else { return nil }
    let text: String = memo.trimmingCharacters(in: .whitespacesAndNewlines)
    trip.slots[x.si].items[x.ii].clock = clock
    trip.slots[x.si].items[x.ii].memo = text.isEmpty ? nil : text
    d.trip = trip
    if clock == nil && text.isEmpty { return "「\(x.it.n)」的時間和備註清掉了。" }
    return "「\(x.it.n)」的時間和備註記下來了。"
}

/* ---------- 自己標要先訂 ---------- */

/// 標要先訂，或拿掉自己標的。資料包的站也能標（needsBook 先看 mustBook）；拿掉之後照資料包原本的
func markNeed(_ it: inout Stop, _ on: Bool) {
    it.mustBook = on ? true : nil
    it.b = on ? true : nil
}

/// 「不用先訂」給不給按：自己標的、資料包裡沒有的站才給。資料包說要訂的不給
func canUnneed(_ it: Stop) -> Bool {
    if !needsBook(it) { return false }
    return it.mustBook == true || !PLACES.contains { (p: Place) -> Bool in p.id == it.id }
}

/// 標要先訂或拿掉。回提示條那一句；找不到那一站是 nil。呼叫端用 act(undoable: true) 包起來
func setStopNeed(_ d: inout AppState, _ id: String, _ on: Bool) -> String? {
    guard var trip = d.trip, let x = findItem(trip, id) else { return nil }
    markNeed(&trip.slots[x.si].items[x.ii], on)
    d.trip = trip
    return on ? "「\(x.it.n)」標成要先訂，行李箱裡看得到。" : "「\(x.it.n)」不用先訂了。"
}

/* ---------- 行李箱那一頁最上面那句 ---------- */

/// 這趟有沒有標要先訂的站。去過的也算
func tripHasBooks(_ trip: Trip) -> Bool {
    return allItems(trip).contains { (x: Found) -> Bool in needsBook(x.it) }
}

let NO_BOOKS_LINE: String = "沒有標要先訂的站"

/// 旅途中：還有幾站沒標訂好。一站都沒標過要先訂的，不講都好了；過了那天還沒標的也不算好了
func bookLeftLine(_ trip: Trip, _ checks: [String: Bool], today: String) -> String {
    let left: Int = unbookedOf(trip, checks, today: today).count
    if left > 0 { return "還沒標訂好 \(left) 站" }
    if !tripHasBooks(trip) { return NO_BOOKS_LINE }
    return unbookedOf(trip, checks).isEmpty ? "要訂的都好了" : "接下來沒有要訂的"
}

/// 出發前，要辦的都打勾了那一句
func prepClearLine(_ trip: Trip) -> String {
    return tripHasBooks(trip) ? "要訂的、要辦的都好了" : "要辦的都好了，\(NO_BOOKS_LINE)"
}
