// 每一天的頭尾各住哪裡（2026-12-29，客群模擬卡點 4）。中途換過住處的，換的那天早上從舊的出發、晚上回新的。
// 要算路程、畫地圖、寫「從哪裡出發」的都從這裡拿，不要直接用 homeSpot、homePt、homeName、hotelPt：那幾個只認第一間。
// 哪一晚住哪一間在 Stays.swift。純函式，不連網。
import Foundation

/// 自己開車的那一種，Leg.mode 寫的字
let LEG_DRIVE: String = "開車"

/* ---------- 在哪、叫什麼 ---------- */

/// 第 day 天的頭或尾，住的地方在哪。還不知道在哪（別的城市沒查到位置、換過去的那一間沒查到）是 nil
func homeSpotAt(_ st: Settings, _ t: Trip, _ day: Int, _ edge: StayEdge) -> HotelPt? {
    if stayUnplaced(t, day, edge) { return nil }
    let at: Trip = tripAt(t, day, edge)
    guard let home = homeSpot(st, at) else { return nil }
    let moved: Bool = stayOnNight(t, edge == .start ? day - 1 : day) != nil
    guard moved, t.hasPack, let spot = at.staySpot else { return home }
    // 換過去的那一間沒有選哪一帶，照位置找最近的，不能寫成第一間那一帶
    let area: HotelPt = HOTEL[need: nearestBase(spot.lat, spot.lng)]
    return HotelPt(lat: spot.lat, lng: spot.lng, n: area.n, kr: spot.kr.isEmpty ? area.kr : spot.kr)
}

/// 頭或尾那一點。不知道住哪就沒有座標，那一段寫距離不明
func homePtAt(_ st: Settings, _ t: Trip, _ day: Int, _ edge: StayEdge) -> GeoPt {
    guard let h = homeSpotAt(st, t, day, edge) else { return GeoPt(lat: nil, lng: nil) }
    return GeoPt(h)
}

/// 查到的住處離那一帶的中心直線超過這麼遠（公里），就不寫那一帶的名字：永登浦的飯店最近的是弘大，但人不在弘大
let HOME_AREA_KM: Double = 2

/// h 的位置真的在它寫的那一帶嗎。不是首爾那幾帶的（別的城市）一律算在
func homeInArea(_ h: HotelPt) -> Bool {
    guard let area = HOTEL.values.first(where: { (x: HotelPt) -> Bool in x.n == h.n }) else { return true }
    return linkKm((lat: h.lat, lng: h.lng), (lat: area.lat, lng: area.lng)) <= HOME_AREA_KM
}

/// 給人看的：「住的地方（明洞）」。別的城市沒有分哪一帶、還不知道在哪的，只寫「住的地方」
func homeNameAt(_ st: Settings, _ t: Trip, _ day: Int, _ edge: StayEdge) -> String {
    guard t.hasPack, let h = homeSpotAt(st, t, day, edge), homeInArea(h) else { return "住的地方" }
    return "住的地方（\(h.n)）"
}

/// 這一天換不換住處：早上出發的跟晚上回去的不是同一間
func stayMoves(_ t: Trip, _ day: Int) -> Bool {
    return stayOnNight(t, day - 1) != stayOnNight(t, day)
}

/// 這一天的頭尾知不知道住哪
struct DayEnds: Sendable {
    var start: HotelPt?
    var end: HotelPt?
    /// 連名字都還沒填（填了但查不到位置的不算，那個講距離不明）
    var startMissing: Bool
    var endMissing: Bool

    /// 頭尾都還沒填：來回兩段都不算
    var noStay: Bool { return startMissing && endMissing }
    /// 只有一頭還沒填（換過住處才會有）
    var half: Bool { return startMissing != endMissing }
}

func dayEnds(_ st: Settings, _ t: Trip, _ day: Int) -> DayEnds {
    return DayEnds(
        start: homeSpotAt(st, t, day, .start), end: homeSpotAt(st, t, day, .end),
        startMissing: stayMissing(tripAt(t, day, .start)), endMissing: stayMissing(tripAt(t, day, .end)))
}

/// 第 day 天的頭或尾住的那一間，拿來給司機看、找路。名字和位置都沒有是 nil
func homePlace(_ t: Trip, _ day: Int, _ edge: StayEdge) -> ShareStay? {
    return shareStay(tripAt(t, day, edge))
}

/* ---------- 送給 AI 的 ---------- */

/// 中途換住的那幾間，送給 AI 之前的樣子：名字、地址都拿掉。首爾的位置換成那一帶，其他城市的位置拿掉（跟第一間同一條規則）
func staysHidden(_ t: Trip) -> [TripStay]? {
    guard let list = t.stays else { return nil }
    let pack: Bool = t.hasPack
    return list.map { (x: TripStay) -> TripStay in
        guard pack, let s = x.spot else { return TripStay(from: x.from, name: nil, spot: nil) }
        let area: HotelPt = HOTEL[need: nearestBase(s.lat, s.lng)]
        return TripStay(
            from: x.from, name: nil, spot: StaySpot(name: "", kr: "", lat: area.lat, lng: area.lng))
    }
}

/// 「從哪出發，回到哪」要寫的兩個名字。首爾是哪一帶；其他城市只寫住的地方，換住處那天分得出是另一間
func homeEndWords(_ st: Settings, _ t: Trip, _ day: Int) -> (from: String, to: String) {
    if t.hasPack {
        func word(_ edge: StayEdge) -> String {
            guard let h = homeSpotAt(st, t, day, edge), homeInArea(h) else { return "住的地方" }
            return h.n
        }
        return (from: word(.start), to: word(.end))
    }
    return (from: "住的地方", to: stayMoves(t, day) ? "今晚換住的地方" : "住的地方")
}

/* ---------- 第一站前面那一段怎麼寫 ---------- */

/// 那天第一站前面那一段的開頭。第 1 天人是從機場、車站來的，不能寫得像已經在飯店
func homeLead(_ day: Int) -> String {
    return day == 1 ? "先到住的地方，再過去・" : "從住的地方・"
}

/// AI 寫的「從住的地方怎麼過來」。第 1 天把它自己寫的「從住的地方」換成先到住的地方
func homeGoText(_ go: String, day: Int) -> String {
    let lead: String = homeLead(day)
    if day != 1 { return goLegText(go, lead: lead) }
    var text: String = go.trimmingCharacters(in: .whitespacesAndNewlines)
    let head: String = "^從(你|您)?(住的地方|住的那一帶|住的那邊|住的那區|住的|住處|住宿|飯店|酒店|旅館|旅店|旅社|民宿|青旅|青年旅館|公寓|那一帶|那邊)(那一帶|一帶|附近|那邊|門口|樓下)?(出發|過去)?"
    if let hit = text.range(of: head, options: .regularExpression) { text.removeSubrange(hit) }
    while let first = text.first, "，,、・：: ".contains(first) { text.removeFirst() }
    return goLegText(text.isEmpty ? go : text, lead: lead)
}

/// 下一站卡、一站頁上的那一行：從哪裡、怎麼來、大概多久。跟清單同一份（roadLegs），同一段不會寫成兩種。
/// from 是上一站的名字，那天第一站是 nil。算不出來是 nil，畫面寫 wayUnknownText
func roadFromLine(_ road: RoadLeg, day: Int, from: String?) -> String? {
    if let go = road.go {
        guard let from else { return homeGoText(go, day: day) }
        return goLegText(go, lead: "從\(from)・")
    }
    guard let l = road.leg else { return nil }
    let lead: String = from.map { (n: String) -> String in "從\(n)・" } ?? homeLead(day)
    return lead + legBrief(l)
}

/* ---------- 改了住處之後 ---------- */

/// 住處改了：AI 寫的「從住的地方怎麼來」是照舊的那一間寫的，早上出發的那一間換了的那幾天就拿掉，改照手機算。
/// 存住處的地方呼叫，old 是改之前的那一趟
func clearHomeGo(_ t: inout Trip, from old: Trip) {
    for si in t.slots.indices {
        let day: Int = t.slots[si].day
        let was: Trip = tripAt(old, day, .start)
        let now: Trip = tripAt(t, day, .start)
        if was.staySpot == now.staySpot && was.stayName == now.stayName && was.base == now.base { continue }
        for ii in t.slots[si].items.indices where t.slots[si].items[ii].goFrom == WHOLE_GO_HOME {
            t.slots[si].items[ii].go = nil
            t.slots[si].items[ii].goFrom = nil
        }
    }
}
