// 十九張牌面的插畫：扁平色塊，不畫人、不寫字，顏色用場景圖的 SceneInk。
// 每張畫在 120×150 的格子裡，座標照樣張一筆一筆搬。會動的那幾筆記著自己怎麼動，照時間算出現在的樣子。
import SwiftUI

/// 一筆：形狀加顏色
struct TarotPaint {
    let path: Path
    let color: Color
}

/// 插畫的小動作
enum TarotMove: Hashable {
    /// 慢慢轉，幾秒一圈
    case spin(Double)
    case twinkle, steam, sway, cloud, wave, flame, flameDown, inch, glow
    /// 門簾，晚幾秒開始
    case noren(Double)
}

/// 一起動的一組
struct TarotMark {
    let paints: [TarotPaint]
    let move: TarotMove?
    /// 跟著火箭上下（選中時往上飛）
    let rides: Bool
    /// 早幾秒開始，同一張裡的星星才不會一起眨
    var ahead: Double = 0
    /// 轉、縮放的中心
    let pivot: CGPoint

    init(_ paints: [TarotPaint], move: TarotMove? = nil, rides: Bool = false) {
        self.paints = paints
        self.move = move
        self.rides = rides
        var box: CGRect = CGRect.null
        for p in paints {
            box = box.union(p.path.boundingRect)
        }
        guard !box.isNull else {
            self.pivot = CGPoint.zero
            return
        }
        let at: UnitPoint
        switch move {
        case .sway?: at = UnitPoint(x: 0.1, y: 1)
        case .flame?: at = UnitPoint.bottom
        case .flameDown?, .noren?: at = UnitPoint.top
        default: at = UnitPoint.center
        }
        self.pivot = CGPoint(x: box.minX + box.width * at.x, y: box.minY + box.height * at.y)
    }
}

/// 畫圖的零件，名字和參數照樣張
enum TarotDraw {
    static func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: SceneInk, _ r: Double = 0) -> TarotPaint {
        let box: CGRect = CGRect(x: x, y: y, width: w, height: h)
        let round: CGFloat = min(CGFloat(r), box.width / 2, box.height / 2)
        return TarotPaint(path: Path(roundedRect: box, cornerRadius: round), color: c.color)
    }

    static func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ c: SceneInk) -> TarotPaint {
        return TarotPaint(path: ovalPath(x, y, rx, ry), color: c.color)
    }

    static func ring(_ x: Double, _ y: Double, _ r: Double, _ w: Double, _ c: SceneInk) -> TarotPaint {
        return TarotPaint(path: ovalPath(x, y, r, r).strokedPath(StrokeStyle(lineWidth: w)), color: c.color)
    }

    static func fill(_ d: String, _ c: SceneInk) -> TarotPaint {
        return TarotPaint(path: svgPath(d), color: c.color)
    }

    static func line(_ d: String, _ w: Double, _ c: SceneInk) -> TarotPaint {
        let style: StrokeStyle = StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round)
        return TarotPaint(path: svgPath(d).strokedPath(style), color: c.color)
    }

    /// 放射光：n 道，從 r1 到 r2
    static func ray(_ x: Double, _ y: Double, _ r1: Double, _ r2: Double, _ n: Int, _ c: SceneInk) -> TarotPaint {
        var path: Path = Path()
        let half: Double = Double.pi / Double(n) * 0.5
        for i in 0..<n {
            let a: Double = Double(i) / Double(n) * Double.pi * 2
            path.move(to: polar(x, y, r1, a - half))
            path.addLine(to: polar(x, y, r2, a - half * 0.9))
            path.addLine(to: polar(x, y, r2, a + half * 0.9))
            path.addLine(to: polar(x, y, r1, a + half))
            path.closeSubpath()
        }
        return TarotPaint(path: path, color: c.color)
    }

    static func star(_ x: Double, _ y: Double, _ r: Double, _ c: SceneInk) -> TarotPaint {
        return TarotPaint(path: starPath(x, y, r), color: c.color)
    }

    /// 四角星
    static func starPath(_ x: Double, _ y: Double, _ r: Double) -> Path {
        let mid: CGPoint = CGPoint(x: x, y: y)
        var path: Path = Path()
        path.move(to: CGPoint(x: x, y: y - r))
        path.addQuadCurve(to: CGPoint(x: x + r, y: y), control: mid)
        path.addQuadCurve(to: CGPoint(x: x, y: y + r), control: mid)
        path.addQuadCurve(to: CGPoint(x: x - r, y: y), control: mid)
        path.addQuadCurve(to: CGPoint(x: x, y: y - r), control: mid)
        path.closeSubpath()
        return path
    }

    static func ovalPath(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> Path {
        return Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
    }

    static func bg(_ c: SceneInk) -> TarotPaint {
        return rect(-20, -20, 160, 180, c)
    }

    /// 月亮：一個圓，再蓋一個底色的圓
    static func moon(_ x: Double, _ y: Double, _ r: Double, _ c: SceneInk, _ behind: SceneInk) -> [TarotPaint] {
        return [oval(x, y, r, r, c), oval(x + r * 0.45, y - r * 0.15, r * 0.85, r * 0.85, behind)]
    }

    /// 行李箱
    static func suit(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: SceneInk) -> [TarotPaint] {
        let left: Double = x + w * 0.32
        let right: Double = x + w * 0.68
        var handle: Path = Path()
        handle.move(to: CGPoint(x: left, y: y))
        handle.addLine(to: CGPoint(x: left, y: y - 9))
        handle.addLine(to: CGPoint(x: right, y: y - 9))
        handle.addLine(to: CGPoint(x: right, y: y))
        let style: StrokeStyle = StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)  // domy-ignore: 插畫的線
        return [
            TarotPaint(path: handle.strokedPath(style), color: SceneInk.brown.color),
            rect(x, y, w, h, c, 5),
            rect(x + w * 0.2, y, 3, h, .brown),
            rect(x + w * 0.8 - 3, y, 3, h, .brown),
            oval(x + 6, y + h + 2, 3, 3, .brown),
            oval(x + w - 6, y + h + 2, 3, 3, .brown),
        ]
    }

    private static func polar(_ x: Double, _ y: Double, _ r: Double, _ a: Double) -> CGPoint {
        return CGPoint(x: x + r * cos(a), y: y + r * sin(a))
    }

    // MARK: 照時間畫

    /// 來回一趟：0 → 1 → 0
    private static func wave(_ seconds: Double, _ period: Double) -> Double {
        return (1 - cos(seconds / period * 2 * Double.pi)) / 2
    }

    /// t 是開始動了幾秒，nil 是靜態。launch 是火箭往上飛的進度，沒在飛是 nil
    static func draw(_ marks: [TarotMark], in base: GraphicsContext, t: Double?, launch: Double?) {
        for m in marks {
            var g: GraphicsContext = base
            if let t {
                if m.rides { g.translateBy(x: 0, y: ride(t, launch)) }
                if let move = m.move { pose(move, m.pivot, t + m.ahead, &g) }
            }
            for p in m.paints {
                g.fill(p.path, with: .color(p.color))
            }
        }
    }

    private static func ride(_ t: Double, _ launch: Double?) -> CGFloat {
        guard let k = launch else { return -6 * wave(t, 1.8) }
        if k < 0.2 { return 5 * k / 0.2 }
        return 5 - 195 * TarotEase.launch.at((k - 0.2) / 0.8)
    }

    private static func pose(_ move: TarotMove, _ pivot: CGPoint, _ t: Double, _ g: inout GraphicsContext) {
        g.translateBy(x: pivot.x, y: pivot.y)
        switch move {
        case .spin(let seconds):
            g.rotate(by: Angle.degrees(t / seconds * 360))
        case .twinkle:
            let k: Double = wave(t, 3.4)
            g.scaleBy(x: 1 - 0.55 * k, y: 1 - 0.55 * k)
            g.opacity *= 1 - 0.5 * k
        case .steam:
            let k: Double = wave(t, 2.8)
            g.translateBy(x: 0, y: 2 - 6 * k)
            g.concatenate(skew(4 * k))
            g.opacity *= 0.95 - 0.4 * k
        case .sway:
            g.rotate(by: Angle.degrees(-4 + 10 * wave(t, 3.2)))
        case .cloud:
            g.translateBy(x: 12 * wave(t, 9), y: 0)
        case .wave:
            g.translateBy(x: 12 * wave(t, 4), y: 0)
        case .flame, .flameDown:
            let k: Double = wave(t, 0.5)
            g.scaleBy(x: 1 - 0.12 * k, y: 1 + 0.14 * k)
        case .noren(let late):
            let k: Double = wave(t + late, 2.6)
            g.concatenate(skew(5 * k))
            g.scaleBy(x: 1, y: 1 - 0.04 * k)
        case .inch:
            let k: Double = wave(t, 3)
            g.translateBy(x: 5 * k, y: 0)
            g.scaleBy(x: 1 + 0.04 * k, y: 1)
        case .glow:
            g.opacity *= 1 - 0.4 * wave(t, 2.2)
        }
        g.translateBy(x: -pivot.x, y: -pivot.y)
    }

    private static func skew(_ degrees: Double) -> CGAffineTransform {
        return CGAffineTransform(a: 1, b: 0, c: CGFloat(tan(degrees * Double.pi / 180)), d: 1, tx: 0, ty: 0)
    }
}

/// 做好的插畫留著，不必每次重建形狀
@MainActor
enum TarotShelf {
    private static var made: [TarotArtKey: [TarotMark]] = [:]

    static func marks(_ key: TarotArtKey) -> [TarotMark] {
        if let done = made[key] { return done }
        var list: [TarotMark] = TarotScenes.marks(key)
        // 樣張的規則：會動的第 2、4…組早 1.3 秒，第 3、6…組早 2.2 秒（只有星星）
        var order: Int = 0
        for i in list.indices where list[i].move != nil {
            order += 1
            guard list[i].move == TarotMove.twinkle else { continue }
            if order % 3 == 0 {
                list[i].ahead = 2.2
            } else if order % 2 == 0 {
                list[i].ahead = 1.3
            }
        }
        made[key] = list
        return list
    }
}

private enum TarotScenes {
    private typealias D = TarotDraw

    private static func still(_ paints: TarotPaint...) -> TarotMark {
        return TarotMark(paints)
    }

    private static func stillAll(_ paints: [TarotPaint]) -> TarotMark {
        return TarotMark(paints)
    }

    private static func moving(_ move: TarotMove, _ paints: TarotPaint...) -> TarotMark {
        return TarotMark(paints, move: move)
    }

    private static func riding(_ paints: TarotPaint...) -> TarotMark {
        return TarotMark(paints, rides: true)
    }

    private static func star(_ x: Double, _ y: Double, _ r: Double, _ c: SceneInk) -> TarotMark {
        return TarotMark([D.star(x, y, r, c)], move: .twinkle)
    }

    private static func rays(_ x: Double, _ y: Double, _ r1: Double, _ r2: Double, _ n: Int, _ c: SceneInk) -> TarotMark {
        return TarotMark([D.ray(x, y, r1, r2, n, c)], move: .spin(60))
    }

    static func marks(_ key: TarotArtKey) -> [TarotMark] {
        switch key {
        case .solo: return solo()
        case .couple: return couple()
        case .family: return family()
        case .friends: return friends()
        case .eat: return eat()
        case .rest: return rest()
        case .fun: return fun()
        case .see: return see()
        case .street: return street()
        case .local: return local()
        case .famous: return famous()
        case .fine: return fine()
        case .cheap: return cheap()
        case .mid: return mid()
        case .nice: return nice()
        case .lux: return lux()
        case .slow: return slow()
        case .steady: return steady()
        case .fast: return fast()
        }
    }

    // MARK: 跟誰

    private static func solo() -> [TarotMark] {
        return [
            still(D.bg(.orange)),
            rays(60, 48, 24, 130, 16, .yellow),
            still(D.oval(60, 48, 20, 20, .cream), D.fill("M-5 118Q60 92 125 118V160H-5Z", .green)),
            stillAll(D.suit(40, 82, 40, 46, .brick)),
        ]
    }

    private static func couple() -> [TarotMark] {
        return [
            still(D.bg(.night)),
            stillAll(D.moon(60, 36, 19, .yellow, .night)),
            star(22, 30, 6, .cream),
            star(98, 52, 5, .cream),
            star(26, 66, 4, .cream),
            still(D.fill("M-5 122H125V160H-5Z", .purple)),
            stillAll(D.suit(24, 84, 34, 40, .pink)),
            stillAll(D.suit(62, 76, 36, 48, .orange)),
        ]
    }

    private static func family() -> [TarotMark] {
        return [
            still(D.bg(.sky)),
            moving(.cloud, D.oval(28, 36, 16, 10, .cream), D.oval(42, 32, 14, 12, .cream)),
            moving(
                .sway, D.line("M88 60Q80 80 78 96", 2, .brown), D.oval(88, 42, 16, 19, .brick),
                D.fill("M84 60H92L88 55Z", .brick)),
            still(D.rect(-5, 122, 130, 40, .leaf)),
            stillAll(D.suit(20, 74, 40, 50, .yellow)),
            stillAll(D.suit(68, 98, 24, 26, .orange)),
        ]
    }

    private static func friends() -> [TarotMark] {
        return [
            still(D.bg(.brick)),
            rays(60, 60, 10, 130, 14, .orange),
            still(D.rect(-5, 122, 130, 40, .brown)),
            stillAll(D.suit(12, 92, 28, 32, .sky)),
            stillAll(D.suit(80, 88, 30, 36, .yellow)),
            stillAll(D.suit(36, 78, 46, 46, .cream)),
            stillAll(D.suit(42, 46, 34, 22, .leaf)),
        ]
    }

    // MARK: 最想做什麼

    private static func rest() -> [TarotMark] {
        let steam: String = "M42 84Q36 74 42 66T42 48M60 80Q54 70 60 62T60 42M78 84Q72 74 78 66T78 50"
        return [
            still(D.bg(.night)),
            stillAll(D.moon(84, 30, 14, .yellow, .night)),
            star(24, 28, 5, .cream),
            star(48, 48, 4, .cream),
            moving(.steam, D.line(steam, 4, .cream)),
            still(
                D.oval(60, 116, 54, 24, .roof), D.oval(60, 112, 44, 17, .sky),
                D.oval(16, 122, 14, 10, .purple), D.oval(104, 124, 15, 11, .purple)),
        ]
    }

    private static func eat() -> [TarotMark] {
        return [
            still(D.bg(.yellow)),
            rays(60, 72, 20, 140, 16, .orange),
            moving(.steam, D.line("M48 58Q42 48 48 40T48 24M66 58Q60 48 66 40T66 24", 4, .cream)),
            still(
                D.line("M74 74L104 34M82 76L112 42", 4, .brown), D.oval(60, 80, 42, 13, .cream),
                D.oval(60, 80, 36, 9, .orange), D.oval(48, 79, 9, 5, .cream), D.oval(48, 79, 4, 3, .yellow),
                D.rect(62, 73, 16, 7, .green, 2)),
            still(
                D.fill("M18 82H102Q98 124 74 126H46Q22 124 18 82Z", .brick), D.rect(44, 124, 32, 7, .brown, 2),
                D.line("M30 96L38 106L46 96L54 106L62 96L70 106L78 96L86 106L92 98", 3, .yellow)),
        ]
    }

    private static func fun() -> [TarotMark] {
        return [
            still(D.bg(.purple)),
            star(18, 26, 6, .yellow),
            star(104, 24, 5, .cream),
            still(D.line("M60 70L34 134M60 70L86 134", 5, .brown)),
            // 摩天輪：輪框、輻條、八個車廂一起轉
            moving(
                .spin(26), D.ring(60, 68, 40, 4, .cream),
                D.line("M20 68H100M60 28V108M32 40L88 96M88 40L32 96", 2.5, .cream),
                D.oval(20, 68, 8, 8, .yellow), D.oval(100, 68, 8, 8, .yellow),
                D.oval(60, 28, 8, 8, .brick), D.oval(60, 108, 8, 8, .brick),
                D.oval(32, 40, 8, 8, .sky), D.oval(88, 96, 8, 8, .sky),
                D.oval(88, 40, 8, 8, .orange), D.oval(32, 96, 8, 8, .orange)),
            still(D.oval(60, 68, 7, 7, .yellow), D.rect(-5, 130, 130, 30, .night)),
        ]
    }

    private static func see() -> [TarotMark] {
        return [
            still(D.bg(.sky), D.oval(88, 38, 16, 16, .yellow)),
            rays(88, 38, 20, 30, 12, .yellow),
            still(
                D.fill("M-10 130L48 40L106 130Z", .night), D.fill("M48 40L66 68L56 64L48 74L40 64L30 68Z", .cream),
                D.fill("M50 130L92 74L140 130Z", .purple), D.rect(-5, 120, 130, 40, .green)),
            still(
                D.rect(36, 92, 5, 44, .brick), D.rect(79, 92, 5, 44, .brick),
                D.fill("M26 82Q60 90 94 82V91H26Z", .brick), D.rect(33, 100, 54, 5, .brick)),
        ]
    }

    // MARK: 吃

    private static func street() -> [TarotMark] {
        var food: [TarotPaint] = []
        for x in [30.0, 46.0, 62.0, 78.0] {
            food.append(D.oval(x + 6, 88, 6, 6, .orange))
            food.append(D.oval(x + 6, 78, 5, 5, .brick))
        }
        var awning: [TarotPaint] = []
        for i in 0..<6 {
            let x: Int = 12 + i * 16
            let d: String = "M\(x) 42H\(x + 16)V60Q\(x + 8) 72 \(x) 60Z"
            awning.append(D.fill(d, i % 2 == 1 ? .cream : .brick))
        }
        return [
            still(D.bg(.night)),
            star(24, 22, 5, .yellow),
            star(98, 26, 4, .cream),
            star(62, 16, 4, .cream),
            still(D.rect(20, 66, 5, 64, .brown), D.rect(95, 66, 5, 64, .brown), D.rect(24, 66, 72, 34, .yellow)),
            stillAll(food),
            stillAll(awning),
            still(D.rect(14, 98, 92, 32, .brick, 3), D.rect(14, 98, 92, 7, .orange), D.rect(-5, 130, 130, 30, .roof)),
        ]
    }

    private static func local() -> [TarotMark] {
        return [
            still(D.bg(.leaf), D.oval(98, 34, 13, 13, .yellow), D.fill("M8 58L60 30L112 58Z", .roof)),
            still(D.rect(18, 56, 84, 76, .cream), D.rect(40, 76, 40, 56, .brown)),
            moving(.noren(0), D.rect(38, 72, 14, 24, .night)),
            moving(.noren(0.3), D.rect(53, 72, 14, 24, .night)),
            moving(.noren(0.6), D.rect(68, 72, 14, 24, .night)),
            still(
                D.rect(24, 76, 10, 14, .yellow), D.rect(86, 76, 10, 14, .yellow), D.oval(28, 110, 8, 10, .brick),
                D.rect(26, 97, 4, 4, .brown), D.rect(-5, 130, 130, 30, .green)),
        ]
    }

    private static func famous() -> [TarotMark] {
        return [
            still(D.bg(.brick)),
            rays(60, 92, 20, 150, 18, .orange),
            star(60, 34, 20, .yellow),
            star(28, 48, 7, .cream),
            star(92, 48, 7, .cream),
            still(
                D.oval(60, 70, 5, 5, .yellow), D.fill("M22 112Q22 74 60 74Q98 74 98 112Z", .cream),
                D.line("M34 104Q36 86 52 82", 3.5, .yellow), D.rect(14, 112, 92, 8, .yellow, 4),
                D.fill("M36 120H84L78 130H42Z", .brown)),
        ]
    }

    private static func fine() -> [TarotMark] {
        return [
            still(D.bg(.purple)),
            star(60, 24, 9, .yellow),
            star(28, 38, 5, .cream),
            star(94, 40, 5, .cream),
            still(
                D.fill("M22 52H50Q52 84 36 86Q20 84 22 52Z", .cream), D.fill("M23 64H49Q48 84 36 84Q24 84 23 64Z", .brick),
                D.rect(34.5, 84, 3, 32, .cream), D.oval(36, 118, 12, 3, .cream), D.rect(80, 74, 9, 44, .cream)),
            moving(
                .flame, D.fill("M84 52Q94 66 84.5 73Q75 66 84 52Z", .orange),
                D.fill("M84 60Q89 68 84.5 72Q80 68 84 60Z", .yellow)),
            still(D.rect(74, 116, 21, 5, .yellow, 2), D.rect(-5, 120, 130, 40, .night)),
        ]
    }

    // MARK: 住

    private static func cheap() -> [TarotMark] {
        return [
            still(D.bg(.night)),
            stillAll(D.moon(90, 30, 13, .yellow, .night)),
            star(26, 28, 6, .cream),
            star(56, 20, 4, .cream),
            star(20, 60, 4, .yellow),
            still(
                D.fill("M-5 116Q60 100 125 116V160H-5Z", .green), D.fill("M60 52L104 126H16Z", .orange),
                D.fill("M60 52L74 126H46Z", .brown)),
            moving(.glow, D.fill("M60 74L68 126H52Z", .yellow)),
            still(D.line("M60 52L55 45M60 52L65 45", 3, .cream)),
        ]
    }

    private static func mid() -> [TarotMark] {
        var windows: [TarotPaint] = []
        for r in 0..<4 {
            for c in 0..<3 {
                let x: Double = 41 + Double(c) * 15
                let y: Double = 50 + Double(r) * 16
                windows.append(D.rect(x, y, 9, 10, (r + c) % 3 == 0 ? .yellow : .night))
            }
        }
        return [
            still(D.bg(.sky)),
            moving(.cloud, D.oval(24, 34, 13, 8, .cream), D.oval(36, 30, 11, 9, .cream)),
            still(D.rect(34, 34, 54, 98, .cream), D.rect(34, 34, 54, 8, .brick)),
            stillAll(windows),
            still(
                D.rect(53, 114, 16, 18, .brown), D.oval(14, 122, 14, 18, .green), D.oval(106, 120, 15, 20, .green),
                D.rect(-5, 130, 130, 30, .leaf)),
        ]
    }

    private static func nice() -> [TarotMark] {
        let leaves: String =
            "M96 58Q74 46 66 62Q82 56 96 58Q80 64 78 78Q88 64 96 58Q112 62 114 76Q118 54 96 58Q106 40 90 40Q96 48 96 58Z"
        return [
            still(D.bg(.orange), D.oval(60, 72, 24, 24, .yellow)),
            rays(60, 72, 28, 120, 16, .pink),
            still(D.rect(-5, 92, 130, 60, .sky)),
            moving(.wave, D.line("M10 104H36M80 100H112M20 142H44", 3, .cream)),
            still(
                D.line("M92 124Q88 90 96 58", 5, .brown), D.fill(leaves, .green),
                D.fill("M-5 126Q50 110 125 128V160H-5Z", .yellow), D.fill("M18 122L26 98L31 100L26 116H58V122Z", .brick),
                D.rect(22, 122, 4, 8, .brown), D.rect(52, 122, 4, 8, .brown)),
        ]
    }

    private static func lux() -> [TarotMark] {
        return [
            still(D.bg(.purple)),
            rays(60, 60, 10, 140, 18, .pink),
            star(60, 20, 10, .yellow),
            still(D.rect(26, 64, 68, 68, .cream), D.rect(14, 54, 18, 78, .yellow), D.rect(88, 54, 18, 78, .yellow)),
            still(
                D.fill("M10 56L23 34L36 56ZM84 56L97 34L110 56Z", .brick), D.fill("M40 64L60 40L80 64Z", .brick),
                D.rect(40, 74, 10, 15, .night, 5), D.rect(55, 74, 10, 15, .night, 5), D.rect(70, 74, 10, 15, .night, 5)),
            still(
                D.rect(19, 68, 8, 13, .night, 4), D.rect(93, 68, 8, 13, .night, 4),
                D.fill("M48 132V110Q48 98 60 98Q72 98 72 110V132Z", .brown), D.rect(-5, 130, 130, 30, .green)),
        ]
    }

    // MARK: 步調

    private static func slow() -> [TarotMark] {
        let body: String = "M12 122Q14 108 34 108H84Q90 108 92 94Q94 82 104 84Q112 88 106 102Q102 122 88 122Z"
        return [
            still(D.bg(.leaf), D.oval(94, 32, 14, 14, .yellow)),
            rays(94, 32, 18, 27, 12, .yellow),
            still(D.fill("M-5 118Q60 106 125 118V160H-5Z", .green)),
            moving(
                .inch, D.fill(body, .cream), D.line("M98 86L94 70M106 86L110 70", 3, .cream),
                D.oval(94, 69, 3, 3, .brown), D.oval(110, 69, 3, 3, .brown), D.oval(54, 84, 31, 30, .brick),
                D.oval(56, 86, 21, 20, .orange), D.oval(58, 88, 12, 11, .brick), D.oval(60, 89, 5, 5, .yellow)),
        ]
    }

    private static func steady() -> [TarotMark] {
        let bike: String =
            "M32 108L48 78H78L88 108M48 78L60 108H32M60 108L78 78M78 78L74 66H86M48 78L45 70M38 70H52"
        return [
            still(
                D.bg(.sky), D.oval(60, 48, 24, 24, .yellow), D.fill("M-5 96Q30 66 66 94T125 84V160H-5Z", .leaf),
                D.fill("M-5 126H125V160H-5Z", .green)),
            still(
                D.oval(32, 108, 19, 19, .cream), D.ring(32, 108, 19, 5, .brown), D.oval(88, 108, 19, 19, .cream),
                D.ring(88, 108, 19, 5, .brown), D.line(bike, 4.5, .brick), D.rect(38, 66, 16, 5, .brown, 2)),
        ]
    }

    private static func fast() -> [TarotMark] {
        let flame: TarotMark = TarotMark(
            [
                D.fill("M46 104H74Q74 128 60 146Q46 128 46 104Z", .orange),
                D.fill("M53 104H67Q67 120 60 130Q53 120 53 104Z", .yellow),
            ],
            move: .flameDown, rides: true)
        return [
            still(D.bg(.night)),
            rays(60, 150, 20, 190, 14, .purple),
            star(22, 34, 6, .yellow),
            star(100, 28, 5, .cream),
            star(96, 70, 4, .yellow),
            star(18, 78, 4, .cream),
            flame,
            riding(
                D.fill("M38 92L26 116L44 108ZM82 92L94 116L76 108Z", .brick), D.fill("M60 20Q84 44 80 104H40Q36 44 60 20Z", .cream),
                D.fill("M60 20Q72 31 76.5 48H43.5Q48 31 60 20Z", .brick), D.oval(60, 66, 10, 10, .brown),
                D.oval(60, 66, 7, 7, .sky)),
        ]
    }
}
