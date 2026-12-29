// 傳給旅伴的行程檔、給長輩看的大字列印版（更多 → 傳給旅伴看，Radish/Sheets/ShareTripSheet.swift）。
// 兩段：sharePlan 先從這趟挑出要放的欄位（白名單），sharePlanHtml、bigPrintHtml、sharePlanText 只吃挑好的那一份，
// 之後 Trip、Stop 多了欄位也不會自己跑進檔案裡。純函式，不碰檔案。
// 訂好的站，使用者自己記的時間會放（多米 2026-12-24 定），三種都寫明是傳的人自己記的。自己寫的幾點到也會放。
// 自己寫的備註預設不放，要打開「放上我的備註」（2026-12-29，客群模擬第二輪：備註裡寫了誰懷孕、付了多少訂金）。
// AI 寫的須知會放，標明是 AI 寫的；過敏那一欄、「這趟要先知道的事」都不放。
// 中途換過住處的，每一天印那天晚上住的那一間。
// 住的地方預設不放：不寫名字、地址，也不寫從那裡出發、回去要多久（好幾天的距離湊起來推得出住哪）。
// 網頁裡每一站有一個地圖連結，點了才連出去（2026-12-29）。沒放住的地方時，住處和住處旁邊的站都沒有連結。大字版和文字版不放。
// 網頁是一個檔，不載任何外部的東西，沒網路也打得開。它有自己的樣式，不受「不准寫死數值」檢查。
import Foundation

/// 住的地方。打開「放上住的地方」才有
struct ShareStay: Hashable, Sendable {
    var name: String
    /// 韓文地址。沒查到是空字串
    var kr: String
    var lat: Double?
    var lng: Double?
}

/// 從哪一晚到哪一晚住哪一間。stay 是 nil 就是還沒決定
struct ShareNights: Hashable, Sendable {
    var from: Int
    var to: Int
    var stay: ShareStay?
}

/// 一站要放的字
struct ShareStop: Hashable, Sendable {
    /// 這天第幾站，跟路線圖上的號碼一樣
    var num: Int
    var name: String
    /// 韓文名（自己加、查過位置的站是韓文地址）。沒有是空字串
    var kr: String
    /// 核對過的韓文地址。沒有是 nil
    var addr: String?
    /// 從上一站怎麼去，算出來的都帶（估）。空字串是沒什麼好寫（第一站就是住的地方）
    var way: String
    /// 要先訂
    var book: Bool
    /// 傳的人自己記的訂位時間，「18:30」。標訂好又填了時間的站才有
    var bookAt: String? = nil
    /// 那天、那個時段不開的原因。有開或不知道是 nil
    var shut: String?
    /// AI 加的小標，跟 app 裡同一句（aiTag）
    var ai: String?
    /// 看過官方頁。藏起來的住處是 nil，不算進「幾站看過官方頁」
    var official: Bool?
    var lat: Double?
    var lng: Double?
    /// 自己寫的幾點到。沒寫是 nil
    var clock: String? = nil
    /// 自己寫的備註。沒寫、沒打開「放上我的備註」是 nil
    var memo: String? = nil
    /// AI 寫的那句須知，沒核對過。不是 AI 寫的不放
    var aiTip: String? = nil
    /// 地圖連結，只有網頁檔畫。會講出住哪的站是 nil
    var map: String? = nil
}

/// 上午、下午、晚上其中一段
struct SharePart: Hashable, Sendable {
    var name: String
    /// 沒有站的時段寫什麼：在路上、留白、空著。有站是 nil
    var note: String?
    var stops: [ShareStop]
}

struct ShareDay: Hashable, Sendable {
    var day: Int
    /// 12/4（五）。沒有出發日是空字串
    var date: String
    /// 整天一句講完的：留白、空著、這天都在路上。有這句就沒有 parts
    var note: String?
    var parts: [SharePart]
    /// 最後一站怎麼回住的地方。沒放住的地方是 nil
    var back: String?
    /// 這天晚上住的那一間（最後一天是前一晚那間）。沒放住的地方、還沒決定是 nil
    var stay: ShareStay? = nil
}

struct SharePlan: Hashable, Sendable {
    var title: String
    /// 哪一天存的，YYYY-MM-DD
    var made: String
    /// 每一段住哪裡，照晚數排。沒放住的地方是空的
    var stays: [ShareNights]
    var days: [ShareDay]
    /// 城市的名字，文字版第一行用
    var city: String = SEOUL_CITY.name
    /// 有沒有整理好的資料。沒有的城市，當地文字不標成韓文、時間不說照班表
    var pack: Bool = true

    /// 中途換過住處：每一間都要寫是哪幾晚
    var moves: Bool { return stays.count > 1 }
}

/* ---------- 挑欄位 ---------- */

/// 這趟填了住的地方就回名字和韓文地址。沒填是 nil，半頁不畫那個開關
func shareStay(_ t: Trip) -> ShareStay? {
    let typed: String = (t.stayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    guard let spot = t.staySpot else {
        return typed.isEmpty ? nil : ShareStay(name: typed, kr: "", lat: nil, lng: nil)
    }
    // 名稱後來改成別家、位置還是舊的：只放名稱，不把舊飯店的名字和地址寫出去
    if !typed.isEmpty && stayAfterName(spot, typed) == nil {
        return ShareStay(name: typed, kr: "", lat: nil, lng: nil)
    }
    let found: String = spot.name.trimmingCharacters(in: .whitespacesAndNewlines)
    var name: String = found.isEmpty ? typed : found
    if name.isEmpty { name = "住的地方" }
    return ShareStay(name: name, kr: spot.kr, lat: spot.lat, lng: spot.lng)
}

/// 有沒有填過任何一晚住哪裡，第二間以後的也算
func shareHasStay(_ t: Trip) -> Bool {
    if shareStay(t) != nil { return true }
    return shareNights(t).contains { (x: ShareNights) -> Bool in x.stay != nil }
}

/// 每一段住哪裡：連著幾晚同一間的合成一段。一間都沒填是空的
func shareNights(_ t: Trip) -> [ShareNights] {
    var out: [ShareNights] = []
    let last: Int = max(1, t.days - 1)
    for night in 1...last {
        let stay: ShareStay? = homePlace(t, night, .end)
        if let i = out.indices.last, out[i].stay == stay {
            out[i].to = night
        } else {
            out.append(ShareNights(from: night, to: night, stay: stay))
        }
    }
    let any: Bool = out.contains { (x: ShareNights) -> Bool in x.stay != nil }
    return any ? out : []
}

/// 「第 1 晚到第 2 晚」
func shareNightWord(_ x: ShareNights) -> String {
    return x.from == x.to ? "第 \(x.from) 晚" : "第 \(x.from) 晚到第 \(x.to) 晚"
}

/// 這一站上 AI 寫的那句須知。資料包自己的須知、使用者自己打的都不算
func shareAiTip(_ it: Stop) -> String? {
    let said: String = (it.ai == true ? it.tip : it.aiTip) ?? ""
    let text: String = said.trimmingCharacters(in: .whitespacesAndNewlines)
    return text.isEmpty ? nil : text
}

/// 放進網址的字：只留 ASCII 的英數和 -_.~，其他（韓文、日文、表情符號、空白、&、引號、/）都轉成 %XX
private func shareUrlWord(_ s: String) -> String? {
    var keep: CharacterSet = CharacterSet()
    keep.insert(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~")
    return s.addingPercentEncoding(withAllowedCharacters: keep)
}

/// 這一站的地圖連結，旅伴用 Android、電腦也要打得開。只帶這個地方，不帶趟名、日期。
/// 韓國有韓文名的用 Naver 找韓文名；其他用 Google，有座標開那個位置，沒有就用名稱加城市找。
/// 會不會講出住哪不在這裡看，呼叫的地方先問 stopTellsStay
func shareMapLink(_ it: Stop, _ city: CityInfo) -> String? {
    let kr: String = it.kr.trimmingCharacters(in: .whitespacesAndNewlines)
    let hangul: Bool = kr.unicodeScalars.contains { (u: Unicode.Scalar) -> Bool in
        return (0xAC00...0xD7A3).contains(u.value)
    }
    if city.cc == "KR" && hangul {
        return shareUrlWord(kr).map { (w: String) -> String in "https://map.naver.com/p/search/" + w }
    }
    let google: String = "https://www.google.com/maps/search/?api=1&query="
    if let lat = it.lat, let lng = it.lng, lat.isFinite, lng.isFinite, abs(lat) <= 90, abs(lng) <= 180,
        lat != 0 || lng != 0
    {
        return google + String(format: "%.6f", lat) + "%2C" + String(format: "%.6f", lng)
    }
    let name: String = it.n.trimmingCharacters(in: .whitespacesAndNewlines)
    if name.isEmpty { return nil }
    let query: String = city.name.isEmpty || name.contains(city.name) ? name : name + " " + city.name
    return shareUrlWord(query).map { (w: String) -> String in google + w }
}

/// 這一站那天、那個時段不開的原因。跟 closedNotes 同一套規則
private func shareShut(_ t: Trip, _ x: Found) -> String? {
    if x.it.status == .pulled { return nil }
    if let why = closedOnTripDay(t.start, x.s.day, x.it.id, closedByFacts) {
        return "這天\(closedWord(x.it.c))：\(why)"
    }
    return closedAtTripPart(t.start, x.s.day, x.s.part, x.it.id, partClosedByFacts)
}

private func shareDay(
    _ t: Trip, _ st: Settings, _ day: Int, _ withStay: Bool, _ withMemo: Bool,
    _ checks: [String: Bool]
) -> ShareDay {
    let date: String = t.start.isEmpty ? "" : fmtDay(addDays(t.start, day - 1))
    let slots: [Slot] = t.slots.filter { (s: Slot) -> Bool in s.day == day }
    let open: [Slot] = slots.filter { (s: Slot) -> Bool in s.off != true }
    let found: [Found] = dayStops(t, day)
    // 今天晚上住哪；最後一天不住了，是前一晚那間
    let tonight: ShareStay? = withStay ? homePlace(t, day, .end) : nil
    if !slots.isEmpty && open.isEmpty {
        return ShareDay(day: day, date: date, note: "這天都在路上", parts: [], back: nil, stay: tonight)
    }
    if found.isEmpty && open.count == slots.count {
        let rests: Int = slots.filter { (s: Slot) -> Bool in s.rest }.count
        if t.hasPack || rests == slots.count {
            return ShareDay(day: day, date: date, note: "留白", parts: [], back: nil, stay: tonight)
        }
        // 沒有資料的城市從空白開始：沒設留白的是空著。有的設了、有的沒設就一段一段寫
        if rests == 0 {
            return ShareDay(day: day, date: date, note: "空著", parts: [], back: nil, stay: tonight)
        }
    }

    // 跟這趟的清單同一份：AI 估的還算數就寫它的，不然照手機算的
    let legs: [RoadLeg] = roadLegs(t, st, day)
    // 沒打開開關時，排進行程裡的旅館只寫「住的地方」，前後兩段也不寫多遠
    let hidden: [Bool] = found.map { (x: Found) -> Bool in !withStay && stopIsStay(t, x.it) }
    var made: [ShareStop] = []
    for (i, x) in found.enumerated() {
        let road: RoadLeg = i < legs.count ? legs[i] : RoadLeg()
        let far: String = legText(road.leg)
        var way: String = road.go.map { (go: String) -> String in goLegText(go) } ?? far
        if i == 0 && hidden[i] {
            way = ""
        } else if i == 0 && !withStay {
            way = day == 1 ? "先到住的地方再出發" : "從住的地方出發"
        } else if i == 0 {
            way = road.go.map { (go: String) -> String in homeGoText(go, day: day) } ?? homeLead(day) + far
        } else if hidden[i] {
            way = "回住的地方"
        } else if hidden[i - 1] {
            way = "從住的地方出發"
        }
        if hidden[i] {
            made.append(
                ShareStop(
                    num: i + 1, name: STAY_WORD, kr: "", addr: nil, way: way, book: false, shut: nil, ai: nil,
                    official: nil, lat: nil, lng: nil))
            continue
        }
        let book: Bool = x.it.status != .pulled && needsBook(x.it)
        // 有填訂的時間就只寫那一個；沒填的寫「我的時間」，不講成是訂的
        let at: String? = book && x.it.bookAt != nil ? bookedAt(x.it, checks) : nil
        let map: String? = !withStay && stopTellsStay(t, x.it) ? nil : shareMapLink(x.it, t.cityNow)
        made.append(
            ShareStop(
                num: i + 1, name: x.it.n, kr: x.it.kr, addr: factOf(x.it.id)?.addr, way: way,
                book: book, bookAt: at, shut: shareShut(t, x), ai: aiTag(x.it),
                official: factOf(x.it.id)?.status == FactStatus.official, lat: x.it.lat, lng: x.it.lng,
                clock: at == nil ? x.it.clock : nil, memo: withMemo ? x.it.memo : nil, aiTip: shareAiTip(x.it),
                map: map))
    }

    // dayStops 照 slots 的順序排，這裡也照同一個順序一段一段拿
    var parts: [SharePart] = []
    var next: Int = 0
    for s in slots {
        let name: String = PART[need: s.part]
        if s.off == true {
            parts.append(SharePart(name: name, note: "在路上", stops: []))
            continue
        }
        let end: Int = min(next + s.items.count, made.count)
        let mine: [ShareStop] = Array(made[next..<end])
        next = end
        var note: String? = nil
        if mine.isEmpty { note = s.rest || (t.hasPack && found.isEmpty) ? "留白" : "空著" }
        parts.append(SharePart(name: name, note: note, stops: mine))
    }
    var back: String? = nil
    if withStay && !found.isEmpty {
        back = "回住的地方・" + legText(legs.last?.leg)
    }
    return ShareDay(day: day, date: date, note: nil, parts: parts, back: back, stay: tonight)
}

/// 從這趟挑出要放進檔案的欄位。沒列在 Share… 這幾個型別裡的都不會出去。
/// checks 是這趟的勾，看哪幾站標了訂好了；沒給就一個訂的時間都不放。withMemo 是「放上我的備註」，沒打開就不放
func sharePlan(
    _ t: Trip, _ st: Settings, made: String, withStay: Bool, withMemo: Bool = false, checks: [String: Bool] = [:]
) -> SharePlan {
    var days: [ShareDay] = []
    for d in stride(from: 1, through: t.days, by: 1) {
        days.append(shareDay(t, st, d, withStay, withMemo, checks))
    }
    return SharePlan(
        title: tripTitle(t), made: made, stays: withStay ? shareNights(t) : [], days: days,
        city: t.cityNow.name, pack: t.hasPack)
}

/* ---------- 共用的小東西 ---------- */

/// 放進 HTML 之前跳脫。跟 AlbumHtml.swift 的 albumEsc 一樣
func shareEsc(_ s: String) -> String {
    var o: String = s.replacingOccurrences(of: "&", with: "&amp;")
    o = o.replacingOccurrences(of: "<", with: "&lt;")
    o = o.replacingOccurrences(of: ">", with: "&gt;")
    o = o.replacingOccurrences(of: "\"", with: "&quot;")
    o = o.replacingOccurrences(of: "'", with: "&#39;")
    return o
}

/// 檔名開頭：趟名拿掉空白和不能放進檔名的字，太長就截斷。例：首爾5天
func shareFileName(_ title: String) -> String {
    let bad: Set<Character> = ["/", "\\", ":", "*", "?", "\"", "<", ">", "|", "."]
    var out: String = ""
    for ch in title {
        if ch.isWhitespace || ch.isNewline || bad.contains(ch) { continue }
        // 檔名上限 255 個位元組，後面還要接「-行程.html」
        if out.utf8.count + ch.utf8.count > 120 { break }
        out.append(ch)
    }
    return out.isEmpty ? "行程" : out
}

private func shareP(_ cls: String, _ text: String) -> String {
    return "<p class=\"" + cls + "\">" + shareEsc(text) + "</p>"
}

private func shareMadeLine(_ p: SharePlan) -> String {
    return p.made + " 存的，之後改了這份不會跟著變"
}

/// 12/4（五）到 12/8（二）。沒有出發日是空字串
private func shareDates(_ p: SharePlan) -> String {
    guard let first = p.days.first, let last = p.days.last, !first.date.isEmpty else { return "" }
    return first.date == last.date ? first.date : first.date + "到 " + last.date
}

/// 網頁檔和大字版寫訂的時間那一行。時間是傳的人自己打的，不寫成 app 確認過
private func shareBookLine(_ at: String) -> String {
    return "訂的時間 " + at + "，傳的人自己記的"
}

/// 自己寫的幾點到
private func shareClockLine(_ clock: String) -> String {
    return "預計 " + clock + " 到"
}

/// AI 寫的須知。沒核對過，照實標
private func shareTipLine(_ tip: String) -> String {
    return "AI 寫的，沒核對：" + tip
}

/// 還沒決定住哪的那幾晚
private let SHARE_STAY_OPEN: String = "還沒決定"

/// 網頁裡每一站的地圖連結寫的字
let SHARE_MAP_WORD: String = "在地圖上看"

/* ---------- 整趟：一個網頁檔 ---------- */

/// 那一天的路線圖。有位置的站不到兩個就不畫
private func shareMap(_ d: ShareDay, moves: Bool) -> String {
    let stay: ShareStay? = d.stay
    let stops: [ShareStop] = d.parts.flatMap { (x: SharePart) -> [ShareStop] in x.stops }
    var pins: [AlbumStop] = stops.map { (s: ShareStop) -> AlbumStop in
        AlbumStop(n: s.name, lat: s.lat, lng: s.lng, photos: [])
    }
    let located: Int = stops.filter { (s: ShareStop) -> Bool in s.lat != nil && s.lng != nil }.count
    if located < 2 { return "" }
    var note: String = "照位置畫的示意圖，線不是真的路。"
    if located < stops.count { note += "有 \(stops.count - located) 站沒有位置，圖上沒有。" }
    let home: Bool = stay?.lat != nil && stay?.lng != nil
    if home {
        // 住的地方接在最後，圖上寫「住」
        pins.append(AlbumStop(n: "", lat: stay?.lat, lng: stay?.lng, photos: []))
        note += moves ? "「住」是這天晚上住的地方。" : "「住」是住的地方。"
    }
    var svg: String = sketchSvg(pins)
    svg = svg.replacingOccurrences(of: "這趟走過的路線", with: "第 \(d.day) 天的路線示意圖")
    if home {
        svg = svg.replacingOccurrences(of: ">\(pins.count)</text>", with: ">住</text>")
    }
    return "<div class=\"map\">" + svg + "</div>" + shareP("mapnote", note)
}

private func shareCard(_ s: ShareStop) -> String {
    var tags: String = ""
    if s.book { tags += "<span class=\"tag\">要先訂</span>" }
    if let ai = s.ai { tags += "<span class=\"tag ai\">" + shareEsc(ai) + "</span>" }
    var out: String = s.way.isEmpty ? "" : shareP("way", s.way)
    out += "<article><div class=\"num\">\(s.num)</div><div class=\"body\"><h4>" + shareEsc(s.name) + "</h4>"
    if let kr = otherName(s.kr, than: s.name) { out += "<p class=\"kr\" lang=\"ko\">" + shareEsc(kr) + "</p>" }
    if !tags.isEmpty { out += "<p class=\"tags\">" + tags + "</p>" }
    if let clock = s.clock { out += shareP("booked", shareClockLine(clock)) }
    if let at = s.bookAt { out += shareP("booked", shareBookLine(at)) }
    if let memo = s.memo { out += shareP("booked", "備註：" + memo) }
    if let tip = s.aiTip { out += shareP("aitip", shareTipLine(tip)) }
    if let shut = s.shut { out += shareP("shut", shut) }
    if let map = s.map {
        // 旁白會念站名，不然整頁都是同一句。不開新分頁：檔案預覽裡開新分頁常常沒反應
        out += "<p class=\"go\"><a href=\"" + shareEsc(map) + "\" rel=\"noopener noreferrer\" aria-label=\""
        out += shareEsc(SHARE_MAP_WORD + "：" + s.name) + "\">" + SHARE_MAP_WORD + "</a></p>"
    }
    return out + "</div></article>"
}

/// 換過住處的，每一天下面寫那天晚上住哪
private func shareTonight(_ d: ShareDay, last: Bool) -> String {
    let lead: String = last ? "前一晚住：" : "今晚住："
    guard let stay = d.stay else { return shareP("tonight", lead + SHARE_STAY_OPEN) }
    var out: String = shareP("tonight", lead + stay.name)
    if !stay.kr.isEmpty { out += "<p class=\"kr home\" lang=\"ko\">" + shareEsc(stay.kr) + "</p>" }
    return out
}

private func shareDayHtml(_ d: ShareDay, moves: Bool, last: Bool) -> String {
    var out: String = "<section id=\"d\(d.day)\"><h2>第 \(d.day) 天<span>" + shareEsc(d.date) + "</span></h2>"
    let tonight: String = moves ? shareTonight(d, last: last) : ""
    if let note = d.note { return out + shareP("blank", note) + tonight + "</section>" }
    out += shareMap(d, moves: moves)
    for x in d.parts {
        out += "<h3>" + shareEsc(x.name) + "</h3>"
        if let note = x.note { out += shareP("blank", note) }
        for s in x.stops { out += shareCard(s) }
    }
    if let back = d.back { out += shareP("way", back) }
    return out + tonight + "</section>"
}

private let SHARE_CSS: String = """
    :root{--bg:#F7F3EC;--card:#fff;--ink:#2B2329;--muted:#75695f;--line:#E8DFD2;--accent:#B5501B;--on:#fff;--soft:#F8E2D2;--red:#B3261E}
    @media (prefers-color-scheme:dark){:root{--bg:#1c1814;--card:#2a241e;--ink:#f3ede6;--muted:#b3a698;--line:#3d342b;--accent:#F0A064;--on:#1c1814;--soft:#40281A;--red:#FF9A8F}}
    *{box-sizing:border-box}
    html{-webkit-text-size-adjust:100%}
    body{margin:0;background:var(--bg);color:var(--ink);font-family:"PingFang TC","Noto Sans TC","Microsoft JhengHei",system-ui,sans-serif;font-size:17px;line-height:1.6;overflow-wrap:anywhere}
    .wrap{max-width:720px;margin:0 auto;padding:28px 16px 56px}
    p{margin:0}
    header{padding:0 4px}
    h1{font-size:30px;line-height:1.25;margin:0 0 6px}
    .muted{color:var(--muted);font-size:15px}
    .stay{background:var(--card);border-radius:18px;padding:14px 16px;margin:16px 0 0}
    .stay b{display:block;font-size:19px}
    nav{display:flex;flex-wrap:wrap;gap:8px;margin:20px 0 0}
    nav a{color:var(--accent);background:var(--soft);border-radius:22px;padding:9px 16px;font-size:16px;text-decoration:none}
    section{margin:36px 0 0;scroll-margin-top:12px}
    h2{font-size:24px;line-height:1.3;margin:0 4px 12px}
    h2 span{color:var(--muted);font-size:17px;font-weight:400;margin-left:10px}
    h3{font-size:17px;margin:20px 4px 8px;color:var(--accent)}
    h4{font-size:19px;line-height:1.4;margin:0}
    .map{background:var(--soft);border-radius:18px;overflow:hidden}
    .map svg{width:100%;height:auto;display:block}
    .route{fill:none;stroke:var(--accent);stroke-width:4;stroke-dasharray:2 10;stroke-linecap:round;stroke-linejoin:round}
    .pin circle{r:21px;fill:var(--accent);stroke:var(--bg);stroke-width:3}
    .pin text{fill:var(--on);font-size:24px;font-weight:700;text-anchor:middle;transform:translateY(3px)}
    .mapnote{font-size:14px;color:var(--muted);margin:8px 4px 0}
    .way{font-size:15px;color:var(--muted);margin:0 4px 8px}
    article+.way{margin-top:12px}
    article{display:flex;gap:12px;background:var(--card);border-radius:18px;padding:14px 16px;margin:0 0 8px}
    .num{flex:none;width:30px;height:30px;border-radius:50%;background:var(--accent);color:var(--on);font-weight:700;font-size:16px;display:flex;align-items:center;justify-content:center}
    .body{flex:1;min-width:0}
    .kr{color:var(--muted);font-size:17px}
    .tags{display:flex;flex-wrap:wrap;gap:6px;margin:6px 0 0}
    .tag{background:var(--soft);border-radius:10px;padding:2px 10px;font-size:14px}
    .booked{margin:6px 0 0;font-size:16px}
    .aitip{color:var(--muted);margin:6px 0 0;font-size:15px}
    .tonight{margin:12px 4px 0;font-weight:700}
    .kr.home{margin:0 4px}
    .shut{color:var(--red);margin:6px 0 0;font-size:16px}
    .go{margin:10px 0 0}
    .go a{display:inline-block;color:var(--accent);background:var(--soft);border-radius:22px;padding:10px 16px;font-size:16px;text-decoration:none}
    .blank{color:var(--muted);margin:0 4px}
    footer{margin:40px 4px 0;color:var(--muted);font-size:14px}
    footer p{margin:0 0 6px}
    @media print{section,article{break-inside:avoid-page}nav,.go{display:none}}
    """

/// 一個檔就能看的網頁，不載任何外部資源。連出去的只有每一站的地圖連結，點了才連
func sharePlanHtml(_ p: SharePlan) -> String {
    let title: String = shareEsc(p.title)
    let stops: [ShareStop] = p.days.flatMap { (d: ShareDay) -> [ShareStop] in
        d.parts.flatMap { (x: SharePart) -> [ShareStop] in x.stops }
    }
    var out: String = "<!DOCTYPE html>\n<html lang=\"zh-Hant\">\n<head>\n<meta charset=\"utf-8\">\n"
    out += "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
    // 不然 Safari 會把日期、號碼變成可以撥打的連結
    out += "<meta name=\"format-detection\" content=\"telephone=no, date=no, address=no, email=no\">\n"
    // 點地圖連結時不告訴對方是從哪一頁來的；沒點之前，瀏覽器也不要先去查那個網站
    out += "<meta name=\"referrer\" content=\"no-referrer\">\n"
    out += "<meta http-equiv=\"x-dns-prefetch-control\" content=\"off\">\n"
    out += "<title>" + title + "</title>\n<style>\n" + SHARE_CSS + "\n</style>\n</head>\n<body>\n<div class=\"wrap\">\n"
    out += "<header><h1>" + title + "</h1>"
    let dates: String = shareDates(p)
    if !dates.isEmpty { out += shareP("dates", dates) }
    out += shareP("muted", shareMadeLine(p)) + "</header>\n"
    for x in p.stays {
        let head: String = p.moves ? "住的地方，" + shareNightWord(x) : "住的地方"
        out += "<div class=\"stay\"><span class=\"muted\">" + head + "</span><b>"
        out += shareEsc(x.stay?.name ?? SHARE_STAY_OPEN) + "</b>"
        if let kr = x.stay?.kr, !kr.isEmpty { out += "<p class=\"kr\" lang=\"ko\">" + shareEsc(kr) + "</p>" }
        out += "</div>\n"
    }
    if p.days.count > 1 {
        out += "<nav>"
        for d in p.days { out += "<a href=\"#d\(d.day)\">第 \(d.day) 天</a>" }
        out += "</nav>\n"
    }
    for d in p.days { out += shareDayHtml(d, moves: p.moves, last: d.day == p.days.count) + "\n" }
    out += "<footer>"
    if stops.contains(where: { (s: ShareStop) -> Bool in s.way.contains("（估）") }) {
        let how: String = p.pack ? "地鐵照班表算，其他照直線距離估" : "照直線距離估"
        out += "<p>寫（估）的時間，\(how)，出門前再查一次地圖。</p>"
    }
    if stops.contains(where: { (s: ShareStop) -> Bool in s.ai != nil }) {
        out += "<p>寫「AI 加的」的站沒有核對過開放時間，去之前先查。</p>"
    }
    if stops.contains(where: { (s: ShareStop) -> Bool in s.map != nil }) {
        out += "<p>點「" + SHARE_MAP_WORD + "」會打開地圖網站，要有網路。其他的沒網路也看得到。</p>"
    }
    out += "<p>用黑桃旅行排的。</p></footer>\n</div>\n</body>\n</html>\n"
    // 使用者打的字都跳脫過引號，不會誤刪
    if !p.pack { out = out.replacingOccurrences(of: " lang=\"ko\"", with: "") }
    return out
}

/* ---------- 用文字傳 ---------- */

/// 文字版裡，標了訂好又記了時間的站，站名後面的標記。
/// 舊版 app 貼上時，括號裡有「要先訂」才會整個拿掉；括號裡有逗號、頓號，或時間寫在最後，舊版會把站名切壞。
/// 新版靠 PasteTrip.swift 的 PASTE_BOOKED 讀回時間，改這句兩邊要一起改
func shareBookMark(_ at: String) -> String {
    return "（要先訂・訂的時間 " + at + " 是傳的人自己記的）"
}

/// 文字版裡備註那一行的開頭：「備註・站名：說明」，接在那個時段下面。貼回來靠它接給同名的站（PasteTrip.swift 的 ownMemo）
let SHARE_MEMO_LEAD: String = "備註・"

/// 文字版的備註一站一行，中間換行的收成一行
private func shareMemoLine(_ s: ShareStop) -> String? {
    guard let memo = s.memo else { return nil }
    let bits: [String] = memo.components(separatedBy: .newlines).filter { (x: String) -> Bool in !x.isEmpty }
    return "  " + SHARE_MEMO_LEAD + s.name + "：" + bits.joined(separator: " ") + "\n"
}

/// 站名後面的標記：自己寫的幾點到、要先訂、那時候不開、AI 加的。一個標記一個括號，自己貼回來時（PasteTrip.swift）才拿得掉
private func shareTextStop(_ s: ShareStop) -> String {
    var out: String = s.name
    // 時刻接在站名後面，貼回來時會自己分出來（PASTE_TIME_TAIL）
    if let clock = s.clock { out += " " + clock }
    if let at = s.bookAt {
        out += shareBookMark(at)
    } else if s.book {
        out += "（要先訂）"
    }
    if s.shut != nil { out += "（那時候不開）" }
    if let ai = s.ai { out += "（" + ai + "）" }
    return out
}

/// 有幾站看過官方頁，照實寫。二手資料、沒查到的都算沒有
private func shareTextTail(_ p: SharePlan) -> String {
    let seen: [Bool] = p.days.flatMap { (d: ShareDay) -> [Bool] in
        d.parts.flatMap { (x: SharePart) -> [Bool] in x.stops.compactMap { (s: ShareStop) -> Bool? in s.official } }
    }
    let all: Int = seen.count
    let yes: Int = seen.filter { (b: Bool) -> Bool in b }.count
    var out: String = "黑桃旅行排的。"
    if all > 0 && yes == 0 {
        out += "這 \(all) 站都還沒看過官方頁，"
    } else if all > 0 && yes == all {
        out += "這 \(all) 站都看過官方頁，"
    } else if all > 0 {
        out += "這 \(all) 站裡有 \(yes) 站看過官方頁，\(all - yes) 站沒有，"
    }
    return "（" + out + "看完跟我說哪天想改。）"
}

/// 貼在聊天裡的純文字版。第一行和一個時段一行的寫法不能改，貼上行程（PasteTrip.swift）靠它認出是自己傳的
func sharePlanText(_ p: SharePlan) -> String {
    var out: String = "\(p.city) \(p.days.count) 天　" + shareDates(p) + "\n"
    for x in p.stays {
        // 每一行都用「住宿：」開頭，貼回來時整行略過
        let kr: String = x.stay?.kr ?? ""
        out += "住宿：" + (p.moves ? shareNightWord(x) + "　" : "") + (x.stay?.name ?? SHARE_STAY_OPEN)
        out += (kr.isEmpty ? "" : "　" + kr) + "\n"
    }
    out += "\n"
    for d in p.days {
        out += "第 \(d.day) 天" + (d.date.isEmpty ? "" : " " + d.date) + "\n"
        if let note = d.note {
            let word: String = note == "空著" ? "空的" : note
            out += "  " + (note.contains("在路上") ? "在路上" : word) + "\n"
            continue
        }
        for x in d.parts {
            let names: [String] = x.stops.map { (s: ShareStop) -> String in shareTextStop(s) }
            var line: String = names.joined(separator: "、")
            if let note = x.note { line = note == "空著" ? "空的" : note }
            out += "  " + x.name + "：" + line + "\n"
            for s in x.stops { out += shareMemoLine(s) ?? "" }
        }
    }
    return out + "\n" + shareTextTail(p)
}

/* ---------- 大字版：給長輩看的列印檔 ---------- */

/// 每個字級都不能小於 20pt。UIMarkupTextPrintFormatter 只認簡單的樣式，不要用 flex、變數
private let BIG_CSS: String = """
    body{margin:0;color:#000;background:#fff;font-family:"PingFang TC","Apple SD Gothic Neo",sans-serif;font-size:22pt;line-height:1.35;word-wrap:break-word}
    p{margin:0}
    h1{font-size:36pt;line-height:1.25;margin:0 0 6pt}
    h2{font-size:24pt;margin:18pt 0 4pt;border-bottom:1pt solid #000;page-break-after:avoid}
    .stop{margin:0 0 14pt;page-break-inside:avoid}
    .name{font-size:30pt;font-weight:bold}
    .kr{font-size:26pt}
    .small{font-size:20pt}
    .shut{font-size:22pt;font-weight:bold}
    """

private func shareBigStop(_ s: ShareStop) -> String {
    var out: String = "<div class=\"stop\">" + shareP("name", "\(s.num). \(s.name)")
    if !s.kr.isEmpty { out += shareP("kr", s.kr) }
    if let addr = s.addr, !addr.isEmpty, addr != s.kr { out += shareP("addr", addr) }
    if let clock = s.clock { out += shareP("clock", shareClockLine(clock)) }
    if let at = s.bookAt { out += shareP("booked", shareBookLine(at)) }
    if let memo = s.memo { out += shareP("memo", "備註：" + memo) }
    if let tip = s.aiTip { out += shareP("small", shareTipLine(tip)) }
    if let shut = s.shut { out += shareP("shut", shut) }
    if let ai = s.ai { out += shareP("small", ai) }
    return out + "</div>"
}

/// 一天一份：日期、時段、站名、韓文名和地址、自己記的時間和備註、AI 寫的須知、那天晚上住哪。不放路線圖、怎麼去、要先訂
func bigPrintHtml(_ p: SharePlan) -> [String] {
    return p.days.map { (d: ShareDay) -> String in
        var out: String = "<!DOCTYPE html>\n<html lang=\"zh-Hant\">\n<head>\n<meta charset=\"utf-8\">\n<style>\n"
        out += BIG_CSS + "\n</style>\n</head>\n<body>\n"
        out += shareP("small", p.title)
        out += "<h1>第 \(d.day) 天　" + shareEsc(d.date) + "</h1>\n"
        if let note = d.note { out += shareP("blank", note) }
        for x in d.parts {
            out += "<h2>" + shareEsc(x.name) + "</h2>\n"
            if let note = x.note { out += shareP("blank", note) }
            for s in x.stops { out += shareBigStop(s) + "\n" }
        }
        if !p.stays.isEmpty {
            let head: String = p.moves ? (d.day == p.days.count ? "前一晚住的地方" : "今晚住的地方") : "住的地方"
            out += "<div class=\"stop\"><h2>" + head + "</h2>" + shareP("name", d.stay?.name ?? SHARE_STAY_OPEN)
            if let kr = d.stay?.kr, !kr.isEmpty { out += shareP("kr", kr) }
            out += "</div>\n"
        }
        out += shareP("small", shareMadeLine(p))
        return out + "\n</body>\n</html>\n"
    }
}
