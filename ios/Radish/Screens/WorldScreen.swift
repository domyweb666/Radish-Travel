// 去過的地方（設計稿 QC-0013 C 組「去過 2」）：上面一張地圖卡，每個去過的城市一個點；
// 下面照國家、城市分，列出每一趟（左邊只寫趟名，右邊「11/1（日）・10 站」），點了打開去過的那一趟。
// 2026-12-15 起去過的趟只列在這裡，我的旅行不再放一份。2026-12-11 多米：先照預想的做。
// 地圖用系統的 Apple 地圖，不另外放國界資料（「去過 3」整國上色要國界資料，之後再說）。
// 算「去過」的跟 RadishCore 的 worldOf 一樣：收起來的旅行，加上現在這趟已經拔起來的站。
import MapKit
import SwiftUI

private let WORLD_MAP_H: CGFloat = 220  // domy-ignore: 地圖卡的高度，照設計稿「去過 2」上面那張卡
private let WORLD_ONE_SPAN: Double = 12  // domy-ignore: 只去過一個城市時看多大一塊（經緯度），看得出在哪一國

struct WorldScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav

    private var list: [WorldCountry] { worldOf(store.s) }

    private var cities: [WorldCity] {
        list.flatMap { (c: WorldCountry) -> [WorldCity] in c.cities }
    }

    var body: some View {
        Screen("去過的地方") {
            if list.isEmpty {
                DomyEmptyState(
                    icon: IconPaths.tabTrips, title: "還沒有去過的地方",
                    message: "旅途中每去過一站，按「去過了，拔起來」，去過的城市就會出現在這裡。")
            } else {
                DomyText(worldLine(list), .subheadline, tone: .secondary)
                    .padding(.top, -T.Space.s4)
                    .accessibilityIdentifier("world-line")
                mapCard
                ForEach(list, id: \.name) { (country: WorldCountry) in
                    // 這個國家只去過一個城市，前面就不加「首爾・」
                    let one: Bool = country.cities.count == 1
                    DomySection(country.name) {
                        ForEach(country.cities, id: \.info.key) { (city: WorldCity) in
                            ForEach(city.trips, id: \.self) { (t: WorldTrip) in
                                SettingsRow(one ? t.title : "\(city.info.name)・\(t.title)", value: tripValue(t)) {
                                    nav.push(.visited(t.basketId.map { AlbumSource.basket(id: $0) } ?? .current))
                                }
                                .accessibilityIdentifier("world-trip-\(t.basketId ?? "current")")
                            }
                        }
                    }
                }
            }
        }
    }

    private func tripValue(_ t: WorldTrip) -> String {
        var bits: [String] = []
        if let start = t.start, !start.isEmpty { bits.append(fmtDay(start)) }
        bits.append("\(t.stops) 站")
        return bits.joined(separator: "・")
    }

    /// 只去過一個城市就以它為中心看一大塊；好幾個就讓地圖自己框住全部
    private var camera: MapCameraPosition {
        if cities.count == 1, let c = cities.first {
            return .region(
                MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: c.info.lat, longitude: c.info.lng),
                    span: MKCoordinateSpan(latitudeDelta: WORLD_ONE_SPAN, longitudeDelta: WORLD_ONE_SPAN)))
        }
        return .automatic
    }

    private var mapCard: some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous)
        return Map(initialPosition: camera) {
            ForEach(cities, id: \.info.key) { (c: WorldCity) in
                Marker(c.info.name, coordinate: CLLocationCoordinate2D(latitude: c.info.lat, longitude: c.info.lng))
                    .tint(C.accent)
            }
        }
        .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
        .frame(height: WORLD_MAP_H)
        .clipShape(shape)
        .accessibilityLabel(worldLine(list))
        .accessibilityIdentifier("world-map")
    }
}
