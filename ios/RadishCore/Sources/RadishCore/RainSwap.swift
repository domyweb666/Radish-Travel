// 下雨換室內（2026-12-23，docs/競品研究-2026-12-22/07-實作分工.md 第 8 節）。
// 使用者自己按的，app 不查天氣。先用 rainPlan 列出會換掉哪幾站，按了確認才 applyRain。
// 2026-12-26 起先請 AI 換（RainAsk.swift，每個城市都有），這裡是首爾叫不到 AI、或按了「用手機排」才用的規則。
// 純函式，不碰畫面。SwiftUI 版才有，mobile/ 沒有對應的 TS。
import Foundation

/// 真的在建築物裡面的地方，照地點代號列。資料包沒有「室內」這一欄，種類也看不出來（「逛街」有百貨也有露天商圈），
/// 沒列在這裡的就不拿來換。要先訂的（看秀、做戒指）不列，當天多半訂不到
private let RAIN_INDOOR: Set<String> = [
    "p1", "p13c", "p15a", "p15b", "p27", "p28", "p31", "p35b", "p35c", "p37", "p39", "p41", "p44", "p45",
]

/// 整段都在露天走、下雨會想換掉的地方，照地點代號列：景福宮、北村韓屋村、昌德宮與後苑、仁寺洞街（多米 2026-12-25 定）。
/// 資料包沒有「露天」這一欄，這是人工列的，沒有逐站核對。outdoor()（Prefs.swift）只認公園散步那一類和近郊，
/// 排行程算天氣也用它，所以宮殿、老街另外列在這裡，不去動它。
/// 露天商圈（明洞 p10、弘大 p17、聖水洞 p23、狎鷗亭 p32）不列（多米 2026-12-26 定）
private let RAIN_OPEN_AIR: Set<String> = ["p0", "p2", "p6", "p8"]

/// 找不到可以換的時候講的那一句
let RAIN_NONE: String = "附近沒有合適的室內點，沒有動"

/// 一站換一站
struct RainPick: Hashable, Sendable {
    /// 換掉的那一站的代號和名字
    var outId: String
    var outName: String
    var part: Part
    /// 換上的
    var place: Place
}

func rainIndoor(_ p: Place) -> Bool {
    return RAIN_INDOOR.contains(p.id) && !outdoor(p)
}

/// 知道是露天商圈的：下雨不幫他換掉，但也不能拿來當室內的換上去
private let RAIN_OPEN_STREET: Set<String> = ["p10", "p17", "p23", "p32"]

/// 資料包的這個地方知道是露天的，AI 說在室內也不收
func rainOpenAir(_ p: Place) -> Bool {
    return outdoor(p) || RAIN_OPEN_AIR.contains(p.id) || RAIN_OPEN_STREET.contains(p.id)
}

/// 下雨會想換掉的那一種站：大部分時間在戶外的（outdoor），或列在 RAIN_OPEN_AIR 的宮殿、老街。
/// 只看是哪一種地方，不管換不換得動；rainStops 和畫面上那一列（Components/RainRow.swift）都用這個認
func rainOut(_ it: Stop) -> Bool {
    return outdoor(it) || RAIN_OPEN_AIR.contains(it.id)
}

/// 這一天下雨會換掉的站：下雨會想換掉的那一種（rainOut）、還沒去、時段還沒過。
/// 鎖住、標訂好、自己加的、寫過一句或加過照片的不換（dayHeld）；吃的不換，換掉那一餐就沒了
func rainStops(_ d: AppState, _ day: Int, _ now: TripNow?) -> [Found] {
    guard let t = d.trip else { return [] }
    let held: Set<String> = dayHeld(t, day, d.checks)
    return dayStops(t, day).filter { (x: Found) -> Bool in
        return rainOut(x.it) && x.it.c != .eat && x.it.status == .kept && !held.contains(x.it.id)
            && !slotPast(now, day, x.s.part)
    }
}

/// 前一站到這裡、這裡到下一站，加起來幾公里。沒有座標的那一段不算
private func rainAway(_ from: GeoPt, _ at: GeoPt, _ to: GeoPt) -> Double {
    return (km(from, at) ?? 0) + (km(at, to) ?? 0)
}

/// 這一站換成哪裡：條件照「換一個」（Plan.swift 的 alternatives），多三條：在室內、不用先訂、離前後的站近。
/// 近的意思是前後兩段加起來沒有比原本那一站遠，或平均一段在 NEARBY_MAX_KM 以內。沒有合適的是 nil
private func rainBest(
    _ t: Trip, _ st: Settings, _ x: Found, _ closed: ClosedCheck, _ parts: PartCheck
) -> Place? {
    let stops: [Found] = dayStops(t, x.s.day)
    guard let i = stops.firstIndex(where: { (y: Found) -> Bool in y.it.id == x.it.id }) else { return nil }
    // 換住處那天早上從舊的出發、晚上回新的
    let morning: GeoPt = homePtAt(st, t, x.s.day, .start)
    let night: GeoPt = homePtAt(st, t, x.s.day, .end)
    /// 前後那一站的位置；那邊沒有站、或那站沒有座標，就從住的地方算
    func spot(_ at: Int) -> GeoPt {
        let home: GeoPt = at < i ? morning : night
        guard stops.indices.contains(at) else { return home }
        let pt: GeoPt = GeoPt(stops[at].it)
        return pt.lat != nil && pt.lng != nil ? pt : home
    }
    let from: GeoPt = spot(i - 1)
    let to: GeoPt = spot(i + 1)
    let limit: Double = max(rainAway(from, GeoPt(x.it), to), NEARBY_MAX_KM * 2)
    let used: Set<String> = usedIds(t)
    var groups: Set<String> = []
    for y in stops { groups.insert(placeGroup(y.it.id)) }
    let noUp: Bool = st.body.contains(.stairs)
    var best: Place? = nil
    var bestAway: Double = 0
    for p in placesOf(t) {
        if !rainIndoor(p) || p.b == true || p.s != x.it.s { continue }
        if used.contains(p.id) || groups.contains(placeGroup(p.id)) || banned(p, st) { continue }
        if noUp && p.up == true { continue }
        if closedOnTripDay(t.start, x.s.day, p.id, closed) != nil { continue }
        if closedAtTripPart(t.start, x.s.day, x.s.part, p.id, parts) != nil { continue }
        let away: Double = rainAway(from, GeoPt(p), to)
        if away > limit { continue }
        if best == nil || away < bestAway {
            best = p
            bestAway = away
        }
    }
    return best
}

/// 這一天會換掉哪幾站、換成什麼。只算，不改行程。找不到合適的那一站就不列。
/// 條件照這趟自己的（tripOwnSettings 加上這趟的調整）
func rainPlan(
    _ d: AppState, _ day: Int, _ now: TripNow?, closed: ClosedCheck = closedByFacts,
    parts: PartCheck = partClosedByFacts
) -> [RainPick] {
    guard var trip = d.trip else { return [] }
    let st: Settings = tripSettings(tripOwnSettings(d), trip.tweaks)
    var out: [RainPick] = []
    for x in rainStops(d, day, now) {
        guard let place = rainBest(trip, st, x, closed, parts) else { continue }
        out.append(RainPick(outId: x.it.id, outName: x.it.n, part: x.s.part, place: place))
        // 換上去再看下一站，才不會兩站換成同一個地方
        _ = replaceWith(&trip, x.it.id, place)
    }
    return out
}

/// 照 rainPlan 列的換上去，回提示條那一句。呼叫端用 act(undoable: true) 包起來
func applyRain(_ d: inout AppState, _ day: Int, _ picks: [RainPick]) -> String? {
    guard var trip = d.trip else { return nil }
    var n: Int = 0
    var out: [Stop] = []
    for pick in picks where !usedIds(trip).contains(pick.place.id) {
        let old: Stop? = findItem(trip, pick.outId)?.it
        if replaceWith(&trip, pick.outId, pick.place) == nil {
            n += 1
            if let old { out.append(old) }
        }
    }
    if n == 0 { return RAIN_NONE }
    d.trip = trip
    // 換掉的站是他開一趟時點名要的：放進下次再來，放晴了排得回來（自己加的本來就不換，rainStops）
    for old in out { returnSwapped(&d, old, why: RAIN_SWAPPED_WHY) }
    return "第 \(day) 天換了 \(n) 站，換上的都在室內"
}
