// 抵達那天，今日最上面的一張小卡：出發前打了勾、今天用得到的（入境卡、網卡、韓元、交通卡）。
// 2026-12-21，.uiux/09-出發前任務線-2026-12-21/規格.md。列哪幾樣、什麼時候收掉在 RadishCore/JourneyPrep.swift 的 arrivalReady。
// 只是看的，不能按。圖示跟行李箱同一組。標題寫「你打勾的」：app 沒有查證過。
import SwiftUI

struct TodayReadyCard: View {
    let items: [ReadyItem]
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize

    var body: some View {
        Card {
            DomyText("你打勾的，今天用得到", .headline)
                .accessibilityAddTraits(.isHeader)
            if typeSize.isAccessibilitySize {
                brief
            } else {
                VStack(alignment: .leading, spacing: T.Space.s2) {
                    ForEach(items, id: \.id) { (x: ReadyItem) in
                        row(x)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("today-ready")
    }

    /// 字放到輔助大小時只列名稱，接成一段。一樣一列會把下一站卡和「去過了，拔起來」擠出第一屏（2026-12-22 多米選的）。
    /// 用在哪裡不顯示，旁白照念
    private var brief: some View {
        let names: [String] = items.map { (x: ReadyItem) -> String in x.name }
        let spoken: [String] = items.map { (x: ReadyItem) -> String in "\(x.name)，\(x.use)" }
        return DomyText(names.map { (n: String) -> String in nameGlued(n) }.joined(separator: "、"), .subheadline)
            .fillLeading()
            .accessibilityLabel(spoken.joined(separator: "。"))
            .accessibilityIdentifier("today-ready-brief")
    }

    /// 名稱和用在哪裡寫成一段字，字放大時自己換行，不會擠成兩欄
    private func row(_ x: ReadyItem) -> some View {
        return HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
            Image(systemName: suitcaseSymbol(x.kind))
                .font(T.TypeScale.subheadline.font)
                .foregroundStyle(C.strong)
                .frame(minWidth: T.Space.s6)
            DomyText("\(nameGlued(x.name))・\(x.use)", .subheadline)
                .fillLeading()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(x.name)，\(x.use)")
        .accessibilityIdentifier("today-ready-\(x.id)")
    }
}
