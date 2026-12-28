// 成就的貼紙，和貼滿貼紙的那只行李箱（Screens/AchievementsScreen.swift 上半）。
// 樣張：.uiux/16-成就重做-2026-12-28/樣張.png 最左邊，箱子的座標照同資料夾 draw.py 的 pa() 搬，畫布寬 390。
// 貼紙的圖在 Assets.xcassets/Stickers/：拿到的叫 <id>，沒拿到的叫 <id>-locked，秘密的沒拿到都用 secret-locked。
import SwiftUI

/// 一張貼紙，沒拿到的是虛線外框。多大由外面給；名稱和狀態由外面那一層念
struct StickerArt: View {
    let m: Milestone

    private var name: String {
        if m.done { return "Stickers/\(m.id)" }
        return m.group == .secret ? "Stickers/secret-locked" : "Stickers/\(m.id)-locked"
    }

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
    }
}

/// 還沒點開看過的那張右上角的「新」。不能按，所以不用產品色
struct StickerNewMark: View {
    var body: some View {
        DomyText("新", .caption, weight: .semibold, color: C.onInk)
            .padding(.horizontal, T.Space.s2)
            .padding(.vertical, T.Space.s1 / 2)
            .background(C.ink, in: Capsule())
    }
}

/// 箱子上的一格：中心在哪、歪幾度
private struct CaseSlot {
    let x: CGFloat
    let y: CGFloat
    let turn: Double

    init(_ x: CGFloat, _ y: CGFloat, _ turn: Double) {
        self.x = x
        self.y = y
        self.turn = turn
    }
}

/// 固定的版位表：先拿到的先貼，同一個人每次打開都一樣。張數多了換下一張表，貼得小一點、密一點。
/// 位置拿真的貼紙圖排過：最多蓋到旁邊那張的邊，不會貼出箱子外面。改數字要重排一次看圖
private struct CaseBoard {
    let side: CGFloat
    let slots: [CaseSlot]

    static func of(_ count: Int) -> CaseBoard {
        if count <= few.slots.count { return few }
        return count <= middle.slots.count ? middle : full
    }

    private static let few: CaseBoard = CaseBoard(
        side: 118,
        slots: [
            CaseSlot(86, 250, -9), CaseSlot(304, 378, 9), CaseSlot(196, 246, 6),
            CaseSlot(90, 378, 7), CaseSlot(302, 254, -6), CaseSlot(196, 382, -8),
        ])

    private static let middle: CaseBoard = CaseBoard(
        side: 92,
        slots: [
            CaseSlot(72, 234, -9), CaseSlot(318, 396, 8), CaseSlot(236, 232, 6), CaseSlot(154, 318, -7),
            CaseSlot(74, 398, 7), CaseSlot(316, 316, -6), CaseSlot(155, 236, 8), CaseSlot(236, 398, -9),
            CaseSlot(318, 236, -8), CaseSlot(73, 316, 6), CaseSlot(154, 396, 9), CaseSlot(236, 314, -5),
        ])

    /// 22 格，全部拿到也貼得下
    private static let full: CaseBoard = CaseBoard(
        side: 74,
        slots: [
            CaseSlot(62, 220, -8), CaseSlot(222, 348, 6), CaseSlot(195, 286, -7), CaseSlot(195, 410, -5),
            CaseSlot(275, 220, -7), CaseSlot(62, 344, -7), CaseSlot(328, 348, 9), CaseSlot(168, 220, -5),
            CaseSlot(302, 410, -7), CaseSlot(88, 286, -5), CaseSlot(115, 348, 5), CaseSlot(249, 282, 5),
            CaseSlot(88, 410, -8), CaseSlot(328, 224, 5), CaseSlot(168, 344, -8), CaseSlot(115, 224, 6),
            CaseSlot(249, 406, 9), CaseSlot(141, 282, 9), CaseSlot(275, 344, -5), CaseSlot(222, 224, 9),
            CaseSlot(141, 406, 6), CaseSlot(302, 286, -8),
        ])
}

/// 箱子本身，座標照樣張的畫布
private enum TrunkShape {
    /// 整只箱子連提把、輪子佔的那一塊
    static let box: CGRect = CGRect(x: 22, y: 156, width: 346, height: 304)
    static let handle: Path = svgPath("M140 190V178Q140 164 154 164H236Q250 164 250 178V190")
    static let handleLine: CGFloat = 13
    static let wheels: [Path] = [tarotFrame(60, 436, 40, 22, 9), tarotFrame(290, 436, 40, 22, 9)]
    static let body: Path = tarotFrame(24, 186, 342, 258, 30)
    static let belts: [Path] = [
        Path(CGRect(x: 62, y: 186, width: 16, height: 258)), Path(CGRect(x: 312, y: 186, width: 16, height: 258)),
    ]
    /// 綁帶和箱子的邊：磚紅上面疊一層深咖啡，濃度各是這樣
    static let beltShade: Double = 0.18
    static let edgeShade: Double = 0.2
    static let edgeLine: CGFloat = 3

    static func draw(_ g: GraphicsContext) {
        let gold: Color = SceneInk.yellow.color
        let dark: Color = SceneInk.brown.color
        g.stroke(handle, with: .color(gold), style: StrokeStyle(lineWidth: handleLine))
        for wheel in wheels { g.fill(wheel, with: .color(gold)) }
        g.fill(body, with: .color(SceneInk.brick.color))
        for belt in belts { g.fill(belt, with: .color(dark.opacity(beltShade))) }
        g.stroke(body, with: .color(dark.opacity(edgeShade)), style: StrokeStyle(lineWidth: edgeLine))
    }
}

/// 成就頁上半的大行李箱。stickers 照拿到的先後排，後拿到的貼在上面；點一張開它的詳情
struct StickerCase: View {
    let stickers: [Milestone]
    /// 念給 VoiceOver 的。貼紙一張一張在下面的分類裡念，這裡只念貼了幾張
    let spoken: String
    let onTap: (Milestone) -> Void

    var body: some View {
        GeometryReader { (geo: GeometryProxy) in
            let k: CGFloat = geo.size.width / TrunkShape.box.width
            ZStack(alignment: .topLeading) {
                trunk
                ForEach(Array(stickers.enumerated()), id: \.element.id) { (i: Int, m: Milestone) in
                    placed(m, i, k)
                }
            }
        }
        .aspectRatio(TrunkShape.box.width / TrunkShape.box.height, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isImage)
        .accessibilityIdentifier("sticker-case")
    }

    private var trunk: some View {
        let box: CGRect = TrunkShape.box
        return Canvas { (context: inout GraphicsContext, size: CGSize) in
            var g: GraphicsContext = context
            g.concatenate(svgFit(box, size))
            TrunkShape.draw(g)
        }
    }

    @ViewBuilder
    private func placed(_ m: Milestone, _ i: Int, _ k: CGFloat) -> some View {
        let board: CaseBoard = CaseBoard.of(stickers.count)
        if i < board.slots.count {
            let slot: CaseSlot = board.slots[i]
            Button {
                onTap(m)
            } label: {
                StickerArt(m: m)
                    .frame(width: board.side * k, height: board.side * k)
                    .rotationEffect(.degrees(slot.turn))
                    .contentShape(Circle())
            }
            .buttonStyle(PressStyle())
            .position(x: (slot.x - TrunkShape.box.minX) * k, y: (slot.y - TrunkShape.box.minY) * k)
        }
    }
}
