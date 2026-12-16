// 自己加一站（2026-12-15「加一站查得到」）。半頁分兩步，一步只做一件事：
// 第一步只有打字框和候選：先比對 app 資料包的地點（標「app 裡有資料」，已經在這趟的寫排在哪、不能再加），
// 再來是 Apple 地圖查到的首爾地點（MKLocalSearchCompleter，免金鑰、不讀使用者位置），最後一列「只記名字」。
// 打字框是空的時候，下面列「從下次再來挑」。
// 第二步選了才出現：上午、下午、晚上三顆（在路上、過了的不能按），一顆主鈕「排進第 2 天下午」，
// 次要那顆：只記名字的放進順路清單，有位置的整站放進下次再來（位置留著）。
// 同一張半頁也替沒有位置的站補位置（sheets.open(.locate(id:))）：查到了只補座標、韓文、哪一帶。
// 查不到、沒網路不擋，照樣可以只記名字。規則在 RadishCore/Plan.swift（addOwn、addPlaced、addKnown、locateStop、keepForLater）。
// UI 測試帶 -uitest-places 時不打網路，固定給三筆明洞附近的假地點。
import CoreLocation
import MapKit
import Observation
import SwiftUI

/// 查到位置的一個地方。kr 是韓文地址，查不到是空字串
struct AddFound: Equatable {
    let name: String
    let kr: String
    let lat: Double
    let lng: Double
    let cat: Cat
}

/// 第一步選到的那一個
enum AddPick: Equatable {
    /// app 資料包裡的地點：帶整份資料
    case known(Place)
    /// Apple 地圖查到位置的
    case found(AddFound)
    /// 只記名字，沒有位置
    case name(String)

    var title: String {
        switch self {
        case .known(let p): return p.n
        case .found(let f): return f.name
        case .name(let text): return text
        }
    }
}

/// Apple 地圖的一筆候選。fixed 是 UI 測試用的假地點，有它就不打網路
struct AddPlaceHit: Identifiable {
    let id: String
    let title: String
    let note: String
    let completion: MKLocalSearchCompletion?
    let fixed: AddFound?
}

/// 首爾市廳。只查這附近，不讀使用者的位置
private let SEOUL_LAT: Double = 37.5665
private let SEOUL_LNG: Double = 126.9780
/// 查的範圍：市廳四周大約 40 公里
private let SEOUL_SPAN_M: Double = 80_000
/// 查到的位置離市廳超過這麼遠（公尺）就不算首爾附近，當成查不到
private let SEOUL_REACH_M: Double = 60_000
/// Apple 地圖的候選最多列幾筆
private let ADD_HIT_MAX: Int = 5

private func seoulRegion() -> MKCoordinateRegion {
    let center: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: SEOUL_LAT, longitude: SEOUL_LNG)
    return MKCoordinateRegion(center: center, latitudinalMeters: SEOUL_SPAN_M, longitudinalMeters: SEOUL_SPAN_M)
}

/// Apple 地圖的類別對到 app 的種類。對不到的用購物（自己加的站圖示一律是圖釘，畫面上看不出差別）
private func addCat(_ kind: MKPointOfInterestCategory?) -> Cat {
    guard let kind else { return .shop }
    if kind == .restaurant || kind == .foodMarket { return .eat }
    if kind == .cafe || kind == .bakery { return .cafe }
    if kind == .museum { return .art }
    if kind == .park || kind == .nationalPark { return .nature }
    if kind == .nightlife { return .night }
    return .shop
}

/// 韓文地址：從大到小接起來（서울특별시 중구 명동길 14），重複的不寫兩次
private func koreanAddress(_ mark: CLPlacemark) -> String {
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

/// 點了一筆候選：跟 Apple 地圖拿座標和類別，再拿韓文地址。查不到、沒網路、不在首爾附近都回 nil。
/// 韓文地址拿不到不算失敗，位置照樣有
@MainActor
private func resolveAddHit(_ hit: AddPlaceHit) async -> AddFound? {
    if let fixed = hit.fixed { return fixed }
    guard let completion = hit.completion else { return nil }
    let request: MKLocalSearch.Request = MKLocalSearch.Request(completion: completion)
    request.region = seoulRegion()
    request.resultTypes = [.pointOfInterest, .address]
    request.regionPriority = .required
    let response: MKLocalSearch.Response
    do {
        response = try await MKLocalSearch(request: request).start()
    } catch {
        return nil
    }
    guard let item = response.mapItems.first else { return nil }
    let spot: CLLocationCoordinate2D = item.placemark.coordinate
    let here: CLLocation = CLLocation(latitude: spot.latitude, longitude: spot.longitude)
    let center: CLLocation = CLLocation(latitude: SEOUL_LAT, longitude: SEOUL_LNG)
    if here.distance(from: center) > SEOUL_REACH_M { return nil }
    var kr: String = ""
    let korean: Locale = Locale(identifier: "ko_KR")
    // 韓文地址查不到就空著：位置已經有了，不擋
    if let marks = try? await CLGeocoder().reverseGeocodeLocation(here, preferredLocale: korean),
        let mark = marks.first
    {
        kr = koreanAddress(mark)
    }
    let name: String = String(completion.title.prefix(AddSheet.maxPlaceName))
    return AddFound(
        name: name, kr: kr, lat: spot.latitude, lng: spot.longitude, cat: addCat(item.pointOfInterestCategory))
}

/// 打字時跟 Apple 地圖要首爾的候選。系統在主執行緒回呼，畫面看 hits 和 stage
@Observable
final class AddPlaceLookup: NSObject, MKLocalSearchCompleterDelegate {
    enum Stage {
        /// 沒在查（框是空的）
        case idle
        case searching
        /// 有候選
        case listed
        /// 查了，沒有
        case empty
        /// 查不了（多半是沒網路）
        case failed
    }

    var hits: [AddPlaceHit] = []
    var stage: Stage = .idle

    @ObservationIgnored private let completer: MKLocalSearchCompleter = MKLocalSearchCompleter()
    /// 現在在查的字。一樣的字不重查
    @ObservationIgnored private var asked: String = ""

    override init() {
        super.init()
        completer.delegate = self
        completer.region = seoulRegion()
        completer.resultTypes = [.pointOfInterest, .address]
        // 只要首爾附近的：人在台灣打字，不要跳出台灣的店
        completer.regionPriority = .required
    }

    func ask(_ text: String) {
        let query: String = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if query == asked { return }
        asked = query
        if query.isEmpty {
            completer.cancel()
            hits = []
            stage = .idle
            return
        }
        #if DEBUG
            if AddPlaceLookup.fake {
                hits = AddPlaceLookup.fakeHits()
                stage = .listed
                return
            }
        #endif
        stage = .searching
        completer.queryFragment = query
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        if asked.isEmpty { return }
        var out: [AddPlaceHit] = []
        for (index, result) in completer.results.prefix(ADD_HIT_MAX).enumerated() {
            out.append(
                AddPlaceHit(
                    id: "\(index)|\(result.title)|\(result.subtitle)", title: result.title, note: result.subtitle,
                    completion: result, fixed: nil))
        }
        hits = out
        stage = out.isEmpty ? .empty : .listed
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        if asked.isEmpty { return }
        hits = []
        // 沒有這個地方是「查了，沒有」；其他的（沒網路、被限流）是查不了
        if let known = error as? MKError, known.code == .placemarkNotFound {
            stage = .empty
        } else {
            stage = .failed
        }
    }

    #if DEBUG
        /// UI 測試不靠網路：帶 -uitest-places 就固定給三筆假的
        static var fake: Bool {
            return ProcessInfo.processInfo.arguments.contains("-uitest-places")
        }

        /// 三筆明洞附近的假地點，座標是固定的
        static func fakeHits() -> [AddPlaceHit] {
            let spots: [AddFound] = [
                AddFound(name: "測試咖啡店", kr: "서울특별시 중구 명동길 14", lat: 37.5636, lng: 126.9834, cat: .cafe),
                AddFound(name: "測試烤肉店", kr: "서울특별시 중구 명동8길 27", lat: 37.5627, lng: 126.9853, cat: .eat),
                AddFound(name: "測試選物店", kr: "서울특별시 중구 명동10길 19", lat: 37.5641, lng: 126.9861, cat: .shop),
            ]
            var out: [AddPlaceHit] = []
            for (index, spot) in spots.enumerated() {
                out.append(
                    AddPlaceHit(
                        id: "fake-\(index)", title: spot.name, note: "\(spot.kr)（測試用的假地點）", completion: nil,
                        fixed: spot))
            }
            return out
        }
    #endif
}

struct AddSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    @State private var name: String = ""
    @State private var error: String?
    /// 第一步選到的。nil 是還在第一步
    @State private var pick: AddPick?
    /// 第二步自己點的時段。沒點過是 nil：用點進來的那一格，沒有就這天最空的
    @State private var part: Part?
    @State private var lookup: AddPlaceLookup = AddPlaceLookup()
    /// 正在跟 Apple 地圖拿位置的那一筆候選（AddPlaceHit.id）
    @State private var resolving: String?

    /// 自己打的名稱最多幾個字（TS 的 maxLength）
    static let maxName: Int = 30
    /// Apple 地圖給的名稱最多留幾個字
    static let maxPlaceName: Int = 40

    /// 從哪一天打開的、想排哪個時段（.add(day:part:)）；替哪一站補位置（.locate(id:)）
    private let fromDay: Int?
    private let fromPart: Part?
    private let locateId: String?

    init(day: Int? = nil, part: Part? = nil, locate: String? = nil) {
        self.fromDay = day
        self.fromPart = part
        self.locateId = locate
    }

    private var n: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 是在加一站（true），還是替一站補位置（false）
    private var adding: Bool {
        return locateId == nil
    }

    var body: some View {
        SheetScaffold(adding ? "自己加一站" : "查它在哪", onClose: { sheets.close() }) {
            if let sel = pick {
                chosen(sel)
            } else {
                search
            }
        }
        .onChange(of: store.s.trip?.id) { (_: String?, _: String?) in
            tripChanged()
        }
        .onChange(of: name) { (_: String, next: String) in
            typed(next)
        }
        .task {
            prefill()
        }
    }

    /* ---------- 第一步：打字、挑候選 ---------- */

    @ViewBuilder
    private var search: some View {
        if let id = locateId, located(id) == nil {
            DomyText("這一站不在這趟裡了，可能剛被拿掉或換掉。", .body, tone: .secondary)
        } else {
            DomyTextField(
                adding ? "想去哪" : "它叫什麼、在哪",
                text: $name,
                placeholder: "店名、地方，或貼上韓文地址",
                helper: adding ? nil : "查到了只補位置和韓文，其他不動。",
                error: error
            )
            .accessibilityIdentifier("add-name")
            if n.isEmpty {
                if adding {
                    laterSection
                }
            } else {
                candidates
            }
        }
    }

    @ViewBuilder
    private var candidates: some View {
        let known: [Place] = matchPlaces(n)
        let hits: [AddPlaceHit] = lookup.hits
        if !known.isEmpty || !hits.isEmpty || adding {
            DomySection(footer: hits.isEmpty ? nil : "Apple 地圖查的位置沒有核對過，加進來之後看一下地圖對不對。") {
                ForEach(Array(known.enumerated()), id: \.element.id) { index, place in
                    knownRow(index, place)
                }
                ForEach(Array(hits.enumerated()), id: \.element.id) { index, hit in
                    hitRow(index, hit)
                }
                if adding {
                    nameRow
                }
            }
        }
        if let line = statusLine(known.isEmpty) {
            DomyText(line, .footnote, tone: .secondary)
                .accessibilityIdentifier("add-status")
        }
    }

    /// app 資料包裡的地點。已經排在這趟的寫排在哪，不能再加一次（補位置的時候照樣能選）
    private func knownRow(_ index: Int, _ place: Place) -> some View {
        let at: Found? = store.s.trip.flatMap { (t: Trip) -> Found? in findItem(t, place.id) }
        var meta: String = "app 裡有資料・\(AREA[need: place.a])"
        var action: (() -> Void)? = {
            error = nil
            pick = .known(place)
        }
        if adding, let x = at {
            meta = "已經排在第 \(x.s.day) 天\(PART[need: x.s.part])"
            action = nil
        }
        return DomyListRow(meta: meta, title: place.n, action: action)
            .accessibilityIdentifier("add-known-\(index)")
    }

    private func hitRow(_ index: Int, _ hit: AddPlaceHit) -> some View {
        let busy: Bool = resolving == hit.id
        // Apple 地圖沒給地址的那一筆，上面那行不留空白
        let note: String? = hit.note.isEmpty ? nil : hit.note
        return DomyListRow(meta: busy ? "查位置中…" : note, title: hit.title) {
            choose(hit)
        }
        .accessibilityIdentifier("add-hit-\(index)")
    }

    /// 查不到、沒網路、不想查，都可以只記名字
    private var nameRow: some View {
        DomyListRow(meta: "不查位置。地圖上不會有它，之後可以補", title: "只記名字「\(n)」") {
            error = nil
            pick = .name(n)
        }
        .accessibilityIdentifier("add-name-only")
    }

    /// 候選下面那一行：在查、查不到、查不了。有候選就不用講
    private func statusLine(_ noKnown: Bool) -> String? {
        switch lookup.stage {
        case .idle, .listed:
            return nil
        case .searching:
            return "查位置中…"
        case .empty:
            if !noKnown { return nil }
            return adding ? "查不到它在哪，先記名字，之後可以補。" : "查不到它在哪。換個寫法再試，例如貼上韓文店名或地址。"
        case .failed:
            let head: String = "現在查不了位置，可能是沒有網路。"
            return head + (adding ? "先記名字，之後可以補。" : "等有網路再試。")
        }
    }

    /// 框是空的時候：從下次再來挑一個排回這趟
    @ViewBuilder
    private var laterSection: some View {
        let seeds: [Seed] = store.s.seeds
        if !seeds.isEmpty && store.s.trip != nil {
            DomySection("從下次再來挑", footer: "排回這趟會先放回原本的時段，放不了才找最空的時段。") {
                ForEach(Array(seeds.enumerated()), id: \.element.id) { index, seed in
                    seedRow(index, seed)
                }
            }
        }
    }

    private func seedRow(_ index: Int, _ seed: Seed) -> some View {
        HStack(spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(seed.n, .body)
                DomyText("\(seed.a)・\(seed.why)", .footnote, tone: .secondary)
            }
            .fillLeading()
            DomyButton("排回這趟", variant: .secondary, size: .compact, label: "把\(seed.n)排回這趟") {
                restore(seed.id)
            }
            .accessibilityIdentifier("add-seed-\(index)")
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
    }

    /* ---------- 第二步：選時段、排進去 ---------- */

    @ViewBuilder
    private func chosen(_ sel: AddPick) -> some View {
        Card {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(sel.title, .headline)
                    .accessibilityIdentifier("add-picked")
                DomyText(pickNote(sel), .footnote, tone: .secondary)
            }
            // DomyButton 的字左右自帶 s4 內距、整顆有 touch 高：左邊縮回去對齊上面的字，下面縮掉多出來的留白（按得到的範圍不變）
            DomyButton("換一個", variant: .plain, size: .compact) {
                error = nil
                pick = nil
            }
            .padding(.leading, -T.Space.s4)
            .padding(.bottom, -T.Space.s3)
            .accessibilityIdentifier("add-change")
        }
        if let error {
            DomyText(error, .footnote, tone: .destructive)
                .accessibilityIdentifier("add-error")
        }
        if let id = locateId {
            DomyButton("補上位置", fullWidth: true) {
                applyLocate(id, sel)
            }
            .accessibilityIdentifier("add-go")
        } else if let trip = store.s.trip {
            placing(trip, sel)
        } else {
            DomyText("現在沒有這趟，還不能加。", .body, tone: .secondary)
        }
    }

    @ViewBuilder
    private func placing(_ trip: Trip, _ sel: AddPick) -> some View {
        let day: Int = targetDay(trip)
        let use: Part? = usePart(trip, day)
        VStack(alignment: .leading, spacing: T.Space.s2) {
            FieldLabel("排在第 \(day) 天的")
            ChipRow {
                ForEach(PARTS, id: \.self) { (p: Part) in
                    partChip(trip, day, p, use)
                }
            }
        }
        if let line = shutLine(trip, sel, day, use) {
            DomyText(line, .footnote, tone: .destructive)
                .accessibilityIdentifier("add-shut")
        }
        DomyButton(goTitle(day, use), fullWidth: true) {
            addToTrip(sel)
        }
        .accessibilityIdentifier("add-go")
        DomyButton(laterTitle(sel), variant: .secondary, fullWidth: true) {
            addLater(sel)
        }
        .accessibilityIdentifier("add-later")
        DomyText(laterNote(sel), .footnote, tone: .secondary)
    }

    /// 在路上、已經過了的時段不能按，字上寫為什麼
    private func partChip(_ trip: Trip, _ day: Int, _ p: Part, _ use: Part?) -> some View {
        let block: String? = ownPartBlock(trip, day, p, now)
        let word: String = PART[need: p]
        var label: String = word
        if let why = block { label = "\(word)・\(why)" }
        return Chip(label, selected: block == nil && use == p, disabled: block != nil) {
            Haptic.select()
            part = p
        }
        .accessibilityIdentifier("add-part-\(p.rawValue)")
    }

    /// 選到的那一個下面那行小字：資料哪來的
    private func pickNote(_ sel: AddPick) -> String {
        switch sel {
        case .known(let p):
            return "app 裡有資料・\(AREA[need: p.a])"
        case .found(let f):
            if f.kr.isEmpty { return "位置是 Apple 地圖查的，沒有核對過。韓文地址沒查到" }
            return "\(f.kr)（Apple 地圖查的，沒有核對過）"
        case .name:
            return "只記名字，還不知道它在哪。地圖上不會有它，之後可以補"
        }
    }

    /// app 裡有資料的地點，那天或那個時段不開：先講，不擋
    private func shutLine(_ trip: Trip, _ sel: AddPick, _ day: Int, _ use: Part?) -> String? {
        guard case .known(let p) = sel else { return nil }
        if let why = closedOnTripDay(trip.start, day, p.id, closedByFacts) {
            return "第 \(day) 天它\(closedWord(p.c))（\(why)）。照樣排得進去，排了之後可以移到別天。"
        }
        guard let use else { return nil }
        if let why = closedAtTripPart(trip.start, day, use, p.id, partClosedByFacts) {
            return "第 \(day) 天\(PART[need: use])它不開（\(why)）。可以換一個時段。"
        }
        return nil
    }

    private func goTitle(_ day: Int, _ use: Part?) -> String {
        guard let use else { return "第 \(day) 天排不了，排別天" }
        return "排進第 \(day) 天\(PART[need: use])"
    }

    /// 只記名字的放順路清單（只有名字）；有位置的整站放下次再來，位置才留得住
    private func laterTitle(_ sel: AddPick) -> String {
        if case .name = sel { return "順路有空再去" }
        return "先放進下次再來"
    }

    private func laterNote(_ sel: AddPick) -> String {
        if case .name = sel { return "順路有空再去：放進這趟的順路清單，不排時間。" }
        return "先放進下次再來：這趟先不排，位置留著，之後可以排回來。"
    }

    /* ---------- 現在、哪一天、哪個時段 ---------- */

    /// 旅途中的現在；出發前、回來後是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /// 排哪一天：打開時帶的那一天；沒帶就是這趟分頁現在看的那一天（TripScreen 的 shownDay）
    private func targetDay(_ trip: Trip) -> Int {
        let today: Int? = now?.day
        let day: Int = fromDay ?? nav.tripDay ?? today ?? 1
        return max(1, min(day, trip.days))
    }

    /// 現在選的時段：自己點的那格還能排就用它；不然點進來的那格；再不然這天最空的。這天都不能排是 nil
    private func usePart(_ trip: Trip, _ day: Int) -> Part? {
        if let p = part, ownPartBlock(trip, day, p, now) == nil { return p }
        return ownDefaultPart(trip, day, now, want: fromPart)
    }

    /// 要補位置的那一站。不在這趟裡了是 nil
    private func located(_ id: String) -> Found? {
        return store.s.trip.flatMap { (t: Trip) -> Found? in findItem(t, id) }
    }

    /* ---------- 動作 ---------- */

    /// 補位置：打開時先把那一站的名字填進去查
    private func prefill() {
        guard let id = locateId, name.isEmpty, let x = located(id) else { return }
        name = String(x.it.n.prefix(AddSheet.maxName))
    }

    private func typed(_ next: String) {
        if next.count > AddSheet.maxName {
            name = String(next.prefix(AddSheet.maxName))
            return
        }
        error = nil
        lookup.ask(next)
    }

    /// 半頁開著的時候按復原換了一趟：打的字留著，先講清楚會排進哪一趟
    private func tripChanged() {
        if let id = locateId {
            // 補位置：換了一趟之後那一站多半不在了，不講「會加進這一趟」
            error = located(id) == nil ? "這一站不在這趟裡了，補不上。" : nil
            return
        }
        if let trip = store.s.trip {
            error = "現在換成「\(tripTitle(trip))」這趟了，按下去會加進這一趟。"
        } else {
            error = "現在沒有這趟，還不能加。"
        }
    }

    /// 點了 Apple 地圖的一筆候選：拿到位置才進第二步。拿不到不擋，改成只記名字
    private func choose(_ hit: AddPlaceHit) {
        if resolving != nil { return }
        resolving = hit.id
        error = nil
        let naming: Bool = adding
        Task {
            let found: AddFound? = await resolveAddHit(hit)
            resolving = nil
            if let found {
                pick = .found(found)
            } else if naming {
                pick = .name(String(hit.title.prefix(AddSheet.maxPlaceName)))
                error = "查不到「\(hit.title)」在哪，先記名字，之後可以補。"
            } else {
                error = "查不到「\(hit.title)」在哪。換一筆，或換個寫法再試。"
            }
        }
    }

    private func addToTrip(_ sel: AddPick) {
        guard let trip = store.s.trip else {
            tripChanged()
            return
        }
        if case .known(let p) = sel, let dup = findItem(trip, p.id) {
            error = "「\(dup.it.n)」已經排在第 \(dup.s.day) 天\(PART[need: dup.s.part])，沒有再加一次。"
            return
        }
        let day: Int = targetDay(trip)
        let at: Part? = usePart(trip, day)
        let clock: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var next = d.trip else { return nil }
            var seeds: [Seed] = d.seeds
            let message: String
            switch sel {
            case .known(let p):
                message = addKnown(&next, &seeds, p, day, clock, part: at)
            case .found(let f):
                message = addPlaced(
                    &next, &seeds, f.name, kr: f.kr, lat: f.lat, lng: f.lng, c: f.cat, day, clock, part: at)
            case .name(let text):
                message = addOwn(&next, &seeds, text, day, clock, part: at)
            }
            d.trip = next
            d.seeds = seeds
            return message
        }
        sheets.close()
    }

    /// 這趟先不排。只記名字的放進這趟的順路清單；有位置的整站放進下次再來。已經有同一個就不重複加，半頁留著、講清楚
    private func addLater(_ sel: AddPick) {
        guard let trip = store.s.trip else {
            tripChanged()
            return
        }
        if case .name(let text) = sel {
            if poolHas(trip, text) {
                error = "「\(text)」已經在這趟的順路清單裡，沒有再加一次。"
                return
            }
            store.act(undoable: true) { (d: inout AppState) -> String? in
                return addToPool(&d, text)
            }
            sheets.close()
            return
        }
        let stop: Stop
        switch sel {
        case .known(let p):
            if let dup = findItem(trip, p.id) {
                error = "「\(dup.it.n)」已經排在第 \(dup.s.day) 天\(PART[need: dup.s.part])，不用再放一次。"
                return
            }
            stop = planToStop(p, "你自己加進來的")
        case .found(let f):
            stop = placedStop(f.name, kr: f.kr, lat: f.lat, lng: f.lng, c: f.cat)
        case .name:
            return
        }
        var seeds: [Seed] = store.s.seeds
        let before: Int = seeds.count
        let message: String = keepForLater(&seeds, stop)
        if seeds.count == before {
            error = message + "。"
            return
        }
        let nextSeeds: [Seed] = seeds
        store.act(undoable: true) { (d: inout AppState) -> String? in
            d.seeds = nextSeeds
            return message
        }
        sheets.close()
    }

    /// 替沒有位置的站補位置：只補座標、韓文、哪一帶，可以復原
    private func applyLocate(_ id: String, _ sel: AddPick) {
        let kr: String
        let lat: Double
        let lng: Double
        let why: String
        switch sel {
        case .known(let p):
            kr = p.kr
            lat = p.lat
            lng = p.lng
            why = "你自己加的・位置是 app 資料包的"
        case .found(let f):
            kr = f.kr
            lat = f.lat
            lng = f.lng
            why = OWN_PLACED_WHY
        case .name:
            return
        }
        guard located(id) != nil else {
            error = "這一站不在這趟裡了，沒有補上。"
            return
        }
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var next = d.trip else { return nil }
            guard let message = locateStop(&next, id, kr: kr, lat: lat, lng: lng, why: why) else { return nil }
            d.trip = next
            return message
        }
        sheets.close()
    }

    /// 從下次再來排回這趟。沒排成（這趟已經有了、能排的時段都過了）就只講原因，不多一步復原，半頁留著
    private func restore(_ seedId: String) {
        guard var trip = store.s.trip else {
            tripChanged()
            return
        }
        var seeds: [Seed] = store.s.seeds
        let before: Int = seeds.count
        let message: String = restoreSeed(&trip, &seeds, seedId, now)
        if seeds.count == before {
            store.say(message)
            return
        }
        let nextTrip: Trip = trip
        let nextSeeds: [Seed] = seeds
        store.act(undoable: true) { (d: inout AppState) -> String? in
            d.trip = nextTrip
            d.seeds = nextSeeds
            return message
        }
        sheets.close()
    }
}
