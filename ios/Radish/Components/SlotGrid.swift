// 天乘時段的小格子表（介面重新規劃片 12，畫面規格 CardPick 第 5 點）：一欄一天，三列是上午、下午、晚上。
// 只給人看，不能點。選牌時先畫出選中的那張會落在哪一格；移到別天那張半頁的格子（Sheets/MoveSheet.swift）
// 是一列一天、每格可以點，還要寫不開和建議，兩個用途不一樣，所以沒有共用。
// 超過一個禮拜的行程一欄放不下字，改成固定寬、左右捲，選中的那一格自己捲進來。
// 輔助使用的大字格子放不下，改成一行一站的清單。
import SwiftUI

/// 格子表裡的一站
struct SlotGridItem: Equatable {
    let cell: CardCell
    let name: String
    /// 正在選的這一張：底色和框跟已經留下來的不一樣
    let now: Bool
    /// 近郊的，那天下午也一起用掉
    let far: Bool
}

struct SlotGrid: View {
    /// 一屏放得下幾天，再多就左右捲
    private static let fits: Int = 7
    let terms: CardTerms
    let items: [SlotGridItem]
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .caption) private var cellHeight: CGFloat = T.Size.buttonCompact
    @ScaledMetric(relativeTo: .caption) private var headHeight: CGFloat = T.Space.s4

    private var days: [Int] {
        return Array(stride(from: 1, through: terms.days, by: 1))
    }

    /// 正在選的那一張在第幾天
    private var nowDay: Int? {
        return items.first { (x: SlotGridItem) -> Bool in x.now }?.cell.day
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                list
            } else {
                grid
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    /// 一站一行：「第 2 天上午，景福宮」
    private func line(_ x: SlotGridItem) -> String {
        let when: String = x.far ? "整個白天" : PART[need: x.cell.part]
        return "第 \(x.cell.day) 天\(when)，\(x.name)"
    }

    private var spoken: String {
        if items.isEmpty { return "還沒有留下來的" }
        let lines: [String] = items.map { (x: SlotGridItem) -> String in
            return line(x) + (x.now ? "，正在選" : "")
        }
        return lines.joined(separator: "。")
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            if items.isEmpty {
                DomyText("還沒有留下來的", .subheadline, tone: .secondary)
            }
            ForEach(items, id: \.cell) { (x: SlotGridItem) in
                DomyText(
                    line(x), .subheadline, tone: x.now ? .strong : .primary, weight: x.now ? .semibold : nil)
            }
        }
        .fillLeading()
    }

    private var grid: some View {
        HStack(alignment: .top, spacing: T.Space.s2) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                Color.clear
                    .frame(width: 0, height: headHeight)
                ForEach(PARTS, id: \.self) { (p: Part) in
                    DomyText(PART[need: p], .caption, tone: .secondary, lines: 1)
                        .frame(height: cellHeight)
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            if terms.days <= SlotGrid.fits {
                columns(width: nil)
            } else {
                wide
            }
        }
    }

    private var wide: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                columns(width: T.Size.field)
            }
            .scrollIndicators(.hidden)
            .onChange(of: nowDay, initial: true) { (_: Int?, day: Int?) in
                guard let day else { return }
                withAnimation(Motion.change) {
                    proxy.scrollTo(day, anchor: .center)
                }
            }
        }
    }

    private func columns(width: CGFloat?) -> some View {
        return HStack(alignment: .top, spacing: T.Space.s1) {
            ForEach(days, id: \.self) { (day: Int) in
                VStack(spacing: T.Space.s1) {
                    DomyText("\(day)", .caption, tone: .secondary, lines: 1, align: .center)
                        .frame(height: headHeight)
                    ForEach(PARTS, id: \.self) { (p: Part) in
                        cell(day, p)
                    }
                }
                .frame(width: width)
                .frame(maxWidth: width == nil ? CGFloat.infinity : nil)
                .id(day)
            }
        }
    }

    private func cell(_ day: Int, _ part: Part) -> some View {
        let open: Bool = tripParts(day, days: terms.days, arrive: terms.arrive, leave: terms.leave).contains(part)
        let hit: SlotGridItem? = items.first { (x: SlotGridItem) -> Bool in
            if x.cell.day != day { return false }
            return x.cell.part == part || (x.far && part == .pm)
        }
        let now: Bool = hit?.now == true
        let shape = RoundedRectangle(cornerRadius: T.Radius.sm, style: .continuous)
        return ZStack {
            shape.fill(now ? C.soft : C.surfaceMuted)
            if now {
                shape.strokeBorder(C.accent, lineWidth: T.Size.hairline * 2)
            }
            if let hit {
                DomyText(
                    hit.cell.part == part ? hit.name : "整天", .caption, tone: now ? .strong : .primary,
                    weight: .semibold, lines: 2, align: .center
                )
                .padding(.horizontal, T.Space.s1 / 2)
            } else if !open {
                DomyText("路上", .caption, tone: .secondary, lines: 1, align: .center)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: cellHeight)
    }
}
