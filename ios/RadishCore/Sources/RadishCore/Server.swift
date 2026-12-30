// 走蘿蔔旅行後端（radish-ai，https://radish-ai.domyweb.org）那條路的純邏輯：
// 送什麼欄位、回的怎麼讀、錯誤代碼怎麼歸、句數和通行證的狀態怎麼記。
// 後端不收提示詞，收整理好的欄位，提示詞在後端組（契約在 app-servers/apps/radish-ai/README.md）。
// 簽章（App Attest）、鑰匙圈、StoreKit 只有 app 做得到，在 IO/AIServer.swift、IO/PassStore.swift。
// 這個檔是 SwiftUI 版才有的，mobile/ 沒有對應的 TS。
import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/* ---------- 數字（跟後端的 src/limits.ts、src/input.ts 一樣） ---------- */

/// 「這趟通行證」的商品代號，消耗型。要跟 App Store Connect、後端的 PRODUCT_PASS 一字不差
let PASS_PRODUCT_ID: String = "org.domyweb.radish.trippass"
/// 試用句數，一支手機總共一次，不是每趟都有
let AI_TRIAL_SAYS: Int = 20
/// 一張通行證給那一趟幾句
let AI_PASS_SAYS: Int = 100
/// 站名、候選的名字最多幾個字（UTF-16），超過後端整包退回
let SERVER_NAME_MAX: Int = 200
let SERVER_MSG_MAX: Int = 1000
let SERVER_HIST_MAX: Int = 1500
let SERVER_HABIT_MAX: Int = 3000
let SERVER_CAND_MAX: Int = 200
let SERVER_IMAGES_MAX: Int = 6
/// 排整趟（/v1/plan）：候選最多幾個、這趟想要的和重排附的那一句最多幾個字（UTF-16）、籃子裡一個名字最多幾個字、一個時段最多幾站
let SERVER_PLAN_CAND_MAX: Int = 300
let SERVER_PLAN_TEXT_MAX: Int = 400
let SERVER_PLAN_BASKET_MAX: Int = 120
let SERVER_PLAN_ITEMS_MAX: Int = 40
/// 一般的請求等多久（秒）
let SERVER_TIMEOUT: Double = 120
/// 排整趟等多久：後端自己等 AI 最多 120 秒（PLAN_TIMEOUT_MS），手機多等一點，免得後端剛回、手機先放棄
let SERVER_PLAN_TIMEOUT: Double = 150
/// 後端記一個 request_id 多久（REQUEST_KEEP，24 小時）。手機少算一小時，免得剛好過期又被算一次
let SERVER_PLAN_KEEP_SECS: Double = 23 * 3600

/// 後端聊天和路線（/v1/ask）收不收沒有資料包的城市。2026-12-26 後端新版部署了，會看 city 那一欄，所以是 true。
/// 後端要是退回舊版，這裡要跟著改回 false：舊版會把別的城市當成首爾的行程回答。
/// 排整趟（/v1/plan）本來就收城市，不看這個開關（serverPlans）
let SERVER_ANY_CITY: Bool = true

/// 聊天和路線改送 v: 2：每個城市同一套提示詞，都送城市，有候選就帶，別的城市也記得下「想省一點」。
/// 2026-12-26 後端 f206e55 部署並實測過，所以是 true。後端要是退回更早的版本，這裡要先改回 false，不然首爾的聊天會整句被退回。
/// 只有測試會在執行時改它
var SERVER_ONE_PROMPT: Bool = true

/* ---------- app 啟動時放進來的 ---------- */

/// 這支手機走不走得了後端。沒有 App Attest 的（模擬器、少數機型）後端永遠認不得，就當成沒接後端。
/// app 啟動時設（RadishApp.swift）；Linux 上的測試、UI 測試的假後端一直是 true
var AI_SERVER_OK: Bool = true

/// 送去後端要補時間、手機代號，再用 App Attest 簽整包，只有 app 做得到，由 app 啟動時放進來（IO/AIServer.swift）。
/// 收路徑（/v1/ask）和還沒補 ts、account 的欄位（JSON）。沒放就照普通的 POST 送（UI 測試的假後端、Linux 上的測試）
var AI_SERVER_SEND: ((String, Data) async throws -> (body: Data, status: Int))?

/* ---------- 送什麼 ---------- */

/// 講這句的時候在看哪裡
enum ServerLook: Equatable, Sendable {
    case day(Int)
    case stop(String)
    /// 開一趟時寫的「想怎麼玩」，講的是整趟
    case whole
}

/// 要送去 /v1/ask 的一句。input 是整理好的欄位（JSON）；requestId 一句一個，「再送一次」用同一個，後端才不會算兩句
struct ServerAsk: Equatable, Sendable {
    var tripId: String
    var requestId: String
    /// chat 是問 AI 旅程，route 是請 AI 看這天的路線
    var task: String
    var input: Data
}

/// 新的一句的代號
func newRequestId() -> String {
    return UUID().uuidString.lowercased()
}

/// 後端收的代號：英數、底線、減號，1 到 64 個字
func serverIdOK(_ id: String) -> Bool {
    if id.isEmpty || id.utf8.count > 64 { return false }
    return id.utf8.allSatisfy { (b: UInt8) -> Bool in
        return (b >= 48 && b <= 57) || (b >= 65 && b <= 90) || (b >= 97 && b <= 122) || b == 95 || b == 45
    }
}

/// 這趟後端的聊天和路線（/v1/ask）答不答得了：有代號、天數在它收的範圍裡，而且是它會的城市
func serverServes(_ t: Trip) -> Bool {
    guard let id = t.id, serverIdOK(id) else { return false }
    if t.days < 1 || t.days > TRIP_DAYS_MAX { return false }
    return t.hasPack || SERVER_ANY_CITY
}

/// 切到最多 n 個 UTF-16 單位，不切在一個字的中間
func serverCut(_ s: String, _ n: Int) -> String {
    if s.utf16.count <= n { return s }
    var units: [UInt16] = Array(s.utf16.prefix(n))
    if let last = units.last, last >= 0xD800 && last <= 0xDBFF { units.removeLast() }
    return String(decoding: units, as: UTF16.self)
}

/// 名字：後端要至少一個不是空白的字
private func serverName(_ s: String) -> String {
    let cut: String = serverCut(s, SERVER_NAME_MAX)
    return cut.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "沒有名字" : cut
}

/// 休館那一段，closedTag 去掉最前面的逗號。沒有是空字串
private func serverClosed(_ t: Trip, _ id: String) -> String {
    let tag: String = closedTag(t, id)
    let bare: String = tag.hasPrefix(",") ? String(tag.dropFirst()) : tag
    return serverCut(bare, SERVER_NAME_MAX)
}

/// 按下送出那一刻的「現在」。後端的小時只收 0 到 23，自己換成時段；過了半夜還算前一天的，送那一天的 23:59
func serverNow(_ c: ChatClock?) -> [String: Any]? {
    guard let c = c else { return nil }
    switch c.phase {
    case .plan(let daysToGo):
        return ["phase": "plan", "days_to_go": max(0, min(5000, daysToGo))]
    case .trip(let day):
        let late: Bool = c.hour >= 24
        return [
            "phase": "trip", "day": max(1, min(TRIP_DAYS_MAX, day)), "hour": late ? 23 : max(0, c.hour),
            "minute": late ? 59 : max(0, min(59, c.minute)),
        ]
    case .done:
        return ["phase": "done"]
    }
}

/// 站名後面接自己記的時間（stopTimeTag）：後端的站沒有時間那一欄
private func serverStopName(_ it: Stop) -> String {
    let tag: String = stopTimeTag(it)
    if tag.isEmpty { return serverName(it.n) }
    return serverCut(serverName(it.n), max(1, SERVER_NAME_MAX - tag.utf16.count)) + tag
}

/// 聊天帶的須知（2026-12-30）：一站最多幾個字（UTF-16）、站多的時候最少留幾個字、每一站加起來大約多少。
/// 後端一站收 200 個字，全部（連整趟的提醒）只用前 4,000 個字
let SERVER_NOTE_MAX: Int = 80
let SERVER_NOTE_MIN: Int = 20
let SERVER_NOTES_ROOM: Int = 2400
/// 整趟的提醒：「AI 說」那句最多幾個字、要先知道的事最多幾條、一條幾個字
let SERVER_SAY_MAX: Int = 300
let SERVER_WARN_COUNT: Int = 8
let SERVER_WARN_MAX: Int = 120

/// 每一站上 AI 寫的須知（shareAiTip），照代號。站少就給到 SERVER_NOTE_MAX，站多就平分，後面幾天的才不會沒送到。
/// 住處那一站不送；字裡的住處名字換掉。trip 要給還沒藏住處的那一份
func serverStopNotes(_ trip: Trip) -> [String: String] {
    var raw: [(id: String, text: String)] = []
    for x in allItems(trip) where !stopIsStay(trip, x.it) {
        if let tip = shareAiTip(x.it) { raw.append((id: x.it.id, text: tip)) }
    }
    if raw.isEmpty { return [:] }
    let cap: Int = max(SERVER_NOTE_MIN, min(SERVER_NOTE_MAX, SERVER_NOTES_ROOM / raw.count))
    var out: [String: String] = [:]
    for r in raw {
        let text: String = serverCut(textHidingStay(r.text, trip), cap).trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty { out[r.id] = text }
    }
    return out
}

/// 排整趟那一版 AI 寫的：「AI 說」和這趟要先知道的事。手機規則重排過就沒有了（planNotes 是 nil）。都沒有回 nil
func serverPlanNotes(_ trip: Trip) -> [String: Any]? {
    guard let notes = trip.planNotes else { return nil }
    var o: [String: Any] = [:]
    let say: String = serverCut(textHidingStay(notes.reply, trip), SERVER_SAY_MAX)
        .trimmingCharacters(in: .whitespacesAndNewlines)
    if !say.isEmpty { o["say"] = say }
    var warn: [String] = []
    for w in notes.warn {
        if warn.count >= SERVER_WARN_COUNT { break }
        let text: String = serverCut(textHidingStay(w, trip), SERVER_WARN_MAX)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty { warn.append(text) }
    }
    if !warn.isEmpty { o["warn"] = warn }
    return o.isEmpty ? nil : o
}

/// 一站。chat 是問 AI 旅程那一種（帶休館、是不是住處）；不是的話是看路線那一種（帶座標）。
/// note 是這一站的須知，more 是 v: 2 才送的那幾欄（要先訂）
private func serverStop(
    _ t: Trip, _ it: Stop, stay: Bool, chat: Bool, note: String? = nil, more: Bool = false
) -> [String: Any] {
    var o: [String: Any] = ["id": it.id, "n": serverStopName(it), "s": it.s.rawValue, "c": it.c.rawValue]
    if let a = it.a { o["area"] = AREA[need: a] }
    if it.mine == true { o["mine"] = true }
    if it.status == .pulled { o["pulled"] = true }
    if stopLocked(it) { o["locked"] = true }
    if chat {
        let shut: String = serverClosed(t, it.id)
        if !shut.isEmpty { o["closed"] = shut }
        if stay { o["stay"] = true }
        if more && needsBook(it) { o["book"] = true }
        if let note = note { o["note"] = note }
    } else if let lat = it.lat, let lng = it.lng {
        o["lat"] = lat
        o["lng"] = lng
    }
    return o
}

/// 行程的每一格。only 有給就只放那一天的。同一天同一個時段只送一次，超出天數的不送（後端會整包退回）
/// notes 有給（聊天、v: 2）就帶每一站的須知和要先訂
private func serverSlots(
    _ t: Trip, _ stays: Set<String>, only: Int?, chat: Bool, notes: [String: String]? = nil
) -> [[String: Any]] {
    var out: [[String: Any]] = []
    var seen: Set<String> = []
    for s in t.slots {
        if s.day < 1 || s.day > t.days { continue }
        if let d = only, s.day != d { continue }
        let key: String = "\(s.day)\(s.part.rawValue)"
        if seen.contains(key) { continue }
        seen.insert(key)
        let items: [[String: Any]] = s.items.map { (it: Stop) -> [String: Any] in
            return serverStop(
                t, it, stay: stays.contains(it.id), chat: chat, note: notes?[it.id], more: notes != nil)
        }
        var o: [String: Any] = ["day": s.day, "part": s.part.rawValue, "items": items]
        // 使用者沒空、又沒有站的時段當成不能排；有站的照送，不然那幾站 AI 看不到（沒空寫在 habit 裡）
        if s.off == true || (s.items.isEmpty && partBusy(t, s.day, s.part)) { o["off"] = true }
        if s.restKept { o["rest"] = true }
        out.append(o)
    }
    return out
}

/// 習慣那一欄：平常的習慣，後面接這趟的條件（tripHabitText）。太長先切平常的習慣，這趟的一定留著
func serverHabit(_ usual: String, _ trip: String) -> String {
    if trip.isEmpty { return serverCut(usual, SERVER_HABIT_MAX) }
    let tail: String = "；" + trip
    let room: Int = max(0, SERVER_HABIT_MAX - tail.utf16.count)
    return serverCut(serverCut(usual, room) + tail, SERVER_HABIT_MAX)
}

/// 還沒用到的候選，跟 aiPrompt 挑的是同一批：用過的、他說不排的、歇業搬走的不給
private func serverCandidates(_ t: Trip, _ st: Settings, _ visited: [String: Int]) -> [[String: Any]] {
    if !t.hasPack { return [] }
    let used: Set<String> = usedIds(t)
    var out: [[String: Any]] = []
    for p in placesOf(t) {
        if out.count >= SERVER_CAND_MAX { break }
        if used.contains(p.id) || banned(p, st) || !serverIdOK(p.id) { continue }
        if let f = factOf(p.id), f.gone != nil { continue }
        var o: [String: Any] = [
            "id": p.id, "n": serverName(p.n), "s": p.s.rawValue, "c": p.c.rawValue, "area": AREA[need: p.a],
            "star": max(1, min(3, starOf(p))),
        ]
        if let n = visited[p.id], n >= 1 { o["been"] = min(999, n) }
        if p.b == true { o["book"] = true }
        let shut: String = serverClosed(t, p.id)
        if !shut.isEmpty { o["closed"] = shut }
        out.append(o)
    }
    return out
}

/// 這版 app 會做、要後端另外教 AI 的動作
let SERVER_CAN: [String] = ["book"]

/// /v1/ask 的 chat 那一種 input。跟 aiPrompt 用同一份資料：住處換成「住的地方」、同一批候選、最近 8 則對話。
/// msg 不用加「我附了幾張圖」，後端自己會講
func serverChatInput(
    _ msg: String, _ trip: Trip, _ base: Settings, _ chat: [ChatMsg], _ clock: ChatClock? = nil,
    _ look: ServerLook? = nil, visited: [String: Int] = [:]
) -> [String: Any] {
    let t: Trip = tripHidingStay(trip, base)
    let st: Settings = tripSettings(base, t.tweaks)
    let pack: Bool = t.hasPack
    var stays: Set<String> = []
    for x in allItems(trip) where stopIsStay(trip, x.it) { stays.insert(x.it.id) }

    let talk: [ChatMsg] = chat.filter { (m: ChatMsg) -> Bool in m.r != .sys }
    let history: [[String: Any]] = talk.suffix(8).map { (m: ChatMsg) -> [String: Any] in
        return ["r": m.r == .me ? "me" : "ai", "t": serverCut(textHidingStay(m.t, trip), SERVER_HIST_MAX)]
    }
    var told: Settings = habitHidingStay(st, trip)
    // 「以後都不排」的首爾地點，跟別的城市沒有關係，不送
    if !pack { told.learned.removeAll { (l: Learned) -> Bool in l.kind == .place } }

    var tripObj: [String: Any] = [
        "start": t.start, "days": t.days, "people": max(1, min(99, t.people)),
        // 須知、要先訂只有 v: 2 的後端看得懂，沒開就跟以前送的一樣
        "slots": serverSlots(t, stays, only: nil, chat: true, notes: SERVER_ONE_PROMPT ? serverStopNotes(trip) : nil),
    ]
    if let k = saidKind(t) { tripObj["kind"] = k.rawValue }
    let known: [Tweak] = (t.tweaks ?? []).filter { (x: Tweak) -> Bool in SERVER_TWEAKS.contains(x) }
    if !known.isEmpty {
        tripObj["tweaks"] = known.map { (x: Tweak) -> String in x.rawValue }
    }
    // 沒送城市後端會當成首爾；v: 2 一定要送
    if !pack || SERVER_ONE_PROMPT { tripObj["city"] = serverCity(t.cityNow) }

    var input: [String: Any] = [
        "message": serverCut(textHidingStay(msg, trip), SERVER_MSG_MAX),
        "history": history,
        "habit": serverHabit(
            settingsSummary(told, pack: pack, area: tripArea(trip, st)), tripHabitText(trip, st)),
        "trip": tripObj,
        "candidates": serverCandidates(t, st, visited),
    ]
    if SERVER_ONE_PROMPT {
        input["v"] = 2
        // 這版 app 會做 book（標要先訂）：後端看到才教 AI 這個動作
        input["can"] = SERVER_CAN
        if let notes = serverPlanNotes(trip) { input["plan_notes"] = notes }
    }
    if let now = serverNow(clock) { input["now"] = now }
    // 在看的那一天、那一站要真的在這趟裡，不然後端整包退回
    switch look {
    case .day(let d)?:
        if d >= 1 && d <= t.days { input["looking"] = ["day": d] }
    case .stop(let id)?:
        if serverIdOK(id) && findItem(t, id) != nil { input["looking"] = ["stop": id] }
    case .whole?:
        input["looking"] = ["whole": true]
    case nil:
        break
    }
    // 入境卡官網停用碰到這趟才講
    if pack, let card = cardPauseText(t.start) { input["entry_card"] = serverCut(card, 300) }
    return input
}

/// 城市那一欄：聊天、路線、排整趟三種都送一樣的
func serverCity(_ city: CityInfo) -> [String: Any] {
    let name: String = serverCut(city.name.trimmingCharacters(in: .whitespacesAndNewlines), 60)
    var o: [String: Any] = [
        "name": name.isEmpty ? "沒有名字" : name,
        "lat": max(-90, min(90, city.lat)), "lng": max(-180, min(180, city.lng)),
    ]
    let country: String = serverCut(city.country.trimmingCharacters(in: .whitespacesAndNewlines), 60)
    if !country.isEmpty { o["country"] = country }
    return o
}

/// /v1/ask 的 route 那一種 input：只有這一天，從住的那一帶算。住哪一家不送，
/// 自己加的站座標只送大概（tripForRoute，跟 routePrompt 一樣）
func serverRouteInput(_ trip: Trip, _ base: Settings, _ day: Int, _ clock: ChatClock? = nil) -> [String: Any] {
    let t: Trip = tripForRoute(trip, base)
    let st: Settings = tripSettings(base, t.tweaks)
    var legs: [Any] = []
    // 沒有站就不送每一段；有站是站數加一段
    if !dayStops(t, day).isEmpty {
        for leg in dayLegs(t, base, day, rough: true) {
            if let l = leg {
                let one: [String: Any] = [
                    "mode": serverCut(l.mode, 20), "km": max(0, min(2000, l.km)), "min": max(0, min(5000, l.min)),
                ]
                legs.append(one)
            } else {
                legs.append(NSNull())
            }
        }
    }
    // 後端拿同一個名字寫「從哪出發，回到哪」：換住處那天頭尾不一樣，只寫住的地方
    let home: (from: String, to: String) = homeEndWords(st, t, day)
    var input: [String: Any] = [
        // 別的城市不知道住哪一帶，不能寫成從市中心出發（跟 routePrompt 一樣）
        "day": day, "start": t.start, "base": serverCut(home.from == home.to ? home.from : "住的地方", 40),
        "slots": serverSlots(t, [], only: day, chat: false), "legs": legs,
    ]
    // 沒送城市後端會當成首爾；v: 2 一定要送
    if !t.hasPack || SERVER_ONE_PROMPT { input["city"] = serverCity(t.cityNow) }
    if SERVER_ONE_PROMPT { input["v"] = 2 }
    if let now = serverNow(clock) { input["now"] = now }
    return input
}

private func serverPack(_ input: [String: Any]) -> Data? {
    // 鍵排好：同一句再組一次會是同一串，測試也好對
    return try? JSONSerialization.data(withJSONObject: input, options: [.sortedKeys])
}

/// 問 AI 旅程的那一句要送後端的樣子。後端答不了這趟（別的城市、沒有代號）是 nil
func serverChatAsk(
    _ msg: String, _ trip: Trip, _ base: Settings, _ chat: [ChatMsg], _ clock: ChatClock? = nil,
    _ look: ServerLook? = nil, visited: [String: Int] = [:], requestId: String
) -> ServerAsk? {
    guard let id = trip.id, serverServes(trip) else { return nil }
    let input: [String: Any] = serverChatInput(msg, trip, base, chat, clock, look, visited: visited)
    guard let data = serverPack(input) else { return nil }
    return ServerAsk(tripId: id, requestId: requestId, task: "chat", input: data)
}

/// 請 AI 看這天路線的那一次。後端答不了這趟是 nil
func serverRouteAsk(
    _ trip: Trip, _ base: Settings, _ day: Int, _ clock: ChatClock? = nil, requestId: String
) -> ServerAsk? {
    guard let id = trip.id, serverServes(trip), day >= 1, day <= trip.days else { return nil }
    guard let data = serverPack(serverRouteInput(trip, base, day, clock)) else { return nil }
    return ServerAsk(tripId: id, requestId: requestId, task: "route", input: data)
}

/// /v1/ask 的欄位，還沒補 ts、account（那兩樣送的那一刻才補，IO/AIServer.swift）。圖只有 chat 收，最多 6 張
func serverAskFields(_ ask: ServerAsk, _ images: [String] = []) throws -> Data {
    guard let input = try? JSONSerialization.jsonObject(with: ask.input, options: []) else { throw AskError.badReply }
    var o: [String: Any] = [
        "request_id": ask.requestId, "trip_id": ask.tripId, "task": ask.task, "input": input,
    ]
    if ask.task == "chat" && !images.isEmpty { o["images"] = Array(images.prefix(SERVER_IMAGES_MAX)) }
    return try JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])
}

/// /v1/pass/bind、/v1/pass/status 的欄位。jws 有給就是綁定
func serverPassFields(_ tripId: String, jws: String? = nil) throws -> Data {
    var o: [String: Any] = ["trip_id": tripId]
    if let jws = jws { o["pass_jws"] = jws }
    return try JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])
}

/// 真的送出去的那一包：欄位補上 ts（秒）和 account（鑰匙圈裡的 UUID）。簽章簽的就是這一串
func serverBody(_ fields: Data, ts: Int, account: String) throws -> Data {
    guard let parsed = try? JSONSerialization.jsonObject(with: fields, options: []),
        var o = parsed as? [String: Any]
    else { throw AskError.badReply }
    o["ts"] = ts
    o["account"] = account
    return try JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])
}

/* ---------- 排整趟、重排（/v1/plan）送什麼 ---------- */

/// 要送去 /v1/plan 的那一次。input 是整理好的欄位（JSON，鍵排好）。
/// requestId 按一次一個：鎖住的站被動到要再叫一次、沒收到回覆再按一次，都用同一個，後端才不會多算一次
struct ServerPlanAsk: Equatable, Sendable {
    var tripId: String
    var requestId: String
    var input: Data
}

/// 這趟後端排不排得了整趟：有代號、天數在它收的範圍裡。哪個城市都收，不看 SERVER_ANY_CITY
func serverPlans(_ t: Trip) -> Bool {
    guard let id = t.id, serverIdOK(id) else { return false }
    return t.days >= 1 && t.days <= TRIP_DAYS_MAX
}

/// 排整趟的一站。held 是這一站要留著；去過、鎖住的各自標，其他要留著的（訂好的、有照片的）標 keep
private func serverPlanStop(_ it: Stop, held: Bool, stay: Bool) -> [String: Any] {
    var o: [String: Any] = ["id": it.id, "n": serverStopName(it), "s": it.s.rawValue, "c": it.c.rawValue]
    if let a = it.a { o["area"] = AREA[need: a] }
    if it.mine == true { o["mine"] = true }
    let pulled: Bool = it.status == .pulled
    let locked: Bool = stopLocked(it)
    if pulled { o["pulled"] = true }
    if locked { o["locked"] = true }
    if held && !pulled && !locked { o["keep"] = true }
    if stay { o["stay"] = true }
    return o
}

/// 有資料包的城市附的候選，跟 wholePlanPrompt 的清單挑的是同一批：
/// 歇業搬走的、使用者說過以後都不排的、開一趟選牌時沒留的、要留著的（skip）不給
private func serverPlanCandidates(_ t: Trip, _ st: Settings, _ skip: Set<String>) -> [[String: Any]] {
    if !t.hasPack { return [] }
    let unpicked: Set<String> = Set<String>(t.unpicked ?? [])
    var out: [[String: Any]] = []
    for p in placesOf(t) {
        if out.count >= SERVER_PLAN_CAND_MAX { break }
        if skip.contains(p.id) || unpicked.contains(p.id) || banned(p, st) || !serverIdOK(p.id) { continue }
        let fact: PlaceFact? = factOf(p.id)
        if fact?.gone != nil { continue }
        var o: [String: Any] = [
            "id": p.id, "n": serverName(p.n), "s": p.s.rawValue, "c": p.c.rawValue, "area": AREA[need: p.a],
        ]
        if !p.kr.isEmpty { o["local"] = serverCut(p.kr, SERVER_NAME_MAX) }
        let shut: String = serverClosed(t, p.id)
        if !shut.isEmpty { o["closed"] = shut }
        if p.b == true { o["book"] = true }
        // 只有讀過官方頁的才講讀過；沒送的後端寫「沒核對」
        if fact?.status == FactStatus.official { o["official"] = true }
        out.append(o)
    }
    return out
}

/// /v1/plan 的 input。跟 wholePlanPrompt 用同一份資料、同一批參數：
/// 住處換成「住的地方」、住哪只送大概在哪一帶（wholeHomeArea）、held 沒給就是鎖住的和去過的。
/// clock 是按下去那一刻；旅途中才送 now（已經過了的時段後端不排）
func serverPlanInput(
    _ trip: Trip, _ base: Settings, basket: [String] = [], held: Set<String>? = nil, note: String = "",
    redo: Bool = false, clock: ChatClock? = nil
) -> [String: Any] {
    let t: Trip = tripHidingStay(trip, base)
    let st: Settings = tripSettings(base, t.tweaks)
    let pack: Bool = t.hasPack
    let city: CityInfo = t.cityNow
    let keep: Set<String> = held ?? wholeHeld(t)
    var stays: Set<String> = []
    for x in allItems(trip) where stopIsStay(trip, x.it) { stays.insert(x.it.id) }

    var slots: [[String: Any]] = []
    // 使用者留白的時段照樣留白（wholeRests），寫在 habit 裡
    let frame: [Slot] = wholeFrame(t)
    // 旅途中給現在：手機收回來時（buildWholeTrip）也是這樣算，兩邊要一樣
    let now: TripNow? = tripNow(clock)
    let restKeys: Set<String> = Set<String>(
        wholeRests(t, frame, now).map { (i: Int) -> String in "\(frame[i].day)\(frame[i].part.rawValue)" })
    for s in frame {
        let items: [[String: Any]] = s.items.prefix(SERVER_PLAN_ITEMS_MAX).map { (it: Stop) -> [String: Any] in
            return serverPlanStop(it, held: keep.contains(it.id), stay: stays.contains(it.id))
        }
        var o: [String: Any] = ["day": s.day, "part": s.part.rawValue, "items": items]
        // 使用者沒空的時段也標 off：線上的後端只認得這個，為什麼寫在 habit 裡
        if s.off == true || partBusy(t, s.day, s.part) || restKeys.contains("\(s.day)\(s.part.rawValue)") {
            o["off"] = true
        }
        if s.restKept { o["rest"] = true }
        slots.append(o)
    }

    var told: Settings = habitHidingStay(st, trip)
    // 「以後都不排」的首爾地點，跟別的城市沒有關係，不送
    if !pack { told.learned.removeAll { (l: Learned) -> Bool in l.kind == .place } }

    var input: [String: Any] = [
        "city": serverCity(city),
        "start": t.start,
        "days": t.days,
        "people": max(1, min(99, t.people)),
        "habit": serverHabit(settingsSummary(told, pack: false), tripHabitText(trip, st, whole: true, now: now)),
        "slots": slots,
    ]
    if let area = wholeBaseField(trip, st) { input["base"] = serverCut(area, WHOLE_BASE_MAX) }
    let who: [TripWho] = TRIP_WHOS.filter { (k: TripWho) -> Bool in (t.who ?? []).contains(k) }
    if !who.isEmpty {
        input["who"] = who.map { (k: TripWho) -> String in k.rawValue }
        let age: String = serverCut(oneLine(t.kidAge ?? ""), 40)
        if who.contains(TripWho.kids) && !age.isEmpty { input["kid_age"] = age }
    }
    // 沒選跟誰去的舊行程才會用到，照樣帶著
    if let k = saidKind(t) { input["kind"] = k.rawValue }
    let tweaks: [Tweak] = Tweak.allCases.filter { (x: Tweak) -> Bool in
        return SERVER_TWEAKS.contains(x) && (t.tweaks ?? []).contains(x)
    }
    if !tweaks.isEmpty { input["tweaks"] = tweaks.map { (x: Tweak) -> String in x.rawValue } }
    if wholePartMax(st) == WHOLE_PART_MAX_SLOW { input["slow"] = true }

    let wish: String = serverCut(tripWishText(trip), SERVER_PLAN_TEXT_MAX)
    if !wish.isEmpty { input["wish"] = wish }
    var wanted: [String] = []
    for raw in basket {
        let name: String = serverCut(
            textHidingStay(wholeClip(oneLine(raw), WHOLE_BASKET_NAME_MAX), trip), SERVER_PLAN_BASKET_MAX)
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
        if !wanted.contains(name) && wanted.count < WHOLE_BASKET_MAX { wanted.append(name) }
    }
    if !wanted.isEmpty { input["basket"] = wanted }
    let said: String = serverCut(
        textHidingStay(wholeClip(oneLine(note), WHOLE_NOTE_MAX), trip), SERVER_PLAN_TEXT_MAX)
    if !said.isEmpty { input["note"] = said }
    if redo { input["redo"] = true }
    if let c = clock, case .trip = c.phase, let now = serverNow(c) { input["now"] = now }

    let cands: [[String: Any]] = serverPlanCandidates(t, st, keep)
    if !cands.isEmpty { input["candidates"] = cands }
    return input
}

/// 排整趟、重排要送後端的樣子。後端排不了這趟（沒有代號、天數超過）是 nil
func serverPlanAsk(
    _ trip: Trip, _ base: Settings, basket: [String] = [], held: Set<String>? = nil, note: String = "",
    redo: Bool = false, clock: ChatClock? = nil, requestId: String
) -> ServerPlanAsk? {
    guard let id = trip.id, serverPlans(trip) else { return nil }
    let input: [String: Any] = serverPlanInput(
        trip, base, basket: basket, held: held, note: note, redo: redo, clock: clock)
    guard let data = serverPack(input) else { return nil }
    return ServerPlanAsk(tripId: id, requestId: requestId, input: data)
}

/// /v1/plan 的欄位，還沒補 ts、account。後端不收提示詞
func serverPlanFields(_ ask: ServerPlanAsk) throws -> Data {
    guard let input = try? JSONSerialization.jsonObject(with: ask.input, options: []) else { throw AskError.badReply }
    let o: [String: Any] = ["request_id": ask.requestId, "trip_id": ask.tripId, "input": input]
    return try JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])
}

/* ---------- 排整趟的 request_id：沒收到結果的那一次先記著 ---------- */

/// 送出去、還不知道結果的那一次排整趟。斷線、app 被關掉時後端可能已經排好、也算了次數，手機卻沒收到；
/// 行程沒動再按一次就用同一個 requestId，後端不會多算。排好了、後端說沒有次數了就清掉
struct ServerPlanKept: Codable, Equatable, Sendable {
    var tripId: String
    var requestId: String
    /// 送的內容的記號（去掉 now）。後端也是除了 now 都要一樣才認同一個 request_id
    var mark: String
    /// 第一次送的時間（1970 起算的秒數）
    var at: Double
}

/// 送的內容的記號：去掉 now（再送一次時本來就會變），其他排好鍵之後算一個數字。只用來比是不是同一包，不是加密
func serverPlanMark(_ input: Data) -> String {
    var bytes: Data = input
    if let parsed = try? JSONSerialization.jsonObject(with: input, options: []), var o = parsed as? [String: Any] {
        o["now"] = nil
        if let flat = try? JSONSerialization.data(withJSONObject: o, options: [.sortedKeys]) { bytes = flat }
    }
    // FNV-1a 64 位元
    var hash: UInt64 = 0xcbf2_9ce4_8422_2325
    for b in bytes {
        hash ^= UInt64(b)
        hash = hash &* 0x0000_0100_0000_01b3
    }
    return String(hash, radix: 16) + "-\(bytes.count)"
}

/// 記著的那一次還算不算數：同一趟、還在後端記得的時間裡
func serverPlanKeptLive(_ kept: ServerPlanKept?, tripId: String, at: Double) -> Bool {
    guard let k = kept, k.tripId == tripId else { return false }
    return at >= k.at && at - k.at < SERVER_PLAN_KEEP_SECS
}

/// 這一次要記的樣子。記著的那一次是同一趟、同一包、還沒過期，就沿用它的 requestId 和時間；不然用 ask 自己的
func serverPlanKeep(_ old: ServerPlanKept?, _ ask: ServerPlanAsk, at: Double) -> ServerPlanKept {
    let mark: String = serverPlanMark(ask.input)
    if let k = old, serverPlanKeptLive(k, tripId: ask.tripId, at: at), k.mark == mark { return k }
    return ServerPlanKept(tripId: ask.tripId, requestId: ask.requestId, mark: mark, at: at)
}

/// 後端某一條路的網址。endpoint 只看 scheme 和主機，後面的路徑不管
func serverURL(_ path: String, _ endpoint: String = AI_ENDPOINT) -> URL? {
    guard let base = URL(string: endpoint) else { return nil }
    return URL(string: path, relativeTo: base)?.absoluteURL
}

/* ---------- 回的怎麼讀 ---------- */

/// 後端講的排整趟次數：planLeft 是這一趟還能不算次數排整趟幾次（0 或 1），redoLeft 是這一趟還能重排幾次（沒有通行證是 0）
struct ServerPlanLeft: Equatable, Sendable {
    var planLeft: Int
    var redoLeft: Int
}

/// 後端講的剩幾句。left 是這一趟還能問幾句（含試用），trialLeft 是裡面屬於試用的；passes 只有通行證那兩條路和排整趟會講；
/// plan 是排整趟的次數，問一句那條路不講
struct ServerLeft: Equatable, Sendable {
    var left: Int
    var trialLeft: Int
    var passes: Int?
    var plan: ServerPlanLeft? = nil
}

private func serverObj(_ body: Data) -> [String: Any]? {
    return (try? JSONSerialization.jsonObject(with: body, options: [])) as? [String: Any]
}

/// 成功的那一包裡的句數。沒講（假的後端、舊格式）是 nil
func serverLeft(_ body: Data) -> ServerLeft? {
    guard let o = serverObj(body), let left = o["left"] as? Int else { return nil }
    let trial: Int = (o["trial_left"] as? Int) ?? 0
    return ServerLeft(
        left: max(0, left), trialLeft: max(0, min(left, trial)), passes: o["passes"] as? Int,
        plan: serverPlanLeft(body))
}

/// 那一包裡的排整趟次數（plan_left、redo_left），成功的和 plan_quota 那一包都有。兩個都有才算，沒講是 nil
func serverPlanLeft(_ body: Data) -> ServerPlanLeft? {
    guard let o = serverObj(body), let plan = o["plan_left"] as? Int, let redo = o["redo_left"] as? Int
    else { return nil }
    return ServerPlanLeft(planLeft: max(0, plan), redoLeft: max(0, redo))
}

/// /v1/plan 成功那一包裡排好的那一份。plan 是 JSON 物件，直接讀（規則跟 readWholePlan 一樣）；沒有 plan 是 nil
func serverPlanOut(_ body: Data) -> WholePlanOut? {
    guard let o = serverObj(body), let plan = o["plan"] as? [String: Any] else { return nil }
    return wholePlanFrom(plan)
}

/// 後端說排整趟、重排沒有次數了，是哪一種
enum PlanQuotaWhy: String, Equatable, Sendable {
    /// 免費那一次用過了（別趟用掉的）
    case freeUsed = "free_used"
    /// 這趟排過了，沒有通行證不能重排
    case redoNeedsPass = "redo_needs_pass"
    /// 這趟通行證的重排用完了
    case redoUsed = "redo_used"
    /// 後端講了手機不認得的原因
    case unknown
}

/// /v1/plan 回 402 plan_quota。跟句數用完（AskError.quota）分開，免得句數用完的畫面跳出來
struct ServerPlanQuota: Error, Equatable, Sendable {
    var why: PlanQuotaWhy
    var left: ServerPlanLeft
}

/// 錯誤那一包是不是 plan_quota。不是回 nil，照 serverError 歸
func serverPlanQuota(_ body: Data) -> ServerPlanQuota? {
    let got: (error: String, reason: String, now: Int?) = serverCode(body)
    if got.error != "plan_quota" { return nil }
    return ServerPlanQuota(
        why: PlanQuotaWhy(rawValue: got.reason) ?? PlanQuotaWhy.unknown,
        left: serverPlanLeft(body) ?? ServerPlanLeft(planLeft: 0, redoLeft: 0))
}

/// 排好回來的那一份，和後端順便講的剩幾句、剩幾次（假的後端不講，是 nil）
struct ServerPlanGot: Equatable, Sendable {
    var plan: WholePlanOut
    var left: ServerLeft?
}

/// 錯誤那一包的代號和細項（{ ok: false, error, reason?, now? }）
func serverCode(_ body: Data) -> (error: String, reason: String, now: Int?) {
    let o: [String: Any] = serverObj(body) ?? [:]
    return (error: (o["error"] as? String) ?? "", reason: (o["reason"] as? String) ?? "", now: o["now"] as? Int)
}

/// 後端回的錯誤代號換成 app 認得的錯。
/// 忙、今天太多次、額度、AI 那邊出狀況都歸在「等一下再送」；讀不懂、太長照狀態碼（畫面不寫原因）
func serverError(_ status: Int, _ body: Data) -> AskError {
    switch serverCode(body).error {
    case "quota":
        return .quota
    case "already_done", "request_mismatch":
        return .stale
    case "refused":
        return .refused
    case "cut_off":
        return .cutOff
    case "bad_output":
        return .badReply
    case "not_registered", "attest_failed":
        return .attest
    case "clock":
        return .clock
    case "busy", "too_fast", "too_many", "rate_limited", "ai_down", "ai_busy", "unavailable", "budget", "not_ready":
        return .busy(status)
    default:
        return .http(status)
    }
}

/* ---------- 送 ---------- */

/// POST 一包位元組。用 completion handler 包一層：Linux 的 URLSession 不一定有 async 版的 data(for:)
private func serverPost(_ url: URL, _ body: Data, _ timeout: Double) async throws -> (body: Data, status: Int) {
    var req: URLRequest = URLRequest(url: url)
    req.httpMethod = "POST"
    req.timeoutInterval = timeout
    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
    req.httpBody = body
    let request: URLRequest = req
    return try await withCheckedThrowingContinuation {
        (cont: CheckedContinuation<(body: Data, status: Int), Error>) -> Void in
        let task: URLSessionDataTask = URLSession.shared.dataTask(with: request) {
            (data: Data?, res: URLResponse?, error: Error?) -> Void in
            if let error = error {
                cont.resume(throwing: error)
                return
            }
            let status: Int = (res as? HTTPURLResponse)?.statusCode ?? 0
            cont.resume(returning: (body: data ?? Data(), status: status))
        }
        task.resume()
    }
}

/// 這一條路等多久（秒）。排整趟比較久
func serverTimeout(_ path: String) -> Double {
    return path == "/v1/plan" ? SERVER_PLAN_TIMEOUT : SERVER_TIMEOUT
}

/// 送去後端的某一條路。app 放了簽章的就走它；沒放（UI 測試的假後端、Linux 上的測試）照普通的 POST
func serverSend(_ path: String, _ fields: Data) async throws -> (body: Data, status: Int) {
    if let send = AI_SERVER_SEND { return try await send(path, fields) }
    guard let url = serverURL(path) else { throw AskError.badURL }
    return try await serverPost(url, fields, serverTimeout(path))
}

/// 問後端一句。回的 left 是後端講的剩幾句
func askServer(_ ask: ServerAsk, images: [String] = []) async throws -> BrainOut {
    let fields: Data = try serverAskFields(ask, images)
    let got: (body: Data, status: Int) = try await serverSend("/v1/ask", fields)
    if !(got.status >= 200 && got.status < 300) { throw serverError(got.status, got.body) }
    var out: BrainOut = try brainFromServer(got.body)
    out.left = serverLeft(got.body)
    return out
}

/// 請後端排整趟、重排。dest 是使用者同意過的地方：現在不是走後端、或換了地方就不送。
/// 沒有次數了丟 ServerPlanQuota；代號用過、內容對不上丟 AskError.stale（換一個新的 requestId 再送，會再算一次）；
/// 其他的錯照 serverError。回來的還沒檢查，交給 buildWholeTrip
func askServerPlan(_ ask: ServerPlanAsk, _ dest: AIDest) async throws -> ServerPlanGot {
    guard let route = aiRoute(), route.kind == AIKind.server, aiDestOf(route) == dest else {
        throw AskError.destChanged
    }
    let fields: Data = try serverPlanFields(ask)
    let got: (body: Data, status: Int) = try await serverSend("/v1/plan", fields)
    if !(got.status >= 200 && got.status < 300) {
        if let quota = serverPlanQuota(got.body) { throw quota }
        throw serverError(got.status, got.body)
    }
    guard let plan = serverPlanOut(got.body) else { throw AskError.badReply }
    return ServerPlanGot(plan: plan, left: serverLeft(got.body))
}

/* ---------- 排整趟等到一半離開 app、斷線：用同一個代號接著問 ---------- */
//
// 後端的行為（app-servers 的 packages/core/src/meter.ts、service.ts）：
//   上一次還在做 → 409 busy。手機斷線後它最多再做約 30 秒，沒做完那個位子要等到開始後 5 分鐘才放掉
//   上一次做好了、手機沒收到 → 答案沒有存，同一個代號會請 AI 再排一次，不多算次數，24 小時內最多回 3 次
//   上一次沒做完 → 位子放掉之後，同一個代號重新排

/// 後端說還在做的時候，隔幾秒再問。後端一把金鑰一分鐘只收 20 次，不能太密
let SERVER_PLAN_POLL_SECS: Double = 8
/// 「還在做」最多問幾次。8 秒一次共 336 秒，比後端佔位的 5 分鐘久一點
let SERVER_PLAN_BUSY_MAX: Int = 42
/// 斷線之後隔幾秒再連、連續幾次連不上就停
let SERVER_PLAN_DROP_SECS: Double = 3
let SERVER_PLAN_DROP_MAX: Int = 20
/// 等到逾時（一次 150 秒）最多接著再問幾次
let SERVER_PLAN_LATE_MAX: Int = 2

/// 接著問了幾次
struct ServerPlanWait: Equatable, Sendable {
    var busy: Int = 0
    var drops: Int = 0
    var late: Int = 0
}

/// 接著問也沒等到結果。代號還留著，再按一次會接著同一次
enum ServerPlanLate: Error, Equatable, Sendable {
    /// 後端說還在做，等太久了
    case still
    /// 連不回去，不知道排好了沒
    case lost
}

enum ServerPlanNext: Equatable, Sendable {
    /// 過幾秒用同一個代號再問
    case again(Double)
    case stop(ServerPlanLate)
    /// 不是等得到的錯，照原本的錯處理
    case fail
}

/// 沒收到結果之後怎麼辦：後端說還在做、斷線、逾時就接著問，其他的錯不重試
func serverPlanNext(_ wait: inout ServerPlanWait, _ error: Error) -> ServerPlanNext {
    if let e = error as? AskError {
        // 409 才是還在做；429 是送太多次，不接著送
        guard e == AskError.busy(409) else { return .fail }
        wait.drops = 0
        wait.busy += 1
        return wait.busy > SERVER_PLAN_BUSY_MAX ? .stop(.still) : .again(SERVER_PLAN_POLL_SECS)
    }
    guard let e = error as? URLError else { return .fail }
    switch e.code {
    case .timedOut:
        wait.late += 1
        return wait.late > SERVER_PLAN_LATE_MAX ? .stop(.lost) : .again(SERVER_PLAN_DROP_SECS)
    case .networkConnectionLost, .notConnectedToInternet, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed,
        .secureConnectionFailed, .dataNotAllowed, .internationalRoamingOff, .callIsActive:
        wait.drops += 1
        return wait.drops > SERVER_PLAN_DROP_MAX ? .stop(.lost) : .again(SERVER_PLAN_DROP_SECS)
    default:
        return .fail
    }
}

/// 等幾秒。取消了就丟 CancellationError
func serverPlanNap(_ secs: Double) async throws {
    try await Task.sleep(nanoseconds: UInt64(secs * 1_000_000_000))
}

/// 請後端排整趟，等到有結果：還在做、斷線就用同一個代號接著問。等太久丟 ServerPlanLate，其他的錯照 askServerPlan。
/// nap 只有測試會換掉
func waitServerPlan(
    _ ask: ServerPlanAsk, _ dest: AIDest, nap: (Double) async throws -> Void = serverPlanNap
) async throws -> ServerPlanGot {
    var wait: ServerPlanWait = ServerPlanWait()
    while true {
        do {
            return try await askServerPlan(ask, dest)
        } catch {
            try Task.checkCancellation()
            switch serverPlanNext(&wait, error) {
            case .again(let secs):
                try await nap(secs)
            case .stop(let late):
                throw late
            case .fail:
                throw error
            }
        }
    }
}

/* ---------- 句數和通行證的狀態（存在手機裡，沒網路也看得到上次的） ---------- */

/// 後端上次講的，某一趟的樣子
struct PassInfo: Codable, Equatable, Sendable {
    /// 這一趟有效的通行證張數
    var passes: Int
    /// 這一趟還能問幾句：剩的試用加這趟的通行證
    var left: Int
    /// 裡面屬於試用的
    var trialLeft: Int
    /// 後端什麼時候講的（1970 起算的秒數）
    var at: Double
    /// 這一趟還能不算次數排整趟幾次（0 或 1）。後端還沒講過是 nil（舊存檔也是）
    var planLeft: Int? = nil
    /// 這一趟還能重排幾次，沒有通行證是 0。後端還沒講過是 nil
    var redoLeft: Int? = nil
}

/// 這支手機知道的全部。account 是鑰匙圈裡那個代號：這一份會跟著備份到新手機，代號不會，對不上就當沒問過
struct PassBook: Codable, Equatable, Sendable {
    var account: String = ""
    /// 試用還剩幾句。nil 是還沒問過後端
    var trial: Int? = nil
    /// 每一趟，用 Trip.id 記
    var trips: [String: PassInfo] = [:]
    /// 這支手機免費排整趟那一次用掉了沒（整支手機共用，不分哪一趟）。後端還沒講過是 nil，舊存檔也是
    var freeUsed: Bool? = nil
}

/// 讀回來。讀不懂、代號跟這支手機的對不上、這支手機還沒有代號，都從沒問過開始
func passBookRead(_ data: Data?, account: String) -> PassBook {
    var fresh: PassBook = PassBook()
    fresh.account = account
    guard let data = data, !account.isEmpty, let book = try? JSONDecoder().decode(PassBook.self, from: data),
        book.account == account
    else { return fresh }
    return book
}

/// 記下後端剛講的。試用是整支手機共用的，所以別趟的剩幾句也跟著對齊
func passNote(_ book: inout PassBook, _ tripId: String, _ got: ServerLeft, at: Double) {
    let trial: Int = max(0, got.trialLeft)
    let left: Int = max(trial, got.left)
    var passes: Int = got.passes ?? book.trips[tripId]?.passes ?? 0
    // 問一句那條路不講張數：剩的比試用多，就是至少有一張
    if got.passes == nil && left > trial && passes == 0 { passes = 1 }
    book.trial = trial
    for (id, old) in book.trips where id != tripId {
        var info: PassInfo = old
        let own: Int = max(0, old.left - old.trialLeft)
        info.trialLeft = trial
        info.left = own + trial
        book.trips[id] = info
    }
    let old: PassInfo? = book.trips[tripId]
    var info: PassInfo = PassInfo(passes: max(0, passes), left: left, trialLeft: trial, at: at)
    if let plan = got.plan {
        info.planLeft = max(0, plan.planLeft)
        info.redoLeft = max(0, plan.redoLeft)
    } else if info.passes <= (old?.passes ?? 0) {
        // 這次沒講次數（問一句那條路）：留著上次的。張數變多了的話上次的不準，當成還沒問過
        info.planLeft = old?.planLeft
        info.redoLeft = old?.redoLeft
    }
    book.trips[tripId] = info
    // 免費那一次是整支手機共用的。沒有通行證的這一趟，後端講的「不算次數那一次」還在不在，就是免費那一次還在不在
    // （後端的算法：這趟沒排過，而且有通行證或免費的還沒用）。有通行證的那一趟看不出來，不動
    if let plan = got.plan, info.passes == 0 {
        book.freeUsed = plan.planLeft <= 0
    }
}

/// 不用送就知道要通行證：免費排整趟那一次用過了，這一趟又沒有通行證。
/// 新開的一趟（還沒問過後端）也算，開一趟那幾頁用 nil 問。後端還沒講過免費那次的就不算，照送
func passFreeGone(_ book: PassBook, _ tripId: String?) -> Bool {
    return book.freeUsed == true && passCount(book, tripId) == 0
}

/// 後端只講了排整趟的次數（plan_quota 那一包沒有句數）：句數、張數照手機上次記的，湊成 passNote 吃的樣子
func passPlanAsLeft(_ book: PassBook, _ tripId: String, _ plan: ServerPlanLeft) -> ServerLeft {
    return ServerLeft(
        left: passLeft(book, tripId), trialLeft: passTrial(book), passes: passCount(book, tripId), plan: plan)
}

/// 這一趟還能不算次數排整趟幾次（0 或 1）。這一趟還沒問過後端是 nil
func passPlanLeft(_ book: PassBook, _ tripId: String?) -> Int? {
    guard let id = tripId, let info = book.trips[id] else { return nil }
    return info.planLeft
}

/// 這一趟還能重排幾次。這一趟還沒問過後端是 nil
func passRedoLeft(_ book: PassBook, _ tripId: String?) -> Int? {
    guard let id = tripId, let info = book.trips[id] else { return nil }
    return info.redoLeft
}

/// 不用送就知道後端會擋：這一趟後端講過次數，排整趟和重排都是 0（這趟排過了，後端一律算重排）。
/// 還沒問過、還有任何一種，都照送，由後端決定
func passPlanBlocked(_ book: PassBook, _ tripId: String?) -> Bool {
    guard let plan = passPlanLeft(book, tripId), let redo = passRedoLeft(book, tripId) else { return false }
    return plan <= 0 && redo <= 0
}

/// 後端說這一趟沒有句數了：試用和這趟的通行證都用完。買過幾張照舊記著
func passEmpty(_ book: inout PassBook, _ tripId: String, at: Double) {
    passNote(&book, tripId, ServerLeft(left: 0, trialLeft: 0, passes: nil), at: at)
}

/// 試用還剩幾句。還沒問過後端就當全部都在
func passTrial(_ book: PassBook) -> Int {
    return max(0, book.trial ?? AI_TRIAL_SAYS)
}

/// 這一趟還能問幾句。這一趟還沒問過後端，就是剩的試用
func passLeft(_ book: PassBook, _ tripId: String?) -> Int {
    if let id = tripId, let info = book.trips[id] { return max(0, info.left) }
    return passTrial(book)
}

/// 這一趟有幾張有效的通行證（上次後端講的）
func passCount(_ book: PassBook, _ tripId: String?) -> Int {
    guard let id = tripId, let info = book.trips[id] else { return 0 }
    return max(0, info.passes)
}

/* ---------- 買了要綁哪一趟 ---------- */

/// 買之前先記住是替哪一趟買的：付款成功、app 被關掉、家長隔天才同意，回來都還知道要綁哪一趟。
/// byToken 的鍵是買的時候帶給 Apple 的那串（appAccountToken，小寫 UUID），交易上會原樣帶回來；
/// byTx 的鍵是交易編號，使用者事後自己指定綁哪一趟時記的
struct PassIntents: Codable, Equatable, Sendable {
    var byToken: [String: String] = [:]
    var byTx: [String: String] = [:]
}

func passIntentAdd(_ x: inout PassIntents, token: String, tripId: String) {
    x.byToken[token.lowercased()] = tripId
}

/// 指定這一筆交易綁哪一趟
func passIntentClaim(_ x: inout PassIntents, tx: String, tripId: String) {
    x.byTx[tx] = tripId
}

/// 這一筆交易是替哪一趟買的。指定過的優先；都不知道是 nil（不能亂綁，綁了不能換）
func passIntentTrip(_ x: PassIntents, token: String?, tx: String) -> String? {
    if let id = x.byTx[tx] { return id }
    if let t = token, let id = x.byToken[t.lowercased()] { return id }
    return nil
}

/// 這一筆處理完了（綁好了、取消了、退款了），不用再記
func passIntentDone(_ x: inout PassIntents, token: String?, tx: String?) {
    if let t = token { x.byToken[t.lowercased()] = nil }
    if let tx = tx { x.byTx[tx] = nil }
}

/* ---------- 綁定、查狀態的結果 ---------- */

/// 買通行證、綁到這一趟沒成的原因。畫面照它寫字、決定要不要放「再試一次」
enum PassFail: String, Equatable, Sendable {
    /// 沒連上
    case offline
    /// 後端說現在太多人在用、送太快、今天送太多次：等一下再試
    case busy
    /// 後端壞掉、還沒準備好、回了認不得的東西，或 Apple 那邊不明的錯：等一下再試
    case down
    /// 這支手機驗證沒過
    case verify
    /// 這支手機沒有 App Attest，後端認不得
    case unsupported
    /// Apple 那邊沒有這個商品（還沒建、還沒過審、沒網路）
    case noProduct
    /// 這支手機不能買東西（螢幕使用時間擋掉了）
    case notAllowed
    /// 付款沒完成、交易後端驗不過
    case rejected
    /// 這張通行證已經退款
    case refunded
    /// 這張通行證已經用在別趟
    case otherTrip
    /// 這張通行證綁在別支手機
    case otherPhone
    /// 不知道這一筆要綁哪一趟，等使用者指定（claimPass）
    case noTrip
}

/// 綁定、查狀態回的錯換成原因
func passFailOf(_ status: Int, _ body: Data) -> PassFail {
    let got: (error: String, reason: String, now: Int?) = serverCode(body)
    switch got.error {
    case "needs_purchase":
        return got.reason == "revoked" ? PassFail.refunded : PassFail.rejected
    case "pass_used":
        return got.reason == "other_phone" ? PassFail.otherPhone : PassFail.otherTrip
    case "not_registered", "attest_failed", "clock":
        return .verify
    case "busy", "too_fast", "too_many", "rate_limited", "ai_busy":
        return .busy
    default:
        // 沒有代號也可能是前面那一層擋下來的，看狀態碼
        return status == 429 || status == 529 ? PassFail.busy : PassFail.down
    }
}

/// 這個原因再試一次有沒有機會成
func passFailCanRetry(_ f: PassFail) -> Bool {
    switch f {
    case .offline, .busy, .down, .verify, .noProduct, .rejected:
        return true
    case .unsupported, .notAllowed, .refunded, .otherTrip, .otherPhone, .noTrip:
        return false
    }
}

/// 綁不成的那一筆交易要不要結掉（finish）。結掉之後 Apple 不會再送回來：
/// 綁好了、已經用在別趟（東西給了）、退款了才結；其他的留著，下次開 app 再補綁
func passFailFinishes(_ f: PassFail) -> Bool {
    return f == PassFail.otherTrip || f == PassFail.refunded
}
