// 這趟的回顧（2026-12-20 手感修正第 6 項）。回來後那張卡按「收起來，開新的一趟」，或去過的那一趟按「看這趟的回顧」升起來：
// 蘿蔔一顆顆落進籃子，同一頁就是去過幾站、寫了幾句、幾張照片，和寫最多字的那一站。
// 籃子和蘿蔔只用畫的，字照平常的話寫（詞彙表：蘿蔔的比喻只留拔起來那一下）。
// 掛在外殼的半頁（App/Sheets.swift 的 .harvest）：收起來之後這趟沒有了、那張卡會整個不見，掛在卡上會跟著關掉。
// 這趟在打開之前就收好了，演到一半關掉 app 也不會掉。數什麼、排幾排的規則在 RadishCore/Harvest.swift；
// 那個檔跟這個編在同一個模組，檔名不能一樣，所以這個叫 HarvestSheet。
import SwiftUI

/// 這張畫自己的尺寸，只在這裡用
private enum HarvestSize {
    static let big: CGFloat = 1.4  // domy-ignore: 格子 44 點不變，蘿蔔畫大到上下排碰得到，才像堆在籃子裡，不是浮著
    static let small: CGFloat = 1.7  // domy-ignore: 小的本來就矮，要再大一點才碰得到，還是比大的矮
    static let drop: CGFloat = 120  // domy-ignore: 從多高落下來
    static let basket: CGFloat = 52  // domy-ignore: 籃子多高
    static let inside: CGFloat = 20  // domy-ignore: 最下面那排有多少在籃子裡
    static let weave: Double = 0.4  // domy-ignore: 籃子編紋的濃度，跟拔蘿蔔的土丘一樣
    static let weaveLine: CGFloat = 2  // domy-ignore: 編紋的粗細
    static let weaveDash: [CGFloat] = [12, 8]  // domy-ignore: 編紋一段多長、空多少
    static let tilts: [Double] = [-8, 5, -3, 9, -6, 3, 7]  // domy-ignore: 每顆歪幾度，看起來是堆進去的
}

/// 等半頁升上來再開始落，不然前幾顆在看不到的地方就落完了
private let harvestBeat: Double = 0.3  // 等半頁升上來的時間，不是動畫

/* ---------- 籃子和蘿蔔 ---------- */

/// 籃子的正面，畫在最下面那排蘿蔔前面
private struct HarvestBasket: View {
    var body: some View {
        UnevenRoundedRectangle(
            topLeadingRadius: T.Radius.sm, bottomLeadingRadius: T.Radius.xxl,
            bottomTrailingRadius: T.Radius.xxl, topTrailingRadius: T.Radius.sm, style: .continuous
        )
        .fill(RadishColors.soil)
        .overlay {
            Canvas { (context: inout GraphicsContext, size: CGSize) in
                let style: StrokeStyle = StrokeStyle(
                    lineWidth: HarvestSize.weaveLine, lineCap: .round, dash: HarvestSize.weaveDash)
                let side: CGFloat = T.Space.s5
                for k in 1...3 {
                    let y: CGFloat = size.height * CGFloat(k) / 4
                    // 中間那排錯開，才像編的
                    let from: CGFloat = k == 2 ? side + T.Space.s2 : side
                    var line: Path = Path()
                    line.move(to: CGPoint(x: from, y: y))
                    line.addLine(to: CGPoint(x: size.width - side, y: y))
                    context.stroke(
                        line, with: .color(RadishColors.smallLine.opacity(HarvestSize.weave)), style: style)
                }
            }
        }
        .frame(height: HarvestSize.basket)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 一籃蘿蔔。每顆是一顆按鈕，點擊範圍 44 點
private struct HarvestHeap: View {
    let items: [BasketItem]
    /// 落下來了沒。一開始就是 true 的話直接是堆好的樣子
    let fallen: Bool
    let still: Bool
    let onTap: (Int) -> Void

    private var rows: [[Int]] {
        return harvestRows(items.count)
    }

    private var width: CGFloat {
        return T.Size.touch * CGFloat(harvestColumns(items.count)) + T.Space.s4 * 2
    }

    var body: some View {
        // 最下面那排先放，畫面上是由上往下，所以倒過來
        let lines: [[Int]] = Array(rows.reversed())
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                ForEach(lines, id: \.self) { (row: [Int]) in
                    HStack(spacing: 0) {
                        ForEach(row, id: \.self) { (i: Int) in
                            radish(i)
                        }
                    }
                }
            }
            .padding(.bottom, HarvestSize.basket - HarvestSize.inside)
            HarvestBasket()
                .frame(width: width)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }

    private func radish(_ i: Int) -> some View {
        let it: BasketItem = items[i]
        let tilt: Double = HarvestSize.tilts[i % HarvestSize.tilts.count]
        let wait: Double = harvestDelay(i, items.count, Motion.fallSpread)
        return Button {
            onTap(i)
        } label: {
            Radish(size: it.s, scale: it.s == .L ? HarvestSize.big : HarvestSize.small)
                .rotationEffect(Angle.degrees(tilt))
                .frame(width: T.Size.touch, height: T.Size.touch)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .offset(y: fallen ? 0 : -HarvestSize.drop)
        .opacity(fallen ? 1 : 0)
        .animation(still ? nil : Motion.fall.delay(wait), value: fallen)
        .accessibilityLabel(it.n)
        .accessibilityHint("看這一站")
        // 念的順序照去的順序，不是由上往下
        .accessibilitySortPriority(Double(-i))
        .accessibilityIdentifier("harvest-stop-\(i)")
    }
}

/* ---------- 數字 ---------- */

/// 一格數字：大字在上、說明在下。大字級時一格一列，數字和說明並排
private struct HarvestCount: View {
    let count: Int
    let label: String
    let spoken: String
    let wide: Bool

    var body: some View {
        let shape: RoundedRectangle = RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous)
        Group {
            if wide {
                HStack(alignment: .firstTextBaseline, spacing: T.Space.s3) {
                    DomyText("\(count)", .title1, tone: .strong)
                    DomyText(label, .footnote, tone: .secondary)
                        .fillLeading()
                }
            } else {
                VStack(spacing: T.Space.s1) {
                    DomyText("\(count)", .title1, tone: .strong)
                    DomyText(label, .footnote, tone: .secondary, align: .center)
                }
            }
        }
        .padding(.vertical, T.Space.s3)
        .padding(.horizontal, wide ? T.Space.s4 : T.Space.s2)
        .frame(maxWidth: .infinity)
        .background(C.surface, in: shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }
}

/* ---------- 這一頁 ---------- */

struct HarvestSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    /// 收起來的那一趟（Basket.id）
    private let id: String
    /// 剛按收起來打開的：關掉就是開一趟那一頁。從去過的那一趟打開的是 false
    private let fresh: Bool
    @State private var fallen: Bool = false
    /// 點一下跳過了。換掉整籃的 id，正在落的那幾顆也直接到位
    @State private var skipped: Bool = false
    /// 演完或跳過了。震動只在變成 true 的那一下
    @State private var settled: Bool = false
    @State private var edit: BasketEdit? = nil
    /// 復原之後那一趟不在了，這一頁收下去的時候還照原本的樣子畫
    @State private var last: VisitedTrip? = nil

    init(id: String, fresh: Bool) {
        self.id = id
        self.fresh = fresh
    }

    private var live: VisitedTrip? {
        return visitedTrip(store.s, .basket(id: id))
    }

    var body: some View {
        let now: VisitedTrip? = live
        Group {
            if let v = now ?? last {
                page(v)
            } else {
                SheetScaffold("找不到這一趟", onClose: { sheets.close() }) {
                    DomyText("這一趟可能已經不在去過的地方了。", .subheadline, tone: .secondary)
                }
            }
        }
        .onAppear {
            last = now
        }
        .onChange(of: now == nil) { (_: Bool, gone: Bool) in
            // 按了提示條的復原，這趟回到「這趟」分頁了
            if gone { sheets.close() }
        }
    }

    private func page(_ v: VisitedTrip) -> some View {
        return SheetScaffold(v.title, onClose: { sheets.close() }) {
            if !v.dates.isEmpty {
                DomyText(v.dates, .subheadline, tone: .secondary)
            }
            heap(v)
            counts(v)
            longestCard(v)
            LeftCard(id: id)
            if fresh {
                DomyButton("看這趟去過的站", variant: .secondary, fullWidth: true) {
                    sheets.close()
                    nav.push(.visited(.basket(id: id)))
                }
                .accessibilityIdentifier("harvest-visited")
            }
        }
        // 還在落的時候點哪裡都直接到最後。按鈕有自己的動作，不會走到這裡
        .contentShape(Rectangle())
        .onTapGesture {
            skip()
        }
        // 下一步一開始就在，不等落完。釘在下緣，提示條（復原）會出現在它上面
        .safeAreaInset(edge: .bottom, spacing: 0) {
            footer
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("harvest")
        .task {
            await play(v.items.count)
        }
        .sheet(item: $edit) { (e: BasketEdit) in
            BasketEditSheet(basketId: id, index: e.index, onClose: { edit = nil })
                .environment(store)
                .environment(nav)
                .tint(C.accent)
        }
    }

    private var footer: some View {
        DomyButton(fresh ? "開新的一趟" : "關掉", fullWidth: true) {
            sheets.close()
        }
        .accessibilityIdentifier("harvest-done")
        .padding(.horizontal, T.Size.screenMargin)
        .padding(.vertical, T.Space.s3)
        .frame(maxWidth: .infinity)
        .background(C.canvas)
    }

    private func heap(_ v: VisitedTrip) -> some View {
        return Card(tone: .tint) {
            HarvestHeap(
                items: v.items, fallen: fallen || reduceMotion, still: reduceMotion,
                onTap: { (i: Int) -> Void in tapRadish(i) }
            )
            .id(skipped)
            .padding(.top, T.Space.s2)
            DomyText(hint(v.items.count), .footnote, tone: .secondary, align: .center)
                .frame(maxWidth: .infinity)
        }
    }

    private func hint(_ count: Int) -> String {
        if count > HARVEST_MAX { return "點一顆看那一站。圖上只畫前 \(HARVEST_MAX) 站。" }
        return "點一顆看那一站。"
    }

    /// 是 0 的那格不畫
    @ViewBuilder
    private func counts(_ v: VisitedTrip) -> some View {
        let h: Harvest = harvestOf(v.items)
        let wide: Bool = typeSize.isAccessibilitySize
        let layout: AnyLayout =
            wide
            ? AnyLayout(VStackLayout(spacing: T.Space.s2))
            : AnyLayout(HStackLayout(spacing: T.Space.s2))
        layout {
            if h.stops > 0 {
                HarvestCount(count: h.stops, label: "去過的站", spoken: "去過 \(h.stops) 站", wide: wide)
            }
            if h.lines > 0 {
                HarvestCount(count: h.lines, label: "寫的句子", spoken: "寫了 \(h.lines) 句", wide: wide)
            }
            if h.photos > 0 {
                HarvestCount(count: h.photos, label: "照片", spoken: "\(h.photos) 張照片", wide: wide)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("harvest-counts")
    }

    @ViewBuilder
    private func longestCard(_ v: VisitedTrip) -> some View {
        if let x = harvestOf(v.items).longest {
            Card {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText("寫最多字的一站", .footnote, tone: .secondary)
                    DomyText(nameGlued(x.name), .headline)
                        .accessibilityLabel(x.name)
                }
                DomyText("「\(x.say)」", .body, lines: 4)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("harvest-longest")
        }
    }

    /* ---------- 落下來 ---------- */

    /// 等半頁升上來，一顆顆落，全部落完震一次。減少動態效果時直接是堆好的樣子，不震
    private func play(_ count: Int) async {
        if settled { return }
        if reduceMotion {
            settled = true
            return
        }
        try? await Task.sleep(for: .seconds(harvestBeat))
        if Task.isCancelled || settled { return }
        fallen = true
        let wait: Double = harvestDelay(count - 1, count, Motion.fallSpread) + Motion.fallSeconds
        try? await Task.sleep(for: .seconds(wait))
        if Task.isCancelled { return }
        finish()
    }

    private func skip() {
        if settled || reduceMotion { return }
        var quiet: Transaction = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            fallen = true
            skipped = true
        }
        finish()
    }

    private func finish() {
        if settled { return }
        settled = true
        Haptic.notify(.success)
    }

    /// 跟在去過的那一趟點那一站一樣：升起補一句、加照片的半頁。還在落的時候先當成跳過
    private func tapRadish(_ index: Int) {
        if !settled && !reduceMotion {
            skip()
            return
        }
        edit = BasketEdit(index: index)
    }
}

/* ---------- 排了沒去的 ---------- */

/// 排了沒去的站，問一次要不要留到下次再來。都留了剩一行；沒有這種站就不出現。
/// 哪幾站要問的規則在 RadishCore 的 WantedStops.swift
private struct LeftCard: View {
    @Environment(AppStore.self) private var store
    let id: String

    var body: some View {
        if let basket = store.s.baskets.first(where: { (b: Basket) -> Bool in b.id == id }) {
            let left: [Stop] = leftToKeep(store.s, basket)
            if !left.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: T.Space.s1) {
                        DomyText("排了沒去的 \(left.count) 站", .headline)
                            .accessibilityAddTraits(.isHeader)
                        DomyText(leftNames(left), .subheadline, tone: .secondary)
                    }
                    DomyButton("留到下次再來", variant: .secondary, fullWidth: true) {
                        store.act(undoable: true) { (d: inout AppState) -> String? in
                            return keepLeft(&d, id)
                        }
                    }
                    .accessibilityIdentifier("harvest-keep")
                }
            } else if let line = leftKeptLine(store.s, basket) {
                Card {
                    DomyText(line, .subheadline, tone: .secondary)
                        .accessibilityIdentifier("harvest-kept")
                }
            }
        }
    }
}
