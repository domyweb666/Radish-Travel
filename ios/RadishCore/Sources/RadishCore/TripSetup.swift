// 開一趟和這趟的設定共用的規則（2026-12-29，客群模擬的卡點）：幾個人、哪幾段沒空、中途換住的地方可以選哪一天、
// 改了「這趟特別想要的」那句。純函式，不碰畫面。住處照哪一天算在 Stays.swift。
import Foundation

/// 一趟最多幾個人
let TRIP_PEOPLE_MAX: Int = 20

/* ---------- 哪幾段沒空 ---------- */

/// 第 day 天這個時段沒空（開會、跟人有約）
func busyAt(_ list: [TripBusy]?, _ day: Int, _ part: Part) -> Bool {
    return (list ?? []).contains { (x: TripBusy) -> Bool in x.day == day && x.part == part }
}

/// 存之前整理：照先後排、不重複，不在這趟裡的、本來就在路上的不留。都沒有是 nil
func busyClean(
    _ list: [TripBusy]?, days: Int, arrive: Part, leave: Part, early: Bool = false
) -> [TripBusy]? {
    var out: [TripBusy] = []
    for day in stride(from: 1, through: days, by: 1) {
        for part in endsOpenParts(days, arrive, leave, day, early: early) where busyAt(list, day, part) {
            out.append(TripBusy(day: day, part: part))
        }
    }
    return out.isEmpty ? nil : out
}

/// 「第 2 天上午、第 3 天下午」。沒有是空字串
func busyText(_ list: [TripBusy]?) -> String {
    let words: [String] = (list ?? []).map { (x: TripBusy) -> String in "第 \(x.day) 天\(PART[need: x.part])" }
    return words.joined(separator: "、")
}

/// 改哪幾段沒空，行程不重排：原本排在那裡的站一站都不動，回傳那幾站的名字（只算這次新加的時段）。
/// 空著的沒空時段記成留白，不會叫他加站；取消沒空的，沒有資料的城市變回空著
@discardableResult
func setBusy(_ t: inout Trip, _ list: [TripBusy]?) -> [String] {
    let was: [TripBusy]? = t.busy
    let own: Bool = !t.hasPack
    t.busy = list
    var kept: [String] = []
    for si in t.slots.indices where t.slots[si].off != true {
        let s: Slot = t.slots[si]
        let before: Bool = busyAt(was, s.day, s.part)
        let after: Bool = busyAt(list, s.day, s.part)
        if before == after { continue }
        if s.items.isEmpty {
            if after || own { t.slots[si].rest = after }
        } else if after {
            kept.append(contentsOf: s.items.map { (it: Stop) -> String in it.n })
        }
    }
    return kept
}

/* ---------- 中途換住的地方 ---------- */

/// 再加一個換住的地方，從第幾天晚上起：接在最後一個後面，後面沒有了就找前面空的。都用掉了是 nil。
/// 第 1 天是第一間，最後一天不住了
func stayNextDay(_ stays: [TripStay], days: Int) -> Int? {
    if days < 3 { return nil }
    let used: Set<Int> = Set<Int>(stays.map { (x: TripStay) -> Int in x.from })
    guard let last = used.max() else { return max(2, (days + 1) / 2) }
    if last + 1 < days { return last + 1 }
    return (2..<days).first { (d: Int) -> Bool in !used.contains(d) }
}

/// 第 index 個換住的地方可以改成哪幾天。stays 照先後排好，不能跟前後那兩個同一天、也不能跳過去
func stayDayRange(_ stays: [TripStay], _ index: Int, days: Int) -> ClosedRange<Int> {
    guard stays.indices.contains(index) else { return 2...2 }
    let low: Int = index > 0 ? stays[index - 1].from + 1 : 2
    let high: Int = index + 1 < stays.count ? stays[index + 1].from - 1 : days - 1
    return low <= high ? low...high : stays[index].from...stays[index].from
}

/* ---------- 跟誰去、這趟特別想要的 ---------- */

/// 排好之後改跟誰去。選了就只講這趟的，不再講平常的我是哪一種（跟開一趟同一個規則，Trip.kindUnsaid）
func changeWho(_ t: inout Trip, _ who: [TripWho]?, _ kidAge: String?) {
    if who != t.who && who != nil { t.kindUnsaid = true }
    t.who = who
    t.kidAge = kidAge
}

/// 排好之後改了那句。對話裡講過的、照它改過的都是舊的那句，記號拿掉，不會把舊的回覆講成是回這一句的
func changeWish(_ t: inout Trip, _ chat: inout [ChatMsg], _ wish: String?) {
    if t.wish == wish { return }
    t.wish = wish
    t.wishOff = nil
    t.wishChanges = nil
    forgetWishTalk(&chat)
}

/// 對話裡標成「就是那句」的記號拿掉，字都留著
func forgetWishTalk(_ chat: inout [ChatMsg]) {
    for i in chat.indices where chat[i].wish == true { chat[i].wish = nil }
}
