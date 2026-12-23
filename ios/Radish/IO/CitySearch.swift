// 開一趟選城市：跟 Apple 地圖查城市（docs/通用城市-2026-12-23/01-實作分工.md 第 4 節）。免金鑰，不讀使用者的位置。
// 打字停一下才查；字一改，上一次查的結果就不算了。點了一列再拿座標、國碼、時區，組成 CityInfo（RadishCore 的 newCity）。
// UI 測試帶 -uitest-places 時不打網路，固定給東京；只帶 -uitest 的一律回查不了。
import CoreLocation
import Foundation
import MapKit
import Observation

/// 城市候選的一列。fixed 是 UI 測試用的假城市，有它就不打網路
struct CityHit: Identifiable {
    let id: String
    let name: String
    /// 國家（同名的城市在這裡分得出來，例：伊利諾州，美國）
    let note: String
    let completion: MKLocalSearchCompletion?
    let fixed: CityInfo?
}

/// 停下來多久才查
private let CITY_TYPING_REST: Double = 0.3  // 等打字停下來的時間，不是動畫
/// 最多列幾個
private let CITY_HIT_MAX: Int = 8
/// 整個國家或地區就是一個城市的。其他國家選到整個國家不算城市
private let CITY_STATES: Set<String> = ["SG", "HK", "MO", "MC", "VA"]

/// 系統在主執行緒回呼，畫面看 hits、stage、choosing
@Observable
final class CitySearch: NSObject, MKLocalSearchCompleterDelegate {
    enum Stage {
        /// 沒在查（框是空的）
        case idle
        case searching
        /// 有候選
        case listed
        /// 查了沒有，或點的那一個不是城市
        case empty
        /// 現在沒有網路
        case offline
        /// 有網路，但查不了
        case failed
    }

    var hits: [CityHit] = []
    var stage: Stage = .idle
    /// 正在拿位置的那一列（CityHit.id）
    var choosing: String?

    @ObservationIgnored private let completer: MKLocalSearchCompleter = MKLocalSearchCompleter()
    /// 現在框裡的字。回來的結果不是查這個的就不收
    @ObservationIgnored private var asked: String = ""
    @ObservationIgnored private var waiting: Task<Void, Never>?
    @ObservationIgnored private var picking: MKLocalSearch?

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = .address
        completer.addressFilter = MKAddressFilter(including: [.locality, .administrativeArea, .country])
    }

    /// 框裡的字變了。again 是同一個字再查一次（網路回來了）
    @MainActor
    func ask(_ text: String, again: Bool = false) {
        let query: String = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if query == asked && !again { return }
        stop()
        asked = query
        if query.isEmpty {
            hits = []
            stage = .idle
            return
        }
        if !NetWatch.shared.online {
            hits = []
            stage = .offline
            return
        }
        #if DEBUG
            if MapFake.on {
                hits = [CitySearch.fakeHit]
                stage = .listed
                return
            }
            if MapFake.testing {
                hits = []
                stage = .failed
                return
            }
        #endif
        // 上一次的候選不留著：打了新的字還點得到舊的城市會選錯
        hits = []
        stage = .searching
        waiting = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(CITY_TYPING_REST))
            if Task.isCancelled { return }
            guard let self, self.asked == query else { return }
            self.completer.queryFragment = query
        }
    }

    /// 停掉還沒回來的。改了字、關掉半頁都要叫
    @MainActor
    func stop() {
        waiting?.cancel()
        waiting = nil
        completer.cancel()
        // 清掉才能再查同一個字：填一樣的字系統不會再查
        completer.queryFragment = ""
        picking?.cancel()
        picking = nil
        choosing = nil
        asked = ""
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        // 上一個字的結果晚到了
        if asked.isEmpty || completer.queryFragment != asked { return }
        var out: [CityHit] = []
        var seen: Set<String> = []
        for result in completer.results {
            let name: String = CitySearch.plainName(result.title)
            let note: String = CitySearch.note(result)
            let id: String = "\(name)|\(note)"
            if name.isEmpty || !seen.insert(id).inserted { continue }
            out.append(CityHit(id: id, name: name, note: note, completion: result, fixed: nil))
            if out.count == CITY_HIT_MAX { break }
        }
        hits = out
        stage = out.isEmpty ? .empty : .listed
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        if asked.isEmpty || completer.queryFragment != asked { return }
        hits = []
        if let known = error as? MKError, known.code == .placemarkNotFound {
            stage = .empty
        } else {
            stage = .failed
        }
    }

    /// 點了一列：拿座標、國碼、時區。查不到、斷線、中途改了字或關掉半頁都是 nil，原因在 stage
    @MainActor
    func choose(_ hit: CityHit) async -> CityInfo? {
        if let fixed = hit.fixed { return fixed }
        guard let completion = hit.completion, choosing == nil else { return nil }
        if !NetWatch.shared.online {
            stage = .offline
            return nil
        }
        let request: MKLocalSearch.Request = MKLocalSearch.Request(completion: completion)
        request.resultTypes = .address
        let search: MKLocalSearch = MKLocalSearch(request: request)
        picking = search
        choosing = hit.id
        var item: MKMapItem?
        var broken: Bool = false
        do {
            item = try await search.start().mapItems.first
        } catch {
            let code: MKError.Code? = (error as? MKError)?.code
            broken = code != .placemarkNotFound
        }
        // 等的時候改了字、關掉了，或點了別的：這次的不算
        guard picking === search else { return nil }
        picking = nil
        choosing = nil
        if broken {
            stage = NetWatch.shared.online ? .failed : .offline
            return nil
        }
        guard let item, let city = CitySearch.city(hit, item) else {
            stage = .empty
            return nil
        }
        return city
    }

    private static func city(_ hit: CityHit, _ item: MKMapItem) -> CityInfo? {
        let mark: MKPlacemark = item.placemark
        let cc: String? = mark.isoCountryCode
        let whole: Bool = mark.locality == nil && mark.administrativeArea == nil
        if whole && !CITY_STATES.contains(cc ?? "") { return nil }
        let spot: CLLocationCoordinate2D = mark.coordinate
        // 那一區多大：圓心不一定在市中心，加上兩點的距離才包得住
        var regionKm: Double? = nil
        if let round = mark.region as? CLCircularRegion {
            let from: CLLocation = CLLocation(latitude: spot.latitude, longitude: spot.longitude)
            let mid: CLLocation = CLLocation(latitude: round.center.latitude, longitude: round.center.longitude)
            regionKm = (from.distance(from: mid) + round.radius) / 1_000
        }
        return newCity(
            hit.name, cc: cc, country: mark.country, lat: spot.latitude, lng: spot.longitude,
            zone: item.timeZone?.identifier,
            reach: cityReachFrom(hit.name, cc: cc, area: mark.locality == nil, regionKm: regionKm))
    }

    /// 「Springfield, IL」只留城市名，後面那段寫在第二行
    private static func plainName(_ title: String) -> String {
        let head: String = title.components(separatedBy: CharacterSet(charactersIn: ",，")).first ?? title
        return head.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func note(_ result: MKLocalSearchCompletion) -> String {
        var bits: [String] = result.title.components(separatedBy: CharacterSet(charactersIn: ",，"))
        bits.removeFirst()
        bits.append(result.subtitle)
        return bits.map { (x: String) -> String in x.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { (x: String) -> Bool in !x.isEmpty }
            .joined(separator: "，")
    }

    #if DEBUG
        private static var fakeHit: CityHit {
            let tokyo: CityInfo? = newCity(
                "東京", cc: "JP", country: "日本", lat: 35.6812, lng: 139.7671, zone: "Asia/Tokyo")
            return CityHit(id: "fake-tokyo", name: "東京", note: "日本", completion: nil, fixed: tokyo)
        }
    #endif
}
