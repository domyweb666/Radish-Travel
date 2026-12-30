// 這趟的回顧（2026-12-20 手感修正第 6 項）。回來後那張卡按「收起來，開新的一趟」，或去過的那一趟按「看這趟的回顧」升起來：
// 去過的站的牌一張張插進打開的行李箱，同一頁就是去過幾站、寫了幾句、幾張照片，和寫最多字的那一站。
// 箱子和牌只用畫的（Components/CaseArt.swift），字照平常的話寫。2026-12-28 從一籃蘿蔔換成這個。
// 掛在外殼的半頁（App/Sheets.swift 的 .harvest）：收起來之後這趟沒有了、那張卡會整個不見，掛在卡上會跟著關掉。
// 這趟在打開之前就收好了，演到一半關掉 app 也不會掉。數什麼、最多畫幾張的規則在 RadishCore/Harvest.swift；
// 那個檔跟這個編在同一個模組，檔名不能一樣，所以這個叫 HarvestSheet。
import SwiftUI

/// 這張畫自己的尺寸，只在這裡用。單位是箱子自己的格子（CaseFront.recap，寬 412），高低從箱口的上緣算
private enum HarvestSize {
    static let span: CGFloat = 452  // domy-ignore: 整張畫多寬，最旁邊那兩張會斜出箱子外面
    static let head: CGFloat = 124  // domy-ignore: 箱口上面留多高
    static let empty: CGFloat = 12  // domy-ignore: 一張牌都沒有時，箱口上面留多高
    static let few: Int = 3  // domy-ignore: 這麼多張以內，牌畫大一點
    static let bigCard: CGFloat = 0.75  // domy-ignore: 三張以內的牌多大
    static let card: CGFloat = 0.62  // domy-ignore: 四張以上的牌多大
    static let gap: CGFloat = 90  // domy-ignore: 兩張牌的中心最多離多遠
    static let reach: CGFloat = 152  // domy-ignore: 最旁邊那張的中心離正中間多遠
    static let lean: Double = 20  // domy-ignore: 最旁邊那張歪幾度
    static let seat: CGFloat = -30  // domy-ignore: 正中間那張的中心在哪
    static let sag: CGFloat = 0.19  // domy-ignore: 越旁邊越低，才像一把扇子
    static let tapTop: CGFloat = -104  // domy-ignore: 點得到的範圍從哪開始
    static let tapBottom: CGFloat = 24  // domy-ignore: 到哪為止，剛好蓋過箱口
    static let widest: CGFloat = 340  // domy-ignore: 大螢幕上最寬畫到多寬
    static let drop: CGFloat = 120  // domy-ignore: 從多高落下來
}

/// 等半頁升上來再開始落，不然前幾張在看不到的地方就落完了
private let harvestBeat: Double = 0.3  // 等半頁升上來的時間，不是動畫

/* ---------- 箱子和牌 ---------- */

/// 一張牌插在哪、歪幾度。x 從正中間算，y 從箱口的上緣算
private struct HarvestSpot {
    let x: CGFloat
    let y: CGFloat
    let turn: Double

    /// 露出來的那一截的正中間。牌斜著，上半截會往外偏
    var top: CGFloat {
        return x + CGFloat(sin(turn * Double.pi / 180)) * 36
    }
}

/// n 張牌排成一把扇子，先去的在左邊
private func harvestSpots(_ n: Int) -> [HarvestSpot] {
    guard n > 0 else { return [] }
    let gap: CGFloat = n > 1 ? min(HarvestSize.gap, HarvestSize.reach * 2 / CGFloat(n - 1)) : 0
    return (0..<n).map { (i: Int) -> HarvestSpot in
        let x: CGFloat = (CGFloat(i) - CGFloat(n - 1) / 2) * gap
        return HarvestSpot(
            x: x, y: HarvestSize.seat + abs(x) * HarvestSize.sag,
            turn: Double(x / HarvestSize.reach) * HarvestSize.lean)
    }
}

/// 點牌的那一塊看不見，按著的時候告訴外面，讓那張牌往上抽一點
private struct HarvestPress: ButtonStyle {
    let onPress: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { (_: Bool, pressed: Bool) in
                onPress(pressed)
            }
    }
}

/// 打開的行李箱，這趟去過的站的牌插在裡面。每張露出來的那一塊是一顆按鈕，彼此不重疊
private struct HarvestCase: View {
    /// 要畫的那幾張，已經照上限切好
    let cards: [VisitedCard]
    /// 落下來了沒。一開始就是 true 的話直接是插好的樣子
    let fallen: Bool
    let still: Bool
    let onTap: (Int) -> Void
    /// 正按著哪一張
    @State private var held: Int? = nil

    private var head: CGFloat {
        return cards.isEmpty ? HarvestSize.empty : HarvestSize.head
    }

    private var cardScale: CGFloat {
        return cards.count <= HarvestSize.few ? HarvestSize.bigCard : HarvestSize.card
    }

    var body: some View {
        let tall: CGFloat = head + CaseFront.recap.tall
        Color.clear
            .aspectRatio(HarvestSize.span / tall, contentMode: .fit)
            .overlay {
                GeometryReader { (geo: GeometryProxy) in
                    fan(geo.size.width / HarvestSize.span)
                }
            }
            .frame(maxWidth: HarvestSize.widest)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .contain)
    }

    private func fan(_ k: CGFloat) -> some View {
        let spots: [HarvestSpot] = harvestSpots(cards.count)
        let front: CaseFront = CaseFront.recap
        return ZStack {
            ForEach(0..<spots.count, id: \.self) { (i: Int) in
                face(i, spots[i], k)
            }
            OpenCase(look: front, width: front.width * k)
                .position(x: HarvestSize.span / 2 * k, y: (head + front.tall / 2) * k)
            ForEach(0..<spots.count, id: \.self) { (i: Int) in
                touch(i, spots, k)
            }
        }
    }

    private func face(_ i: Int, _ spot: HarvestSpot, _ k: CGFloat) -> some View {
        let w: CGFloat = TarotSize.cardW * cardScale * k
        let wait: Double = harvestDelay(i, cards.count, Motion.fallSpread)
        return StopFace(card: cards[i], named: false)
            .frame(width: w, height: w * TarotSize.ratio)
            .rotationEffect(Angle.degrees(spot.turn))
            .offset(y: held == i ? -T.Space.s2 : 0)
            .animation(still ? nil : Motion.press, value: held)
            .position(x: (HarvestSize.span / 2 + spot.x) * k, y: (head + spot.y) * k)
            .offset(y: fallen ? 0 : -HarvestSize.drop)
            .opacity(fallen ? 1 : 0)
            .animation(still ? nil : Motion.fall.delay(wait), value: fallen)
    }

    /// 從這張的左邊到下一張的左邊，最後一張到它自己的右邊
    private func touch(_ i: Int, _ spots: [HarvestSpot], _ k: CGFloat) -> some View {
        let half: CGFloat = TarotSize.cardW * cardScale / 2
        let left: CGFloat = spots[i].top - half
        let right: CGFloat = i + 1 < spots.count ? spots[i + 1].top - half : spots[i].top + half
        let high: CGFloat = HarvestSize.tapBottom - HarvestSize.tapTop
        let midX: CGFloat = HarvestSize.span / 2 + (left + right) / 2
        let midY: CGFloat = head + HarvestSize.tapTop + high / 2
        return Button {
            onTap(i)
        } label: {
            Color.clear
                .contentShape(Rectangle())
        }
        .buttonStyle(
            HarvestPress { (pressed: Bool) -> Void in
                if pressed {
                    held = i
                } else if held == i {
                    held = nil
                }
            }
        )
        .frame(width: (right - left) * k, height: high * k)
        .accessibilityLabel(cards[i].name)
        .accessibilityHint("看這一站")
        // 念的順序照去的順序
        .accessibilitySortPriority(Double(-i))
        .accessibilityIdentifier("harvest-stop-\(i)")
        .position(x: midX * k, y: midY * k)
    }
}

/* ---------- 數字 ---------- */

/// 一格數字：大字在上、說明在下。大字級時一格一列，數字和說明並排。
/// value 是已經排好的字：幾站、幾句、幾張是數字，這趟記的花費帶錢的記號
private struct HarvestCount: View {
    let value: String
    let label: String
    let spoken: String
    let wide: Bool

    var body: some View {
        let shape: RoundedRectangle = RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous)
        Group {
            if wide {
                HStack(alignment: .firstTextBaseline, spacing: T.Space.s3) {
                    DomyText(value, .title1, tone: .strong)
                    DomyText(label, .footnote, tone: .secondary)
                        .fillLeading()
                }
            } else {
                VStack(spacing: T.Space.s1) {
                    DomyText(value, .title1, tone: .strong)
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
    /// 點一下跳過了。換掉整個箱子的 id，正在落的那幾張也直接到位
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
            HarvestCase(
                cards: cards(v), fallen: fallen || reduceMotion, still: reduceMotion,
                onTap: { (i: Int) -> Void in tapCard(i) }
            )
            .id(skipped)
            .padding(.top, T.Space.s2)
            DomyText(hint(v.items.count), .footnote, tone: .secondary, align: .center)
                .frame(maxWidth: .infinity)
        }
    }

    private func cards(_ v: VisitedTrip) -> [VisitedCard] {
        return v.items.prefix(HARVEST_MAX).map { (it: BasketItem) -> VisitedCard in
            VisitedCard(it, scene: visitedScene(it, v.kept))
        }
    }

    private func hint(_ count: Int) -> String {
        if count == 0 { return "這趟沒有去過的站。" }
        if count > HARVEST_MAX { return "點一張牌看那一站。圖上只畫前 \(HARVEST_MAX) 站。" }
        return "點一張牌看那一站。"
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
        // 這趟記的花費自己一列：錢的數字長，跟那三格擠在同一排放不下。有記才有（RadishCore/Harvest.swift 的 harvestSpend）
        let spend: HarvestSpend? = harvestSpend(v.kept)
        VStack(spacing: T.Space.s2) {
            layout {
                if h.stops > 0 {
                    HarvestCount(value: "\(h.stops)", label: "去過的站", spoken: "去過 \(h.stops) 站", wide: wide)
                }
                if h.lines > 0 {
                    HarvestCount(value: "\(h.lines)", label: "寫的句子", spoken: "寫了 \(h.lines) 句", wide: wide)
                }
                if h.photos > 0 {
                    HarvestCount(value: "\(h.photos)", label: "照片", spoken: "\(h.photos) 張照片", wide: wide)
                }
            }
            if let spend {
                HarvestCount(value: spend.amount, label: spend.label, spoken: spend.spoken, wide: true)
                    .accessibilityIdentifier("harvest-spend")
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

    /// 等半頁升上來，一張張落，全部落完震一次。減少動態效果時直接是插好的樣子，不震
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
    private func tapCard(_ index: Int) {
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
