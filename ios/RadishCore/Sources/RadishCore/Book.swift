// 要先訂的站：哪天開賣、最晚哪天決定、怎麼訂，還有出發前再查一次的那一句。
// 資料在 SeoulFacts.swift，時間都是韓國時間。給人看的一律換成台灣時間，並寫明是台灣時間。
// 每個函式查資料的那一個都能換掉（fact:），測試不靠真的資料。
import Foundation

private let DAY_MINUTES: Int = 1440
private let KOREA_ZONE: Int = 9
private let TAIWAN_ZONE: Int = 8

/* ---------- 時間 ---------- */

/// "10:00" → 從 0 點起第幾分鐘。寫得不對就是 nil
func bookMinutes(_ at: String) -> Int? {
    let bits: [String] = at.components(separatedBy: ":")
    guard bits.count == 2, let h = Int(bits[0]), let m = Int(bits[1]) else { return nil }
    guard h >= 0 && h < 24 && m >= 0 && m < 60 else { return nil }
    return h * 60 + m
}

/// 第幾分鐘 → "9:00"
func bookClock(_ minutes: Int) -> String {
    let m: Int = minutes % 60
    return "\(minutes / 60):" + (m < 10 ? "0\(m)" : "\(m)")
}

/// 韓國時間換成台灣時間：早一小時，過了半夜就是前一天。時間寫得不對就是 nil
func koreaToTaiwan(_ on: String, _ at: String) -> (on: String, at: String)? {
    guard let korea = bookMinutes(at) else { return nil }
    let taiwan: Int = korea - (KOREA_ZONE - TAIWAN_ZONE) * 60
    if taiwan < 0 { return (on: addDays(on, -1), at: bookClock(taiwan + DAY_MINUTES)) }
    return (on: on, at: bookClock(taiwan))
}

/// 某個時區的那一天那一分鐘，是 1970 起算第幾秒
private func secondsOf(_ on: String, _ minutes: Int, _ zone: Int) -> Double {
    let total: Int = diffDays("1970-01-01", on) * DAY_MINUTES + minutes - zone * 60
    return Double(total) * 60
}

/// 1970 起算第幾秒，是某個時區的哪一天第幾分鐘
private func localOf(_ seconds: Double, _ zone: Int) -> (on: String, minutes: Int) {
    let total: Int = Int((seconds / 60).rounded(.down)) + zone * 60
    var days: Int = total / DAY_MINUTES
    var rest: Int = total % DAY_MINUTES
    if rest < 0 {
        rest += DAY_MINUTES
        days -= 1
    }
    return (on: addDays("1970-01-01", days), minutes: rest)
}

func koreaSeconds(_ on: String, _ minutes: Int) -> Double {
    return secondsOf(on, minutes, KOREA_ZONE)
}

func taiwanSeconds(_ on: String, _ minutes: Int) -> Double {
    return secondsOf(on, minutes, TAIWAN_ZONE)
}

func koreaLocal(_ seconds: Double) -> (on: String, minutes: Int) {
    return localOf(seconds, KOREA_ZONE)
}

func taiwanLocal(_ seconds: Double) -> (on: String, minutes: Int) {
    return localOf(seconds, TAIWAN_ZONE)
}

/// 某個時區的那一天那一分鐘，是 1970 起算第幾秒。日光節約用那一天的
func zoneSeconds(_ on: String, _ minutes: Int, _ zone: TimeZone) -> Double {
    let utc: Double = secondsOf(on, minutes, 0)
    return utc - Double(zone.secondsFromGMT(for: Date(timeIntervalSince1970: utc)))
}

/// 現在是第幾秒。沒給現在時刻就當成今天剛開始（台灣時間 0 點）
func bookNow(_ today: String, _ now: Date?) -> Double {
    if let now { return now.timeIntervalSince1970 }
    return taiwanSeconds(today, 0)
}

/* ---------- 哪天開賣、最晚哪天決定 ---------- */

/// 去的那天是 visit，哪一天開賣。at 是韓國時間，沒寫幾點是 nil。不知道哪天開賣就是 nil
func bookOpen(_ b: BookInfo, _ visit: String) -> (on: String, at: String?)? {
    var at: String? = nil
    if let text = b.opensAt, bookMinutes(text) != nil { at = text }
    if let n = b.opensDays {
        if n < 0 { return nil }
        return (on: addDays(visit, -n), at: at)
    }
    guard let day = b.opensDay, day >= 1 else { return nil }
    let parts: [Int] = visit.components(separatedBy: "-").compactMap { (x: String) -> Int? in Int(x) }
    guard parts.count == 3 else { return nil }
    var back: Int? = b.opensMonths
    // 雙數月開後面兩個月：單數月是前一個月開的，雙數月是前兩個月
    if b.opensEvenMonth == true { back = parts[1] % 2 == 0 ? 2 : 1 }
    guard let months = back, months >= 0 else { return nil }
    // 那個月沒有那一號就取最後一天
    let cells: [String?] = monthGrid(parts[0], parts[1] - months)
    let dates: [String] = cells.compactMap { (x: String?) -> String? in x }
    guard !dates.isEmpty else { return nil }
    return (on: dates[min(day, dates.count) - 1], at: at)
}

/// 最晚要決定的那天（還能免費取消的最後一天）。不知道是 nil
func bookDecide(_ b: BookInfo, _ visit: String) -> String? {
    guard let n = b.decideDays, n >= 0 else { return nil }
    return addDays(visit, -n)
}

/* ---------- 這趟要先訂的 ---------- */

private let PLACE_BOOK: [String: Bool] = Dictionary(
    PLACES.map { (p: Place) -> (String, Bool) in (p.id, p.b == true) },
    uniquingKeysWith: { (a: Bool, _: Bool) -> Bool in a })

/// 這一站要不要先訂。資料包裡有的看現在的資料，舊存檔的標記可能過時了；自己加的、AI 加的看站自己。
/// 使用者自己標要先訂的（mustBook）一定算。使用者打的勾另外存，不受這個影響
func needsBook(_ it: Stop) -> Bool {
    if it.mustBook == true { return true }
    if let now = PLACE_BOOK[it.id] { return now }
    return it.b == true
}

enum BookStage: Hashable, Sendable {
    /// 還沒開賣
    case notYet
    /// 已經開賣
    case open
    /// 不知道什麼時候開賣
    case unknown
}

/// 一個要先訂的站。開賣的日期時間已經換成台灣的
struct BookRow: Identifiable, Hashable, Sendable {
    var stop: Stop
    var day: Int
    var part: Part
    var visit: String  // 哪天去
    var stage: BookStage
    var openOn: String?  // 開賣那天
    var openAt: String?  // 台灣時間 "9:00"。沒寫幾點是 nil
    var openSeconds: Double?  // 開賣的那一刻，1970 起算第幾秒。沒寫幾點是 nil
    var how: String?
    var url: String?
    var foreigner: String?
    var cancel: String?
    var decideOn: String?
    var status: FactStatus
    var checked: Bool  // 標訂好了沒
    var onlineUntil: String? = nil  // 網路賣到哪一天。沒有分是 nil
    var onsiteAt: String? = nil  // 去的當天現場幾點起賣，韓國時間 "9:00"

    var id: String {
        return "\(day)-\(part.rawValue)-\(stop.id)"
    }
}

/// 這趟每一個要先訂的站，照行程順序。只有要先訂的（needsBook）才在這裡
func bookPlan(
    _ trip: Trip, _ checks: [String: Bool], _ today: String, now: Date? = nil,
    fact: (String) -> PlaceFact? = factOf
) -> [BookRow] {
    let clock: Double = bookNow(today, now)
    var out: [BookRow] = []
    for x in allItems(trip) where needsBook(x.it) {
        let found: PlaceFact? = fact(x.it.id)
        let visit: String = addDays(trip.start, x.s.day - 1)
        var row: BookRow = BookRow(
            stop: x.it, day: x.s.day, part: x.s.part, visit: visit, stage: BookStage.unknown,
            openOn: nil, openAt: nil, openSeconds: nil, how: nil, url: nil, foreigner: nil,
            cancel: nil, decideOn: nil, status: FactStatus.none,
            checked: checks["b_" + x.it.id] == true)
        if let f = found, let b = f.book {
            row.status = f.status
            row.how = b.how
            row.url = b.url
            row.foreigner = b.foreigner
            row.cancel = b.cancel
            row.decideOn = bookDecide(b, visit)
            row.onlineUntil = bookOnlineUntil(b, visit)
            if let at = b.onsiteAt, let m = bookMinutes(at) { row.onsiteAt = bookClock(m) }
            bookFillOpen(&row, b, today, clock)
        }
        out.append(row)
    }
    return out
}

private func bookFillOpen(_ row: inout BookRow, _ b: BookInfo, _ today: String, _ clock: Double) {
    guard let open = bookOpen(b, row.visit) else { return }
    if let at = open.at, let minutes = bookMinutes(at), let tw = koreaToTaiwan(open.on, at) {
        let seconds: Double = koreaSeconds(open.on, minutes)
        row.openOn = tw.on
        row.openAt = tw.at
        row.openSeconds = seconds
        row.stage = seconds <= clock ? BookStage.open : BookStage.notYet
        return
    }
    // 沒寫幾點：過了那天才算已經開賣
    row.openOn = open.on
    row.stage = open.on < today ? BookStage.open : BookStage.notYet
}

/* ---------- 給人看的字 ---------- */

/// 12/8，不帶星期。離今天太遠的帶年份（fmtDayFar）
private func bookMonthDay(_ iso: String, _ today: String) -> String {
    return fmtDayFar(iso, today: today).components(separatedBy: "（").first ?? iso
}

/// 第 2 天 12/8（二）上午。離今天太遠的帶年份（fmtDayFar）
func bookWhen(_ r: BookRow, _ today: String) -> String {
    return "第 \(r.day) 天 \(fmtDayFar(r.visit, today: today))\(PART[need: r.part])"
}

/// 講「開賣」「訂票頁」還是講訂位。吃的和咖啡講訂位，其他照票的講法
struct BookWords: Hashable, Sendable {
    /// 接在日期時間後面：開賣、開放訂位
    let open: String
    /// 已經開賣、已經可以訂位
    let opened: String
    /// 訂票頁、訂位頁
    let page: String
    /// 一站頁那一列的小標：開賣時間、開放訂位時間
    let time: String
}

func bookWords(_ c: Cat) -> BookWords {
    if c == .eat || c == .cafe {
        return BookWords(open: "開放訂位", opened: "已經可以訂位", page: "訂位頁", time: "開放訂位時間")
    }
    return BookWords(open: "開賣", opened: "已經開賣", page: "訂票頁", time: "開賣時間")
}

/// 網路賣到哪一天。沒有分網路和現場的是 nil
func bookOnlineUntil(_ b: BookInfo, _ visit: String) -> String? {
    guard let n = b.onlineUntilDays, n >= 0 else { return nil }
    return addDays(visit, -n)
}

/// 網路停賣前後要講的那句：「網路賣到 12/7，當天 9:00 起現場賣（當地時間）」。沒有分的是 nil
func bookOnlineText(_ b: BookInfo, _ visit: String, _ today: String) -> String? {
    guard let until = bookOnlineUntil(b, visit) else { return nil }
    var at: String? = nil
    if let text = b.onsiteAt, let m = bookMinutes(text) { at = bookClock(m) }
    return bookOnlineLine(until, at, visit, today)
}

private func bookOnlineLine(_ until: String, _ at: String?, _ visit: String, _ today: String) -> String {
    let line: String = "網路賣到 \(bookMonthDay(until, today))"
    guard let clock = at, today <= visit else { return line }
    let when: String = today == visit ? "今天" : "當天"
    return "\(line)，\(when) \(clock) 起現場賣（當地時間）"
}

/// 開賣那一句。網路已經停賣的照資料講，不說已經開賣。吃的講訂位（bookWords）
func bookOpenText(_ r: BookRow, _ today: String) -> String {
    let w: BookWords = bookWords(r.stop.c)
    if r.stage == BookStage.open {
        if let until = r.onlineUntil, until < today {
            return bookOnlineLine(until, r.onsiteAt, r.visit, today)
        }
        return w.opened
    }
    if r.stage == BookStage.unknown && r.how != nil {
        return bookHost(r.url) == nil ? "怎麼訂，在這趟點開這一站看" : "哪天\(w.open)沒查到"
    }
    guard r.stage == BookStage.notYet, let on = r.openOn else { return "\(w.time)還不知道" }
    let date: String = on == today ? "今天" : fmtDayFar(on, today: today)
    guard let at = r.openAt else { return "\(date)\(w.open)，幾點還不知道" }
    let gap: String = on == today ? " " : ""
    return "\(date)\(gap)\(at) \(w.open)（台灣時間）"
}

/// 免費取消那一句。不知道就是 nil
func bookDecideText(_ r: BookRow, _ today: String) -> String? {
    guard let on = r.decideOn else { return nil }
    return on >= today ? "免費取消到 \(bookMonthDay(on, today))" : "免費取消的期限過了"
}

/// 要先訂的那一列的說明，最多兩行。標訂好了、去過了就不用再寫開賣（下面也沒有訂票頁那一列）
func bookNote(_ r: BookRow, _ today: String) -> String {
    var first: String = bookWhen(r, today)
    if let decide = bookDecideText(r, today) { first += "・" + decide }
    if r.checked || r.stop.status == StopStatus.pulled { return first }
    return first + "\n" + bookOpenText(r, today)
}

/// 這一段下面那一行：只在有查到怎麼訂的時候出現，一站都沒查到是 nil。
/// 全是吃的講訂位頁，有票也有吃的兩個都講
func bookFooter(_ rows: [BookRow]) -> String? {
    let known: [BookRow] = rows.filter { (r: BookRow) -> Bool in r.how != nil }
    if known.isEmpty { return nil }
    let pages: [String] = ["訂票頁", "訂位頁"].filter { (p: String) -> Bool in
        known.contains { (r: BookRow) -> Bool in bookWords(r.stop.c).page == p }
    }
    let page: String = pages.isEmpty ? "訂票頁" : pages.joined(separator: "、")
    return "規則會變，訂之前以\(page)為準。"
}

/// 訂票頁的網站名。不是網址就是 nil
func bookHost(_ url: String?) -> String? {
    guard let text = url, let parts = URLComponents(string: text) else { return nil }
    guard parts.scheme == "https" || parts.scheme == "http" else { return nil }
    guard let host = parts.host, !host.isEmpty else { return nil }
    return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
}

/// 太長的不放進提醒
private let BOOK_HOW_MAX: Int = 15

/// 接在提醒後面的那一句，短的：怎麼訂。資料只寫了去哪裡（官網）就補成一句；沒寫或太長就用網站名
func bookHowText(_ r: BookRow) -> String {
    let trim: CharacterSet = CharacterSet(charactersIn: " 。\n")
    let how: String = (r.how ?? "").trimmingCharacters(in: trim)
    if how.isEmpty {
        guard let host = bookHost(r.url) else { return "" }
        return "到 \(host) 訂。"
    }
    if how.count > BOOK_HOW_MAX {
        guard let host = bookHost(r.url) else { return "怎麼訂，在這趟點開這一站看。" }
        return "到 \(host) 訂。"
    }
    let verbs: [String] = ["訂", "約", "買", "票", "排"]
    let full: Bool = verbs.contains { (v: String) -> Bool in how.contains(v) }
    if full { return how + "。" }
    let ascii: Bool = how.first?.isASCII ?? false
    return ascii ? "到 \(how) 訂。" : "到\(how)訂。"
}

/* ---------- 行李箱那一頁那一張卡 ---------- */

/// 站名旁邊的標籤：已經開賣、已經可以訂位。網路已經停賣的不算（那句照資料講在說明裡）。其他是 nil
func bookTag(_ r: BookRow, _ today: String) -> String? {
    guard r.stage == BookStage.open else { return nil }
    if let until = r.onlineUntil, until < today { return nil }
    return bookWords(r.stop.c).opened
}

/// 卡上站名下面的說明。開賣了的放成標籤（bookTag）、要打電話的下面另有一列（bookPhoneText），說明就不再寫一次
func bookCardNote(_ r: BookRow, _ today: String) -> String {
    let note: String = bookNote(r, today)
    guard !r.checked, r.stop.status == StopStatus.kept else { return note }
    let tagged: Bool = bookTag(r, today) != nil
    let phone: Bool = r.stage == BookStage.unknown && bookPhoneText(r) != nil
    guard tagged || phone else { return note }
    return note.components(separatedBy: "\n").first ?? note
}

/// 核對狀態的說法：看過官方頁、二手資料、未核對
func bookStatusWord(_ s: FactStatus) -> String {
    switch s {
    case FactStatus.official: return "看過官方頁"
    case FactStatus.second: return "二手資料"
    case FactStatus.none: return "未核對"
    }
}

/// 一段字裡有沒有電話號碼（02-317-7061 這種）
private func bookHasPhone(_ text: String) -> Bool {
    return text.range(of: "[0-9]{2,4}-[0-9]{3,4}-[0-9]{4}", options: .regularExpression) != nil
}

/// 沒有訂票頁、要打電話的：「打電話訂位，熱門日期 3 個月前開放」。這一句不帶號碼，號碼從 bookPhoneCall 拿。
/// 有訂票頁、或資料沒寫電話的是 nil
func bookPhoneText(_ r: BookRow) -> String? {
    guard bookHost(r.url) == nil, let how = r.how, bookHasPhone(how) else { return nil }
    let eat: Bool = bookWords(r.stop.c).page == "訂位頁"
    var parts: [String] = [eat ? "打電話訂位" : "打電話訂票"]
    let trim: CharacterSet = CharacterSet(charactersIn: " 。\n")
    for bit in how.components(separatedBy: "，") {
        let text: String = bit.trimmingCharacters(in: trim)
        if text.isEmpty || bookHasPhone(text) { continue }
        parts.append(text)
    }
    return parts.joined(separator: "，")
}

/// 打電話訂的那一列（可以直接撥）：做什麼（打電話訂位）、號碼（照資料寫的，例 02-317-7061）、其他要講的。
/// 有訂票頁、或資料沒寫電話的是 nil（跟 bookPhoneText 同一個條件）
func bookPhoneCall(_ r: BookRow) -> (label: String, number: String, note: String?)? {
    guard let text = bookPhoneText(r), let how = r.how else { return nil }
    guard let hit = how.range(of: "[0-9]{2,4}-[0-9]{3,4}-[0-9]{4}", options: .regularExpression) else { return nil }
    let bits: [String] = text.components(separatedBy: "，")
    let rest: String = bits.dropFirst().joined(separator: "，")
    return (label: bits.first ?? text, number: String(how[hit]), note: rest.isEmpty ? nil : rest)
}

/// 要先訂的照急迫排：
/// 1. 已經開賣的：網路只賣到哪天、哪天去，越近越前（明天就要去、網路只賣到今天的排第一）
/// 2. 還沒開賣的：越早開賣越前
/// 3. 不知道什麼時候開賣的：照去的日子
/// 4. 去的日子過了還沒標的
/// 5. 標訂好了、去過了的
/// 一樣急的照原本的順序（行程順序）。hold 是剛標訂好、提示條還在的站（stop.id）：當成還沒標，留在原位
func bookUrgent(_ rows: [BookRow], _ today: String, hold: Set<String> = []) -> [BookRow] {
    let keys: [(Int, String, Int)] = rows.map { (r: BookRow) -> (Int, String, Int) in bookRank(r, today, hold) }
    let order: [Int] = Array(rows.indices).sorted { (a: Int, b: Int) -> Bool in
        if keys[a] != keys[b] { return keys[a] < keys[b] }
        return a < b
    }
    return order.map { (i: Int) -> BookRow in rows[i] }
}

/// 要先訂的那一站存勾的鍵
func bookKey(_ stopId: String) -> String {
    return "b_" + stopId
}

/// 點左邊的圓圈：標訂好了，或改回還沒訂好。回提示條那一句
func toggleBooked(_ d: inout AppState, _ stopId: String, _ name: String) -> String {
    let key: String = bookKey(stopId)
    let was: Bool = d.checks[key] == true
    d.checks[key] = !was
    if was { return "\(name)改回還沒標訂好。" }
    // 提醒沒開的本來就不會提醒，不講「不再提醒」
    return d.remind ? "\(name)標成訂好了，不再提醒。" : "\(name)標成訂好了。"
}

/* ---------- 訂好的站自己記的時間 ---------- */

/// 使用者打的字認成幾點幾分，回「18:30」這種寫法；認不出來是 nil。
/// 認得「18:30」「18：30」「18.30」「1830」「930」「18」「18點30分」
func parseBookAt(_ text: String) -> String? {
    var t: String = text.trimmingCharacters(in: .whitespacesAndNewlines)
    for mark in ["：", ".", "點", "時"] {
        t = t.replacingOccurrences(of: mark, with: ":")
    }
    t = t.replacingOccurrences(of: "分", with: "")
    // 「18點」換完剩「18:」
    if t.hasSuffix(":") { t.removeLast() }
    var clock: String = t
    if !t.contains(":") {
        let digits: Bool = t.allSatisfy { (ch: Character) -> Bool in ch.isASCII && ch.isNumber }
        guard !t.isEmpty, t.count <= 4, digits else { return nil }
        clock = t.count <= 2 ? t + ":00" : String(t.dropLast(2)) + ":" + String(t.suffix(2))
    }
    guard let minutes = bookMinutes(clock) else { return nil }
    return bookClock(minutes)
}

/// 訂好的站的時間，「18:30」：有填訂的時間就是它，沒填就用「我的時間」（Stop.clock）。沒標訂好（stopBooked）、兩個都沒寫、存的字不對都是 nil。
/// 只拿來顯示：不拿去排順序，也不算趕不趕得上
func bookedAt(_ it: Stop, _ checks: [String: Bool]) -> String? {
    if !stopBooked(it, checks) { return nil }
    if let at = it.bookAt, let minutes = bookMinutes(at) { return bookClock(minutes) }
    return clockShown(it)
}

/// 凌晨幾點以前的時間，排在晚上的算隔天凌晨
private let BOOK_NIGHT_UNTIL: Int = 6 * 60

/// 自己記的那個時間照現在看是不是過了。那一分鐘還不算過。
/// 不在旅途中、沒標訂好、沒記時間、那一天還沒到都是 false。clock 用 chatClock（手機在當地的時間）
func bookedPast(_ t: Trip, _ it: Stop, _ checks: [String: Bool], _ clock: ChatClock?) -> Bool {
    guard let clock, case .trip(let today) = clock.phase else { return false }
    guard let x = findItem(t, it.id), let at = bookedAt(it, checks), var minutes = bookMinutes(at) else { return false }
    if x.s.day != today { return x.s.day < today }
    if x.s.part == .eve && minutes < BOOK_NIGHT_UNTIL { minutes += DAY_MINUTES }
    return clockAt(clock) > minutes
}

/// 今日頁那一句：「訂好了」「訂好了 13:30」，過了是「訂好了 13:30・時間過了」。
/// 只講時間，進不進得去不替他判斷，行程也不動
func bookedText(_ t: Trip, _ it: Stop, _ checks: [String: Bool], _ clock: ChatClock?) -> String {
    guard let at = bookedAt(it, checks) else { return "訂好了" }
    return "訂好了 \(at)" + (bookedPast(t, it, checks, clock) ? "・時間過了" : "")
}

/// 記下或拿掉訂的時間。at 是 parseBookAt 認好的字，nil 是拿掉。
/// 回提示條那一句；找不到那一站回 nil。呼叫端用 act(undoable: true) 包起來
func setBookAt(_ d: inout AppState, _ id: String, _ at: String?) -> String? {
    guard var trip = d.trip, let x = findItem(trip, id) else { return nil }
    trip.slots[x.si].items[x.ii].bookAt = at
    d.trip = trip
    guard let at else { return "「\(x.it.n)」記的時間拿掉了。" }
    return "「\(x.it.n)」記成 \(at)，這是你自己記的時間。"
}

/// 排序用的（第幾組, 日期, 那天第幾分鐘）
private func bookRank(_ r: BookRow, _ today: String, _ hold: Set<String>) -> (Int, String, Int) {
    let marked: Bool = r.checked && !hold.contains(r.stop.id)
    if marked || r.stop.status != StopStatus.kept { return (4, "", 0) }
    if r.visit < today { return (3, "", 0) }
    switch r.stage {
    case .open:
        var due: String = r.visit
        if let until = r.onlineUntil, until >= today, until < due { due = until }
        return (0, due, 0)
    case .notYet:
        let minutes: Int = r.openAt.flatMap { (x: String) -> Int? in bookMinutes(x) } ?? 0
        return (1, r.openOn ?? r.visit, minutes)
    case .unknown:
        return (2, r.visit, 0)
    }
}

/* ---------- 出發前再查一次 ---------- */

/// 讀過官方頁或有二手資料
private func bookKnown(_ f: PlaceFact?) -> Bool {
    guard let x = f else { return false }
    return x.status != FactStatus.none
}

/// 查到休不休的資料了嗎。一欄都沒有就是沒查到
private func bookHasClosed(_ f: PlaceFact?) -> Bool {
    guard let x = f else { return false }
    return x.closed != nil || x.closedNth != nil || x.closedOn != nil || x.off != nil || x.gone != nil
}

/// 那天有開、排的時段不開，接在站名後面講：「排在下午，還沒開，16:00 才開」
func partShutLine(_ part: Part, _ why: String) -> String {
    return "排在\(PART[need: part])，\(why)"
}

/// 那天不開的站和要提醒的公告，一站一句：第 2 天景福宮那天休館（每週二休）。判斷跟 closedWhy 一樣，不另外看核對狀態
func closedLines(
    _ trip: Trip, fact: (String) -> PlaceFact? = factOf, _ c: SeoulChecked = SeoulChecked.shared
) -> [String] {
    var out: [String] = []
    for x in allItems(trip) where x.it.status == .kept {
        guard let f = fact(x.it.id) else { continue }
        let visit: String = addDays(trip.start, x.s.day - 1)
        let name: String = "第 \(x.s.day) 天・\(x.it.n)"
        let trim: CharacterSet = CharacterSet(charactersIn: " 。\n")
        if let raw = closedWhy(f, visit, c) {
            let why: String = raw.trimmingCharacters(in: trim)
            out.append(f.gone != nil ? "\(name)去不了（\(why)）" : "\(name)那天\(closedWord(x.it.c))（\(why)）")
        } else if let raw = partClosedWhy(f, visit, x.s.part, c) {
            out.append(name + partShutLine(x.s.part, raw.trimmingCharacters(in: trim)))
        }
        if let raw = cautionWhy(f, visit, c) {
            out.append("\(name)：\(raw.trimmingCharacters(in: trim))")
        }
    }
    return out
}

/// 還沒核對、有訂位休館班次要再查的站。核對過的不用再叫他查，除非須知寫了休館卻沒查到哪天休
func recheckStops(_ trip: Trip, fact: (String) -> PlaceFact? = factOf) -> [Stop] {
    var out: [Stop] = []
    for x in allItems(trip) {
        let tip: String = x.it.tip ?? ""
        let f: PlaceFact? = fact(x.it.id)
        if bookKnown(f) {
            if tip.contains("休館") && !bookHasClosed(f) { out.append(x.it) }
            continue
        }
        let risky: Bool = tip.contains("休館") || tip.contains("班次") || tip.contains("名額")
        if needsBook(x.it) || risky { out.append(x.it) }
    }
    return out
}

/// 出發前那幾天的橫幅：哪一站休館、哪幾站再查一次。都沒有就是 nil。
/// head 是 false 就不寫開頭那句「還有 N 天出發。」（行李箱那一頁最上面那張卡已經寫了）
func recheckText(
    _ trip: Trip, _ days: Int, fact: (String) -> PlaceFact? = factOf,
    _ c: SeoulChecked = SeoulChecked.shared, head: Bool = true
) -> String? {
    let closed: [String] = closedLines(trip, fact: fact, c)
    let left: [Stop] = recheckStops(trip, fact: fact)
    if closed.isEmpty && left.isEmpty { return nil }
    var text: String = head ? "還有 \(days) 天出發。" : ""
    for line in closed { text += line + "。" }
    if !left.isEmpty {
        let names: [String] = left.map { (x: Stop) -> String in x.n }
        text += "這 \(left.count) 站有訂位、休館日或班次，再查一次：\(names.joined(separator: "、"))。"
    }
    return text
}

/* ---------- 改完行程之後才出現的提醒 ---------- */

/// 改之前就有的不再講一次，只留改完才出現的，照原本的順序
func newLines(_ before: [String], _ after: [String]) -> [String] {
    let old: Set<String> = Set(before)
    return after.filter { (line: String) -> Bool in !old.contains(line) }
}

/// 這次改動才出現的：太滿、休館。沒有改到東西就是空的
func newWarnings(_ before: Trip, _ after: Trip, _ base: Settings? = nil, closed: ClosedCheck = closedByFacts) -> [String] {
    let old: [String] = warnings(before, base, closed: closed)
    let now: [String] = warnings(after, base, closed: closed)
    return newLines(old, now)
}

/// 這次改動才出現的休館
func newClosedNotes(_ before: Trip, _ after: Trip, closed: ClosedCheck = closedByFacts) -> [String] {
    let old: [String] = closedNotes(before, closed: closed)
    let now: [String] = closedNotes(after, closed: closed)
    return newLines(old, now)
}

/// 接在「改好了」後面的休館、時段不開、要注意的。超過兩條就只列站名，原因在每一站的頁上看得到。沒有就是空的
func closedTail(_ before: Trip, _ after: Trip, closed: ClosedCheck = closedByFacts) -> String {
    let notes: [String] = newClosedNotes(before, after, closed: closed)
    if notes.count <= 2 { return notes.joined() }
    var names: [String] = []
    for x in allItems(after) {
        // closedNotes 每一句的開頭和站名
        let head: String = "第 \(x.s.day) 天 "
        let name: String = "「\(x.it.n)」"
        let hit: Bool = notes.contains { (s: String) -> Bool in s.hasPrefix(head) && s.contains(name) }
        if hit && !names.contains(x.it.n) { names.append(x.it.n) }
    }
    return "有 \(names.count) 站的開放時間要注意，點開那一站看：\(names.joined(separator: "、"))。"
}

/* ---------- 跟著日期走的字 ---------- */

/// 這一條過了公告的期限了嗎（這趟到的那天在 until 之後）。過了就比別條急
func datedLate(_ id: String, _ start: String?, _ c: SeoulChecked = SeoulChecked.shared) -> Bool {
    guard let on = start else { return false }
    let hit: DatedText? = c.dated.first { (d: DatedText) -> Bool in d.id == id }
    guard let rule = hit else { return false }
    return on > rule.until
}

/// 只是說明、不用辦的那一條（K-ETA 在免申請的期限內）：不畫圓圈、不算進要辦的件數。
/// 照這趟到的那天用的那句有沒有寫「不用辦」。過了期限就是要再查一次，要辦。
/// 入境卡官網停用、要填紙本的那段時間也是：出發前沒有事要辦
func checkInfoOnly(_ id: String, _ start: String?, _ c: SeoulChecked = SeoulChecked.shared) -> Bool {
    guard let on = start else { return false }
    if id == CARD_ID && cardMode(on, c) == .paper { return true }
    let hit: DatedText? = c.dated.first { (d: DatedText) -> Bool in d.id == id }
    guard let rule = hit, on <= rule.until else { return false }
    return rule.before.contains("不用辦")
}

/* ---------- 行李箱那一頁還剩什麼 ---------- */

/// 過了公告期限、還沒打勾的檢查項，一條一句（例「K-ETA 再查一次：免申請只公告到…」）。句子用資料的原句（DatedText.after），不寫新事實。
/// start 是這趟到的那天（YYYY-MM-DD），checks 是打的勾（檢查項照 id 存，例 checks["c2"]）。
/// 這趟頁、今日、行李箱那一頁把這幾句排在要先訂前面。沒有這趟、沒過期、打勾了、資料沒寫過期那句的都不回
func lateCheckLines(_ start: String?, _ checks: [String: Bool], _ c: SeoulChecked = SeoulChecked.shared) -> [String] {
    return lateChecks(start, checks, c).map { (x: LateCheck) -> String in x.text }
}

/// 過了公告期限、還沒打勾的一條：哪一條、那一句、官方頁（資料有寫才有）
struct LateCheck: Equatable, Sendable {
    var id: String
    var text: String
    var url: String?
}

/// lateCheckLines 的完整版：行李箱那一頁頂上那一張要用 id 和官方頁
func lateChecks(_ start: String?, _ checks: [String: Bool], _ c: SeoulChecked = SeoulChecked.shared) -> [LateCheck] {
    guard let on = start else { return [] }
    var out: [LateCheck] = []
    for rule in c.dated where on > rule.until && checks[rule.id] != true {
        let text: String = datedText(rule.id, "", on, c)
        if text.isEmpty { continue }
        out.append(LateCheck(id: rule.id, text: text, url: rule.url))
    }
    return out
}

/// 行李箱那一頁還剩幾件：還沒標訂好的站、要辦的、行李要帶的。只是說明的那條（checkInfoOnly）不算
struct CheckLeft: Equatable, Sendable {
    var stops: Int
    var todo: Int
    var pack: Int
}

/// 這趟還剩幾件沒做。today 有給就不算排在今天之前那幾天的站（同 unbookedOf）。
/// list 是檢查表，平常照這趟的城市（checklistOf），測試可以換掉
func checkLeft(
    _ trip: Trip, _ checks: [String: Bool], today: String? = nil, _ c: SeoulChecked = SeoulChecked.shared,
    list: [CheckItem]? = nil
) -> CheckLeft {
    let list: [CheckItem] = list ?? checklistOf(trip)
    var todo: Int = 0
    var pack: Int = 0
    for r in list where checks[r.id] != true && r.opt != true && !checkInfoOnly(r.id, trip.start, c) {
        switch r.group {
        case .todo: todo += 1
        case .pack: pack += 1
        }
    }
    return CheckLeft(stops: unbookedOf(trip, checks, today: today).count, todo: todo, pack: pack)
}
