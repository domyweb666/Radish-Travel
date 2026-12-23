// 城市：這趟在哪個城市、這個城市有沒有整理好的資料（2026-12-23，docs/通用城市-2026-12-23/01-實作分工.md）。
// 任何城市都能開一趟。有整理好資料的列在 CITY（現在只有首爾），其他城市的名字、座標跟著行程存在 cityInfo。
// 「有沒有資料」全 app 只問 cityHasPack（Trip、TripDraft 有 hasPack 可以直接問），不要自己比對 "seoul"。
import Foundation

struct CityInfo: Codable, Hashable, Sendable {
    let key: String
    let name: String
    let country: String
    /// 市中心。兩個都是 0 是不知道在哪（isLocated）
    let lat: Double
    let lng: Double
    /// 國碼，大寫兩個字母：KR、JP
    var cc: String? = nil
    /// 時區代號，例 Asia/Tokyo。這一段只存著，第二段才用
    var zone: String? = nil

    var isLocated: Bool {
        return lat != 0 || lng != 0
    }
}

let SEOUL_CITY: CityInfo = CityInfo(
    key: "seoul", name: "首爾", country: "韓國", lat: 37.5665, lng: 126.9780, cc: "KR", zone: "Asia/Seoul")

/// 有整理好資料的城市。座標是市中心，地圖上那個城市的蘿蔔放這裡
let CITY: [String: CityInfo] = ["seoul": SEOUL_CITY]

/// 沒有資料的城市要直說的那一句
let NO_PACK_TEXT: String = "這裡還沒有整理好的資料"

/* ---------- 這趟在哪、有沒有資料 ---------- */

/// 這個城市有沒有整理好的資料。沒寫城市是舊檔，當首爾；寫了表上沒有的，就是沒有資料
func cityHasPack(_ key: String?) -> Bool {
    guard let key, !key.isEmpty else { return true }
    return CITY[key] != nil
}

/// 城市代號（和跟著行程存的那一份）→ 城市。沒寫是首爾；不認得、又沒有存名字的，照實說不知道，不會變成首爾
func cityOf(_ key: String?, _ info: CityInfo? = nil) -> CityInfo {
    guard let key, !key.isEmpty else { return SEOUL_CITY }
    if let known = CITY[key] { return known }
    if let info { return info }
    return CityInfo(key: key, name: "沒有記名字的城市", country: "其他", lat: 0, lng: 0)
}

extension Trip {
    var hasPack: Bool {
        return cityHasPack(city)
    }

    var cityNow: CityInfo {
        return cityOf(city, cityInfo)
    }
}

extension TripDraft {
    var hasPack: Bool {
        return cityHasPack(city)
    }

    var cityNow: CityInfo {
        return cityOf(city, cityInfo)
    }

    /// 選好城市。代號和名字座標一起寫，不要分開設：只寫一半會變成首爾或沒有名字的城市。
    /// 住明洞那一帶只有首爾有，換到別的城市一起拿掉
    mutating func setCity(_ c: CityInfo) {
        city = c.key
        cityInfo = cityHasPack(c.key) ? nil : c
        if !cityHasPack(c.key) { base = nil }
    }
}

/* ---------- 選城市 ---------- */

/// 選到的地方離首爾市中心這麼近（公里），就是首爾
private let CITY_SAME_KM: Double = 12
private let SEOUL_NAMES: Set<String> = ["首爾", "首爾市", "首爾特別市", "서울", "서울시", "서울특별시", "seoul"]

/// 地圖上查到的城市變成 CityInfo。選到首爾就回 SEOUL_CITY，資料才接得上。
/// 名字空的、座標不對的是 nil。country 是給人看的國名，沒有就用國碼
func newCity(
    _ name: String, cc: String?, country: String? = nil, lat: Double, lng: Double, zone: String? = nil
) -> CityInfo? {
    let title: String = name.trimmingCharacters(in: .whitespacesAndNewlines)
    if title.isEmpty || !lat.isFinite || !lng.isFinite { return nil }
    if abs(lat) > 90 || abs(lng) > 180 || (lat == 0 && lng == 0) { return nil }
    let code: String = (cc ?? "").trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    if code == "KR" {
        if SEOUL_NAMES.contains(title.lowercased()) { return SEOUL_CITY }
        if cityFar(SEOUL_CITY, lat, lng) <= CITY_SAME_KM { return SEOUL_CITY }
    }
    var land: String = (country ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    // 跟首爾那一列同一個國名，去過的地方才會分在同一組
    if code == "KR" { land = SEOUL_CITY.country }
    if land.isEmpty { land = code.isEmpty ? "其他" : code }
    // 同名的城市不只一個，代號帶上大概的經緯度
    let plain: String = title.lowercased().filter { (ch: Character) -> Bool in ch.isLetter || ch.isNumber }
    let spot: String = "\(Int(lat.rounded()))_\(Int(lng.rounded()))"
    let head: String = code.isEmpty ? "xx" : code.lowercased()
    return CityInfo(
        key: "\(head)-\(plain)-\(spot)", name: title, country: land, lat: lat, lng: lng,
        cc: code.isEmpty ? nil : code, zone: zone)
}

/* ---------- 離這個城市多遠 ---------- */

/// 沒有資料的城市，離市中心直線這麼遠（公里）以內都收：住東京、去日光也算這一趟
private let CITY_REACH_KM: Double = 150

/// 離市中心直線幾公里
private func cityFar(_ c: CityInfo, _ lat: Double, _ lng: Double) -> Double {
    return linkKm((lat: c.lat, lng: c.lng), (lat: lat, lng: lng))
}

/// 查地點、貼連結時，離市中心多遠（公里）以內才收
func cityReachKm(_ c: CityInfo) -> Double {
    return c.key == SEOUL_CITY.key ? LINK_SEOUL_KM : CITY_REACH_KM
}

/// 這個位置算不算在這個城市附近。不知道城市在哪就不擋
func inCityReach(_ c: CityInfo, _ lat: Double, _ lng: Double) -> Bool {
    return !c.isLocated || cityFar(c, lat, lng) <= cityReachKm(c)
}

/// 太遠不收時講的那句
func cityFarText(_ c: CityInfo) -> String {
    if c.key == SEOUL_CITY.key { return LINK_FAR_TEXT }
    return "這個地方離\(c.name)超過 \(Int(cityReachKm(c))) 公里，不在這趟附近。"
}

/* ---------- 這趟用得到的資料 ---------- */

/// 這個城市的內建地點。沒有資料的城市是空的。挑地點一律從這裡拿，不要直接用 PLACES
func placesOf(_ city: String?) -> [Place] {
    return cityHasPack(city) ? PLACES : []
}

func placesOf(_ t: Trip) -> [Place] {
    return placesOf(t.city)
}

/// 照代號找這趟的內建地點。東京那趟問 p1，回 nil，不會拿到首爾的
func placeOf(_ id: String, _ t: Trip) -> Place? {
    return placesOf(t).first { (p: Place) -> Bool in p.id == id }
}

/// 把首爾的地點排進別的城市時講的那句。可以排是 nil
func placeBlock(_ t: Trip, _ p: Place) -> String? {
    if t.hasPack { return nil }
    return "「\(p.n)」是首爾的地點，這趟在\(t.cityNow.name)，沒有排進去"
}

/// 沒有資料的城市，檢查表只放到哪裡都一樣的幾條。代號跟首爾那份同一條，標題、圖示才配得到
let CHECKLIST_ANY: [CheckItem] = [
    CheckItem(
        id: "c3", group: .todo, text: "看一下護照到期日。要不要簽證、能待幾天，先查外交部領事事務局", status: "未核對",
        checked: "2026-12-23", source: "—"),
    CheckItem(id: "c5", group: .todo, text: "買好 eSIM 或網卡", status: "未核對", checked: "2026-12-23", source: "—"),
    CheckItem(id: "c6", group: .todo, text: "保好旅遊險", status: "未核對", checked: "2026-12-23", source: "—"),
    CheckItem(
        id: "c11", group: .todo, text: "訂房和機票的確認信存一份在手機裡，沒網路也打得開", status: "未核對",
        checked: "2026-12-23", source: "—"),
    CheckItem(
        id: "c4", group: .pack, text: "轉接頭：先查當地用哪一種插座", status: "未核對", checked: "2026-12-23", source: "—"),
    CheckItem(
        id: "c12", group: .pack, text: "常用藥：感冒藥、腸胃藥、自己固定吃的藥。處方藥留著原包裝", status: "未核對",
        checked: "2026-12-23", source: "—"),
]

/// 這趟的檢查表
func checklistOf(_ t: Trip) -> [CheckItem] {
    return t.hasPack ? CHECKLIST : CHECKLIST_ANY
}

/// 這趟記花費能選哪幾種錢。別的城市還沒有當地的幣別，只能記台幣，不能標成韓元
func spendCurs(_ t: Trip) -> [SpendCur] {
    return t.hasPack ? [SpendCur.krw, SpendCur.twd] : [SpendCur.twd]
}

/// 花費預估少算了哪些，接在總數下面。沒有少算是 nil
func costGap(_ t: Trip) -> String? {
    if t.hasPack { return nil }
    return "\(NO_PACK_TEXT)，住宿、交通、門票沒有算進去。"
}

/* ---------- 下次再來 ---------- */

/// 首爾那趟：離這麼遠（公里）才算別的城市。以前 AI 可以加釜山、濟州的站，照樣排得回來
private let SEED_SEOUL_KM: Double = 500

/// 下次再來是每一趟共用的：這一個排不排得進這趟。只有名字、不知道在哪的不擋
func seedFits(_ s: Seed, _ t: Trip) -> Bool {
    guard let it = s.stop else { return true }
    if !t.hasPack && PLACES.contains(where: { (p: Place) -> Bool in p.id == it.id }) { return false }
    guard let lat = it.lat, let lng = it.lng else { return true }
    let here: CityInfo = t.cityNow
    if t.hasPack { return cityFar(here, lat, lng) <= SEED_SEOUL_KM }
    return inCityReach(here, lat, lng)
}

/* ---------- 住的地方 ---------- */

/// 住的地方在哪。首爾一定有（沒查到就照那一帶）；別的城市查到位置才有，不拿市中心充數
func homeSpot(_ st: Settings, _ t: Trip) -> HotelPt? {
    if t.hasPack { return hotelPt(st, t) }
    guard let spot = t.staySpot else { return nil }
    return HotelPt(lat: spot.lat, lng: spot.lng, n: t.cityNow.name, kr: spot.kr)
}

/// 每天頭尾那一點。不知道住哪就沒有座標，那一段寫距離不明
func homePt(_ st: Settings, _ t: Trip) -> GeoPt {
    guard let h = homeSpot(st, t) else { return GeoPt(lat: nil, lng: nil) }
    return GeoPt(h)
}

/// 給人看的：「住的地方（明洞）」。別的城市沒有分哪一帶，只寫「住的地方」
func homeName(_ st: Settings, _ t: Trip) -> String {
    return t.hasPack ? "住的地方（\(hotelPt(st, t).n)）" : "住的地方"
}
