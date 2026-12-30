// 去機場或車站路上多久（2026-12-30，客群模擬第三輪）：這趟有寫「從哪裡走」、這一組還沒查過，
// 就跟 Apple 地圖查它在哪（IO/AppleMap.swift 的 lookupPlace，跟查住處、自己加一站同一份），
// 從住的地方照估站跟站的同一套算法估幾分鐘，存進行程（Trip.departWay）。存了就不再查；改了從哪裡走或住處才重查。
// 規則都在 RadishCore 的 TripDepart.swift，這裡只管什麼時候查、查完存。
// 查不到、沒網路、不知道住哪：行程照固定值算，畫面上的字會寫明路上多久不知道。
// UI 測試不連網（lookupPlace 直接回查不了），所以測試裡一律是固定值。
import Foundation

/// 正在查哪一組、哪一組剛剛沒查成。只放在記憶體
@MainActor
private enum DepartWayLook {
    static var running: String?
    static var failedKey: String?
    static var failedAt: Date?
    /// 沒查成（斷線、被限流）之後過多久才再試，秒
    static let retry: Double = 60
}

extension AppStore {
    /// 這趟的「從哪裡走」還沒查過就查一次。改完行程（act 的最後）和今日頁出現時叫，已經查過、不用查的馬上回來
    func departWayWake() {
        guard ready, let trip = s.trip, let key = trip.departWayKeyNow, let from = trip.depart?.from else { return }
        if trip.departWay?.key == key { return }
        // AI 正在排整趟：等它排完那一步再查，不在排到一半的時候動行程
        if case .waiting = wholeStage { return }
        if DepartWayLook.running == key { return }
        if DepartWayLook.failedKey == key, let at = DepartWayLook.failedAt,
            Date().timeIntervalSince(at) < DepartWayLook.retry
        {
            return
        }
        DepartWayLook.running = key
        let id: String? = trip.id
        let city: CityInfo = trip.cityNow
        Task { @MainActor [weak self] in
            let hit: MapLookup = await lookupPlace(from, near: nil, city: city)
            DepartWayLook.running = nil
            switch hit {
            case MapLookup.failed:
                DepartWayLook.failedKey = key
                DepartWayLook.failedAt = Date()
            case MapLookup.none:
                // 這個城市附近沒有這個地方：照樣記著查過了，路上的時間照固定值
                self?.departWaySave(key, id, lat: nil, lng: nil)
            case MapLookup.found(let place):
                self?.departWaySave(key, id, lat: place.lat, lng: place.lng)
            }
        }
    }

    /// 查完存進這趟。等的時候換了一趟、改了從哪裡走或住處就不存
    private func departWaySave(_ key: String, _ id: String?, lat: Double?, lng: Double?) {
        guard let now = s.trip, now.id == id, now.departWayKeyNow == key, now.departWay?.key != key else { return }
        let way: DepartWay = departWayOf(
            key: key, home: now.departHome, lat: lat, lng: lng, s.settings, drive: now.drive == true)
        // 不留復原、不出提示條：站一站都不動，只多了估的分鐘數；最後一天因此多出來的時段打開、空著（setDepartWay）
        act(animated: false) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            if setDepartWay(&trip, way) { d.trip = trip }
            return nil
        }
    }
}
