// 檢查這趟上面那個打開的行李箱（2026-12-20 手感修正第 2 項、第 4 項第三點）：做好的事一件一件放進去。
// 只有出發前出現（PrepBefore 決定）。只是看的，不能按；打勾、標訂好還是在下面的清單。
// 箱子裡有什麼、做完了沒，由 RadishCore/Suitcase.swift 算，這裡只管畫。
// 檔名不叫 Suitcase.swift：RadishCore 的原始檔直接編進 app，同一個模組裡兩個檔同名會編不過。
//
// 箱子在清單上面，長高了會把下面正在打勾的那一列往下推，所以高度固定：
// 裡面先用看不見的格子撐滿，東西放進去、拿出來、剛好做完，高度都一樣。
import SwiftUI

struct SuitcaseCard: View {
    let box: Suitcase
    /// 上面還有一條要再查一次的（休館、班次）。有的話全部做完也不寫可以出發了
    let recheck: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    /// 剛放進去的那一樣（SuitcaseItem.id）。排在後面畫不到時，讓它換到最後一格
    @State private var latest: String? = nil
    /// 彈過幾次。變了就彈一下
    @State private var bounce: Int = 0
    /// 箱子在不在畫面上。在下面打勾時常常捲到看不見，那時不用演
    @State private var visible: Bool = true
    /// 上一次箱子裡有幾件。比它少就是拿出來，不演動畫
    @State private var before: Int

    init(_ box: Suitcase, recheck: Bool) {
        self.box = box
        self.recheck = recheck
        _before = State(initialValue: box.items.count)
    }

    /// 輔助字級：一列只放一樣，也不畫蘿蔔人
    private var big: Bool {
        return typeSize.isAccessibilitySize
    }

    /// 箱子裡畫得下幾樣
    private var limit: Int {
        return big ? 2 : 6
    }

    private var shown: [SuitcaseItem] {
        return suitcaseShown(box.items, limit, latest: latest)
    }

    private var ids: [String] {
        return box.items.map { (x: SuitcaseItem) -> String in x.id }
    }

    /// 蘿蔔人揮手的兩種時候：清單上的都做完了，或要先訂的都標訂好了
    private var happy: Bool {
        return box.allDone || box.booksDone
    }

    private var title: String {
        if box.allDone { return recheck ? "清單上的都做完了" : "可以出發了" }
        if box.booksDone { return "要先訂的都訂好了" }
        return "行李箱"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(title, .title3)
                .padding(.leading, T.Space.s1)
                // 右邊那一塊是蘿蔔人的頭，字不要伸過去
                .padding(.trailing, happy && !big ? BUDDY_SIZE.card : 0)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("suitcase-title")
            suitcase
                .phaseAnimator([false, true], trigger: bounce) { content, down in
                    content.scaleEffect(down ? T.Motion.pressScale : 1, anchor: .bottom)
                } animation: { (down: Bool) -> Animation? in
                    down ? Motion.press : Motion.settle
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(suitcaseSpoken(box))
                .accessibilityIdentifier("suitcase-count")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("suitcase")
        .onScrollVisibilityChange(threshold: 0.3) { (now: Bool) in
            visible = now
        }
        .onChange(of: ids) { (old: [String], now: [String]) in
            changed(old, now)
        }
    }

    /// 多了東西才彈；拿出來不彈。震動沿用打勾原本的，這裡不加
    private func changed(_ old: [String], _ now: [String]) {
        before = now.count
        let added: [String] = now.filter { (id: String) -> Bool in !old.contains(id) }
        guard let last = added.last else { return }
        withAnimation(reduceMotion ? nil : Motion.change) {
            latest = last
        }
        if visible && !reduceMotion {
            bounce += 1
        }
    }

    /* ---------- 箱子：提把、掀開的蓋子、箱身 ---------- */

    private var suitcase: some View {
        VStack(spacing: 0) {
            handle
            lid
            shell
        }
    }

    private var handle: some View {
        UnevenRoundedRectangle(topLeadingRadius: T.Radius.sm, topTrailingRadius: T.Radius.sm, style: .continuous)
            .strokeBorder(C.strong, lineWidth: T.Space.s1)
            .frame(width: T.Size.emptyIcon, height: T.Space.s3)
    }

    /// 蓋子往後掀，只看得到一截內裡。比箱身窄一點，看起來在後面
    private var lid: some View {
        UnevenRoundedRectangle(topLeadingRadius: T.Radius.lg, topTrailingRadius: T.Radius.lg, style: .continuous)
            .fill(C.accent)
            .overlay {
                UnevenRoundedRectangle(
                    topLeadingRadius: T.Radius.sm, topTrailingRadius: T.Radius.sm, style: .continuous
                )
                .fill(C.tint)
                .padding([.top, .horizontal], T.Space.s2)
            }
            .frame(height: T.Space.s8)
            .overlay(alignment: .bottomTrailing) { buddy }
            .padding(.horizontal, T.Space.s3)
    }

    /// 站在箱身後面，頭在標題右邊，不多佔一行。捲出畫面就不畫，不用一直重畫看不到的動作
    @ViewBuilder private var buddy: some View {
        if happy && !big && visible {
            RadishBuddy(action: .wave, size: BUDDY_SIZE.card)
                .padding(.trailing, T.Space.s5)
        }
    }

    private var shell: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            inside
            foot
                .padding(.horizontal, T.Space.s2)
        }
        .padding(T.Space.s2)
        .padding(.bottom, T.Space.s1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            C.accent,
            in: UnevenRoundedRectangle(
                topLeadingRadius: T.Radius.sm, bottomLeadingRadius: T.Radius.xl,
                bottomTrailingRadius: T.Radius.xl, topTrailingRadius: T.Radius.sm, style: .continuous)
        )
        .overlay(alignment: .top) { hinges }
    }

    /// 蓋子和箱身中間的兩個合頁
    private var hinges: some View {
        HStack(spacing: 0) {
            hinge
            Spacer(minLength: 0)
            hinge
        }
        .padding(.horizontal, T.Space.s12)
        .offset(y: -T.Space.s1)
    }

    private var hinge: some View {
        Capsule()
            .fill(C.strong)
            .frame(width: T.Space.s6, height: T.Space.s2)
    }

    /* ---------- 箱子裡 ---------- */

    private var columns: Int {
        return big ? 1 : 2
    }

    private var inside: some View {
        ZStack(alignment: box.items.isEmpty ? Alignment.leading : Alignment.topLeading) {
            // 撐高度用的空列，看不見
            VStack(spacing: T.Space.s2) {
                ForEach(0..<(limit / columns), id: \.self) { (_: Int) in
                    blankLines
                }
            }
            .hidden()
            if box.items.isEmpty {
                DomyText(suitcaseHint(box), .subheadline, tone: .secondary)
            } else {
                SuitcaseGrid(columns: columns) {
                    ForEach(shown, id: \.id) { (x: SuitcaseItem) in
                        cell(x)
                            .transition(itemTransition)
                    }
                }
            }
        }
        // 拿出來不演，減少動態效果時都不演：那一樣直接不見，後面的直接補上
        .transaction { (t: inout Transaction) in
            if reduceMotion || box.items.count < before {
                t.animation = nil
            }
        }
        .padding(T.Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.soft, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
    }

    /// 放進去從小變大。拿出來的動畫在 inside 關掉了
    private var itemTransition: AnyTransition {
        if reduceMotion { return AnyTransition.identity }
        return AnyTransition.asymmetric(
            insertion: AnyTransition.scale.combined(with: AnyTransition.opacity), removal: AnyTransition.opacity)
    }

    /// 兩行小字的高度。每一格都這麼高，名字一行或兩行箱子都一樣大
    private var blankLines: some View {
        DomyText("一\n二", .caption)
            .hidden()
    }

    private func cell(_ x: SuitcaseItem) -> some View {
        HStack(spacing: T.Space.s2) {
            Image(systemName: symbol(x.kind))
                .font(T.TypeScale.subheadline.font)
                .foregroundStyle(C.strong)
                .frame(minWidth: T.Space.s6)
            ZStack(alignment: .leading) {
                blankLines
                DomyText(x.name, .caption, tone: .strong, lines: big ? nil : 2)
            }
        }
        .fillLeading()
    }

    private func symbol(_ kind: SuitcaseKind) -> String {
        switch kind {
        case .ticket: return "ticket"
        case .meal: return "fork.knife"
        case .card: return "person.text.rectangle"
        case .passport: return "book.closed"
        case .sim: return "simcard"
        case .insurance: return "umbrella"
        case .money: return "banknote"
        case .transit: return "creditcard"
        case .map: return "map"
        case .mail: return "envelope"
        case .plug: return "powerplug"
        case .battery: return "battery.100"
        case .medicine: return "pills"
        case .clothes: return "tshirt"
        case .other: return "checkmark"
        }
    }

    /* ---------- 箱子前面那一條：放進幾件 ---------- */

    private var extra: Int {
        return box.items.count - shown.count
    }

    /// 空的時候不寫 0 件，位子留著
    private var count: some View {
        DomyText("放進 \(box.items.count) 件", .callout, tone: .onAccent, numeric: true)
            .opacity(box.items.isEmpty ? 0 : 1)
    }

    /// 畫不下的也在箱子裡，講清楚才不會看成還沒做的
    @ViewBuilder private var more: some View {
        if extra > 0 {
            DomyText("另外 \(extra) 件也在箱子裡", .caption, tone: .onAccent, numeric: true)
        }
    }

    @ViewBuilder private var foot: some View {
        if big {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                count
                more
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s3) {
                more
                Spacer(minLength: 0)
                count
            }
        }
    }
}

/// 一列 columns 格、每格一樣寬。東西進出時後面的會滑到新的格子，不會整列重畫
private struct SuitcaseGrid: Layout {
    let columns: Int

    private func cellWidth(_ width: CGFloat) -> CGFloat {
        let n: CGFloat = CGFloat(columns)
        return max(0, (width - T.Space.s3 * (n - 1)) / n)
    }

    /// 每一列多高：那一列最高的那格
    private func rowHeights(_ width: CGFloat, _ subviews: Subviews) -> [CGFloat] {
        let offer: ProposedViewSize = ProposedViewSize(width: cellWidth(width), height: nil)
        var out: [CGFloat] = []
        for (index, sub) in subviews.enumerated() {
            let h: CGFloat = sub.sizeThatFits(offer).height
            if index % columns == 0 {
                out.append(h)
            } else {
                out[out.count - 1] = max(out[out.count - 1], h)
            }
        }
        return out
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let width: CGFloat = proposal.replacingUnspecifiedDimensions().width
        let rows: [CGFloat] = rowHeights(width, subviews)
        let gaps: CGFloat = T.Space.s2 * CGFloat(max(0, rows.count - 1))
        return CGSize(width: width, height: rows.reduce(0, +) + gaps)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let rows: [CGFloat] = rowHeights(bounds.width, subviews)
        let each: CGFloat = cellWidth(bounds.width)
        var y: CGFloat = bounds.minY
        for (index, sub) in subviews.enumerated() {
            let row: Int = index / columns
            let column: Int = index % columns
            if column == 0 && row > 0 {
                y += rows[row - 1] + T.Space.s2
            }
            let x: CGFloat = bounds.minX + (each + T.Space.s3) * CGFloat(column)
            sub.place(
                at: CGPoint(x: x, y: y), anchor: .topLeading,
                proposal: ProposedViewSize(width: each, height: rows[row]))
        }
    }
}
