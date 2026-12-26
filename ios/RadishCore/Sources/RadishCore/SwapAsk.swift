// 「換一個」請 AI 給三個候選，看了再挑（2026-12-26）。每個城市同一套；首爾叫不到 AI 才退回三張牌（Plan.swift 的 alternativesAll）。
// 後端沒有專門的一條路，走聊天那條（/v1/ask 的 chat）：送一句 app 組好的話，請它在 ops 放三個 replace，
// 收到之後不套用，拿來當候選；點了哪一個，才照聊天的 replace 查地圖、換上去。
// 這句話自己填金鑰、連電腦、走後端三條路共用。純函式，不連網；叫 AI 在 app 的 AppStore+SwapAsk.swift。
// 候選怎麼挑、訊息多長是四種共用的，在 AskIdeas.swift。
import Foundation

/// 一次最多列幾個
let SWAP_ASK_MAX: Int = 3
/// AI 給的位置離原本那一站直線超過這麼多公里，就不算附近，不列
let SWAP_ASK_KM: Double = 10

/// 這一站能不能換一個：還沒去過、不是住的地方。鎖住的可以（鎖住只管重排）。叫不叫得到 AI 不在這裡看
func swapAskable(_ t: Trip, _ it: Stop) -> Bool {
    return it.status == .kept && !stopIsStay(t, it)
}

/* ---------- 送出去的 ---------- */

/// 送給 AI 的那一句。seen 是前面給過、沒挑的；pack 是這趟有沒有資料包（候選清單已經附在欄位裡）。
/// 位置只寫 AI 加的站：自己加的可能是朋友家，只送名字
func swapAskText(_ it: Stop, seen: [String] = [], pack: Bool = false) -> String {
    let kr: String = askName(it.kr)
    let local: String = it.mine != true && !kr.isEmpty ? "（\(kr)）" : ""
    var at: String = ""
    if it.ai == true, let lat = it.lat, let lng = it.lng {
        at = "（它大概在緯度 \(String(format: "%.3f", lat))、經度 \(String(format: "%.3f", lng))）"
    }
    var out: String = "我要把 [\(it.id)]「\(askName(it.n))」\(local)換掉。"
    out += "app 會把你放在 ops 裡的地方列成三個讓我挑，我點了才會換，所以三個都要放進 ops，只寫在 reply 我看不到。"
    if pack {
        out += "ops 放三個 replace，id 都是 \(it.id)，with 是三個不同的地方：候選清單裡有的 with 寫代號，清單裡沒有的才寫 place 物件。"
        out += "一樣是\(CAT[need: it.c])，大小都是 \(it.s.rawValue)，在這一站附近\(at)，那天不開的不要。"
    } else {
        out += "ops 放三個 replace，id 都是 \(it.id)，with 是三個不同的 place 物件："
        out += "一樣是\(CAT[need: it.c])，s 都是 \(it.s.rawValue)，在這一站附近\(at)。"
    }
    out += "附近想不滿三個，就補有名一點、遠一點的，5 公里內都可以，連鎖店的分店也可以。"
    out += "要是真的有的地方、有自己的名字，不要「某某小吃攤」這種統稱，也不要這一站或行程裡其他站裡面的一部分。"
    let tail: String = "tip 一句，30 字以內。reply 一句話就好。"
    out += askSeenText(seen, room: ASK_MSG_MAX - out.utf16.count - tail.utf16.count)
    return out + tail
}

/// 送給 AI 的那一份行程：要換的那一站不標鎖住。提示詞寫了鎖住的站不能換，標著的話 AI 不會給
func swapAskTrip(_ t: Trip, _ stopId: String) -> Trip {
    var out: Trip = t
    if let x = findItem(out, stopId) { out.slots[x.si].items[x.ii].lock = nil }
    return out
}

/* ---------- 收回來的 ---------- */

/// AI 回的 ops → 這一站可以換成的，最多 SWAP_ASK_MAX 個。那天、那個時段不開的不列。規則在 askIdeas
func swapIdeas(
    _ ops: [Any], _ t: Trip, _ stopId: String, seen: [String] = [], settings: Settings? = nil,
    closed: ClosedCheck = closedByFacts, parts: PartCheck = partClosedByFacts
) -> [SwapIdea] {
    guard let x = findItem(t, stopId) else { return [] }
    let rule: AskIdeaRule = AskIdeaRule(
        op: "replace", stopId: stopId, from: GeoPt(x.it), km: SWAP_ASK_KM, day: x.s.day, part: x.s.part,
        cat: x.it.c, size: x.it.s, seen: seen, max: SWAP_ASK_MAX, settings: settings)
    return askIdeas(ops, t, rule, closed: closed, parts: parts)
}

/* ---------- 換上去 ---------- */

/// 把查過地圖的那一步（askReplaceOp）套上去。回提示條那一句，沒換成是 nil、d 不動。
/// 使用者自己點的：鎖住的、自己加的站也換，不再問一次；從下次再來排回來的那一站放回去。
/// 換過的次數接著算：applyOps 做出來的站是 0，重排靠這個認得出是他自己挑的（dayHeld、dayHeldAI）
func swapTakeIdea(_ d: inout AppState, _ stopId: String, _ ops: [Any]) -> String? {
    guard var trip = d.trip, let x = findItem(trip, stopId), x.it.status == .kept else { return nil }
    let old: Stop = x.it
    trip.slots[x.si].items[x.ii].lock = nil
    var seeds: [Seed] = d.seeds
    let done: (changes: [String], notes: [String]) = applyOps(&trip, &seeds, ops, nil, true)
    if done.changes.isEmpty { return nil }
    trip.slots[x.si].items[x.ii].swaps = old.swaps + 1
    let name: String = trip.slots[x.si].items[x.ii].n
    d.trip = trip
    d.seeds = seeds
    returnSwapped(&d, old)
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
