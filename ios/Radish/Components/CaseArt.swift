// 行李箱：關著的（牌背中間、世界地圖的圖釘）和打開的（到站那一下、這趟的回顧），還有收進去的那張牌要用的資料。
// 2026-12-28 多米選的甲案「翻牌，收進行李箱」，取代蘿蔔。
// 樣張和畫法在 .uiux/15-改名Deckaway-2026-12-28/（取代蘿蔔-樣張.png、moments.py、draw.py），座標照那裡搬。
// 出發前「準備」裡的行李箱是另一塊，在 SuitcaseCard.swift。
import SwiftUI

/// 黑桃，跟 app 圖示上那個一樣（畫法在樣張資料夾的 spade.py）。r 是中心到尖端，down 是倒過來，像撲克牌右下角那個
func caseSpade(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, down: Bool = false) -> Path {
    let k: CGFloat = (down ? -r : r) / 100
    return caseSpadeUnit.applying(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: x, ty: y))
}

/// 中心在 0,0，尖端在上面 100
private let caseSpadeUnit: Path = svgPath(
    "M0 -100C20 -60 90 -25 90 25C90 56 68 74 44 74C28 74 16 66 9 54C10 74 16 88 32 100H-32"
        + "C-16 88 -10 74 -9 54C-16 66 -28 74 -44 74C-68 74 -90 56 -90 25C-90 -25 -20 -60 0 -100Z")

/// 直邊的四角星，牌背滿版的小星星用。waist 是凹進去的地方離中心多遠（尖角的幾分之幾）
func caseStar(_ x: Double, _ y: Double, _ r: Double, _ waist: Double = 0.3) -> Path {
    var path: Path = Path()
    for i in 0..<8 {
        let turn: Double = Double(i) * Double.pi / 4 - Double.pi / 2
        let far: Double = i % 2 == 0 ? r : r * waist
        let at: CGPoint = CGPoint(x: x + far * cos(turn), y: y + far * sin(turn))
        if i == 0 { path.move(to: at) } else { path.addLine(to: at) }
    }
    path.closeSubpath()
    return path
}

/* ---------- 關著的 ---------- */

/// 關著的行李箱，畫在自己的大格子裡，中心是 0,0
enum CaseShape {
    static let handle: Path = svgPath("M-120 -270V-372Q-120 -416 -76 -416H76Q120 -416 120 -372V-270")
    static let handleLine: CGFloat = 58
    static let wheels: [Path] = [tarotFrame(-190, 270, 96, 96, 40), tarotFrame(94, 270, 96, 96, 40)]
    static let trunk: Path = tarotFrame(-270, -290, 540, 610, 76)
    static let spade: Path = caseSpade(0, 15, 176)
    /// 左上、右下各一個小的，像撲克牌的角
    static let corners: [Path] = [caseSpade(-196, -206, 48), caseSpade(196, 236, 48, down: true)]
    /// 外圈白邊多寬
    static let halo: CGFloat = 50
    /// 整只連白邊佔的格子
    static let box: CGRect = CGRect(x: -270, y: -445, width: 540, height: 811).insetBy(dx: -halo, dy: -halo)

    static func draw(_ g: GraphicsContext, trunk body: Color, metal: Color, mark: Color, small: Bool = false) {
        g.stroke(handle, with: .color(metal), style: StrokeStyle(lineWidth: handleLine))
        for wheel in wheels { g.fill(wheel, with: .color(metal)) }
        g.fill(trunk, with: .color(body))
        g.fill(spade, with: .color(mark))
        if small { return }
        for corner in corners { g.fill(corner, with: .color(mark)) }
    }

    /// 白邊：每一塊都往外描一圈，先畫
    static func drawHalo(_ g: GraphicsContext, _ color: Color) {
        let edge: StrokeStyle = StrokeStyle(lineWidth: halo * 2, lineJoin: .round)
        g.stroke(handle, with: .color(color), style: StrokeStyle(lineWidth: handleLine + halo * 2))
        for wheel in wheels { g.stroke(wheel, with: .color(color), style: edge) }
        g.stroke(trunk, with: .color(color), style: edge)
    }
}

/// 關著的小行李箱，外面一圈白邊，放在地圖上才看得清楚。給多高就畫多高
struct ClosedCase: View {
    let height: CGFloat
    /// 很小的時候只留中間那個黑桃，兩個小的會糊掉
    var small: Bool = false

    var body: some View {
        let small: Bool = self.small
        let box: CGRect = CaseShape.box
        Canvas { (context: inout GraphicsContext, size: CGSize) in
            var g: GraphicsContext = context
            g.concatenate(svgFit(box, size))
            CaseShape.drawHalo(g, RadishColors.big)
            CaseShape.draw(
                g, trunk: SceneInk.brick.color, metal: SceneInk.orange.color, mark: SceneInk.cream.color, small: small)
        }
        .frame(width: height * box.width / box.height, height: height)
        .accessibilityHidden(true)
    }
}

/* ---------- 打開的 ---------- */

/// 打開的行李箱正面的尺寸，左上角是 0,0。牌的位置也照這個格子算，箱口的上緣是 0
struct CaseFront {
    let width: CGFloat
    let height: CGFloat
    /// 黃色箱口多高
    let rim: CGFloat
    let markY: CGFloat
    let markR: CGFloat
    /// 左邊那顆輪子，右邊的照著翻過去
    let wheel: CGRect

    /// 連輪子多高
    var tall: CGFloat { return wheel.maxY }

    /// 到站那一下
    static let arrival = CaseFront(
        width: 300, height: 170, rim: 26, markY: 98, markR: 46, wheel: CGRect(x: 34, y: 162, width: 44, height: 34))
    /// 這趟的回顧，寬一點、矮一點
    static let recap = CaseFront(
        width: 412, height: 130, rim: 24, markY: 78, markR: 36, wheel: CGRect(x: 46, y: 124, width: 44, height: 26))
}

/// 打開的行李箱正面。牌放在它後面，箱口蓋住牌的下半，看起來就是插在裡面
struct OpenCase: View {
    let look: CaseFront
    let width: CGFloat

    var body: some View {
        let look: CaseFront = self.look
        Canvas { (context: inout GraphicsContext, size: CGSize) in
            var g: GraphicsContext = context
            let k: CGFloat = size.width / look.width
            g.scaleBy(x: k, y: k)
            let gold: Color = SceneInk.yellow.color
            let w: CGRect = look.wheel
            g.fill(tarotFrame(w.minX, w.minY, w.width, w.height, 13), with: .color(gold))
            g.fill(tarotFrame(look.width - w.maxX, w.minY, w.width, w.height, 13), with: .color(gold))
            g.fill(tarotFrame(0, 0, look.width, look.height, 30), with: .color(SceneInk.brick.color))
            g.fill(tarotFrame(0, 0, look.width, look.rim, look.rim / 2), with: .color(gold))
            let mark: Path = caseSpade(look.width / 2, look.markY, look.markR)
            g.fill(mark, with: .color(SceneInk.cream.color))
        }
        .frame(width: width, height: width * look.tall / look.width)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/* ---------- 收進去的牌 ---------- */

/// 去過的一站變成的那張牌。畫面是 TarotFaces.swift 的 StopFace
struct VisitedCard: Hashable {
    let name: String
    /// 場景圖。nil 就放種類圖示
    let scene: String?
    let icon: IconKey

    /// 不是一站的牌（成就頁）：自己給名字和圖
    init(name: String, scene: String?, icon: IconKey) {
        self.name = name
        self.scene = scene
        self.icon = icon
    }

    init(_ it: Stop, _ trip: Trip) {
        self.name = it.n
        self.scene = stopScene(it, trip)
        self.icon = iconKeyOf(c: it.c, ic: it.ic, mine: it.mine)
    }

    init(_ it: BasketItem, scene: String?) {
        self.name = it.n
        self.scene = scene
        self.icon = iconKeyOf(c: it.c, ic: it.ic, mine: nil)
    }
}

/// 到站那一下，箱子裡先前就有的牌：這趟去過的站裡最後面的兩張。id 是正要收的那一站，不算
func cardsInCase(_ trip: Trip, except id: String) -> [VisitedCard] {
    let been: [Found] = allItems(trip).filter { (x: Found) -> Bool in
        return x.it.status == .pulled && x.it.id != id
    }
    return been.suffix(2).map { (x: Found) -> VisitedCard in VisitedCard(x.it, trip) }
}
