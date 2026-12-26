// 旅行牌的背景和零碎效果：慢慢轉的放射光、閃光和星星、題目逐字進場、東西依序浮上來。
import SwiftUI
import UIKit

// MARK: - 背景

/// 深藍底、放射光、七顆眨眼的星星。光是一層漸層、交給系統在背景轉，app 自己一格都不用算
struct TarotSky: UIViewRepresentable {
    let moving: Bool

    func makeUIView(context: Context) -> TarotSkyView {
        return TarotSkyView()
    }

    func updateUIView(_ view: TarotSkyView, context: Context) {
        view.moving = moving
    }
}

final class TarotSkyView: UIView {
    private let rays: CAGradientLayer = CAGradientLayer()
    private let hub: CALayer = CALayer()
    private var stars: [CAShapeLayer] = []
    /// 位置照樣張 400×860 的格子：x、y、大小
    private static let spots: [(Double, Double, Double)] = [
        (352, 196, 7), (20, 250, 4), (378, 420, 4), (18, 560, 5), (380, 640, 4), (30, 770, 4), (200, 36, 3),
    ]
    private static let box: CGSize = CGSize(width: 400, height: 860)
    private static let beams: Int = 20

    var moving: Bool = false {
        didSet {
            if moving != oldValue { refresh() }
        }
    }

    init() {
        super.init(frame: CGRect.zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        clipsToBounds = true
        let base: UIColor = UIColor(TarotInk.night)
        backgroundColor = base
        let on: CGColor = UIColor(SceneInk.night.color).withAlphaComponent(0.5).cgColor
        let off: CGColor = UIColor(SceneInk.night.color).withAlphaComponent(0).cgColor
        var colors: [CGColor] = []
        var stops: [NSNumber] = []
        for i in 0..<TarotSkyView.beams {
            let a: Double = Double(i) / Double(TarotSkyView.beams)
            let step: Double = 1 / Double(TarotSkyView.beams)
            colors.append(contentsOf: [on, on, off, off])
            stops.append(contentsOf: [
                NSNumber(value: a), NSNumber(value: a + step / 2), NSNumber(value: a + step / 2), NSNumber(value: a + step),
            ])
        }
        rays.type = .conic
        rays.startPoint = CGPoint(x: 0.5, y: 0.5)
        rays.endPoint = CGPoint(x: 0.5, y: 0)
        rays.colors = colors
        rays.locations = stops
        layer.addSublayer(rays)
        hub.backgroundColor = base.cgColor
        layer.addSublayer(hub)
        for _ in TarotSkyView.spots {
            let star: CAShapeLayer = CAShapeLayer()
            star.fillColor = UIColor(SceneInk.yellow.color).cgColor
            layer.addSublayer(star)
            stars.append(star)
        }
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0 else { return }
        let box: CGSize = TarotSkyView.box
        // 照長邊放大到蓋滿、置中
        let k: CGFloat = max(bounds.width / box.width, bounds.height / box.height)
        let dx: CGFloat = (bounds.width - box.width * k) / 2
        let dy: CGFloat = (bounds.height - box.height * k) / 2
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let mid: CGPoint = CGPoint(x: dx + 200 * k, y: dy + 300 * k)
        // 轉的時候四個角都要蓋得到
        let side: CGFloat = 1240 * k
        rays.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        rays.position = mid
        hub.bounds = CGRect(x: 0, y: 0, width: 120 * k, height: 120 * k)
        hub.cornerRadius = hub.bounds.width / 2
        hub.position = mid
        for (i, star) in stars.enumerated() {
            let s: (Double, Double, Double) = TarotSkyView.spots[i]
            star.path = TarotDraw.starPath(0, 0, s.2 * Double(k)).cgPath
            star.position = CGPoint(x: dx + CGFloat(s.0) * k, y: dy + CGFloat(s.1) * k)
        }
        CATransaction.commit()
    }

    private func refresh() {
        rays.removeAllAnimations()
        for star in stars { star.removeAllAnimations() }
        guard moving else { return }
        let slow: CAFrameRateRange = CAFrameRateRange(minimum: 10, maximum: 30, preferred: 30)
        let turn: CABasicAnimation = CABasicAnimation(keyPath: "transform.rotation.z")
        turn.fromValue = 0.0
        turn.toValue = 2 * Double.pi
        turn.duration = 160
        turn.repeatCount = Float.infinity
        turn.isRemovedOnCompletion = false
        turn.preferredFrameRateRange = slow
        rays.add(turn, forKey: "turn")
        for (i, star) in stars.enumerated() {
            let shrink: CABasicAnimation = CABasicAnimation(keyPath: "transform.scale")
            shrink.fromValue = 1.0
            shrink.toValue = 0.45
            let dim: CABasicAnimation = CABasicAnimation(keyPath: "opacity")
            dim.fromValue = 1.0
            dim.toValue = 0.5
            for one in [shrink, dim] {
                one.duration = 1.7
                one.autoreverses = true
                one.repeatCount = Float.infinity
                one.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                one.timeOffset = Double(i) * 0.7
                one.isRemovedOnCompletion = false
                one.preferredFrameRateRange = slow
            }
            star.add(shrink, forKey: "shrink")
            star.add(dim, forKey: "dim")
        }
    }
}

// MARK: - 閃光

/// 圈和星星。沒有在閃的時候停著不重畫
struct TarotBursts: View {
    let bursts: [TarotBurst]

    var body: some View {
        let list: [TarotBurst] = bursts
        TimelineView(.animation(minimumInterval: nil, paused: list.isEmpty)) { timeline in
            let now: TimeInterval = timeline.date.timeIntervalSinceReferenceDate
            Canvas { (context: inout GraphicsContext, _: CGSize) in
                for b in list {
                    TarotBursts.ring(b, now, context)
                    for s in b.sparks { TarotBursts.spark(s, b, now, context) }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private nonisolated static func ring(_ b: TarotBurst, _ now: TimeInterval, _ base: GraphicsContext) {
        let raw: Double = (now - b.start) / TarotTime.ring
        guard raw >= 0, raw < 1 else { return }
        let t: Double = TarotEase.out.at(raw)
        let k: CGFloat = CGFloat(0.95 + (b.grow - 0.95) * t)
        let w: CGFloat = b.pose.w * k
        let h: CGFloat = w * TarotSize.ratio
        var g: GraphicsContext = base
        g.opacity = 0.9 * (1 - t)
        let box: CGRect = CGRect(x: b.pose.x - w / 2, y: b.pose.y - h / 2, width: w, height: h)
        let style: StrokeStyle = StrokeStyle(lineWidth: TarotSize.ringLine * k)
        let shape: Path = Path(roundedRect: box, cornerRadius: w * TarotSize.corner)
        g.stroke(shape, with: .color(TarotInk.gold), style: style)
    }

    private nonisolated static func spark(_ s: TarotBurst.Spark, _ b: TarotBurst, _ now: TimeInterval, _ base: GraphicsContext) {
        let raw: Double = (now - b.start) / s.seconds
        guard raw > 0, raw < 1 else { return }
        let t: Double = TarotEase.out.at(raw)
        // 前半往外衝、放大，後半繼續飄、縮小往下掉一點
        let early: Bool = t < 0.45
        let p: Double = early ? t / 0.45 : (t - 0.45) / 0.55
        let far: Double = s.far * (early ? 0.7 * p : 0.7 + 0.3 * p)
        let scale: Double = early ? p : 1 - p
        let turn: Double = early ? 60 * p : 60 + 80 * p
        let drop: Double = early ? 0 : 22 * p
        let x: Double = Double(b.pose.x) + cos(s.angle) * (Double(b.pose.w) * 0.35 + far)
        let y: Double = Double(b.pose.y) + sin(s.angle) * (Double(b.pose.w) * 0.5 + far) + drop
        var g: GraphicsContext = base
        g.translateBy(x: CGFloat(x), y: CGFloat(y))
        g.rotate(by: Angle.degrees(turn))
        g.opacity = early ? 1 : 1 - p
        g.fill(TarotDraw.starPath(0, 0, s.size * scale), with: .color(s.gold ? TarotInk.gold : TarotInk.text))
    }
}

// MARK: - 題目逐字進場

/// 一個字一個字從下面彈上來。換行、旁白都照原本的字
private struct TarotLetters: TextRenderer, Animatable {
    var clock: Double

    var animatableData: Double {
        get { return clock }
        set { clock = newValue }
    }

    var displayPadding: EdgeInsets {
        return EdgeInsets(top: 0, leading: 0, bottom: TarotSize.letterRise, trailing: 0)
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        var order: Int = 0
        for line in layout {
            for run in line {
                for letter in run {
                    let raw: Double = (clock - Double(order) * TarotTime.letterStep) / TarotTime.letter
                    order += 1
                    let k: Double = TarotEase.soft.at(raw)
                    var g: GraphicsContext = context
                    g.opacity = min(1, max(0, k))
                    g.translateBy(x: 0, y: TarotSize.letterRise * CGFloat(1 - k))
                    g.draw(letter)
                }
            }
        }
    }
}

struct TarotTitle: View {
    let text: String
    let still: Bool
    var align: TextAlignment = .leading
    @State private var clock: Double = 0

    var body: some View {
        let all: Double = TarotTime.letter + TarotTime.letterStep * Double(text.count)
        let words: Text = Text(text)
            .font(T.TypeScale.title1.font.weight(.heavy))
            .foregroundStyle(TarotInk.text)
        Group {
            if still {
                words
            } else {
                words.textRenderer(TarotLetters(clock: clock))
            }
        }
        .multilineTextAlignment(align)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityLabel(text)
        .accessibilityAddTraits(.isHeader)
        .onAppear {
            withAnimation(TarotMotion.steady(all)) { clock = all }
        }
    }
}

// MARK: - 依序浮上來

/// on 變成 true 時從下面一點浮上來，order 越大越晚
struct TarotRise: ViewModifier {
    let on: Bool
    let order: Int
    let still: Bool

    func body(content: Content) -> some View {
        let wait: Double = on ? Double(order) * TarotTime.enterStep : 0
        content
            .opacity(on ? 1 : 0)
            .offset(y: on || still ? 0 : TarotSize.rise)
            .animation(still ? nil : TarotMotion.soft(TarotTime.enter).delay(wait), value: on)
    }
}

/// 畫面一出來就浮上來
struct TarotEnter: ViewModifier {
    let order: Int
    let still: Bool
    @State private var here: Bool = false

    func body(content: Content) -> some View {
        content
            .modifier(TarotRise(on: here || still, order: order, still: still))
            .onAppear { here = true }
    }
}

/// 膠囊排成幾排，每排置中
struct TarotCenterFlow: Layout {
    var gap: CGFloat = T.Space.s2

    private struct Row {
        var items: [(index: Int, size: CGSize)] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func rows(_ limit: CGFloat, _ subviews: Subviews) -> [Row] {
        var out: [Row] = []
        var row: Row = Row()
        for i in subviews.indices {
            var size: CGSize = subviews[i].sizeThatFits(ProposedViewSize.unspecified)
            if size.width > limit { size = subviews[i].sizeThatFits(ProposedViewSize(width: limit, height: nil)) }
            let grown: CGFloat = row.items.isEmpty ? size.width : row.width + gap + size.width
            if !row.items.isEmpty && grown > limit + 0.5 {
                out.append(row)
                row = Row()
                row.width = size.width
            } else {
                row.width = grown
            }
            row.items.append((index: i, size: size))
            row.height = max(row.height, size.height)
        }
        if !row.items.isEmpty { out.append(row) }
        return out
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let limit: CGFloat = proposal.width ?? CGFloat.infinity
        let list: [Row] = rows(limit, subviews)
        let tall: CGFloat = list.reduce(0) { (sum: CGFloat, r: Row) -> CGFloat in sum + r.height }
        let wide: CGFloat = list.map { (r: Row) -> CGFloat in r.width }.max() ?? 0
        return CGSize(
            width: limit.isFinite ? limit : wide, height: tall + gap * CGFloat(max(0, list.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        var y: CGFloat = bounds.minY
        for row in rows(bounds.width, subviews) {
            var x: CGFloat = bounds.midX - row.width / 2
            for item in row.items {
                let at: CGPoint = CGPoint(x: x, y: y + (row.height - item.size.height) / 2)
                subviews[item.index].place(at: at, anchor: .topLeading, proposal: ProposedViewSize(item.size))
                x += item.size.width + gap
            }
            y += row.height + gap
        }
    }
}
