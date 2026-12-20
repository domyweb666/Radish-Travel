// 去過的地方：照國家、城市分組列每一趟，地圖上一個城市一顆蘿蔔。
// 設計稿 QC-0013 C 組「去過 2」（地圖一張卡在上，下面照國家、城市分組）。2026-12-11 多米：先照預想的做。
// 現在只有首爾，城市資料表先放首爾；之後開其他城市，在 CITY 加一列就好。
// 算「去過」的：收起來的旅行（去過的旅行），加上現在這趟已經拔起來的站。
import Foundation

struct CityInfo: Hashable, Sendable {
    let key: String
    let name: String
    let country: String
    let lat: Double
    let lng: Double
}

/// 城市資料表。座標是市中心，地圖上那個城市的蘿蔔放這裡
let CITY: [String: CityInfo] = [
    "seoul": CityInfo(key: "seoul", name: "首爾", country: "韓國", lat: 37.5665, lng: 126.9780),
]

/// 一趟的城市。舊檔沒寫城市、或寫了表上沒有的，都是首爾（第一版只有首爾）
func cityOf(_ key: String?) -> CityInfo {
    if let key, let c = CITY[key] { return c }
    return CITY[need: "seoul"]
}

/// 去過的一趟。basketId 是收起來的那一趟；現在這趟是 nil。
/// title 只寫趟名（例：首爾 5 天），不帶「・…出發」：日期在 start，畫面自己接在右邊
struct WorldTrip: Hashable, Sendable {
    let title: String
    let start: String?
    let days: Int?
    let stops: Int
    let basketId: String?
}

struct WorldCity: Hashable, Sendable {
    let info: CityInfo
    let trips: [WorldTrip]
}

struct WorldCountry: Hashable, Sendable {
    let name: String
    let cities: [WorldCity]
}

/// 收起來的那一趟叫什麼：有留整趟就用趟名；舊檔沒留，把當時存的標題後面那段「・…出發」拿掉。
/// 去過的地方那一列、去過的那一趟的標題都用這個
func basketName(_ b: Basket) -> String {
    if let t = b.trip { return tripTitle(t) }
    guard b.title.hasSuffix("出發"), let dot = b.title.range(of: "・", options: .backwards) else { return b.title }
    let head: String = String(b.title[..<dot.lowerBound])
    return head.isEmpty ? b.title : head
}

/// 去過的地方找不到的那幾趟：收起來了、但裡面一站去過的都沒有（舊檔、還原的備份才會有）。
/// 我的旅行只列這幾趟，其他去過的趟都在去過的地方
func basketsOutsideWorld(_ s: AppState) -> [Basket] {
    return s.baskets.filter { (b: Basket) -> Bool in b.items.isEmpty }
}

/// 去過的地方，照國家、城市分。國家、城市照第一次去的先後排；一個城市裡新的那趟在前面
func worldOf(_ s: AppState) -> [WorldCountry] {
    var trips: [(city: CityInfo, trip: WorldTrip)] = []
    for b in s.baskets where !b.items.isEmpty {
        let w: WorldTrip = WorldTrip(title: basketName(b), start: b.start, days: b.days, stops: b.items.count, basketId: b.id)
        trips.append((city: cityOf(b.trip?.city), trip: w))
    }
    if let t = s.trip {
        let went: Int = visitedOf(t).count
        if went > 0 {
            let w: WorldTrip = WorldTrip(title: tripTitle(t), start: t.start, days: t.days, stops: went, basketId: nil)
            trips.append((city: cityOf(t.city), trip: w))
        }
    }
    // 先照出發日排，沒有日期的放最後
    trips.sort { (a, b) -> Bool in (a.trip.start ?? "9999") < (b.trip.start ?? "9999") }
    var countryOrder: [String] = []
    var cityOrder: [String: [String]] = [:]
    var byCity: [String: [WorldTrip]] = [:]
    var info: [String: CityInfo] = [:]
    for x in trips {
        let c: CityInfo = x.city
        if !countryOrder.contains(c.country) { countryOrder.append(c.country) }
        if !(cityOrder[c.country] ?? []).contains(c.key) { cityOrder[c.country, default: []].append(c.key) }
        byCity[c.key, default: []].insert(x.trip, at: 0)
        info[c.key] = c
    }
    return countryOrder.map { (country: String) -> WorldCountry in
        let cities: [WorldCity] = (cityOrder[country] ?? []).map { (k: String) -> WorldCity in
            WorldCity(info: info[need: k], trips: byCity[k] ?? [])
        }
        return WorldCountry(name: country, cities: cities)
    }
}

/// 例：去過 1 個國家、1 個城市，共 2 趟
func worldLine(_ list: [WorldCountry]) -> String {
    let cities: Int = list.reduce(0) { (n: Int, c: WorldCountry) -> Int in n + c.cities.count }
    let trips: Int = list.reduce(0) { (n: Int, c: WorldCountry) -> Int in
        n + c.cities.reduce(0) { (m: Int, x: WorldCity) -> Int in m + x.trips.count }
    }
    return "去過 \(list.count) 個國家、\(cities) 個城市，共 \(trips) 趟"
}

/// 地圖上那顆蘿蔔多大：去過 1 趟、2 趟、3 趟以上。只看去過幾趟，不看隔多久，所以放著不會變小。
/// 到 3 趟就是最大，再去也不會更大
enum WorldRadishSize: Hashable, Sendable {
    case small
    case medium
    case large
}

func worldRadishSize(_ trips: Int) -> WorldRadishSize {
    if trips >= 3 { return .large }
    return trips == 2 ? .medium : .small
}

/// 地圖上那顆蘿蔔給 VoiceOver 念的。例：首爾，去過 2 趟
func worldCityLine(_ c: WorldCity) -> String {
    return "\(c.info.name)，去過 \(c.trips.count) 趟"
}
