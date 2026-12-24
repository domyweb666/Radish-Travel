// 今日分頁、旅途中：今天的站排成一條彎的小路，放在下一站卡（TripNextStop.swift）下面。手感修正第 5 項（2026-12-20）。
// 去過的畫拔起來的蘿蔔，下一站畫土裡冒葉子，還沒到的畫小土堆；旁邊是站名，點了進那一站。
// 圖只用畫的：標題和念給 VoiceOver 的字都講平常的話，不寫小路、土堆（詞彙表：蘿蔔的比喻只留拔起來那一下）。
// 不寫第幾站、共幾站，也不寫時間和怎麼去，那些在下一站卡。
// 時段過了、還沒標去過的站不畫在這裡：上面的下一站卡已經有一行「上午排的 1 站還沒標去過」，點開就能標，不會以為站不見了。
// 哪一站畫成哪一種的規則在 RadishCore 的 TodaySteps.swift。
import SwiftUI

/// 每一站那一列的位置，畫路的時候要知道。key 是站的 id
private struct PathRowKey: PreferenceKey {
    static var defaultValue: [String: Anchor<CGRect>] { return [:] }

    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue()) { (_: Anchor<CGRect>, new: Anchor<CGRect>) -> Anchor<CGRect> in new }
    }
}

struct TodayPath: View {
    let trip: Trip
    let now: TripNow?

    @Environment(Nav.self) private var nav
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let steps: [PathStep] = pathSteps(trip, now)
        if !steps.isEmpty {
            DomySection("今天的站") {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(steps) { (step: PathStep) in
                        row(step)
                    }
                }
                .padding(.vertical, T.Space.s3)
                .backgroundPreferenceValue(PathRowKey.self) { (rows: [String: Anchor<CGRect>]) in
                    GeometryReader { (geo: GeometryProxy) in
                        road(spots(steps, rows, geo), height: geo.size.height)
                            .stroke(C.separator, style: StrokeStyle(lineWidth: T.Space.s3, lineJoin: .round))
                    }
                    .accessibilityHidden(true)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("today-path")
        }
    }

    /// 一站一列：圖在左、站名在右，整列點了進那一站。一列往左、一列往右，路才會彎
    private func row(_ step: PathStep) -> some View {
        return Button {
            nav.push(.stop(id: step.stop.id))
        } label: {
            HStack(alignment: .center, spacing: T.Space.s3) {
                picture(step)
                    .frame(width: T.Size.touch, height: T.Size.touch)
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(nameGlued(step.stop.n), .headline, tone: step.mark == .been ? .secondary : .primary)
                    if step.mark == .next {
                        Tag("下一站", tone: .accent)
                    }
                }
                .fillLeading()
                Chevron()
            }
            .padding(.leading, bend(step))
            .padding(.vertical, T.Space.s2)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        // 量的是按鈕外面這一層：按下去縮小的是裡面，路不會跟著動
        .anchorPreference(key: PathRowKey.self, value: .bounds) {
            (a: Anchor<CGRect>) -> [String: Anchor<CGRect>] in
            [step.stop.id: a]
        }
        .accessibilityLabel(spoken(step))
        .accessibilityIdentifier("today-path-\(step.stop.id)")
    }

    @ViewBuilder
    private func picture(_ step: PathStep) -> some View {
        switch step.mark {
        case .been:
            Radish(size: step.stop.s)
        case .next:
            PathMound(size: step.stop.s, leaf: true)
        case .ahead:
            PathMound(size: step.stop.s, leaf: false)
        }
    }

    /// 念給 VoiceOver 的：「景福宮，去過了」
    private func spoken(_ step: PathStep) -> String {
        switch step.mark {
        case .been: return "\(step.stop.n)，去過了"
        case .next: return "\(step.stop.n)，下一站"
        case .ahead: return "\(step.stop.n)，還沒到"
        }
    }

    /// 這一列往右推多少。大字時路是直的，寬度都留給站名
    private func bend(_ step: PathStep) -> CGFloat {
        if typeSize.isAccessibilitySize { return 0 }
        return step.at % 2 == 0 ? 0 : T.Space.s12
    }

    /// 每張圖的中心點，從上到下。圖在那一列裡上下置中，所以高度看列的中間
    private func spots(
        _ steps: [PathStep], _ rows: [String: Anchor<CGRect>], _ geo: GeometryProxy
    ) -> [CGPoint] {
        var out: [CGPoint] = []
        for step in steps {
            guard let anchor = rows[step.stop.id] else { continue }
            let box: CGRect = geo[anchor]
            out.append(CGPoint(x: box.minX + bend(step) + T.Size.touch / 2, y: box.midY))
        }
        return out
    }

    /// 穿過每張圖的路，從卡的上緣走到下緣。每一段上下兩端都是直的，接起來才順，也不會壓到站名
    private func road(_ spots: [CGPoint], height: CGFloat) -> Path {
        var path: Path = Path()
        guard let first = spots.first, let last = spots.last else { return path }
        path.move(to: CGPoint(x: first.x, y: 0))
        path.addLine(to: first)
        var from: CGPoint = first
        for to in spots.dropFirst() {
            let half: CGFloat = (from.y + to.y) / 2
            path.addCurve(
                to: to,
                control1: CGPoint(x: from.x, y: half),
                control2: CGPoint(x: to.x, y: half)
            )
            from = to
        }
        path.addLine(to: CGPoint(x: last.x, y: height))
        return path
    }
}

// MARK: - 土堆

// 葉子和 RadishShape.swift 的蘿蔔同一片，往右下移到土堆頂上
private let PATH_LEAF: Path = svgPath("M18 14c-3-3-6-6-7-10 4 1 6 4 7 8 1-4 3-7 7-8-1 4-4 7-7 10z")
private let PATH_TOP: Path = svgPath("M11.5 21c0-5 3-7.5 6.5-7.5s6.5 2.5 6.5 7.5z")
private let PATH_SOIL: Path = svgPath("M3 27C5 20 10 16 18 16s13 4 15 11c0 2-30 2-30 0z")
private let PATH_SOIL_MARKS: Path = svgPath("M11 22.5h3M20 20.5h3.5M22 25h3")
private let PATH_BOX: CGRect = CGRect(x: 0, y: 0, width: 36, height: 30)
/// 沒有葉子時只框土堆那一截，土堆才會跟站名一樣高，不會偏下面
private let PATH_BOX_BARE: CGRect = CGRect(x: 0, y: 11, width: 36, height: 22)

/// 小站的土堆是大站的幾倍寬，跟蘿蔔大站小站的寬度比（20：26）差不多
private let PATH_SMALL: CGFloat = 0.8
/// 土堆上那幾條紋的濃度，跟拔蘿蔔那一下的土丘一樣
private let PATH_MARK_OPACITY: Double = 0.4

/// 還在土裡的一站。leaf 是下一站：冒出葉子和一點蘿蔔頭，大站白的、小站橘的
private struct PathMound: View {
    let size: StopSize
    let leaf: Bool

    var body: some View {
        let isBig: Bool = size == .L
        let box: CGRect = leaf ? PATH_BOX : PATH_BOX_BARE
        let wide: CGFloat = isBig ? T.Size.touch : T.Size.touch * PATH_SMALL
        let tall: CGFloat = wide * box.height / box.width
        return Canvas { (context: inout GraphicsContext, canvasSize: CGSize) in
            var g: GraphicsContext = context
            g.concatenate(svgFit(box, canvasSize))
            if leaf {
                g.fill(PATH_LEAF, with: .color(RadishColors.leaf))
                g.fill(PATH_TOP, with: .color(isBig ? RadishColors.big : RadishColors.small))
                g.stroke(
                    PATH_TOP, with: .color(isBig ? RadishColors.bigLine : RadishColors.smallLine),
                    style: StrokeStyle(lineWidth: T.Size.hairline)
                )
            }
            g.fill(PATH_SOIL, with: .color(RadishColors.soil))
            g.stroke(
                PATH_SOIL_MARKS, with: .color(RadishColors.smallLine.opacity(PATH_MARK_OPACITY)),
                style: StrokeStyle(lineWidth: T.Size.hairline, lineCap: .round)
            )
        }
        .frame(width: wide, height: tall)
        .accessibilityHidden(true)
    }
}
