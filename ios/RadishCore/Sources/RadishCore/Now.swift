// 用講的改行程時，AI 要知道「現在」：還沒出發、旅途中第幾天幾點、還是已經回來了。
// 旅途中已經過去的時段、已經去過的站，AI 和本機指令都不准動。
// 這個檔是 SwiftUI 版才有的，mobile/ 沒有對應的 TS。
import Foundation

/// 按下送出那一刻：這趟在哪個階段、幾點幾分。
/// 旅途中過了半夜到 4 點前還算前一天，小時接著數：凌晨 1 點是 25（chatClock 換好的）
struct ChatClock: Equatable, Sendable {
    var phase: Phase
    var hour: Int
    var minute: Int
}

/// 旅途中的現在。part 是現在所在的時段，它之前的時段算已經過了。clock 是手機上看到的時間（凌晨 1 點是 01:05）
struct TripNow: Equatable, Sendable {
    var day: Int
    var part: Part
    var clock: String
}

/// 幾點算哪個時段：中午 12 點前上午，下午 6 點前下午，之後晚上
func partAt(_ hour: Int) -> Part {
    if hour < 12 { return Part.am }
    if hour < 18 { return Part.pm }
    return Part.eve
}

/// UI 測試用：把「現在幾點」固定在這個小時（0 到 23）。nil 是照手機的時間，正式版一直是 nil。
/// 只有 UI 測試的場景會設（App/UITestScenes.swift）。全 app 拿現在幾點都走 nowHour，才不會一半固定一半照真的時間
nonisolated(unsafe) var PINNED_HOUR: Int? = nil

/// 現在幾點（0 到 23）。PINNED_HOUR 有值就回它；沒有就照手機當地的時區和日曆算（Calendar.current，跟原本 chatClock 一樣）
func nowHour(_ date: Date = Date()) -> Int {
    if let pinned = PINNED_HOUR { return max(0, min(23, pinned)) }
    return Calendar.current.component(.hour, from: date)
}

/// 手機的時鐘：今天的第幾分鐘，0 到 1439。開賣、訂票這種照真的日期看的用這個，不要用 clockAt（過了半夜會超過 1440）
func nowMinute(_ date: Date = Date()) -> Int {
    return nowHour(date) * 60 + Calendar.current.component(.minute, from: date)
}

/// 用手機當地時間組一個 ChatClock。小時走 nowHour（UI 測試可以固定），分鐘照手機。
/// phase 要用 phaseNow 算的：旅途中 4 點前它還是前一天，這裡的小時就加 24，時段、開到幾點、末班都照前一天晚上算
func chatClock(_ phase: Phase, _ date: Date = Date()) -> ChatClock {
    let minutes: Int = nowMinute(date)
    var hour: Int = minutes / 60
    if case .trip = phase, hour < LAST_NIGHT_UNTIL { hour += 24 }
    return ChatClock(phase: phase, hour: hour, minute: minutes % 60)
}

private func nowPad(_ n: Int) -> String {
    return n < 10 ? "0\(n)" : "\(n)"
}

/// 不在旅途中就是 nil
func tripNow(_ c: ChatClock?) -> TripNow? {
    guard let c = c else { return nil }
    guard case .trip(let day) = c.phase else { return nil }
    return TripNow(day: day, part: partAt(c.hour), clock: "\(nowPad(c.hour % 24)):\(nowPad(c.minute))")
}

private func partIndex(_ p: Part) -> Int {
    return PARTS.firstIndex(of: p) ?? 0
}

/// 這個時段是不是已經過了。現在所在的時段不算過（還能換、還能留白）
func slotPast(_ now: TripNow?, _ day: Int, _ part: Part) -> Bool {
    guard let n = now else { return false }
    if day < n.day { return true }
    if day > n.day { return false }
    return partIndex(part) < partIndex(n.part)
}

/// 這個時段還能不能排東西進去（移進去、加進去）。能回 nil，不能回原因。用講的和移站共用這一句
func slotPastWhy(_ now: TripNow?, _ day: Int, _ part: Part) -> String? {
    if slotPast(now, day, part) { return "第 \(day) 天\(PART[part] ?? "")已經過了，不能再排" }
    return nil
}

/// 這一天有沒有不能整天搬的東西：過去的時段，或去過的站
func dayFrozen(_ t: Trip, _ now: TripNow?, _ day: Int) -> Bool {
    for p in PARTS where slotPast(now, day, p) { return true }
    return dayStops(t, day).contains { (x: Found) -> Bool in x.it.status == .pulled }
}

/// 下一站是哪一站（站的 id）：今天（now 那一天）還沒去過、排的時段也還沒過的第一站。
/// 時段已經過了的站（下午打開、上午那站沒按）不當下一站，另外在 pastStops 裡。
/// 不在旅途中（now 是 nil）、今天沒排站、都去過了、剩下的時段都過了是 nil。
/// 下一站卡（Components/TripNextStop.swift）和這趟清單的「下一站」小標只照這裡挑
func nextStopId(_ t: Trip, _ now: TripNow?) -> String? {
    guard let n = now else { return nil }
    let hit: Found? = dayStops(t, n.day).first { (x: Found) -> Bool in
        x.it.status == .kept && !slotPast(n, n.day, x.s.part)
    }
    return hit?.it.id
}

/// 今天排的時段已經過了、還沒去過的站，照清單的順序。不在旅途中是空的。
/// 下一站卡把它們收成一行「上午排的 1 站還沒標去過」，不當下一站
func pastStops(_ t: Trip, _ now: TripNow?) -> [Found] {
    guard let n = now else { return [] }
    return dayStops(t, n.day).filter { (x: Found) -> Bool in
        x.it.status == .kept && slotPast(n, n.day, x.s.part)
    }
}

/// 剛去過的那一站：今天排在最後面的那個已經去過的站，而且還沒寫一句。
/// 寫了一句、去了更後面的站（換成那一站）、隔天（now 換了一天）都不再是它。不在旅途中是 nil
func justVisited(_ t: Trip, _ now: TripNow?) -> Found? {
    guard let n = now else { return nil }
    let last: Found? = dayStops(t, n.day).last { (x: Found) -> Bool in x.it.status == .pulled }
    guard let hit = last else { return nil }
    let said: String = hit.it.say ?? ""
    return said.isEmpty ? hit : nil
}

/// "17:30" → 分鐘。過半夜的 25:00 也收。寫得不對是 nil
private func nowClockMinutes(_ text: String) -> Int? {
    let bits: [String] = text.components(separatedBy: ":")
    guard bits.count == 2, let h = Int(bits[0]), let m = Int(bits[1]) else { return nil }
    guard h >= 0 && h <= 48 && m >= 0 && m < 60 else { return nil }
    return h * 60 + m
}

/// 那天的開放時段（"09:00-17:30" 這種）照現在幾點看，是不是 within 分鐘內就要關了。
/// 看的是現在這一段、或接下來最近的那一段幾點關；今天的都關完了也算。時段寫得不對、沒有時段是 false
func closesSoon(_ spans: [String], hour: Int, minute: Int, within: Int = 120) -> Bool {
    let at: Int = hour * 60 + minute
    var ends: [Int] = []
    for span in spans {
        let bits: [String] = span.components(separatedBy: "-")
        guard bits.count == 2, let to = nowClockMinutes(bits[1]) else { return false }
        ends.append(to)
    }
    if ends.isEmpty { return false }
    let left: [Int] = ends.filter { (to: Int) -> Bool in to > at }.sorted()
    guard let next = left.first else { return true }
    return at >= next - within
}

/// 這趟的今天第幾分鐘。過了半夜還算同一天，會超過 1440
func clockAt(_ c: ChatClock) -> Int {
    return c.hour * 60 + c.minute
}

/// 最後入場、末場那一句照現在看是不是過了：過了就在後面接「（過了）」。
/// 一句裡剛好一個時間才看；好幾個時間、分平日週末或月份的（「平日 22:00 最後點餐」）不知道講的是不是今天，照原句
func lastLineNow(_ line: String, _ at: Int) -> String {
    for word in ["平日", "週", "月"] where line.contains(word) { return line }
    let parts: [String] = line.components(separatedBy: CharacterSet(charactersIn: "0123456789:").inverted)
    let times: [Int] = parts.compactMap { (x: String) -> Int? in nowClockMinutes(x) }
    guard times.count == 1, let last = times.first, at >= last else { return line }
    return line + "（過了）"
}

/// 這一句講的是末場，而且現在已經過了。看得出過了沒的規則跟 lastLineNow 一樣，講不準的當還沒過
func lastShowPassed(_ line: String, _ at: Int) -> Bool {
    return line.contains("末場") && lastLineNow(line, at) != line
}

/// 下一站卡的今天開放那一行：「今天 9:00 開到 17:30・最後入場 16:30」。
/// 只在兩種時候有：2 小時內就要關了，或那天有最後入場、末場這類時間；其他時候是 nil（卡上不畫）。
/// 那天不開、算不出開到幾點（dayOpen 是 nil）也是 nil。最後入場那幾句用資料原句，不自己算；
/// 現在已經過了的接「（過了）」
func todayOpenLine(
    _ f: PlaceFact, _ iso: String, _ clock: ChatClock, _ c: SeoulChecked = SeoulChecked.shared
) -> String? {
    guard let open = dayOpen(f, iso, c) else { return nil }
    let spans: [String] = dayTimes(f, iso, c) ?? []
    let soon: Bool = closesSoon(spans, hour: clock.hour, minute: clock.minute)
    if !soon && open.last.isEmpty { return nil }
    let at: Int = clockAt(clock)
    let last: [String] = open.last.map { (x: String) -> String in lastLineNow(x, at) }
    let bits: [String] = ["今天 \(open.hours)"] + last
    return bits.joined(separator: "・")
}

/// 第 3 天的日期，例如 12/6（六）
func tripDayLabel(_ t: Trip, _ day: Int) -> String {
    return fmtDay(addDays(t.start, day - 1))
}

/// 提示詞裡講「現在」的那一段
func nowLine(_ t: Trip, _ c: ChatClock?) -> String {
    guard let c = c else { return "" }
    switch c.phase {
    case .plan(let daysToGo):
        if daysToGo <= 0 { return "現在是出發那天的凌晨，還沒出發。" }
        return "現在還沒出發，離出發還有 \(daysToGo) 天。"
    case .done:
        return "這趟已經回來了。"
    case .trip(let day):
        let n: TripNow? = tripNow(c)
        let clock: String = n?.clock ?? ""
        let part: String = PART[need: partAt(c.hour)]
        if c.hour >= 24 {
            return "現在是旅途中第 \(day) 天 \(tripDayLabel(t, day))的深夜，剛過半夜，時鐘是 \(clock)，還算第 \(day) 天\(part)。"
        }
        return "現在是旅途中第 \(day) 天 \(tripDayLabel(t, day)) \(clock)，\(part)。"
    }
}
