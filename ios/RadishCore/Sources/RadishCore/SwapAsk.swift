// 「換一個」請 AI 給三個候選，看了再挑（2026-12-26）。每個城市同一套；首爾叫不到 AI 才退回三張牌（Plan.swift 的 alternativesAll）。
// 後端沒有專門的一條路，走聊天那條（/v1/ask 的 chat）：送一句 app 組好的話，請它在 ops 放三個 replace，
// 收到之後不套用，拿來當候選；點了哪一個，才照聊天的 replace 查地圖、換上去。
// 這句話自己填金鑰、連電腦、走後端三條路共用。純函式，不連網；叫 AI 在 app 的 AppStore+SwapAsk.swift。
// 候選怎麼挑、訊息多長是四種共用的，在 AskIdeas.swift。
import Foundation

/// 一次最多列幾個
let SWAP_ASK_MAX: Int = 3
/// 直線這麼多公里內算近。離原本那一站、同一天其他站、住的地方，有一個夠近就列；都不近的不列。
/// 只看原本那一站的話，換近郊的站常常一個都沒有
let SWAP_ASK_KM: Double = 10

/// 這一站能不能換一個：還沒去過、不是住的地方。鎖住的可以（鎖住只管重排）。叫不叫得到 AI 不在這裡看
func swapAskable(_ t: Trip, _ it: Stop) -> Bool {
    return it.status == .kept && !stopIsStay(t, it)
}

/* ---------- 送出去的 ---------- */

/// 送給 AI 的那一句。codes 是送出去的那份複本（swapAskTrip 做的），seen 是前面給過、沒挑的。
/// 位置只寫 AI 加的站：自己加的可能是朋友家，只送名字
func swapAskText(_ t: Trip, _ it: Stop, _ codes: AskCodes, seen: [String] = []) -> String {
    let id: String = codes.code(it.id)
    let ai: Bool = it.ai == true && it.mine != true
    let kr: String = askName(it.kr)
    let local: String = it.mine != true && !kr.isEmpty ? "（\(kr)）" : ""
    var at: String = ""
    if ai, let lat = it.lat, let lng = it.lng {
        at = "（它大概在緯度 \(String(format: "%.3f", lat))、經度 \(String(format: "%.3f", lng))）"
    }
    var shut: String = ""
    if !t.start.isEmpty, let day = findItem(t, it.id)?.s.day {
        let week: String = "週" + weekday(addDays(t.start, day - 1))
        shut = "那天是\(week)，\(week)固定休館的不要。"
    }
    var out: String = "我要把 [\(id)]「\(askName(it.n))」\(local)換掉。"
    out += "app 會把你放在 ops 裡的地方列成三個讓我挑，我點了才會換，所以三個都要放進 ops，只寫在 reply 我看不到。\n"
    out += "ops 放三個 replace，id 都是 \(id)，with 是三個不同的地方"
    out += t.hasPack ? "：候選清單裡有的 with 寫代號，沒有的才寫 place 物件。" : "，寫成 place 物件。"
    out += "一樣是\(CAT[need: it.c])，s 都是 \(it.s.rawValue)，在這一站附近\(at)，5 公里內都可以。"
    out += "附近不夠三個，就找同一天其他站附近，或我住的地方附近的。\(shut)\n"
    out += "place 每一欄都要填，n 寫中文名，不確定怎麼翻就照抄當地名稱，不要套別的地方的名字；"
    out += "當地文字寫在 kr；lat、lng 寫大概的位置就好，app 會再查地圖。\n"
    out += "要真的有、有自己的名字，不要「某某小吃攤」這種統稱，不要行程裡已經有的，也不要這一站或其他站裡面的一部分。\n"
    let tail: String = "tip 一句，30 字以內。reply 一句話就好。tip 和 reply 都不要寫到代號、座標、ops。"
    let given: String = askSeenText(seen, room: ASK_MSG_MAX - out.utf16.count - tail.utf16.count - 1)
    if !given.isEmpty { out += given + "\n" }
    return out + tail
}

/// 送給 AI 的那一份行程：要換的那一站不標鎖住。提示詞寫了鎖住的站不能換，標著的話 AI 不會給
func swapAskTrip(_ t: Trip, _ stopId: String) -> Trip {
    var out: Trip = t
    if let x = findItem(out, stopId) { out.slots[x.si].items[x.ii].lock = nil }
    return out
}

/* ---------- 收回來的 ---------- */

/// 拿去查地圖的那幾步：只留換這一站的。ops 已經換回真代號
func swapAskOps(_ ops: [Any], _ stopId: String) -> [Any] {
    return ops.filter { (raw: Any) -> Bool in
        guard let o = raw as? [String: Any] else { return false }
        return (o["op"] as? String) == "replace" && (o["id"] as? String) == stopId
    }
}

/// 原本那一站以外，離哪裡近也算近：同一天其他站、住的地方。不知道在哪的不算
private func swapNear(_ t: Trip, _ stopId: String, _ st: Settings) -> [(name: String, pt: GeoPt)] {
    guard let x = findItem(t, stopId) else { return [] }
    var out: [(name: String, pt: GeoPt)] = []
    for y in dayStops(t, x.s.day) where y.it.id != stopId && y.it.lat != nil && y.it.lng != nil {
        out.append((name: "「\(y.it.n)」", pt: GeoPt(y.it)))
    }
    let own: Settings = tripSettings(st, t.tweaks)
    let morning: GeoPt = homePtAt(own, t, x.s.day, .start)
    if morning.lat != nil && morning.lng != nil { out.append((name: "住的地方", pt: morning)) }
    // 換住處那天，晚上那一間也算近
    let night: GeoPt = homePtAt(own, t, x.s.day, .end)
    if night != morning && night.lat != nil && night.lng != nil { out.append((name: "今晚住的地方", pt: night)) }
    return out
}

/// 查過地圖的 ops（askVetted）→ 這一站可以換成的，最多 SWAP_ASK_MAX 個。那天、那個時段不開的不列。
/// 行程裡有沒有，名字和當地名稱都比（askTwin）。其他規則在 askIdeas
func swapIdeas(
    _ ops: [Any], _ t: Trip, _ stopId: String, seen: [String] = [], settings: Settings,
    closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts
) -> [SwapIdea] {
    guard let x = findItem(t, stopId) else { return [] }
    let near: [GeoPt] = swapNear(t, stopId, settings).map { (n: (name: String, pt: GeoPt)) -> GeoPt in n.pt }
    let rule: AskIdeaRule = AskIdeaRule(
        op: "replace", stopId: stopId, from: GeoPt(x.it), km: SWAP_ASK_KM, near: near, day: x.s.day, part: x.s.part,
        cat: x.it.c, size: x.it.s, seen: seen, max: SWAP_ASK_MAX, settings: settings,
        keep: { (idea: SwapIdea) -> Bool in idea.packId != nil || !askTwin(idea.place, t) })
    return askIdeas(ops, t, rule, closed: closed, parts: parts)
}

/* ---------- 換上去 ---------- */

/// 把查過地圖的那一步（askReplaceOp）套上去。回提示條那一句，沒換成是 nil、d 不動。
/// 使用者自己點的：鎖住的、自己加的站也換，不再問一次；自己加的、從下次再來排回來的、開一趟時點名要的
/// 那一站放進下次再來（returnSwapped），why 是清單上寫的原因（下雨換室內給 RAIN_SWAPPED_WHY）。
/// 換過的次數接著算：applyOps 做出來的站是 0，重排靠這個認得出是他自己挑的（dayHeld、dayHeldAI）
func swapTakeIdea(_ d: inout AppState, _ stopId: String, _ ops: [Any], why: String = SWAPPED_WHY) -> String? {
    guard var trip = d.trip, let x = findItem(trip, stopId), x.it.status == .kept else { return nil }
    let old: Stop = x.it
    trip.slots[x.si].items[x.ii].lock = nil
    var seeds: [Seed] = d.seeds
    let had: Set<String> = Set<String>(seeds.map { (s: Seed) -> String in s.id })
    let done: (changes: [String], notes: [String]) = applyOps(&trip, &seeds, ops, nil, true)
    if done.changes.isEmpty { return nil }
    trip.slots[x.si].items[x.ii].swaps = old.swaps + 1
    let name: String = trip.slots[x.si].items[x.ii].n
    // applyOps 的 replace 已經把該收的收進下次再來（原因是聊天那一句）：這裡是他自己按的，換成對的原因、鎖住照原本的
    for i in seeds.indices where !had.contains(seeds[i].id) && seeds[i].stop?.id == old.id {
        seeds[i].why = why
        seeds[i].stop = old
    }
    d.trip = trip
    d.seeds = seeds
    returnSwapped(&d, old, why: why)
    return "「\(old.n)」換成「\(name)」了。"
}

/* ---------- 畫面上的字 ---------- */

/// AI 有回，但一個能用的都沒有
let SWAP_ASK_NONE: String = "這次沒找到可以換的，可以再試一次。"

/// 離原本那一站多遠
func swapAwayText(_ away: Double?) -> String? {
    guard let away = away else { return nil }
    if away < 0.1 { return "就在原本那站旁邊（估）" }
    return "離原本那站約 \(String(format: "%.1f", away)) 公里（估）"
}

/// 候選那一列寫的遠近。離原本那站遠的，接著寫離哪裡近，看得出為什麼列它。原本那站沒有位置就只寫後面那段
func swapAwayLine(_ idea: SwapIdea, _ t: Trip, _ stopId: String, _ st: Settings) -> String {
    let first: String? = swapAwayText(idea.away)
    if let away = idea.away, let first, away / 1.3 <= SWAP_ASK_KM { return first }
    let here: GeoPt = GeoPt(lat: idea.place.lat, lng: idea.place.lng)
    var best: (name: String, far: Double)? = nil
    for n in swapNear(t, stopId, st) {
        guard let far = km(n.pt, here) else { continue }
        if let old = best, old.far <= far { continue }
        best = (name: n.name, far: far)
    }
    let second: String? = best.map { (b: (name: String, far: Double)) -> String in
        return b.far < 0.1 ? "就在\(b.name)旁邊（估）" : "離\(b.name)約 \(String(format: "%.1f", b.far)) 公里（估）"
    }
    let out: [String] = [first, second].compactMap { (x: String?) -> String? in x }
    return out.isEmpty ? "不知道離多遠" : out.joined(separator: "，")
}
