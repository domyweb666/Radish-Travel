// iPhone 上的地圖：用系統內建的 Apple 地圖元件（MapKit 的 SwiftUI Map）。
// 對應 mobile/src/sheets/DayMap.tsx。定位只在按了「我在哪」之後才問，只問使用期間。
// compact 是這一天的路線（線框 A8）用的矮版：地圖只給看、手指拖不動，手指放在上面往下滑是捲半頁。
// 要移鏡頭按「我在哪」「看整條路線」，這兩顆是程式改鏡頭，不受拖不動影響。
// 標記是號碼圓點（跟清單同號，太近的併成「1–2」），住的地方是黑色圓底房子加「住的地方」；店家景點圖示收起來（改版研究 2026-11-28 第 7 項）。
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
private let MAP_H_COMPACT: CGFloat = 150  // domy-ignore: 這一天的路線半頁裡的地圖高度。線框 A8 畫 190，半頁下緣還要釘總分鐘和按鈕，縮矮才整張看得到
private let MAP_PAD: Double = 1.5  // domy-ignore: 看整條路線時四邊多留的比例（TS 是四邊各留 60 點）
private let MAP_PAD_COMPACT: Double = 2.6  // domy-ignore: 矮版上下要多留：標記的圓頭在點的上面、字在點的下面，左下角還有 Apple 地圖的字
private let MAP_MIN_SPAN: Double = 0.01  // domy-ignore: 只有一個點時至少看這麼大一塊（經緯度）
private let MAP_ME_SPAN: Double = 0.02  // domy-ignore: 移到「我在哪」時看多大一塊，TS 的 latitudeDelta
private let MAP_LINE: CGFloat = 3  // domy-ignore: 路線的線寬，TS 的 strokeWidth
private let MAP_DASH: [CGFloat] = [2, 8]  // domy-ignore: 虛線樣式，TS 的 lineDashPattern
/// 兩站的距離小於框住範圍的這個比例就併成一顆。圓點 24 點：地圖約 360 寬、136 到 150 高，換算成比例
private let MAP_MERGE_LAT: Double = 0.17  // domy-ignore: 圓點高 ÷ 地圖高
private let MAP_MERGE_LNG: Double = 0.07  // domy-ignore: 圓點寬 ÷ 地圖寬

/// 號碼圓點：地圖上的標記和清單種類圖示左下那顆用同一個，號碼對得起來（改版研究第 7 項、R32）
struct NumDot: View {
    let label: String

    init(_ label: String) {
        self.label = label
    }

    var body: some View {
        DomyText(label, .caption, tone: .onAccent, weight: .bold, lines: 1)
            .fixedSize()
            .padding(.horizontal, T.Space.s1 + T.Space.s1 / 2)
            .frame(minWidth: T.Space.s6, minHeight: T.Space.s6)
            .background(C.accent, in: Capsule())
            .overlay(Capsule().strokeBorder(C.surface, lineWidth: T.Size.hairline * 2))
            .accessibilityHidden(true)
    }
}

/// 住的地方：黑色圓底房子，右邊寫「住的地方」。左邊放一塊一樣寬的透明字，圓的正中間才會對在那個點上
private struct HomeDot: View {
    var body: some View {
        HStack(spacing: T.Space.s1) {
            tag.hidden()
            Image(systemName: "house.fill")
                .font(T.TypeScale.caption.font)
                .foregroundStyle(C.surface)
                .frame(width: T.Space.s6, height: T.Space.s6)
                .background(C.textPrimary, in: Circle())
                .overlay(Circle().strokeBorder(C.surface, lineWidth: T.Size.hairline * 2))
            tag
        }
        .accessibilityHidden(true)
    }

    private var tag: some View {
        DomyText("住的地方", .caption, weight: .semibold, lines: 1)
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
}

/// 住的地方自己一顆，其他站照號碼、太近的併起來。併的遠近照框住這些點的範圍換算
private func mapDots(_ points: [MapPoint], _ compact: Bool) -> [MapDot] {
    var out: [MapDot] = []
    var stops: [MapDotIn] = []
    var titles: [String: String] = [:]
    for (i, p) in points.enumerated() {
        if p.home == true {
            out.append(MapDot(id: p.key, title: p.title, label: "", lat: p.lat, lng: p.lng, home: true))
        } else {
            stops.append(MapDotIn(key: p.key, num: p.num ?? i, lat: p.lat, lng: p.lng))
            titles[p.key] = p.title
        }
    }
    let span: MKCoordinateSpan? = dayMapRegion(points, compact)?.span
    let latGap: Double = (span?.latitudeDelta ?? 0) * MAP_MERGE_LAT
    let lngGap: Double = (span?.longitudeDelta ?? 0) * MAP_MERGE_LNG
    for g in mapDotGroups(stops, latGap: latGap, lngGap: lngGap) {
        let names: [String] = g.keys.map { (k: String) -> String in titles[k] ?? "" }
        out.append(
            MapDot(
                id: g.keys.joined(separator: ","), title: "\(g.label). \(names.joined(separator: "、"))",
                label: g.label, lat: g.lat, lng: g.lng, home: false))
    }
    return out
}

/// 包住所有點、四邊留一點空的範圍。沒有點就回 nil
private func dayMapRegion(_ points: [MapPoint], _ compact: Bool) -> MKCoordinateRegion? {
    let lats: [Double] = points.map { (p: MapPoint) -> Double in p.lat }
    let lngs: [Double] = points.map { (p: MapPoint) -> Double in p.lng }
    guard let minLat = lats.min(), let maxLat = lats.max(), let minLng = lngs.min(), let maxLng = lngs.max() else {
        return nil
    }
    let center: CLLocationCoordinate2D = CLLocationCoordinate2D(
        latitude: (minLat + maxLat) / 2, longitude: (minLng + maxLng) / 2)
    let span: MKCoordinateSpan = MKCoordinateSpan(
        latitudeDelta: max((maxLat - minLat) * (compact ? MAP_PAD_COMPACT : MAP_PAD), MAP_MIN_SPAN),
        longitudeDelta: max((maxLng - minLng) * MAP_PAD, MAP_MIN_SPAN))
    return MKCoordinateRegion(center: center, span: span)
}

private func dayMapCamera(_ points: [MapPoint], _ compact: Bool) -> MapCameraPosition {
    if let region = dayMapRegion(points, compact) {
        return MapCameraPosition.region(region)
    }
    return MapCameraPosition.automatic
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
/// 這一天的路線（MapSheet）和這趟分頁最上面的地圖共用
func dayMapPoints(_ h: HotelPt, _ stops: [Stop]) -> [MapPoint] {
    var out: [MapPoint] = [
        MapPoint(key: "home", title: "住的地方（\(h.n)）", subtitle: h.kr, lat: h.lat, lng: h.lng, home: true)
    ]
    for (i, it) in stops.enumerated() {
        if let lat = it.lat, let lng = it.lng {
            out.append(MapPoint(key: it.id, title: it.n, subtitle: it.kr, lat: lat, lng: lng, num: i + 1))
        }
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
    @State private var position: MapCameraPosition
    @State private var locator: MapLocator = MapLocator()

    init(points: [MapPoint], compact: Bool = false, height: CGFloat? = nil, controls: Bool = true) {
        self.points = points
        self.compact = compact
        self.height = height
        self.controls = controls
        self._position = State(initialValue: dayMapCamera(points, compact))
    }

    /// 路線的線：照點的順序連起來。第一個點是住的地方時，最後再連回住的地方（出發、回去）
    private var coords: [CLLocationCoordinate2D] {
        var out: [CLLocationCoordinate2D] = points.map { (p: MapPoint) -> CLLocationCoordinate2D in
            CLLocationCoordinate2D(latitude: p.lat, longitude: p.lng)
        }
        if let first = points.first, first.home == true, points.count > 1 {
            out.append(CLLocationCoordinate2D(latitude: first.lat, longitude: first.lng))
        }
        return out
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            map
                .frame(height: height ?? (compact ? MAP_H_COMPACT : MAP_H))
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
                DomyText("沒有拿到定位的允許。到 iPhone 的「設定 → 蘿蔔旅行 → 位置」打開，就能在地圖上看到自己。", .footnote, tone: .secondary)
            }
        }
        .onChange(of: locator.tick) { _, _ in goToMe() }
        // 點換了（這趟分頁最上面那張跟著看的那一天換）：鏡頭移過去框住新的點，不用整張地圖重建
        .onChange(of: pointKey) { (_: String, _: String) in fit() }
    }

    /// 這些點的代號串起來，點換了才知道要重新框
    private var pointKey: String {
        return points.map { (p: MapPoint) -> String in p.key }.joined(separator: ",")
    }

    private var map: some View {
        let line: [CLLocationCoordinate2D] = coords
        let showMe: Bool = locator.me
        let modes: MapInteractionModes = compact ? [] : .all
        let dots: [MapDot] = mapDots(points, compact)
        // 號碼圓點自己畫（不用系統圖釘），點下面的名字收起來；地圖上的店家、景點圖示也收起來，只留這天的站
        return Map(position: $position, interactionModes: modes) {
            MapPolyline(coordinates: line)
                .stroke(C.accent, style: StrokeStyle(lineWidth: MAP_LINE, lineCap: .round, dash: MAP_DASH))
            ForEach(dots) { (d: MapDot) in
                Annotation(d.title, coordinate: CLLocationCoordinate2D(latitude: d.lat, longitude: d.lng)) {
                    dotView(d)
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
            HomeDot()
        } else {
            NumDot(d.label)
        }
    }

    /// 看整條路線：鏡頭調到包住所有點
    @MainActor
    private func fit() {
        let next: MapCameraPosition = dayMapCamera(points, compact)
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
