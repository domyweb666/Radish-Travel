// 去過的地方（設計稿 QC-0013 C 組「去過 2」）：上面一張地圖卡，每個去過的城市一只小行李箱，去越多趟越大；
// 下面照國家、城市分，列出每一趟（左邊只寫趟名，右邊「11/1（日）・10 站」，不是今年的前面加年份），點了打開去過的那一趟。
// 2026-12-15 起去過的趟只列在這裡，我的旅行不再放一份。2026-12-11 多米：先照預想的做。
// 地圖用系統的 Apple 地圖，不另外放國界資料（「去過 3」整國上色要國界資料，之後再說）。
// 算「去過」的跟 RadishCore 的 worldOf 一樣：收起來的旅行，加上現在這趟已經去過的站。
import MapKit
import SwiftUI

private let WORLD_MAP_H: CGFloat = 220  // domy-ignore: 地圖卡的高度，照設計稿「去過 2」上面那張卡
private let WORLD_ONE_SPAN: Double = 12  // domy-ignore: 只去過一個城市時看多大一塊（經緯度），看得出在哪一國
/// 行李箱標記原本多高，連白邊
private let WORLD_CASE_H: CGFloat = 28  // domy-ignore: 地圖標記的高，只有這裡用
/// 三級的倍率（約 34、48、64 點高）。差距要拉開，單看一只也看得出不是最小的；最大的加上字還放得進地圖卡
private let WORLD_RADISH_SMALL: CGFloat = 1.2  // domy-ignore: 地圖標記的倍率，只有這裡用
private let WORLD_RADISH_MEDIUM: CGFloat = 1.7  // domy-ignore: 地圖標記的倍率，只有這裡用
private let WORLD_RADISH_LARGE: CGFloat = 2.3  // domy-ignore: 地圖標記的倍率，只有這裡用

/// 地圖上的一只：小行李箱，下面寫城市名。上面放一塊一樣高的透明字，箱子的正中間才會對在那個城市上
/// （跟 DayMap 住的地方同一個做法）。不寫趟數，趟數在下面的清單；VoiceOver 會念出來
private struct WorldRadishMark: View {
    let city: WorldCity

    private var scale: CGFloat {
        switch worldRadishSize(city.trips.count) {
        case .small: return WORLD_RADISH_SMALL
        case .medium: return WORLD_RADISH_MEDIUM
        case .large: return WORLD_RADISH_LARGE
        }
    }

    var body: some View {
        VStack(spacing: T.Space.s1) {
            tag.hidden()
            // 最小的那一級只留中間一顆星，兩顆小的會糊掉
            ClosedCase(height: WORLD_CASE_H * scale, small: scale == WORLD_RADISH_SMALL)
            tag
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(worldCityLine(city))
        .accessibilityIdentifier("world-radish-\(city.info.key)")
    }

    private var tag: some View {
        DomyText(city.info.name, .caption, weight: .semibold, lines: 1)
            .fixedSize()
            .padding(.horizontal, T.Space.s1 + T.Space.s1 / 2)
            .padding(.vertical, T.Space.s1 / 2)
            .background(C.surface, in: Capsule())
    }
}

struct WorldScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav

    private var list: [WorldCountry] { worldOf(store.s) }

    private var cities: [WorldCity] {
        list.flatMap { (c: WorldCountry) -> [WorldCity] in c.cities }
    }

    /// 知道在哪的才放得上地圖
    private var spots: [WorldCity] {
        cities.filter { (c: WorldCity) -> Bool in c.info.isLocated }
    }

    var body: some View {
        Screen("去過的地方") {
            if list.isEmpty {
                DomyEmptyState(
                    icon: IconPaths.tabTrips, title: "還沒有去過的地方",
                    message: "旅途中每去過一站，按「去過了，收起來」，去過的城市就會出現在這裡。")
            } else {
                DomyText(sentenceGlued(worldLine(list)), .subheadline, tone: .secondary)
                    .accessibilityLabel(worldLine(list))
                    .padding(.top, -T.Space.s4)
                    .accessibilityIdentifier("world-line")
                if !spots.isEmpty {
                    VStack(alignment: .leading, spacing: T.Space.s3) {
                        mapCard
                        DomyText("行李箱越大，去過越多趟。", .footnote, tone: .secondary)
                            .accessibilityIdentifier("world-radish-note")
                    }
                }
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
        if let start = t.start, !start.isEmpty { bits.append(fmtDayYear(start, today: store.today)) }
        bits.append("\(t.stops) 站")
        return bits.joined(separator: "・")
    }

    /// 只去過一個城市就以它為中心看一大塊；好幾個就讓地圖自己框住全部
    private var camera: MapCameraPosition {
        if spots.count == 1, let c = spots.first {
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
            ForEach(spots, id: \.info.key) { (c: WorldCity) in
                // 城市名自己畫在行李箱下面，系統的名字收起來。系統那個名字給 VoiceOver 的句子，念到哪一層都一樣
                Annotation(
                    worldCityLine(c),
                    coordinate: CLLocationCoordinate2D(latitude: c.info.lat, longitude: c.info.lng)
                ) {
                    WorldRadishMark(city: c)
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
        .frame(height: WORLD_MAP_H)
        .clipShape(shape)
        // 地圖當一個容器：念得到整句，也走得進去念每一只行李箱
        .accessibilityElement(children: .contain)
        .accessibilityLabel(worldLine(list))
        .accessibilityIdentifier("world-map")
    }
}
