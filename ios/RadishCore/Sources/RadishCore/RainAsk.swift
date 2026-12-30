// 「下雨，換成室內的」請 AI 換（2026-12-26，.vibe/每個城市拉齊-施工規格.md 第三步）。每個城市同一套。
// 把這天能換的站列給 AI，請它挑出戶外的、各給一個 replace；先查地圖拿到真的座標、擋掉太遠的，列出來按了才換。
// 首爾叫不到 AI 才用手機規則（RainSwap.swift 的 rainPlan）。app 不查天氣，使用者自己按的。
// 訊息照 .vibe/重排一天-試排.md 的定稿，改字要重新試排。純函式，不連網；叫 AI 在 app 的 AppStore+RainAsk.swift。
import Foundation

/// 離原本那一站直線超過這麼多公里的不列
let RAIN_ASK_KM: Double = 10
/// 一次最多問幾站，超過的不列出去
let RAIN_ASK_MAX: Int = 12

/// 一站換一站，AI 給的
struct RainAskPick: Hashable, Sendable {
    var outId: String
    var outName: String
    var part: Part
    var idea: SwapIdea
    /// 位置是 Apple 地圖查到的
    var found: Bool
}

/* ---------- 送出去的 ---------- */

/// 資料包說在室內的站
private func rainPacked(_ t: Trip, _ it: Stop) -> Bool {
    return placeOf(it.id, t).map { (p: Place) -> Bool in rainIndoor(p) } ?? false
}

/// 這天還沒去、下雨可能會想換的站，不管現在動不動得了。吃的不換，換掉那一餐就沒了
private func rainKept(_ t: Trip, _ day: Int) -> [Found] {
    return dayStops(t, day).filter { (x: Found) -> Bool in
        return x.it.status == .kept && x.it.c != .eat && !stopIsStay(t, x.it) && !rainPacked(t, x.it)
    }
}

/// 列給 AI 挑的站：上面那些裡，時段還沒過、沒被 dayHeldAI 留住的
func rainAskable(_ d: AppState, _ day: Int, _ now: TripNow?) -> [Found] {
    guard let t = d.trip else { return [] }
    let held: Set<String> = dayHeldAI(t, day, d.checks)
    let open: [Found] = rainKept(t, day).filter { (x: Found) -> Bool in
        return !held.contains(x.it.id) && !slotPast(now, day, x.s.part)
    }
    return Array(open.prefix(RAIN_ASK_MAX))
}

/// 這天沒有能列給 AI 的站：為什麼
func rainAskStuck(_ d: AppState, _ day: Int) -> String {
    guard let t = d.trip, !rainKept(t, day).isEmpty else { return RAIN_NO_OUTDOOR }
    return "這天的站都換不動（鎖住、訂好、自己加的或已經過了），沒有動。"
}

/// 送給 AI 的那一份行程：不動的站標鎖住。訂好的站欄位裡沒有地方寫，標了 AI 才知道不能動
func rainAskTrip(_ d: AppState, _ day: Int) -> Trip? {
    guard var t = d.trip else { return nil }
    let held: Set<String> = dayHeldAI(t, day, d.checks)
    for x in dayStops(t, day) where held.contains(x.it.id) { t.slots[x.si].items[x.ii].lock = true }
    return t
}

/// 送給 AI 的那一句。ids 是 rainAskable 的真代號，codes 用 rainAskTrip 做的；seen 是前面給過的名字
func rainAskText(_ t: Trip, _ day: Int, _ ids: [String], _ codes: AskCodes, seen: [String] = []) -> String {
    let pack: String = t.hasPack ? "，<candidates> 裡有的寫 id" : ""
    var shut: String = ""
    if !t.start.isEmpty {
        let week: String = "週" + weekday(addDays(t.start, day - 1))
        shut = "那天是\(week)，\(week)固定休館的不要排。"
    }
    var lines: [String] = [
        "第 \(day) 天會下雨，我想把戶外的站換成室內的。只看這幾站：\(askCodeList(ids, codes))，別的站不要動。",
        "先挑出大部分時間在戶外的，每一站寫一個 replace，id 是那一站，with 是一個室內的地方\(pack)。"
            + "本來就在室內的不要寫，全部都在室內就給空的 ops。",
        "op 只能是 replace，一站最多一個，每一站換的地方都不一樣。place 每一欄都要填，n 寫中文名，"
            + "不確定怎麼翻就照抄當地名稱，不要套別的地方的名字；當地文字寫在 kr；lat、lng 寫大概的位置就好，app 會再查地圖。",
        "室內是整個地方都有屋頂：博物館、美術館、水族館、百貨公司、地下街、有屋頂的市場、室內的體驗。"
            + "公園、庭園、寺廟、神社、老街、露天市集、戶外觀景台都不算。",
        "離原本那一站 10 公里內，近一點的優先，原本那個時段要開著。\(shut)",
        "要真的有、有自己的名字，不要行程裡已經有的，也不要同一個地方裡面的一部分。",
    ]
    let tail: String = "tip 一句，30 字以內。reply 一句話就好。tip 和 reply 都不要寫到代號、座標、ops。"
    let used: Int = (lines + [tail]).joined(separator: "\n").utf16.count
    let given: String = askSeenText(seen, room: ASK_MSG_MAX - used - 1)
    if !given.isEmpty { lines.append(given) }
    return (lines + [tail]).joined(separator: "\n")
}

/* ---------- 收回來的 ---------- */

/// 要拿去查地圖的那幾步：只收 replace、代號在列出去的名單裡，一站只收第一個。ops 已經換回真代號
func rainAskOps(_ ops: [Any], _ ids: [String]) -> [Any] {
    var left: Set<String> = Set(ids)
    return ops.filter { (raw: Any) -> Bool in
        guard let o = raw as? [String: Any], (o["op"] as? String) == "replace", let id = o["id"] as? String
        else { return false }
        return left.remove(id) != nil
    }
}

/// 查過地圖的 → 要列出來的，照這天的順序。地圖上沒有的不列；說不準的列，座標已經拿掉、不知道多遠。
/// 公園散步的、知道是露天的、要先訂的（當天多半訂不到）不收；一個一個試著換上去，兩站才不會換成同一個
func rainAskPicks(
    _ list: [AskVetOp], _ d: AppState, _ day: Int, _ ids: [String], seen: [String] = [],
    closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts
) -> [RainAskPick] {
    guard let trip = d.trip else { return [] }
    let st: Settings = tripSettings(tripOwnSettings(d), trip.tweaks)
    let noUp: Bool = st.body.contains(.stairs)
    var t: Trip = trip
    var seeds: [Seed] = d.seeds
    var out: [RainAskPick] = []
    for x in dayStops(trip, day) where ids.contains(x.it.id) {
        let hits: [AskVetOp] = list.filter { (v: AskVetOp) -> Bool in (v.op["id"] as? String) == x.it.id }
        let now: Trip = t
        let rule: AskIdeaRule = AskIdeaRule(
            op: "replace", stopId: x.it.id, from: GeoPt(x.it), km: RAIN_ASK_KM, day: day, part: x.s.part,
            cat: .sight, size: x.it.s, seen: seen, max: 1, settings: st,
            keep: { (idea: SwapIdea) -> Bool in
                if idea.place.c == Cat.nature.rawValue { return false }
                if askTwin(idea.place, trip) || askTwin(idea.place, now) { return false }
                guard let id = idea.packId, let p = placeOf(id, trip) else { return true }
                // 小地方不換成主要景點，那天會太累
                if p.s == .L && x.it.s != .L { return false }
                return !rainOpenAir(p) && p.b != true && !(noUp && p.up == true)
            })
        let good: [Any] = askVetted(hits, unsure: true)
        guard var idea = askIdeas(good, t, rule, closed: closed, parts: parts).first else { continue }
        // AI 自己提的大小沒核對過，照原本那一站的
        if idea.packId == nil { idea.place.s = x.it.s.rawValue }
        let found: Bool = hits.contains { (v: AskVetOp) -> Bool in v.look == .found }
        let pick: RainAskPick = RainAskPick(
            outId: x.it.id, outName: x.it.n, part: x.s.part, idea: idea, found: found)
        if applyOps(&t, &seeds, [rainOp(pick)], nil, true).changes.isEmpty { continue }
        out.append(pick)
    }
    return out
}

/// 列出來之後行程可能又改過：原本那站還能換、換上的還沒排進來的才留著
func rainAskLeft(_ picks: [RainAskPick], _ d: AppState, _ day: Int, _ now: TripNow?) -> [RainAskPick] {
    guard let t = d.trip, !picks.isEmpty else { return [] }
    let ids: Set<String> = Set(rainAskable(d, day, now).map { (x: Found) -> String in x.it.id })
    return picks.filter { (p: RainAskPick) -> Bool in
        return ids.contains(p.outId) && !askHas(t, p.idea) && !askTwin(p.idea.place, t)
    }
}

/* ---------- 換上去 ---------- */

/// 換掉那一站的那一步。地圖查到過的把記號帶上，排進去才會標「位置查得到」
private func rainOp(_ p: RainAskPick) -> [String: Any] {
    var o: [String: Any] = askReplaceOp(p.idea, p.outId)
    if p.found, var with = o["with"] as? [String: Any] {
        with[AI_SEEN_KEY] = true
        o["with"] = with
    }
    return o
}

/// 照列的換上去，回提示條那一句；一站都沒換成是 nil、d 不動。呼叫端用 act(undoable: true) 包起來
func applyRainAsk(_ d: inout AppState, _ day: Int, _ picks: [RainAskPick], _ now: TripNow?) -> String? {
    var done: [RainAskPick] = []
    // 換掉的站是他開一趟時點名要的：放進下次再來，放晴了排得回來
    for p in rainAskLeft(picks, d, day, now) where swapTakeIdea(&d, p.outId, [rainOp(p)], why: RAIN_SWAPPED_WHY) != nil {
        done.append(p)
    }
    if done.isEmpty { return nil }
    let sure: Bool = done.allSatisfy { (p: RainAskPick) -> Bool in rainSure(p) }
    var out: String = "第 \(day) 天換了 \(done.count) 站，" + (sure ? "換上的都在室內。" : "AI 說在室內的沒核對過。")
    if done.count < picks.count { out += "有 \(picks.count - done.count) 站沒換成。" }
    return out
}

/* ---------- 畫面上的字 ---------- */

/// 沒有下雨會想換掉的站時講的那一句。多米 2026-12-25 定：只講 app 做了什麼，不判斷那站淋不淋雨
let RAIN_NO_OUTDOOR: String = "這天沒有我會幫你換的站，行程沒動。"
/// AI 給空的：正常的結果，不是沒找到
let RAIN_ASK_INDOOR: String = "這幾站 AI 看都在室內，不用換。"
/// AI 有給，但沒有一個能用
let RAIN_ASK_NONE: String = "這次沒找到可以換的室內地方，行程沒有動。"
/// 資料包沒有列在室內名單上的都掛這句
let RAIN_ASK_UNCHECKED: String = "AI 說在室內，沒核對"

/// 資料包列過、知道在室內的
func rainSure(_ p: RainAskPick) -> Bool {
    guard let id = p.idea.packId else { return false }
    return PLACES.contains { (x: Place) -> Bool in x.id == id && rainIndoor(x) }
}

/// 那一列下面的小字：換掉誰、多遠，晚上換成美術館、博物館的多一句可能沒開
func rainAskLine(_ p: RainAskPick) -> String {
    let away: String = swapAwayText(p.idea.away) ?? "不知道離多遠"
    let late: String = nearbyLate(p.idea, p.part) ? "・" + NEARBY_LATE_TEXT : ""
    return "\(PART[need: p.part])・換掉「\(p.outName)」・\(away)\(late)"
}

/// 換上的有吃的、他又填過過敏：app 自己提醒，不靠 AI 的回話。沒有就是 nil
func rainAskAllergy(_ picks: [RainAskPick], _ d: AppState) -> String? {
    let eats: Bool = picks.contains { (p: RainAskPick) -> Bool in p.idea.place.c == Cat.eat.rawValue }
    guard eats, let who = eatWarnText(d.trip, tripOwnSettings(d)) else { return nil }
    return "\(who)。這裡面有吃的地方，點餐前先跟店家確認。"
}
