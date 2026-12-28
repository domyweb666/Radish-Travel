// 給司機看（S09，線框 .uiux/03-線框/線框/A11-Driver）：全螢幕，把韓文名稱放到最大，下面是韓文地址（有查到才有）和一句當地話的「請到這裡」。
// 從一站（StopScreen）和下一站卡（TripScreenParts.swift）用 .fullScreenCover 開。沒有韓文名稱的站不會出現入口。
// 原本是 mobile/src/sheets/StopSheet.tsx 的 show 那一面。
import SwiftUI

struct DriverView: View {
    @Environment(\.dismiss) private var dismiss
    /// 韓文名稱跟著系統字級變大，最大字級時名字長的會換行或縮小，不會被切掉
    @ScaledMetric(relativeTo: .largeTitle) private var krSize: CGFloat = 96  // domy-ignore: 線框 A11 的大字，只有這一頁用
    private let name: String
    private let kr: String
    /// 韓文地址，有查到才有
    private let addr: String?

    /// 這趟的城市。看得出是當地文字才標「當地」；下面請司機去的那句照國家換（driverAsk）
    private let city: CityInfo
    /// 平常的我選了坐輪椅：多一句問車子放不放得下（driverWheelchair）
    private let wheelchair: Bool

    init(
        name: String, kr: String, addr: String? = nil,
        city: CityInfo = SEOUL_CITY,  // city-ok: 沒給城市的只有首爾資料包的地點（StopPreview）
        wheelchair: Bool = false
    ) {
        self.name = name
        self.kr = kr
        self.addr = addr
        self.city = city
        self.wheelchair = wheelchair
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                DomyIconButton(title: "關閉", label: "關閉", neutral: true) {
                    dismiss()
                }
                .accessibilityIdentifier("driver-close")
                Spacer(minLength: 0)
            }
            .padding(.horizontal, T.Space.s3)
            Spacer(minLength: T.Space.s4)
            fitted
            Spacer(minLength: T.Space.s4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(C.canvas.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("driver-view")
    }

    /// 字多、大字級放不下就改成可以捲。先分到空間，不跟上下的留白平分
    private var fitted: some View {
        ViewThatFits(in: .vertical) {
            words
            ScrollView {
                words
            }
        }
        .layoutPriority(1)
    }

    /// 名稱看不出是當地文字（多半只有英文），又沒有地址：司機可能看不懂，給他看地圖
    private var needsMap: Bool {
        return addr == nil && !localText(kr, city)
    }

    /// 地圖上找哪裡：名稱加城市，才不會找到別國同名的
    private var mapQuery: String {
        let place: String = kr.isEmpty ? name : kr
        return city.name.isEmpty ? place : "\(place) \(city.name)"
    }

    /// 坐輪椅那一句。跟「請到這裡」同一套寫法：當地話，韓、日以外的多一行英文，最後中文意思；看得懂中文的地方只有一句
    private var chair: some View {
        let line: String = driverWheelchair(city)
        let chinese: Bool = driverAsk(city) == nil
        return VStack(spacing: T.Space.s2) {
            DomyText(line, .title2, align: .center)
                .accessibilityIdentifier("driver-wheelchair")
            if !chinese {
                if line != DRIVER_WHEELCHAIR_EN && !["KR", "JP"].contains((city.cc ?? "").uppercased()) {
                    DomyText(DRIVER_WHEELCHAIR_EN, .title3, align: .center)
                }
                DomyText("（我坐輪椅，車子放得下嗎）", .body, tone: .secondary, align: .center)
            }
        }
    }

    private var words: some View {
        VStack(spacing: T.Space.s3) {
            // 上車前就要問，字開到最大時排在下面會跑出第一屏
            if wheelchair {
                chair
                    .padding(.bottom, T.Space.s5)
            }
            // 跟大字一樣就不再寫一次
            if otherName(kr, than: name) != nil {
                DomyText(name, .subheadline, tone: .secondary, align: .center)
            }
            Text(kr)
                .font(.system(size: krSize, weight: .bold))  // domy-ignore: 給司機看的大字，T.TypeScale 最大是 34
                .foregroundStyle(C.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.3)  // domy-ignore: 名字長的站（例：동대문디자인플라자）縮到放得下
                .accessibilityLabel("\(localNameWord(kr, city))：\(kr)")
            if let addr {
                DomyText(addr, .title1, align: .center)
                    .accessibilityLabel("\(localAddrWord(addr, city))：\(addr)")
                    .accessibilityIdentifier("driver-addr")
            }
            VStack(spacing: T.Space.s2) {
                if let ask = driverAsk(city) {
                    DomyText(ask, .largeTitle, align: .center)
                        .accessibilityIdentifier("driver-ask")
                    // 韓、日以外的那一句沒有當地人核對過，英文一起寫
                    if ask != DRIVER_ASK_EN && !["KR", "JP"].contains((city.cc ?? "").uppercased()) {
                        DomyText(DRIVER_ASK_EN, .title3, align: .center)
                    }
                    DomyText("（請到這裡）", .body, tone: .secondary, align: .center)
                } else {
                    DomyText("請到這裡", .body, tone: .secondary, align: .center)
                }
            }
            .padding(.top, T.Space.s6)
            if needsMap {
                VStack(spacing: T.Space.s2) {
                    DomyButton("在地圖上打開", variant: .secondary, size: .compact) {
                        openApple(mapQuery)
                    }
                    .accessibilityIdentifier("driver-map")
                    DomyText("只查到這個名稱，沒有當地文字和地址。司機看不懂的話，給他看地圖。", .footnote, tone: .secondary, align: .center)
                }
                .padding(.top, T.Space.s5)
            }
        }
        .padding(.horizontal, T.Size.screenMargin)
        .frame(maxWidth: .infinity)
    }
}
