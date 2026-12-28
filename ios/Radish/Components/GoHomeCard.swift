// 回住的地方：給司機看、找路（2026-12-29，客群模擬卡點 6、15）。
// GoHomeCard 今日和這趟共用：今天的站都去完、或到了晚上攤開；其他時候收成一列，點了展開。
// LandingCard 只在第 1 天第一站之前：從機場或車站怎麼到住的地方。講什麼在 RadishCore/Hints.swift 的 landingHint。
// 當天住哪一間在 RadishCore/HomeEnds.swift 的 homePlace，換過住處的照那一晚。
import SwiftUI

/// 住的地方那兩顆：給司機看在左、找路在右，跟下一站卡同一個順序
private struct HomeButtons: View {
    let place: ShareStay

    @Environment(AppStore.self) private var store
    @State private var driver: Bool = false

    /// 找路那一顆吃的是一站，這裡借一個沒有存進行程的
    private var spot: Stop {
        return Stop(id: "home", n: place.name, kr: place.kr, s: .S, c: .sight, lat: place.lat, lng: place.lng)
    }

    /// 查到的當地文字多半是地址（有門牌號碼）。是地址就放在名字下面，不是就當成當地名稱放大字
    private var isAddress: Bool {
        return place.kr.contains { (ch: Character) -> Bool in ch.isNumber }
    }

    var body: some View {
        let pack: Bool = store.s.trip?.hasPack ?? false  // city-ok: 找路都有，只差開 Naver 還是 Apple 地圖
        PairLayout(spacing: T.Space.s2) {
            DomyButton("給司機看", variant: .secondary, size: .compact, fullWidth: true) {
                driver = true
            }
            .accessibilityIdentifier("home-driver")
            FindRouteButton(it: spot, pack: pack, naverId: "home-route", appleId: "home-route")
        }
        .fullScreenCover(isPresented: $driver) {
            DriverView(
                name: place.name, kr: place.kr.isEmpty || isAddress ? place.name : place.kr,
                addr: isAddress ? place.kr : nil, city: store.s.trip?.cityNow ?? NO_CITY,
                wheelchair: store.s.settings.body.contains(.wheelchair))
        }
    }
}

struct GoHomeCard: View {
    let place: ShareStay
    /// 一直攤開。不然收成一列，點了才展開
    let open: Bool

    @State private var shown: Bool = false

    var body: some View {
        if open {
            Card {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText("回住的地方", .headline)
                        .accessibilityAddTraits(.isHeader)
                    if place.name != "住的地方" {
                        DomyText(nameGlued(place.name), .subheadline, tone: .secondary)
                            .accessibilityLabel(place.name)
                    }
                }
                .fillLeading()
                HomeButtons(place: place)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("go-home")
        } else {
            VStack(alignment: .leading, spacing: 0) {
                row
                if shown {
                    HomeButtons(place: place)
                        .padding(.bottom, T.Space.s3)
                }
            }
            .padding(.horizontal, T.Space.s4)
            .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
        }
    }

    private var row: some View {
        Button {
            withAnimation(Motion.expand) {
                shown.toggle()
            }
        } label: {
            HStack(spacing: T.Space.s3) {
                DomyText("回住的地方", .subheadline)
                    .fillLeading()
                Image(systemName: shown ? "chevron.up" : "chevron.down")
                    .font(T.TypeScale.footnote.font.weight(.semibold))
                    .foregroundStyle(C.chevron)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.touch)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityHint(shown ? "收起來" : "展開看給司機看和找路")
        .accessibilityIdentifier("go-home-row")
    }
}

/// 今晚住哪還沒填：回住的地方那個位置放這一列，點了去填。more 是這趟別的晚上填過了
struct StayFillRow: View {
    let more: Bool

    @Environment(Sheets.self) private var sheets

    private var text: String {
        return more ? "今晚住哪還沒填，填了晚上回去可以給司機看" : "填住的地方，晚上回去可以給司機看"
    }

    var body: some View {
        Button {
            sheets.open(.settings(part: .stay))
        } label: {
            HStack(spacing: T.Space.s3) {
                DomyText(sentenceGlued(text), .subheadline)
                    .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .padding(.horizontal, T.Space.s4)
            .frame(minHeight: T.Size.touch)
            .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(text)
        .accessibilityIdentifier("today-stay-fill")
    }
}

struct LandingCard: View {
    let trip: Trip
    let hint: LandingHint
    /// 看全部的幾條
    let onMore: () -> Void

    var body: some View {
        Card(tone: .tint) {
            DomyText(sentenceGlued("從機場或車站到住的地方"), .headline)
                .accessibilityLabel("從機場或車站到住的地方")
                .accessibilityAddTraits(.isHeader)
            ForEach(hint.tops, id: \.self) { (x: String) in
                DomyText(sentenceGlued(x), .subheadline)
                    .fillLeading()
                    .accessibilityLabel(x)
            }
            if !hint.lines.isEmpty {
                DomyButton("深夜怎麼搭", variant: .secondary, size: .compact, action: onMore)
                    .accessibilityIdentifier("landing-more")
            }
            if let place = homePlace(trip, 1, .end) {
                HomeButtons(place: place)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("today-landing")
    }
}
