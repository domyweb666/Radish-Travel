// 中途換住的地方（2026-12-29，客群模擬卡點第 4 條）。
// 第一間在 Trip 的 stayName、staySpot、base；第二間以後在 Trip.stays，寫從第幾天晚上起。
// 算路程的都先用 tripAt 把這趟換成「那一刻住的那一間」，再照原本的 homePt、homeName、hotelPt 算，不用另外改每一個算法。
import Foundation

/// 一天的頭還是尾。換住處那天兩頭不一樣：早上從舊的出發，晚上回新的
enum StayEdge: Sendable {
    case start, end
}

/// 整理過的：照天數排，同一天留後面那一筆，第 1 天和超過最後一晚的不算
func staysClean(_ list: [TripStay]?, days: Int) -> [TripStay]? {
    var byDay: [Int: TripStay] = [:]
    for x in list ?? [] where x.from >= 2 && x.from < days { byDay[x.from] = x }
    let out: [TripStay] = byDay.keys.sorted().compactMap { (d: Int) -> TripStay? in byDay[d] }
    return out.isEmpty ? nil : out
}

/// 第 night 天晚上住第二間以後的哪一間。還住第一間是 nil。最後一天晚上不住了，照前一晚
func stayOnNight(_ t: Trip, _ night: Int) -> TripStay? {
    let at: Int = min(max(1, night), max(1, t.days - 1))
    return staysClean(t.stays, days: t.days)?.last { (x: TripStay) -> Bool in x.from <= at }
}

/// 這趟在第 day 天的頭或尾住哪一間，換到 stayName、staySpot 上。沒換過住處就是原本那一趟。
/// 換了住處但沒查到位置：staySpot 是 nil、base 也清掉，不能拿第一間的位置冒充
func tripAt(_ t: Trip, _ day: Int, _ edge: StayEdge) -> Trip {
    guard let stay = stayOnNight(t, edge == .start ? day - 1 : day) else { return t }
    var out: Trip = t
    out.stayName = stay.name
    out.staySpot = stay.spot
    out.base = nil
    return out
}

/// 換過住處、那一刻住的那一間還不知道在哪：頭尾那一段要寫距離不明，不能照明洞或第一間算
func stayUnplaced(_ t: Trip, _ day: Int, _ edge: StayEdge) -> Bool {
    guard let stay = stayOnNight(t, edge == .start ? day - 1 : day) else { return false }
    return stay.spot == nil
}
