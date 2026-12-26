// 「請 AI 給幾個候選」共用的規則（2026-12-26，.vibe/每個城市拉齊-施工規格.md 第 2 節）。
// 換一站、重排一天、下雨、附近都送聊天那條路（/v1/ask 的 chat），請 AI 把地方放在 ops 裡，收到之後不直接套用。
// 這裡管：訊息多長、回來的 ops 怎麼挑、挑了的寫回哪一種 op、等的時候行程有沒有變、叫不到 AI 怎麼講。
// 每一種自己的訊息和做法在 SwapAsk.swift、DayAsk.swift、RainAsk.swift、NearbyAsk.swift；叫 AI 在 App/AppStore+AskOnce.swift。
// 純函式，不連網。
//
// 站的代號在訊息裡一律寫成 [代號]，跟提示詞裡的行程一樣，UI 測試的假 AI 也照這個認。
import Foundation

/* ---------- 送出去的 ---------- */

/// 一句訊息最多幾個字（UTF-16）。後端收 SERVER_MSG_MAX（1,000），超過會直接切掉後面，格式說明就不見了，所以留 100。
/// 每一種訊息都要有測試擋在這個數字以內
let ASK_MSG_MAX: Int = 900

/// 放進訊息裡的站名：一行、最多 40 個字。自己加的站名字可以打很長
func askName(_ name: String) -> String {
    return serverCut(oneLine(name).trimmingCharacters(in: .whitespacesAndNewlines), 40)
}

/// 「這幾個給過了，不要再給：…」。seen 照給的順序；room 是這一句最多幾個字，放不下就先丟最舊的。一個都放不下是空字串
func askSeenText(_ seen: [String], room: Int) -> String {
    let head: String = "這幾個給過了，不要再給："
    var names: [String] = []
    for name in seen.reversed() {
        let next: [String] = [askName(name)] + names
        if (head + next.joined(separator: "、") + "。").utf16.count > room { break }
        names = next
    }
    return names.isEmpty ? "" : head + names.joined(separator: "、") + "。"
}

/* ---------- 收回來的 ---------- */

/// AI 給的一個候選。packId 有值的是資料包裡的，其他欄都用查過的那一筆；沒有值的每一欄都還沒核對過
struct SwapIdea: Identifiable, Hashable, Sendable {
    /// 名字整理過的樣子，同一份清單裡不會重複
    var id: String
    var place: AiPlace
    /// 離 AskIdeaRule.from 大概幾公里（直線加三成，跟別處的估法一樣）。有一邊沒有位置就是 nil
    var away: Double?
    /// 資料包的地點代號。別的城市、AI 自己提的是 nil。要整筆資料用 placeOf(packId, trip)
    var packId: String? = nil
}

/// 回來的 ops 要怎麼挑
struct AskIdeaRule {
    /// 收哪一種："replace"（地方在 with）或 "add"（地方在 id 或 place）。其他種都丟掉。
    /// add 的 day、part 不看，要看的（重排一天）自己先把 ops 篩過再傳進來
    var op: String
    /// 只收換這一站的（replace 用）。nil 是不看
    var stopId: String? = nil
    /// 從哪裡算遠近。沒有座標就不擋遠的，away 是 nil
    var from: GeoPt
    /// 直線超過這麼多公里的不列
    var km: Double
    /// 離 from 太遠、但離這裡面隨便一個夠近的也收（換一站：同一天其他站、住的地方）。away 照舊從 from 算
    var near: [GeoPt] = []
    /// 排在第幾天、哪個時段：資料包的地方那時候不開就不列。nil 是還不知道，不查
    var day: Int? = nil
    var part: Part? = nil
    /// AI 沒寫、寫錯類別或大小時用的
    var cat: Cat = .sight
    var size: StopSize = .S
    /// 前面給過的名字，不再列
    var seen: [String] = []
    /// 最多幾個
    var max: Int = 3
    /// 平常的我。有給的話，資料包裡他說過以後不排的不列
    var settings: Settings? = nil
    /// 還有別的條件（例：下雨不要戶外的），回 false 就不列，後面的會遞補
    var keep: (SwapIdea) -> Bool = { (_: SwapIdea) -> Bool in true }
}

private func askText(_ v: Any?, _ max: Int) -> String {
    guard let s = v as? String else { return "" }
    return serverCut(oneLine(s).trimmingCharacters(in: .whitespacesAndNewlines), max)
}

/// 數字，寫成字串的也收
private func askNum(_ v: Any?) -> Double? {
    if let s = v as? String { return Double(s.trimmingCharacters(in: .whitespacesAndNewlines)) }
    if let d = v as? Double { return d }
    if let i = v as? Int { return Double(i) }
    return nil
}

/// 認是不是同一個地方用的：整個名字，加上拿掉括號那一段的（「淺草寺（酸漿市）」也認得「淺草寺」）
func askKeys(_ name: String) -> [String] {
    var bare: String = ""
    var depth: Int = 0
    for ch in name {
        if ch == "（" || ch == "(" {
            depth += 1
        } else if ch == "）" || ch == ")" {
            depth = max(0, depth - 1)
        } else if depth == 0 {
            bare.append(ch)
        }
    }
    return [vetKey(name), vetKey(bare)].filter { (k: String) -> Bool in !k.isEmpty }
}

/// 資料包的一筆寫成候選的樣子
private func askPackPlace(_ p: Place) -> AiPlace {
    var out: AiPlace = AiPlace(n: p.n)
    out.kr = p.kr.isEmpty ? nil : p.kr
    out.c = p.c.rawValue
    out.s = p.s.rawValue
    out.tip = p.tip
    out.lat = p.lat
    out.lng = p.lng
    return out
}

/// 資料包的這個地方，這趟那時候能不能列
private func askPackOpen(
    _ p: Place, _ t: Trip, _ rule: AskIdeaRule, _ closed: ClosedCheck, _ parts: PartCheck
) -> Bool {
    if let f = factOf(p.id), f.gone != nil { return false }
    if let st = rule.settings, banned(p, st) { return false }
    guard let day = rule.day else { return true }
    if closedOnTripDay(t.start, day, p.id, closed) != nil { return false }
    if let part = rule.part, closedAtTripPart(t.start, day, part, p.id, parts) != nil { return false }
    return true
}

/// AI 回的 ops → 候選，照它給的順序。
/// 這幾種丟掉：不是要的那種 op、沒名字、重複、行程裡已經有、給過的、離太遠、不在這個城市；資料包的那天不開也丟掉。
/// 地方寫成代號（"p12"）的查資料包；寫成物件、但其實是資料包裡有的，換成那一筆。這個城市沒有資料包就都不收：
/// 代號查不到，跟首爾資料包同名的是搬錯城市。一個都沒有回空的，畫面照實講。
/// 好幾站各換一個（下雨）：一站叫一次，把前面挑到的名字接進 seen，才不會兩站換成同一個
func askIdeas(
    _ ops: [Any], _ t: Trip, _ rule: AskIdeaRule, closed: ClosedCheck = closedByFacts,
    parts: PartCheck = partClosedByFacts
) -> [SwapIdea] {
    let city: CityInfo = t.cityNow
    let ids: Set<String> = usedIds(t)
    var used: Set<String> = []
    for y in allItems(t) { used.formUnion(askKeys(y.it.n) + askKeys(y.it.kr)) }
    for name in rule.seen { used.formUnion(askKeys(name)) }
    var out: [SwapIdea] = []
    for raw in ops {
        if out.count >= rule.max { break }
        guard let o = raw as? [String: Any], (o["op"] as? String) == rule.op else { continue }
        if let id = rule.stopId, (o["id"] as? String) != id { continue }
        // add 跟 applyOps 讀的順序一樣：先看 id，沒有才看 place
        var src: Any? = o[rule.op == "add" ? "id" : "with"]
        if src == nil || src is NSNull { src = o["place"] }

        var pack: Place? = nil
        var place: AiPlace
        if let code = src as? String {
            guard let p = placeOf(code, t) else { continue }
            pack = p
            place = askPackPlace(p)
        } else if let w = src as? [String: Any] {
            let n: String = askText(w["n"], 40)
            let kr: String = askText(w["kr"], 60)
            if askKeys(n).isEmpty { continue }
            if t.hasPack {
                pack = vetTwin(VetAsk(n: n, kr: kr, lat: nil, lng: nil), city: city)
            } else if PLACES.contains(where: { (p: Place) -> Bool in p.n == n || (!kr.isEmpty && p.kr == kr) }) {
                continue
            }
            if let p = pack {
                place = askPackPlace(p)
            } else {
                place = AiPlace(n: n)
                place.kr = kr.isEmpty ? nil : kr
                let tip: String = askText(w["tip"], 80)
                place.tip = tip.isEmpty ? nil : tip
                let cat: Cat = (w["c"] as? String).flatMap { (c: String) -> Cat? in Cat(rawValue: c) } ?? rule.cat
                place.c = cat.rawValue
                let size: StopSize =
                    (w["s"] as? String).flatMap { (s: String) -> StopSize? in StopSize(rawValue: s) } ?? rule.size
                place.s = size.rawValue
                if let lat = askNum(w["lat"]), let lng = askNum(w["lng"]) {
                    if !aiSpotFits(city, lat, lng) { continue }
                    place.lat = lat
                    place.lng = lng
                }
            }
        } else {
            continue
        }

        guard let key = askKeys(place.n).first else { continue }
        let keys: [String] = askKeys(place.n) + askKeys(place.kr ?? "")
        if keys.contains(where: { (k: String) -> Bool in used.contains(k) }) { continue }
        if let p = pack, ids.contains(p.id) || !askPackOpen(p, t, rule, closed, parts) { continue }
        let away: Double? = km(rule.from, GeoPt(lat: place.lat, lng: place.lng))
        // km() 是直線加三成，除回去
        if let far = away, far / 1.3 > rule.km {
            let here: GeoPt = GeoPt(lat: place.lat, lng: place.lng)
            let close: Bool = rule.near.contains { (pt: GeoPt) -> Bool in
                return km(pt, here).map { (d: Double) -> Bool in d / 1.3 <= rule.km } ?? false
            }
            if !close { continue }
        }
        let idea: SwapIdea = SwapIdea(id: key, place: place, away: away, packId: pack?.id)
        if !rule.keep(idea) { continue }
        used.formUnion(keys)
        out.append(idea)
    }
    return out
}

/* ---------- 挑了之後 ---------- */

/// 這個候選是不是已經在行程裡了。找到之後才從別的地方排進來的，列的時候擋不到
func askHas(_ t: Trip, _ idea: SwapIdea) -> Bool {
    if let id = idea.packId, usedIds(t).contains(id) { return true }
    let keys: [String] = askKeys(idea.place.n) + askKeys(idea.place.kr ?? "")
    return allItems(t).contains { (x: Found) -> Bool in
        let here: [String] = askKeys(x.it.n) + askKeys(x.it.kr)
        return here.contains { (k: String) -> Bool in keys.contains(k) }
    }
}

/// 拿來換掉 stopId 的那一步，跟聊天的 replace 同一種。資料包的只寫代號，查地圖（vetPlaces）會自己跳過
func askReplaceOp(_ idea: SwapIdea, _ stopId: String) -> [String: Any] {
    let with: OpPlace = idea.packId.map { (id: String) -> OpPlace in OpPlace.id(id) } ?? OpPlace.place(idea.place)
    return opJSON(Op.replace(id: stopId, with: with))
}

/// 加進第 day 天 part 的那一步，跟聊天的 add 同一種
func askAddOp(_ idea: SwapIdea, _ day: Int, _ part: Part) -> [String: Any] {
    return opJSON(Op.add(day: day, part: part, id: idea.packId, place: idea.packId == nil ? idea.place : nil))
}

/* ---------- 等的時候行程有沒有變 ---------- */

/// 兩份行程一不一樣，不看問過幾句：AI 回了那一句，句數自己會變，不算改過
func askSameTrip(_ a: Trip, _ b: Trip) -> Bool {
    var x: Trip = a
    x.aiUsed = b.aiUsed
    return x == b
}

/// 送出去到現在，行程、訂好的勾、現在的時段都沒變（replanStill 的比法）
func askStill(_ d: AppState, _ before: Trip, _ checks: [String: Bool], _ at: TripNow?, _ now: TripNow?) -> Bool {
    guard let trip = d.trip else { return false }
    return askSameTrip(trip, before) && d.checks == checks && at?.day == now?.day && at?.part == now?.part
}

/* ---------- 畫面上的字 ---------- */

/// 退回手機規則時寫的那一句
let ASK_PHONE_NOTE: String = "手機自己排的，沒有問 AI"
/// 等的時候行程改過，回來的不用
let ASK_CHANGED: String = "行程剛剛有改過，這次沒有換。要的話再按一次。"

/// 現在為什麼叫不到 AI
enum AskOff: Equatable, Sendable {
    /// 沒接 AI，或這支手機走不了後端
    case noAI
    /// 後端答不了這一趟
    case notServed
    case offline
    /// 這趟的句數用完了
    case quota
}

/// 叫不到 AI 的原因，寫給人看的
func askOffText(_ off: AskOff) -> String {
    switch off {
    case .noAI: return "這支手機現在問不到 AI，找不了。"
    case .notServed: return "AI 現在答不了這一趟，找不了。"
    case .offline: return "現在沒有網路，找不了。連上再試。"
    case .quota: return "這趟的 AI 句數用完了。"
    }
}

/// 按之前寫的那一行：會算一句、還剩幾句。不限句數的（自己的金鑰、連電腦）是 nil
func askCostText(_ left: Int?) -> String? {
    guard let left = left else { return nil }
    return "會用掉一句，AI 有回答才算。這趟還能問 AI \(left) 句。"
}

/// 還沒查過地圖的候選掛的小標，跟排進去之後那一站的一樣（aiTag）
let ASK_IDEA_TAG: String = "AI 加的・未核對"

/// 候選的小標：資料包的寫核對到哪裡，AI 自己提的寫未核對
func askIdeaTag(_ idea: SwapIdea) -> String {
    guard let id = idea.packId else { return ASK_IDEA_TAG }
    return factLabel(factOf(id))
}

/// 資料包的候選多寫一行：哪一帶、停多久、要不要先訂、固定休哪天。不是資料包的是 nil。只寫資料裡有的
func askPackLine(_ idea: SwapIdea, _ t: Trip) -> String? {
    guard let id = idea.packId, let p = placeOf(id, t) else { return nil }
    var out: [String] = [AREA[need: p.a], "建議停留\(suggestedStay(p))（估）"]
    if p.b == true { out.append("要先訂") }
    if let f = factOf(id), let shut = closedShort(f) { out.append(shut) }
    return out.joined(separator: "・")
}
