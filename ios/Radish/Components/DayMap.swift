// iPhone 上的地圖：用系統內建的 Apple 地圖元件（MapKit 的 SwiftUI Map）。
// 對應 mobile/src/sheets/DayMap.tsx。定位只在按了「我在哪」之後才問，只問使用期間。
// compact 是這一天的路線（線框 A8）用的矮版：地圖只給看、手指拖不動，手指放在上面往下滑是捲半頁。
// 要移鏡頭按「我在哪」「看整條路線」，這兩顆是程式改鏡頭，不受拖不動影響。
// 標記是號碼圓點（跟清單同號，太近的併成「1–2」），住的地方是黑色圓底房子加「住的地方」；店家景點圖示收起來（改版研究 2026-11-28 第 7 項）。
// 框多大一塊、哪幾站併成一顆、圓點要不要從房子旁邊錯開，都在 RadishCore/MapFit.swift 算。
import CoreLocation
import MapKit
import Observation
import SwiftUI

struct MapPoint: Identifiable {
    var key: String
    var title: String
    var subtitle: String?
    var lat: Double
    var lng: Double
    var home: Bool?
    /// 標記上的號碼，跟下面每一段的號碼對得起來。沒給就照第幾個點數（住的地方不算）
    var num: Int?
    /// 住的地方旁邊那塊字。換住處那天有兩間，各寫各的
    var tag: String = "住的地方"
    /// 晚上不回這一間（換了住處，或晚上那間不知道在哪）：線不連回來
    var oneWay: Bool = false

    var id: String { key }

    init(
        key: String, title: String, subtitle: String? = nil, lat: Double, lng: Double, home: Bool? = nil,
        num: Int? = nil
    ) {
        self.key = key
        self.title = title
        self.subtitle = subtitle
        self.lat = lat
        self.lng = lng
        self.home = home
        self.num = num
    }
}

private let MAP_H: CGFloat = 380  // domy-ignore: 地圖的高度，TS 的 MAP_H，只有這裡用
/// 線框 A8 畫 190，半頁下緣還要釘總分鐘和按鈕，縮矮才整張看得到。
/// 原本 150，總分鐘那句變兩行時「我在哪」那排會貼到分隔線，再矮 s5，兩行也留得到 12（2026-12-26 量過，只矮 s3 剩 7）
private let MAP_H_COMPACT: CGFloat = 150 - T.Space.s5  // domy-ignore: 這一天的路線半頁裡的地圖高度
private let MAP_PAD: Double = 1.5  // domy-ignore: 看整條路線時四邊多留的比例（TS 是四邊各留 60 點）
private let MAP_PAD_COMPACT: Double = 2.6  // domy-ignore: 矮版上下要多留：標記的圓頭在點的上面、字在點的下面，左下角還有 Apple 地圖的字
private let MAP_MIN_SPAN: Double = 0.01  // domy-ignore: 只有一個點時至少看這麼大一塊（經緯度）
private let MAP_ME_SPAN: Double = 0.02  // domy-ignore: 移到「我在哪」時看多大一塊，TS 的 latitudeDelta
private let MAP_CITY_SPAN: Double = 0.2  // domy-ignore: 一個點都沒有時，市中心看多大一塊（經緯度）
private let MAP_LINE: CGFloat = 3  // domy-ignore: 路線的線寬，TS 的 strokeWidth
private let MAP_DASH: [CGFloat] = [2, 8]  // domy-ignore: 虛線樣式，TS 的 lineDashPattern
private let MAP_W: CGFloat = 360  // domy-ignore: 還沒量到地圖多寬之前先用的，量到就換掉
/// 標記上的字最大放到這一級：再大就超出圓點，地圖也放不下
private let MAP_TYPE_CAP: DynamicTypeSize = .xxLarge
private let MAP_EM_CAP: CGFloat = 16  // domy-ignore: caption 在 xxLarge 的字級，算圓點和字牌多寬用

/// 號碼圓點：地圖上的標記和清單種類圖示左下那顆用同一個，號碼對得起來（改版研究第 7 項、R32）。
/// 清單上是淺灰底深字，橘色只留給要按的那顆。地圖上（onMap）維持產品色：
/// 地圖的底也是淺灰、米白，淺灰的點會看不到
struct NumDot: View {
    let label: String
    var onMap: Bool = false
    @Environment(\.dynamicTypeSize) private var typeSize

    init(_ label: String, onMap: Bool = false) {
        self.label = label
        self.onMap = onMap
    }

    var body: some View {
        // 輔助大字級的字會頂滿底色，上下留空、底跟著放寬。地圖上的字最大到 MAP_TYPE_CAP，不會進這一支
        let big: Bool = typeSize.isAccessibilitySize
        DomyText(label, .caption, tone: onMap ? .onAccent : .primary, weight: .bold, lines: 1)
            .fixedSize()
            .padding(.horizontal, T.Space.s1 + T.Space.s1 / 2)
            .padding(.vertical, big ? T.Space.s1 : 0)
            .frame(minWidth: big ? T.Space.s8 : T.Space.s6, minHeight: T.Space.s6)
            .background(onMap ? C.accent : C.surfaceMuted, in: Capsule())
            .overlay(Capsule().strokeBorder(C.surface, lineWidth: T.Size.hairline * 2))
            .accessibilityHidden(true)
    }
}

/// 住的地方：黑色圓底房子，旁邊寫「住的地方」。另一邊放一塊一樣寬的透明字，圓的正中間才會對在那個點上。
/// 右邊擠就寫左邊，兩邊都擠就只留房子（VoiceOver 念的是標記的 title，字收掉了照樣念）
private struct HomeDot: View {
    let side: MapTagSide
    let text: String

    var body: some View {
        HStack(spacing: T.Space.s1) {
            if side != .hidden {
                tag.opacity(side == .left ? 1 : 0)
            }
            Image(systemName: "house.fill")
                .font(T.TypeScale.caption.font)
                .foregroundStyle(C.surface)
                .frame(width: T.Space.s6, height: T.Space.s6)
                .background(C.textPrimary, in: Circle())
                .overlay(Circle().strokeBorder(C.surface, lineWidth: T.Size.hairline * 2))
            if side != .hidden {
                tag.opacity(side == .right ? 1 : 0)
            }
        }
        .accessibilityHidden(true)
    }

    private var tag: some View {
        DomyText(text, .caption, weight: .semibold, lines: 1)
            .fixedSize()
            .padding(.horizontal, T.Space.s1 + T.Space.s1 / 2)
            .padding(.vertical, T.Space.s1 / 2)
            .background(C.surface, in: Capsule())
    }
}

/// 地圖上畫的一顆：住的地方，或一站、太近併在一起的幾站
private struct MapDot: Identifiable {
    let id: String
    let title: String
    let label: String
    let lat: Double
    let lng: Double
    let home: Bool
    /// 從原本的位置往右、往下挪幾點。只有疊到房子的站才挪
    var dx: CGFloat = 0
    var dy: CGFloat = 0
    /// 「住的地方」寫在房子哪一邊。只有住的地方用
    var side: MapTagSide = .hidden
    /// 房子旁邊那塊寫什麼
    var tag: String = ""
}

/// 住的地方自己一顆，其他站照號碼、會疊到的併起來，疊到房子的錯開。em 是標記上的字多大
private func mapDots(_ points: [MapPoint], _ fit: MapFit?, em: CGFloat) -> [MapDot] {
    guard let fit else { return [] }
    var out: [MapDot] = []
    var stops: [MapDotIn] = []
    var homes: [MapDotIn] = []
    var titles: [String: String] = [:]
    var tags: [String: String] = [:]
    for (i, p) in points.enumerated() {
        titles[p.key] = p.title
        if p.home == true {
            homes.append(MapDotIn(key: p.key, num: 0, lat: p.lat, lng: p.lng))
            tags[p.key] = p.tag
        } else {
            stops.append(MapDotIn(key: p.key, num: p.num ?? i, lat: p.lat, lng: p.lng))
        }
    }
    let scene: MapScene = mapScene(stops, home: homes.first, fit, em: Double(em))
    // 換住處那天有兩間：號碼只避開第一間，第二間自己算字要寫哪一邊
    for (i, home) in homes.enumerated() {
        let side: MapTagSide = i == 0 ? scene.tag : mapScene(stops, home: home, fit, em: Double(em)).tag
        out.append(
            MapDot(
                id: home.key, title: titles[home.key] ?? "", label: "", lat: home.lat, lng: home.lng, home: true,
                side: side, tag: tags[home.key] ?? ""))
    }
    for d in scene.dots {
        let g: MapDotGroup = d.group
        let names: [String] = g.keys.map { (k: String) -> String in titles[k] ?? "" }
        out.append(
            MapDot(
                id: g.keys.joined(separator: ","), title: "\(g.label). \(names.joined(separator: "、"))",
                label: g.label, lat: g.lat, lng: g.lng, home: false, dx: CGFloat(d.dx), dy: CGFloat(d.dy)))
    }
    return out
}

/// 包住所有點、四邊留一點空的範圍，跟地圖同一個寬高比。topInset 是上面被蓋住的高度。沒有點就回 nil
private func dayMapFit(_ points: [MapPoint], _ compact: Bool, _ size: CGSize, _ topInset: CGFloat) -> MapFit? {
    let pts: [MapDotIn] = points.map { (p: MapPoint) -> MapDotIn in
        MapDotIn(key: p.key, num: p.num ?? 0, lat: p.lat, lng: p.lng)
    }
    return mapFit(
        pts, width: Double(size.width), height: Double(size.height),
        padLat: compact ? MAP_PAD_COMPACT : MAP_PAD, padLng: MAP_PAD, minSpan: MAP_MIN_SPAN, top: Double(topInset))
}

/// 一個點都沒有的時候對準 city 市中心；不知道城市在哪就交給系統
private func dayMapCamera(_ fit: MapFit?, _ city: CityInfo?) -> MapCameraPosition {
    guard let fit else {
        guard let city, city.isLocated else { return MapCameraPosition.automatic }
        return MapCameraPosition.region(
            MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: city.lat, longitude: city.lng),
                span: MKCoordinateSpan(latitudeDelta: MAP_CITY_SPAN, longitudeDelta: MAP_CITY_SPAN)))
    }
    return MapCameraPosition.region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: fit.centerLat, longitude: fit.centerLng),
            span: MKCoordinateSpan(latitudeDelta: fit.spanLat, longitudeDelta: fit.spanLng)))
}

/// 問定位的允許、拿一次現在的位置。只在使用者按了「我在哪」之後才動
@MainActor
@Observable
final class MapLocator: NSObject, CLLocationManagerDelegate {
    /// 拿到允許了：地圖上顯示藍點（TS 的 me）
    var me: Bool = false
    /// 沒有拿到允許：顯示怎麼打開的說明
    var denied: Bool = false
    /// 最近一次拿到的位置
    var lat: Double? = nil
    var lng: Double? = nil
    /// 每拿到一次位置加一，畫面看它變了就把鏡頭移過去
    var tick: Int = 0

    @ObservationIgnored private let manager: CLLocationManager = CLLocationManager()
    /// 使用者按過「我在哪」了嗎。系統在一開始也會通知一次權限狀態，那一次不能當成使用者的回答
    @ObservationIgnored private var asked: Bool = false

    override init() {
        super.init()
        manager.delegate = self
    }

    func locate() {
        asked = true
        handle(manager.authorizationStatus)
    }

    private func handle(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            me = true
            manager.requestLocation()
        case .denied, .restricted:
            denied = true
        @unknown default:
            denied = true
        }
    }

    private func authChanged(_ status: CLAuthorizationStatus) {
        if !asked || status == .notDetermined { return }
        handle(status)
    }

    private func got(_ latitude: Double, _ longitude: Double) {
        lat = latitude
        lng = longitude
        tick += 1
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status: CLAuthorizationStatus = manager.authorizationStatus
        Task { @MainActor in
            self.authChanged(status)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        let latitude: Double = last.coordinate.latitude
        let longitude: Double = last.coordinate.longitude
        Task { @MainActor in
            self.got(latitude, longitude)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // 拿不到位置就留在原本的畫面，藍點出現時使用者自己看得到
    }
}

/// 地圖上的點：住的地方，再來是有座標的站。號碼照這天第幾站，沒座標的站跳過但號碼不重排。
/// 別的城市還不知道住哪，就沒有住的地方那一點。換住處那天早上那間在最前面、晚上那間在最後面。這一天的路線（MapSheet）和這趟分頁最上面的地圖共用
func dayMapPoints(_ trip: Trip, _ st: Settings, _ stops: [Stop], day: Int) -> [MapPoint] {
    var out: [MapPoint] = []
    let moves: Bool = stayMoves(trip, day)
    if let h = homeSpotAt(st, trip, day, .start) {
        let name: String = homeNameAt(st, trip, day, .start)
        var p: MapPoint = MapPoint(
            key: "home", title: moves ? "早上出發，\(name)" : name, subtitle: h.kr, lat: h.lat, lng: h.lng, home: true)
        p.oneWay = moves
        if moves { p.tag = "早上出發" }
        out.append(p)
    }
    for (i, it) in stops.enumerated() {
        if let lat = it.lat, let lng = it.lng {
            out.append(MapPoint(key: it.id, title: it.n, subtitle: it.kr, lat: lat, lng: lng, num: i + 1))
        }
    }
    if moves, let h = homeSpotAt(st, trip, day, .end) {
        var p: MapPoint = MapPoint(
            key: "home-end", title: "今晚\(homeNameAt(st, trip, day, .end))", subtitle: h.kr, lat: h.lat, lng: h.lng,
            home: true)
        p.tag = "今晚住這"
        out.append(p)
    }
    return out
}

struct DayMap: View {
    let points: [MapPoint]
    let compact: Bool
    /// 地圖多高。nil 照 compact 用原本的高度
    let height: CGFloat?
    /// 下面那排「我在哪」「看整條路線」。這趟分頁最上面那張只給看、點了開路線，不放
    let controls: Bool
    /// 地圖上面有東西蓋著時，從地圖上緣算下來蓋住多高。點和房子都會排在它下面
    let topInset: CGFloat
    /// 一個點都沒有的時候對準哪個城市
    let city: CityInfo?
    @State private var position: MapCameraPosition
    @State private var locator: MapLocator = MapLocator()
    /// 地圖現在多寬
    @State private var width: CGFloat = MAP_W
    /// 標記上的字現在多大
    @ScaledMetric(relativeTo: .caption) private var em: CGFloat = T.TypeScale.caption.size

    init(
        points: [MapPoint], compact: Bool = false, height: CGFloat? = nil, controls: Bool = true,
        topInset: CGFloat = 0, city: CityInfo? = nil
    ) {
        self.points = points
        self.compact = compact
        self.height = height
        self.controls = controls
        self.topInset = topInset
        self.city = city
        let size: CGSize = CGSize(width: MAP_W, height: height ?? (compact ? MAP_H_COMPACT : MAP_H))
        self._position = State(initialValue: dayMapCamera(dayMapFit(points, compact, size, topInset), city))
    }

    private var mapHeight: CGFloat {
        return height ?? (compact ? MAP_H_COMPACT : MAP_H)
    }

    /// 這張地圖框住哪一塊
    private var frameFit: MapFit? {
        return dayMapFit(points, compact, CGSize(width: width, height: mapHeight), topInset)
    }

    /// 路線的線：照點的順序連起來。第一個點是住的地方、晚上也回那裡時，最後再連回去（出發、回去）
    private var coords: [CLLocationCoordinate2D] {
        var out: [CLLocationCoordinate2D] = points.map { (p: MapPoint) -> CLLocationCoordinate2D in
            CLLocationCoordinate2D(latitude: p.lat, longitude: p.lng)
        }
        if let first = points.first, first.home == true, !first.oneWay, points.count > 1 {
            out.append(CLLocationCoordinate2D(latitude: first.lat, longitude: first.lng))
        }
        return out
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            map
                .frame(height: mapHeight)
                // 寬度量到了（或轉向變了）：照真正的寬重新框，不用動畫
                .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.width } action: { (w: CGFloat) in
                    if w <= 0 || w == width { return }
                    width = w
                    position = dayMapCamera(
                        dayMapFit(points, compact, CGSize(width: w, height: mapHeight), topInset), city)
                }
                .clipShape(RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
            if controls {
                HStack(spacing: T.Space.s2) {
                    DomyButton("我在哪", variant: .secondary, size: .compact) { locator.locate() }
                        .accessibilityIdentifier("map-locate")
                    DomyButton("看整條路線", variant: .secondary, size: .compact) { fit() }
                        .accessibilityIdentifier("map-fit")
                }
            }
            if controls && locator.denied {
                DomyText("沒有拿到定位的允許。到 iPhone 的「設定 → 黑桃旅行 → 位置」打開，就能在地圖上看到自己。", .footnote, tone: .secondary)
            }
        }
        .onChange(of: locator.tick) { _, _ in goToMe() }
        // 點換了（這趟分頁最上面那張跟著看的那一天換）：鏡頭移過去框住新的點，不用整張地圖重建
        .onChange(of: pointKey) { (_: String, _: String) in fit() }
    }

    /// 這些點的代號串起來，點換了才知道要重新框
    /// 住的地方代號都一樣，換了一趟、換了住處位置會變，所以帶座標；一個點都沒有時看是哪個城市
    private var pointKey: String {
        if points.isEmpty { return city?.key ?? "" }
        return points.map { (p: MapPoint) -> String in p.home == true ? "\(p.key)@\(p.lat),\(p.lng)" : p.key }
            .joined(separator: ",")
    }

    private var map: some View {
        let line: [CLLocationCoordinate2D] = coords
        let showMe: Bool = locator.me
        let modes: MapInteractionModes = compact ? [] : .all
        let dots: [MapDot] = mapDots(points, frameFit, em: min(em, MAP_EM_CAP))
        // 號碼圓點自己畫（不用系統圖釘），點下面的名字收起來；地圖上的店家、景點圖示也收起來，只留這天的站
        return Map(position: $position, interactionModes: modes) {
            MapPolyline(coordinates: line)
                .stroke(C.accent, style: StrokeStyle(lineWidth: MAP_LINE, lineCap: .round, dash: MAP_DASH))
            ForEach(dots) { (d: MapDot) in
                Annotation(d.title, coordinate: CLLocationCoordinate2D(latitude: d.lat, longitude: d.lng)) {
                    dotView(d)
                        .dynamicTypeSize(...MAP_TYPE_CAP)
                }
                .annotationTitles(.hidden)
            }
            if showMe {
                UserAnnotation()
            }
        }
        .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
        .accessibilityIdentifier("day-map")
    }

    @ViewBuilder
    private func dotView(_ d: MapDot) -> some View {
        if d.home {
            HomeDot(side: d.side, text: d.tag)
        } else {
            // 往哪邊挪，就在另一邊墊兩倍寬的空白：標記的正中間還在原本的位置，圓點看起來挪開了
            NumDot(d.label, onMap: true)
                .padding(.leading, max(0, d.dx * 2))
                .padding(.trailing, max(0, -d.dx * 2))
                .padding(.top, max(0, d.dy * 2))
                .padding(.bottom, max(0, -d.dy * 2))
        }
    }

    /// 看整條路線：鏡頭調到包住所有點
    @MainActor
    private func fit() {
        let next: MapCameraPosition = dayMapCamera(frameFit, city)
        withAnimation(Motion.transition) {
            position = next
        }
    }

    /// 我在哪：拿到位置後把鏡頭移過去
    @MainActor
    private func goToMe() {
        guard let lat = locator.lat, let lng = locator.lng else { return }
        let region: MKCoordinateRegion = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: lat, longitude: lng),
            span: MKCoordinateSpan(latitudeDelta: MAP_ME_SPAN, longitudeDelta: MAP_ME_SPAN))
        withAnimation(Motion.transition) {
            position = MapCameraPosition.region(region)
        }
    }
}
