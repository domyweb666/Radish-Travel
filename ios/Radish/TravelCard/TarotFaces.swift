// 旅行牌的長相：牌背、十九張牌面、合成的身份牌。每張都畫在 160×236 的格子裡，外面給多寬就縮放到多寬。
// 牌框和字是靜的，只畫一次；會動的插畫自己一層，牌正面朝上、在畫面上時才照時間重畫。
import SwiftUI

/// 插畫的時鐘。nil 或 paused 就是靜態
struct TarotClock: Equatable {
    var born: TimeInterval
    /// 被留下的那一刻：過一下插畫加快、火箭升空
    var picked: TimeInterval? = nil
    var paused: Bool = false

    private func after(_ now: TimeInterval, _ since: TimeInterval) -> Double {
        let e: Double = max(0, now - since)
        return min(e, TarotTime.riseFlash) + max(0, e - TarotTime.riseFlash) * TarotTime.hurry
    }

    func seconds(_ now: TimeInterval) -> Double {
        guard let picked, now > picked else { return max(0, now - born) }
        return max(0, picked - born) + after(now, picked)
    }

    func launch(_ now: TimeInterval) -> Double? {
        guard let picked, now > picked else { return nil }
        return min(1, after(now, picked) / TarotTime.launch)
    }
}

/// 牌的外形：圓角跟著牌寬
struct TarotCorner: Shape {
    func path(in rect: CGRect) -> Path {
        let round: CGFloat = rect.width * TarotSize.corner
        return Path(roundedRect: rect, cornerRadius: round)
    }
}

/// 牌框裡那個拱形
private let tarotArch: Path = svgPath("M16 194V72Q16 32 80 32Q144 32 144 72V194Z")
/// 同一個拱形拉高到 18 到 218，牌放很小、不寫站名時用
private let tarotTallArch: Path = svgPath("M16 218V67Q16 18 80 18Q144 18 144 67V218Z")

/// 圓角方塊，牌框和行李箱（Components/CaseArt.swift）都用
func tarotFrame(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ round: CGFloat) -> Path {
    return Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: round)
}

/// 牌底、兩道框、上面的號碼、下面的名字。沒有號碼的（去過的站）上面換成一顆星
private func tarotDrawFrame(_ g: GraphicsContext, number: String, name: String) {
    g.fill(Path(CGRect(x: 0, y: 0, width: TarotSize.cardW, height: TarotSize.cardH)), with: .color(SceneInk.cream.color))
    g.stroke(tarotFrame(6, 6, 148, 224, 6), with: .color(SceneInk.brown.color), style: StrokeStyle(lineWidth: 1.5))  // domy-ignore: 牌面的線
    g.stroke(tarotFrame(9.5, 9.5, 141, 217, 4), with: .color(SceneInk.orange.color), style: StrokeStyle(lineWidth: 1))  // domy-ignore: 牌面的線
    let ink: Color = SceneInk.brown.color
    if number.isEmpty {
        g.fill(TarotDraw.starPath(80, 20.5, 6), with: .color(SceneInk.orange.color))
    } else {
        g.draw(Text(number).font(TarotFont.number).foregroundStyle(ink), at: CGPoint(x: 80, y: 20.5), anchor: .center)
        g.fill(TarotDraw.starPath(58, 20.5, 4), with: .color(SceneInk.orange.color))
        g.fill(TarotDraw.starPath(102, 20.5, 4), with: .color(SceneInk.orange.color))
    }
    let font: Font = name.count > 7 ? TarotFont.longName : TarotFont.name
    let label: GraphicsContext.ResolvedText = g.resolve(Text(name).font(font).foregroundStyle(ink))
    let long: CGSize = label.measure(in: CGSize(width: TarotSize.cardW * 10, height: TarotSize.cardH))
    // 自己取的名字可能很長：縮到框裡放得下，不換行
    let fit: CGFloat = min(1, TarotSize.nameWidth / max(1, long.width))
    var line: GraphicsContext = g
    line.translateBy(x: 80, y: TarotSize.nameY)
    line.scaleBy(x: fit, y: fit)
    line.draw(label, at: CGPoint.zero, anchor: .center)
}

/// 把 160×236 的格子放大到畫布大小
private func tarotScaled(_ g: GraphicsContext, _ size: CGSize) -> GraphicsContext {
    var out: GraphicsContext = g
    out.scaleBy(x: size.width / TarotSize.cardW, y: size.height / TarotSize.cardH)
    return out
}

/// 牌背：磚紅底、滿版小星星、中間一只牌做的行李箱，跟 app 圖示同一只（形狀在 Components/CaseArt.swift）。
/// 樣張在 .uiux/15-改名Deckaway-2026-12-28/（C 組），數值照它的 draw.py 搬
struct TarotBack: View {
    /// 一格一格錯開的小星星，中間圓框那塊空著
    private static let dots: [Path] = {
        var out: [Path] = []
        for row in 0..<9 {
            let y: Double = 118 + Double(row - 4) * 23.5
            for col in 0..<6 {
                let shift: Double = row % 2 == 0 ? 10.5 : 0
                let x: Double = 80 + (Double(col) - 2.5) * 21 + shift
                let dx: Double = (x - 80) / 46
                let dy: Double = (y - 118) / 52
                if x > 24, x < 136, dx * dx + dy * dy > 1 { out.append(caseStar(x, y, 5.5)) }
            }
        }
        return out
    }()
    private static let disc: Path = TarotDraw.ovalPath(80, 118, 42, 42)

    var body: some View {
        let dots: [Path] = TarotBack.dots
        let disc: Path = TarotBack.disc
        Canvas { (context: inout GraphicsContext, size: CGSize) in
            let g: GraphicsContext = tarotScaled(context, size)
            let gold: Color = SceneInk.yellow.color
            let cream: Color = SceneInk.cream.color
            let brick: Color = SceneInk.brick.color
            // 外面一圈米色，放在深藍底上邊緣才清楚
            g.fill(Path(CGRect(x: 0, y: 0, width: TarotSize.cardW, height: TarotSize.cardH)), with: .color(cream))
            g.fill(tarotFrame(6, 6, 148, 224, 7), with: .color(brick))
            g.stroke(tarotFrame(11, 11, 138, 214, 4), with: .color(gold), style: StrokeStyle(lineWidth: 2))  // domy-ignore: 牌面的線
            g.stroke(tarotFrame(15.5, 15.5, 129, 205, 2), with: .color(SceneInk.orange.color), style: StrokeStyle(lineWidth: 1))  // domy-ignore: 牌面的線
            for dot in dots { g.fill(dot, with: .color(SceneInk.orange.color)) }
            g.fill(disc, with: .color(SceneInk.night.color))
            g.stroke(disc, with: .color(gold), style: StrokeStyle(lineWidth: 2.5))  // domy-ignore: 牌面的線
            var bag: GraphicsContext = g
            bag.translateBy(x: 80, y: 120)
            bag.scaleBy(x: 0.074, y: 0.074)
            CaseShape.draw(bag, trunk: cream, metal: gold, mark: SceneInk.night.color)
        }
        .clipShape(TarotCorner())
        .accessibilityHidden(true)
    }
}

/// 只在該動的時候才照時間重畫的畫布。t 是動了幾秒，靜態是 nil
private struct TarotLive: View {
    let clock: TarotClock?
    let draw: (GraphicsContext, CGSize, Double?, Double?) -> Void

    var body: some View {
        if let clock, !clock.paused {
            // 平常一秒 30 格就夠；被留下的那張插畫加快，照螢幕的速度畫
            let gap: Double? = clock.picked == nil ? TarotTime.artFrame : nil
            TimelineView(.animation(minimumInterval: gap, paused: false)) { timeline in
                let now: TimeInterval = timeline.date.timeIntervalSinceReferenceDate
                canvas(clock.seconds(now), clock.launch(now))
            }
        } else {
            canvas(nil, nil)
        }
    }

    private func canvas(_ t: Double?, _ launch: Double?) -> some View {
        let draw: (GraphicsContext, CGSize, Double?, Double?) -> Void = self.draw
        return Canvas { (context: inout GraphicsContext, size: CGSize) in
            draw(context, size, t, launch)
        }
    }
}

/// 一張牌面
struct TarotFace: View {
    let art: TarotArtKey
    var clock: TarotClock? = nil

    var body: some View {
        let number: String = art.numeral
        let name: String = art.name
        let marks: [TarotMark] = TarotShelf.marks(art)
        ZStack {
            Canvas { (context: inout GraphicsContext, size: CGSize) in
                tarotDrawFrame(tarotScaled(context, size), number: number, name: name)
            }
            TarotLive(clock: clock) { (context: GraphicsContext, size: CGSize, t: Double?, launch: Double?) in
                let card: GraphicsContext = tarotScaled(context, size)
                var g: GraphicsContext = card
                g.clip(to: tarotArch)
                g.translateBy(x: 16, y: 32)
                g.scaleBy(x: 1.0667, y: 1.08)
                TarotDraw.draw(marks, in: g, t: t, launch: launch)
                card.stroke(tarotArch, with: .color(SceneInk.brown.color), style: StrokeStyle(lineWidth: 2))  // domy-ignore: 牌面的線
            }
        }
        .clipShape(TarotCorner())
        .accessibilityHidden(true)
    }
}

/// 拱形裡面那一塊，照牌寬縮放，用來裁場景圖
private struct TarotArchShape: Shape {
    let named: Bool

    func path(in rect: CGRect) -> Path {
        let k: CGFloat = rect.width / TarotSize.cardW
        let arch: Path = named ? tarotArch : tarotTallArch
        return arch.applying(CGAffineTransform(scaleX: k, y: k))
    }
}

/// 去過的一站變成的牌：跟旅行牌同一個框，拱形裡是這一站的場景圖；沒有圖就放種類圖示。
/// 用在到站那一下（PullMoment）、這趟的回顧、今日的小路。大小由外面給，比例照 TarotSize.ratio
@MainActor
struct StopFace: View {
    let card: VisitedCard
    /// 放很小、或下半插在箱子裡的時候不寫站名，拱形拉高
    var named: Bool = true

    var body: some View {
        let name: String = card.name
        let named: Bool = self.named
        let arch: Path = named ? tarotArch : tarotTallArch
        let line: CGFloat = 2  // domy-ignore: 牌面的線
        GeometryReader { (geo: GeometryProxy) in
            let k: CGFloat = geo.size.width / TarotSize.cardW
            ZStack {
                Canvas { (context: inout GraphicsContext, size: CGSize) in
                    let g: GraphicsContext = tarotScaled(context, size)
                    if named {
                        tarotDrawFrame(g, number: "", name: name)
                    } else {
                        g.fill(
                            Path(CGRect(x: 0, y: 0, width: TarotSize.cardW, height: TarotSize.cardH)),
                            with: .color(SceneInk.cream.color))
                        g.stroke(
                            tarotFrame(3, 3, 154, 230, 9), with: .color(SceneInk.brown.color),
                            style: StrokeStyle(lineWidth: line))
                    }
                    g.fill(arch, with: .color(SceneInk.sky.color))
                }
                picture(k)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipShape(TarotArchShape(named: named))
                Canvas { (context: inout GraphicsContext, size: CGSize) in
                    let g: GraphicsContext = tarotScaled(context, size)
                    g.stroke(arch, with: .color(SceneInk.brown.color), style: StrokeStyle(lineWidth: line))
                }
            }
        }
        .clipShape(TarotCorner())
        .accessibilityHidden(true)
    }

    /// 場景圖是正方形，放大到蓋滿拱形的高，左右多的裁掉
    @ViewBuilder
    private func picture(_ k: CGFloat) -> some View {
        let edge: CGFloat = (named ? 162 : 200) * k
        let mid: CGPoint = CGPoint(x: TarotSize.cardW / 2 * k, y: (named ? 113 : 118) * k)
        if let art = SceneArt(scene: card.scene) {
            art
                .frame(width: edge, height: edge)
                .position(mid)
        } else {
            CatIcon(key: card.icon)
                .scaleEffect(k * 1.4)
                .position(mid)
        }
    }
}

/// 身份牌上的一枚小圖：半徑、插畫縮多小都在牌的格子裡
private struct TarotSeal: View {
    let art: TarotArtKey
    let radius: CGFloat
    let zoom: CGFloat
    let big: Bool
    let clock: TarotClock?
    /// 牌現在多寬
    let width: CGFloat

    /// 框線會凸出圓外，畫布留大一點
    private static let room: CGFloat = 4

    var body: some View {
        let marks: [TarotMark] = TarotShelf.marks(art)
        let r: CGFloat = radius
        let zoom: CGFloat = self.zoom
        let big: Bool = self.big
        let half: CGFloat = r + TarotSeal.room
        let k: CGFloat = width / TarotSize.cardW
        TarotLive(clock: clock) { (context: GraphicsContext, size: CGSize, t: Double?, launch: Double?) in
            var g: GraphicsContext = context
            g.scaleBy(x: size.width / (half * 2), y: size.height / (half * 2))
            g.translateBy(x: half, y: half)
            let disc: Path = TarotDraw.ovalPath(0, 0, Double(r), Double(r))
            var inner: GraphicsContext = g
            inner.clip(to: disc)
            // 樣張：大圖從圓心左 54、上 71 開始畫，小圖左 24、上 34
            inner.translateBy(x: big ? -54 : -24, y: big ? -71 : -34)
            inner.scaleBy(x: zoom, y: zoom)
            TarotDraw.draw(marks, in: inner, t: t, launch: launch)
            let rim: Color = big ? SceneInk.yellow.color : SceneInk.cream.color
            g.stroke(disc, with: .color(rim), style: StrokeStyle(lineWidth: 4))  // domy-ignore: 牌面的線
            if !big {
                let edge: Path = TarotDraw.ovalPath(0, 0, Double(r) + 1.5, Double(r) + 1.5)
                g.stroke(edge, with: .color(SceneInk.brown.color), style: StrokeStyle(lineWidth: 1.5))  // domy-ignore: 牌面的線
            }
        }
        .frame(width: half * 2 * k, height: half * 2 * k)
    }
}

/// 身份牌：中間大圖是「最想做什麼」，四角是其他四張。stamped 變成 true 時小圖一個一個蓋上去
struct TarotIdFace: View {
    let picks: TravelPicks
    var stamped: Bool = true
    var still: Bool = true
    var clock: TarotClock? = nil

    private struct Spot: Identifiable {
        let id: TravelQ
        let art: TarotArtKey
        let center: CGPoint
        let late: Double
    }

    private var spots: [Spot] {
        let plan: [(TravelQ, CGFloat, CGFloat, Double)] = [
            (.why, 80, 113, 0), (.who, 38, 66, 0.14), (.food, 122, 66, 0.26), (.stay, 38, 168, 0.38), (.pace, 122, 168, 0.5),
        ]
        var out: [Spot] = []
        for p in plan {
            guard let art = TarotBook.picked(p.0, picks) else { continue }
            out.append(Spot(id: p.0, art: art, center: CGPoint(x: p.1, y: p.2), late: p.3))
        }
        return out
    }

    var body: some View {
        let name: String = TarotBook.idTitle(picks) ?? ""
        let list: [Spot] = spots
        GeometryReader { (geo: GeometryProxy) in
            let k: CGFloat = geo.size.width / TarotSize.cardW
            ZStack(alignment: .topLeading) {
                Canvas { (context: inout GraphicsContext, size: CGSize) in
                    let card: GraphicsContext = tarotScaled(context, size)
                    tarotDrawFrame(card, number: "0", name: name)
                    var g: GraphicsContext = card
                    g.clip(to: tarotArch)
                    g.fill(Path(CGRect(x: 16, y: 32, width: 128, height: 162)), with: .color(SceneInk.night.color))
                    let rays: TarotPaint = TarotDraw.ray(80, 112, 40, 150, 24, .purple)
                    g.fill(rays.path, with: .color(rays.color))
                    g.fill(TarotDraw.starPath(80, 46, 8), with: .color(SceneInk.yellow.color))
                    g.fill(TarotDraw.starPath(80, 182, 7), with: .color(SceneInk.yellow.color))
                    card.stroke(tarotArch, with: .color(SceneInk.brown.color), style: StrokeStyle(lineWidth: 2))  // domy-ignore: 牌面的線
                }
                ForEach(list) { (s: Spot) in
                    let big: Bool = s.id == TravelQ.why
                    TarotSeal(
                        art: s.art, radius: big ? 45 : 21, zoom: big ? 0.9 : 0.4, big: big,
                        clock: clock, width: geo.size.width
                    )
                    .scaleEffect(stamped ? 1 : 0.001)
                    .animation(still ? nil : TarotMotion.stamp.delay(s.late), value: stamped)
                    .position(x: s.center.x * k, y: s.center.y * k)
                }
            }
        }
        .clipShape(TarotCorner())
        .accessibilityHidden(true)
    }
}

/// 小張的旅行牌，靜態。五題沒答完是牌背。寬由外面給
struct TravelMiniCard: View {
    let picks: TravelPicks

    init(picks: TravelPicks) {
        self.picks = picks
    }

    var body: some View {
        Group {
            if picks.done {
                TarotIdFace(picks: picks)
            } else {
                TarotBack()
            }
        }
        .aspectRatio(TarotSize.cardW / TarotSize.cardH, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TarotBook.idSpoken(picks).map { (t: String) -> String in "旅行牌，" + t } ?? "還沒做好的旅行牌")
        .accessibilityAddTraits(.isImage)
    }
}

/// 一張能翻的牌：正反兩面疊著，照角度露出一面。angle 0 是背面、180 是正面
struct TarotCard<Front: View>: View {
    let angle: Double
    /// 反光走到哪：-1.3 在左邊外面，1.3 在右邊外面。nil 沒有反光
    let sheen: Double?
    let lifted: Bool
    let front: Front

    init(angle: Double, sheen: Double? = nil, lifted: Bool = false, @ViewBuilder front: () -> Front) {
        self.angle = angle
        self.sheen = sheen
        self.lifted = lifted
        self.front = front()
    }

    var body: some View {
        let up: Bool = angle >= 90
        ZStack {
            TarotBack()
                .opacity(up ? 0 : 1)
            front
                .overlay { glint }
                .clipShape(TarotCorner())
                .opacity(up ? 1 : 0)
        }
        .rotation3DEffect(
            Angle.degrees(up ? angle - 180 : angle), axis: (x: 0, y: 1, z: 0), perspective: TarotSize.perspective
        )
        .background {
            // 影子只要一塊形狀，不用整張牌去算
            TarotCorner()
                .fill(TarotInk.shade.opacity(lifted ? TarotSize.shadowLiftedAlpha : TarotSize.shadowAlpha))
                .scaleEffect(x: max(0.05, abs(cos(angle * Double.pi / 180))), y: 0.97)
                .blur(radius: TarotSize.shadow)
                .offset(y: lifted ? TarotSize.shadowLifted : TarotSize.shadowDrop)
        }
    }

    @ViewBuilder
    private var glint: some View {
        if let sheen, abs(sheen) < 1.3 {
            GeometryReader { (geo: GeometryProxy) in
                let w: CGFloat = geo.size.width * 1.4
                LinearGradient(
                    stops: [
                        Gradient.Stop(color: TarotInk.glint.opacity(0), location: 0.38),
                        Gradient.Stop(color: TarotInk.glint.opacity(0.6), location: 0.49),
                        Gradient.Stop(color: TarotInk.glintWarm.opacity(0.67), location: 0.52),
                        Gradient.Stop(color: TarotInk.glintWarm.opacity(0), location: 0.62),
                    ],
                    startPoint: UnitPoint(x: 0, y: 0.4), endPoint: UnitPoint(x: 1, y: 0.6)
                )
                .frame(width: w, height: geo.size.height)
                .offset(x: -geo.size.width * 0.2 + w * CGFloat(sheen))
            }
            .allowsHitTesting(false)
        }
    }
}
