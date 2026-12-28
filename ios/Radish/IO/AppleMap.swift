// 跟 Apple 地圖查一個地方在哪：座標、地址、種類。免金鑰，不讀使用者的位置，只收這趟的城市附近的（city 沒給就是首爾）。
// 2026-12-23 從 Sheets/AddSheet.swift 抽出來，自己加一站、貼連結、住宿、AI 提的地點都查這一份。
// 兩個入口：resolveAddHit 是點了一筆候選（打字時的候選在 AddSheet.swift 的 AddPlaceLookup）；lookupPlace 是只有名字，直接查。
// UI 測試：帶 -uitest-places 時兩個都只給 MapFake 的假地點；沒帶的話 lookupPlace 一律回查不了，不連網。
import CoreLocation
import Foundation
import MapKit

/// 查到位置的一個地方。kr 是韓文地址（別的城市是那裡的地址），查不到是空字串
struct AddFound: Equatable, Sendable {
    let name: String
    let kr: String
    let lat: Double
    let lng: Double
    let cat: Cat
}

/// Apple 地圖的一筆候選。fixed 是 UI 測試用的假地點，有它就不打網路
struct AddPlaceHit: Identifiable {
    let id: String
    let title: String
    let note: String
    let completion: MKLocalSearchCompletion?
    let fixed: AddFound?
}

/// 用名字查的結果
enum MapLookup {
    case found(AddFound)
    /// 查了，這個城市附近沒有這個地方
    case none
    /// 查不了：斷線、逾時、被限流、被取消。不能當成沒有這個地方
    case failed
}

/// 首爾查的範圍：市廳四周大約 40 公里
private let SEOUL_SPAN_M: Double = 80_000
/// lookupPlace 有給 near 時，離它這麼近（公尺）的那一筆優先
private let NEAR_REACH_M: Double = 1_000
/// Apple 地圖給的名稱最多留幾個字
let MAP_NAME_MAX: Int = 40

/// 只查這個城市附近，不讀使用者的位置。不知道城市在哪就查全世界
func cityRegion(_ c: CityInfo) -> MKCoordinateRegion {
    if !c.isLocated { return MKCoordinateRegion(MKMapRect.world) }
    let center: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: c.lat, longitude: c.lng)
    // 其他城市收多遠就查多遠（公里換公尺，兩邊都算）
    let span: Double = cityHasPack(c.key) ? SEOUL_SPAN_M : cityReachKm(c) * 2_000
    return MKCoordinateRegion(center: center, latitudinalMeters: span, longitudinalMeters: span)
}

/// Apple 地圖的類別對到 app 的種類。對不到的用購物（自己加的站圖示一律是圖釘，畫面上看不出差別）
func addCat(_ kind: MKPointOfInterestCategory?) -> Cat {
    guard let kind else { return .shop }
    if kind == .restaurant || kind == .foodMarket { return .eat }
    if kind == .cafe || kind == .bakery { return .cafe }
    if kind == .museum { return .art }
    if kind == .park || kind == .nationalPark { return .nature }
    if kind == .nightlife { return .night }
    return .shop
}

/// 地址：從大到小接起來（서울특별시 중구 명동길 14），重複的不寫兩次
func koreanAddress(_ mark: CLPlacemark) -> String {
    let parts: [String?] = [
        mark.administrativeArea, mark.locality, mark.subLocality, mark.thoroughfare, mark.subThoroughfare,
    ]
    var bits: [String] = []
    for part in parts {
        guard let text = part, !text.isEmpty, !bits.contains(text) else { continue }
        bits.append(text)
    }
    if bits.isEmpty { return mark.name ?? "" }
    return bits.joined(separator: " ")
}

/// 地圖上的一筆在哪
private func mapSpot(_ item: MKMapItem) -> CLLocation {
    let spot: CLLocationCoordinate2D = item.placemark.coordinate
    return CLLocation(latitude: spot.latitude, longitude: spot.longitude)
}

/// 在不在這個城市附近
private func inCity(_ here: CLLocation, _ city: CityInfo) -> Bool {
    return linkInCity(city, here.coordinate.latitude, here.coordinate.longitude)
}

/// 這次開 app 查到的電話和官網，照位置記著。那一站排進這趟、換掉位置時（AppStore 的 act）照同一個位置補上去，
/// 聊天、排整趟、自己加的都走同一條，不用每一條路自己帶
@MainActor
enum MapContacts {
    private(set) static var known: [ContactSpot: PlaceContact] = [:]

    static func note(_ item: MKMapItem) {
        guard let got = placeContact(phone: item.phoneNumber, web: item.url?.absoluteString) else { return }
        let spot: CLLocationCoordinate2D = item.placemark.coordinate
        known[ContactSpot(lat: spot.latitude, lng: spot.longitude)] = got
    }
}

/// 地圖上的一筆變成 AddFound，電話和官網記進 MapContacts，再多問一次地址。語言照 cityLocale（首爾是韓文），不在表上的照手機。地址查不到就空著：位置已經有了，不擋
@MainActor
private func mapFound(_ item: MKMapItem, _ name: String, _ city: CityInfo) async -> AddFound {
    let here: CLLocation = mapSpot(item)
    MapContacts.note(item)
    var kr: String = ""
    let speak: Locale? = cityLocale(city).map { (id: String) -> Locale in Locale(identifier: id) }
    if !Task.isCancelled,
        let marks = try? await CLGeocoder().reverseGeocodeLocation(here, preferredLocale: speak),
        let mark = marks.first
    {
        kr = koreanAddress(mark)
    }
    return AddFound(
        name: String(name.prefix(MAP_NAME_MAX)), kr: kr, lat: here.coordinate.latitude, lng: here.coordinate.longitude,
        cat: addCat(item.pointOfInterestCategory))
}

/// 點了一筆候選：跟 Apple 地圖拿座標和類別，再拿地址。查不到、沒網路、不在這個城市附近都回 nil。
/// 地址拿不到不算失敗，位置照樣有
@MainActor
func resolveAddHit(_ hit: AddPlaceHit, city: CityInfo = SEOUL_CITY) async -> AddFound? {
    if let fixed = hit.fixed { return fixed }
    guard let completion = hit.completion else { return nil }
    let request: MKLocalSearch.Request = MKLocalSearch.Request(completion: completion)
    request.region = cityRegion(city)
    request.resultTypes = [.pointOfInterest, .address]
    request.regionPriority = .required
    let response: MKLocalSearch.Response
    do {
        response = try await MKLocalSearch(request: request).start()
    } catch {
        return nil
    }
    guard let item = response.mapItems.first else { return nil }
    if !inCity(mapSpot(item), city) { return nil }
    return await mapFound(item, completion.title, city)
}

/// 只有名字（或韓文地址），直接查它在哪。near 有給（例：連結裡的座標）就先挑離它 1 公里內的，沒有才用第一筆。
/// 回來的 name 是 Apple 地圖的名字，跟問的不一定一樣，像不像同一家由呼叫的人自己看。
/// 自己不設時間上限；呼叫的人取消 Task，就會停下來回 failed
@MainActor
func lookupPlace(
    _ name: String, near: (lat: Double, lng: Double)?, city: CityInfo = SEOUL_CITY
) async -> MapLookup {
    let query: String = name.trimmingCharacters(in: .whitespacesAndNewlines)
    if query.isEmpty { return MapLookup.none }
    #if DEBUG
        if MapFake.on { return MapFake.look(query, city) }
        if MapFake.testing { return MapLookup.failed }
    #endif
    if !NetWatch.shared.online { return MapLookup.failed }
    let request: MKLocalSearch.Request = MKLocalSearch.Request()
    request.naturalLanguageQuery = query
    request.region = cityRegion(city)
    request.resultTypes = [.pointOfInterest, .address]
    request.regionPriority = .required
    let search: MKLocalSearch = MKLocalSearch(request: request)
    let response: MKLocalSearch.Response
    do {
        response = try await withTaskCancellationHandler {
            try await search.start()
        } onCancel: {
            Task { @MainActor in
                search.cancel()
            }
        }
    } catch {
        if let known = error as? MKError, known.code == .placemarkNotFound { return MapLookup.none }
        return MapLookup.failed
    }
    let items: [MKMapItem] = response.mapItems.filter { (x: MKMapItem) -> Bool in inCity(mapSpot(x), city) }
    var pick: MKMapItem? = items.first
    if let near {
        let want: CLLocation = CLLocation(latitude: near.lat, longitude: near.lng)
        let close: MKMapItem? = items.first { (x: MKMapItem) -> Bool in
            return mapSpot(x).distance(from: want) <= NEAR_REACH_M
        }
        if let close { pick = close }
    }
    guard let item = pick else { return MapLookup.none }
    let found: AddFound = await mapFound(item, item.name ?? query, city)
    return MapLookup.found(found)
}

#if DEBUG
    /// UI 測試用的假地圖
    enum MapFake {
        /// 帶 -uitest-places：只給下面幾筆假的
        static var on: Bool {
            return ProcessInfo.processInfo.arguments.contains("-uitest-places")
        }

        /// 正在跑 UI 測試（每一條都帶 -uitest）
        static var testing: Bool {
            return ProcessInfo.processInfo.arguments.contains("-uitest")
        }

        /// 三筆明洞附近的假地點，座標是固定的
        static let spots: [AddFound] = [
            AddFound(name: "測試咖啡店", kr: "서울특별시 중구 명동길 14", lat: 37.5636, lng: 126.9834, cat: .cafe),
            AddFound(name: "測試烤肉店", kr: "서울특별시 중구 명동8길 27", lat: 37.5627, lng: 126.9853, cat: .eat),
            AddFound(name: "測試選物店", kr: "서울특별시 중구 명동10길 19", lat: 37.5641, lng: 126.9861, cat: .shop),
        ]

        /// 東京的假地點，城市是東京那一帶才給
        static let tokyo: AddFound = AddFound(
            name: "測試拉麵店", kr: "東京都新宿区歌舞伎町1丁目", lat: 35.6938, lng: 139.7034, cat: .eat)

        /// 這個城市的假地點。其他城市沒有
        static func around(_ city: CityInfo) -> [AddFound] {
            if cityHasPack(city.key) { return spots }
            return city.isLocated && inCityReach(city, tokyo.lat, tokyo.lng) ? [tokyo] : []
        }

        /// 名字或地址對得上哪一筆就給哪一筆，都對不上就是沒有這個地方
        static func look(_ query: String, _ city: CityInfo) -> MapLookup {
            let hit: AddFound? = around(city).first { (x: AddFound) -> Bool in
                return x.name.contains(query) || query.contains(x.name) || x.kr == query
            }
            guard let hit else { return MapLookup.none }
            return MapLookup.found(hit)
        }
    }
#endif
