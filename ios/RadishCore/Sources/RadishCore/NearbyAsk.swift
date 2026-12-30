// 「附近還有什麼」請 AI 找三個（2026-12-26，.vibe/每個城市拉齊-施工規格.md 第 3 節第三步）。每個城市同一套。
// 訊息照 .vibe/重排一天-試排.md 的定稿，要換字只改 nearbyAskText。
// AI 給的座標不能信：先查地圖（AskVet.swift），再用查到的位置擋 5 公里、照遠近排。
// 首爾手機算的那份（nearbyRanked）照舊在 Plan.swift。純函式，不連網；叫 AI 在 App/AppStore+NearbyAsk.swift。
import Foundation

/// 直線超過這麼多公里就不列
let NEARBY_ASK_KM: Double = 5
/// 給過的名字最多帶幾個
let NEARBY_SEEN_MAX: Int = 9
/// 要跟 addNearby 寫的一字不差：重排靠這句認得是他自己挑的（ReplanDay.swift 的 REPLAN_OWN_WHY）
let NEARBY_WHY: String = "你從「附近還有什麼」排進來的"

/* ---------- 送出去的 ---------- */

/// 從哪裡找，寫給 AI 看的。
/// 位置只寫 AI 加的站；自己加的可能是朋友家，只寫是哪一站。住的地方只寫大概在哪一帶（wholeHomeArea）
private func nearbyAskFrom(_ t: Trip, _ base: Settings, _ day: Int, _ codes: AskCodes, _ now: TripNow?) -> String {
    let origin: NearbyOrigin = nearbyOrigin(t, base, day, now)
    if let id = origin.stopId, let it = findItem(t, id)?.it, !stopIsStay(t, it) {
        var at: String = ""
        if it.ai == true, it.mine != true, let lat = it.lat, let lng = it.lng {
            at = "（大概在緯度 \(String(format: "%.3f", lat))、經度 \(String(format: "%.3f", lng))）"
        }
        return "[\(codes.code(id))] 這一站\(at)附近"
    }
    // 中途換過住處的照那天晚上住的那一間；沒查到位置就不講，不能拿第一間冒充
    let home: Trip = tripAt(t, day, .end)
    if !stayUnplaced(t, day, .end), let area = wholeHomeArea(home, tripSettings(base, t.tweaks)) {
        return "我住的地方（大概在\(serverCut(area, 40))）附近"
    }
    return "市中心交通方便的地方"
}

/// 送給 AI 的那一句。codes 是送出去的那份複本，part 是打開時預設的時段，seen 是前面給過的。
/// now 是旅途中的現在：今天從下一站卡那一站找（nearbyOrigin）
func nearbyAskText(
    _ t: Trip, _ base: Settings, _ day: Int, _ part: Part, _ codes: AskCodes, seen: [String] = [],
    now: TripNow? = nil
) -> String {
    var shut: String = ""
    if !t.start.isEmpty {
        let week: String = "週" + weekday(addDays(t.start, day - 1))
        shut = "那天是\(week)，\(week)固定休館的不要排。"
    }
    var out: String = "我想在\(nearbyAskFrom(t, base, day, codes, now))多去一個地方，請找三個給我挑。"
    out += "app 會列出來，我點了才排進去，所以三個都要放進 ops，只寫在 reply 我看不到。\n"
    out += "ops 放三個 add，day 都寫 \(day)，part 都寫 \(part.rawValue)。時段我自己挑，那天排滿了也照樣給。別的動作都不要。\n"
    out += "三個要是不同的地方，直線 5 公里內，近的優先，附近不夠就找遠一點的，一定要給滿三個。"
    out += "\(PART[need: part])還開著的優先。\(shut)"
    if t.hasPack { out += "<candidates> 裡有的寫 id，其他的 " }
    out += "place 每一欄都要填，n 寫中文名，不確定怎麼翻就照抄當地名稱，不要套別的地方的名字；"
    out += "當地文字寫在 kr；lat、lng 寫大概的位置就好，app 會再查地圖。\n"
    out += "要真的有、有自己的名字，不要「某某小吃攤」這種統稱，不要行程裡已經有的，也不要同一個地方裡面的一部分。\n"
    let tail: String = "tip 一句，30 字以內。reply 一句話就好。tip 和 reply 都不要寫到代號、座標、ops。"
    let given: String = askSeenText(
        Array(seen.suffix(NEARBY_SEEN_MAX)), room: ASK_MSG_MAX - out.utf16.count - tail.utf16.count - 1)
    if !given.isEmpty { out += given + "\n" }
    return out + tail
}

/* ---------- 收回來的 ---------- */

/// 附近、下雨的候選都掛這一句
let NEARBY_LATE_TEXT: String = "晚上可能沒開"

/// 晚上去美術館、博物館，多半關了
func nearbyLate(_ idea: SwapIdea, _ part: Part?) -> Bool {
    return part == .eve && idea.packId == nil && idea.place.c == Cat.art.rawValue
}

/// 近的在前；不知道多遠的放後面；晚上可能沒開的放最後
private func nearbySorted(_ ideas: [SwapIdea], _ part: Part?) -> [SwapIdea] {
    return planStableSorted(ideas) { (a: SwapIdea, b: SwapIdea) -> Bool in
        let lateA: Bool = nearbyLate(a, part)
        let lateB: Bool = nearbyLate(b, part)
        if lateA != lateB { return lateB }
        guard let x = a.away else { return false }
        guard let y = b.away else { return true }
        return x < y
    }
}

/// 查過地圖的 ops → 可以列的，最多三個。查到的才有距離；地圖上沒有的不列，說不準的列、不知道多遠。
/// AI 寫的 day、part 不看。資料包的跟 nearbyRanked 一樣的篩法：不排的、要爬坡的、那天或能排的時段都不開的不列；
/// 這天已經有 2 個大站，大的不列
func nearbyIdeas(
    _ list: [AskVetOp], _ t: Trip, _ base: Settings, _ day: Int, _ now: TripNow? = nil, seen: [String] = [],
    closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts
) -> [SwapIdea] {
    let st: Settings = tripSettings(base, t.tweaks)
    let origin: NearbyOrigin = nearbyOrigin(t, base, day, now)
    let noUp: Bool = st.body.contains(.stairs)
    let bigFull: Bool = bigCount(t, day) >= wholeBigMax(st)
    // 後面擋掉的由後面遞補，所以先全收，排好再取三個
    var rule: AskIdeaRule = AskIdeaRule(op: "add", from: origin.pt, km: NEARBY_ASK_KM)
    rule.day = day
    rule.seen = seen
    rule.max = max(3, list.count)
    rule.settings = st
    let got: [SwapIdea] = askIdeas(askVetted(list, unsure: true), t, rule, closed: closed, parts: parts)
    let open: [SwapIdea] = got.filter { (idea: SwapIdea) -> Bool in
        if bigFull && idea.place.s == StopSize.L.rawValue { return false }
        guard let id = idea.packId, let p = placeOf(id, t) else { return !askTwin(idea.place, t) }
        if noUp && p.up == true { return false }
        return !nearbyParts(t, day, now, place: p, parts: parts).isEmpty
    }
    return Array(nearbySorted(open, nearbyPart(t, day, origin, now)).prefix(3))
}

/// 畫面上列的：找到之後才排進行程的拿掉，遠近照現在的起點重算（住的地方可能剛填好）
func nearbyShown(_ ideas: [SwapIdea], _ t: Trip, _ origin: NearbyOrigin, _ part: Part?) -> [SwapIdea] {
    let left: [SwapIdea] = ideas.filter { (i: SwapIdea) -> Bool in !askHas(t, i) }
    let fresh: [SwapIdea] = left.map { (i: SwapIdea) -> SwapIdea in
        var out: SwapIdea = i
        out.away = km(origin.pt, GeoPt(lat: i.place.lat, lng: i.place.lng))
        return out
    }
    return nearbySorted(fresh, part)
}

/* ---------- 排進去 ---------- */

/// 把查過地圖的那一步（askAddOp）排進第 day 天的 part。afterId 在同一個時段就排在它後面，不然排最後。
/// 回提示條那一句；沒排成是 nil、d 不動
func nearbyTakeIdea(_ d: inout AppState, _ day: Int, _ part: Part, _ afterId: String?, _ ops: [Any]) -> String? {
    guard var trip = d.trip, let si = slotAt(trip, day, part) else { return nil }
    let before: Set<String> = usedIds(trip)
    var seeds: [Seed] = d.seeds
    let done: (changes: [String], notes: [String]) = applyOps(&trip, &seeds, ops, nil, true)
    let made: Int? = trip.slots[si].items.firstIndex { (x: Stop) -> Bool in !before.contains(x.id) }
    guard !done.changes.isEmpty, let made else { return nil }
    var it: Stop = trip.slots[si].items.remove(at: made)
    it.why = NEARBY_WHY
    let after: Int? = trip.slots[si].items.firstIndex { (x: Stop) -> Bool in x.id == afterId }
    trip.slots[si].items.insert(it, at: after.map { (i: Int) -> Int in i + 1 } ?? trip.slots[si].items.count)
    d.trip = trip
    d.seeds = seeds
    return "「\(it.n)」排進第 \(day) 天\(PART[need: part])了"
}

/* ---------- 畫面上的字 ---------- */

/// AI 有回，但一個能列的都沒有
let NEARBY_ASK_NONE: String = "這次沒找到，可以再試一次。"

func nearbyAwayText(_ away: Double?) -> String {
    guard let away = away else { return "不知道多遠" }
    if away < 0.1 { return "就在旁邊（估）" }
    return "約 \(String(format: "%.1f", away)) 公里（估）"
}

/// 候選的小標，跟排進去之後那一站的（aiTag）同一套字。有座標的是地圖上查到的
func nearbyIdeaTag(_ idea: SwapIdea) -> String {
    if idea.packId != nil { return askIdeaTag(idea) }
    return idea.place.lat != nil && idea.place.lng != nil ? "AI 加的・位置查得到" : ASK_IDEA_TAG
}

/// 有過敏、又列了吃的：app 自己提醒，不靠 AI 講。沒有要提醒的是 nil
/// trip 有給就連同行的人一起看（那句寫到的過敏、吃素、懷孕）
func nearbyAllergyText(_ ideas: [SwapIdea], _ st: Settings, trip: Trip? = nil) -> String? {
    let food: Set<String> = [Cat.eat.rawValue, Cat.cafe.rawValue, Cat.night.rawValue]
    let any: Bool = ideas.contains { (i: SwapIdea) -> Bool in food.contains(i.place.c ?? "") }
    guard any, let who = eatWarnText(trip, st) else { return nil }
    return "\(who)。這幾家用什麼食材沒有核對過，點餐前先問店家。"
}

/// 最上面從哪裡算那一行放不放。沒有資料包、又問不到 AI、下面也沒有找過的：下一行就講找不了，不先寫要找 5 公里內的。
/// 沒網路、句數用完是等一下還能找，照舊放
func nearbyOriginShown(_ t: Trip, _ off: AskOff?, _ ideas: [SwapIdea]) -> Bool {
    if t.hasPack || !ideas.isEmpty { return true }
    return off != .noAI && off != .notServed
}

/// 沒有資料包的城市，最上面那一行：從哪裡算。ideas 是下面列著的候選：
/// 每一個都不知道多遠的話，5 公里根本沒有擋過，不能寫成都在 5 公里內
func nearbyAskOrigin(_ t: Trip, _ day: Int, _ o: NearbyOrigin, _ ideas: [SwapIdea] = []) -> String {
    let blind: Bool = !ideas.isEmpty && ideas.allSatisfy { (i: SwapIdea) -> Bool in i.away == nil }
    let reach: String = blind ? "但這幾個不知道多遠，可能超過 5 公里" : "找 5 公里內的"
    switch o.from {
    case .next, .pulled:
        if !o.known { return "「\(o.name)」沒有位置資料，找到的算不出多遠" }
        let head: String = o.from == .pulled ? "這天的站都去過了，從最後去的" : "從"
        return "\(head)\(o.name)算，\(reach)"
    case .home:
        // 一個能放東西的時段都沒有
        let road: Bool = PARTS.allSatisfy { (p: Part) -> Bool in slotAt(t, day, p) == nil }
        let head: String = road ? "這天都在路上" : "這天還沒排站"
        if !o.known { return "\(head)，也還沒填住哪，先在市中心找，算不出多遠" }
        return "\(head)，從\(o.name)算，\(reach)"
    }
}
