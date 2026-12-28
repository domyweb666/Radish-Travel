// 成就（2026-12-10 多米：「加入成就系統」；2026-12-28 他選了甲 行李箱貼紙）：上面一只大行李箱，拿到的貼紙貼在上面，
// 下面分五類，一排三張，沒拿到的是虛線外框、寫走到哪。點一張打開整頁，貼紙可以用手指拖著轉。
// 箱子和版位在 Components/StickerCase.swift，拿到時上面滑下來的那一條在 Components/StickerBanner.swift，
// 22 個怎樣算、哪天拿到在 RadishCore 的 Achievements.swift。
// 鐵則「不做成癮機制」：沒有連續天數、沒有排行、沒有稀有度，不寫總共幾張，沒打開也不會掉什麼，也不會跳通知催。
import SwiftUI

private let STICKER_COLUMNS: Int = 3
private let STICKER_ROW: CGFloat = 92  // domy-ignore: 大字的清單裡，左邊那張貼紙多寬
private let STICKER_BIG: CGFloat = 300  // domy-ignore: 點開之後貼紙最大多大

struct AchievementsScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    /// 點開的那一張
    @State private var open: Milestone?
    /// 從上面滑下來那一條點進來的，等這一頁推進完再打開
    @State private var coming: String?

    var body: some View {
        let list: [Milestone] = milestones(store.s)
        let marks: [String: StickerMark]? = store.s.stickers
        let line: String = milestoneLine(list)
        Screen("成就") {
            DomyText(line, .subheadline, tone: .secondary, numeric: true)
                .padding(.top, -T.Space.s4)
                .accessibilityIdentifier("achievements-line")
            StickerCase(stickers: stickersOnCase(list, marks), spoken: line, onTap: { (m: Milestone) in open = m })
            ForEach(StickerGroup.allCases, id: \.self) { (group: StickerGroup) in
                StickerSection(
                    title: group.title,
                    list: list.filter { (m: Milestone) -> Bool in m.group == group },
                    marks: marks,
                    onTap: { (m: Milestone) in open = m })
            }
            sentenceText("照你自己的步調來，沒有期限，也不會因為沒打開而少掉什麼。", .footnote, tone: .secondary)
        }
        .fullScreenCover(item: $open) { (m: Milestone) in
            StickerDetail(
                m: m, mark: store.s.stickers?[m.id],
                onSeen: { store.seeSticker(m.id) },
                onClose: { open = nil })
                .environment(store)
                .tint(C.accent)
        }
        .onChange(of: nav.wantsSticker, initial: true) { (_: String?, now: String?) in
            guard let now else { return }
            coming = now
            nav.wantsSticker = nil
        }
        .task(id: coming) {
            await openComing()
        }
    }

    private func openComing() async {
        guard let id = coming else { return }
        // 換分頁、推進的動畫跑完才開得出整頁
        try? await Task.sleep(for: .seconds(0.6))
        if Task.isCancelled { return }
        open = milestones(store.s).first { (m: Milestone) -> Bool in m.id == id }
        coming = nil
    }
}

/// 一類：標題，下面一排三張。輔助大字改成一張一列，貼紙在左、字在右
private struct StickerSection: View {
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    let title: String
    let list: [Milestone]
    let marks: [String: StickerMark]?
    let onTap: (Milestone) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            DomyText(title, .title3)
                .accessibilityAddTraits(.isHeader)
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: T.Space.s5) {
                    ForEach(list) { (m: Milestone) in
                        button(m) { row(m) }
                    }
                }
            } else {
                VStack(spacing: T.Space.s5) {
                    ForEach(Array(stride(from: 0, to: list.count, by: STICKER_COLUMNS)), id: \.self) { (from: Int) in
                        line(from)
                    }
                }
            }
        }
    }

    /// 一排三張，從第 from 張開始。最後一排不滿的補空位，每一張才會一樣寬
    private func line(_ from: Int) -> some View {
        HStack(alignment: .top, spacing: T.Space.s3) {
            ForEach(from..<(from + STICKER_COLUMNS), id: \.self) { (i: Int) in
                if i < list.count {
                    button(list[i]) { tile(list[i]) }
                } else {
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .frame(height: 0)
                }
            }
        }
    }

    /// 貼紙，還沒看過的右上角標「新」
    private func art(_ m: Milestone) -> some View {
        StickerArt(m: m)
            .overlay(alignment: .topTrailing) {
                if stickerIsNew(m, marks) { StickerNewMark() }
            }
    }

    private func tile(_ m: Milestone) -> some View {
        VStack(spacing: T.Space.s2) {
            art(m)
            VStack(spacing: T.Space.s1) {
                DomyText(
                    stickerTitle(m), .subheadline, tone: m.done ? .primary : .secondary, weight: .semibold,
                    align: .center)
                DomyText(stickerNote(m), .footnote, tone: .secondary, align: .center, numeric: true)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func row(_ m: Milestone) -> some View {
        HStack(spacing: T.Space.s3) {
            art(m)
                .frame(width: STICKER_ROW)
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(stickerTitle(m), .headline, tone: m.done ? .primary : .secondary)
                DomyText(stickerNote(m), .subheadline, tone: .secondary, numeric: true)
            }
            .fillLeading()
        }
    }

    private func button<Label: View>(_ m: Milestone, @ViewBuilder label: () -> Label) -> some View {
        let face: Label = label()
        let fresh: Bool = stickerIsNew(m, marks)
        return Button {
            onTap(m)
        } label: {
            face.contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stickerSpoken(m, marks?[m.id]))
        .accessibilityValue(fresh ? "新的" : "")
        .accessibilityHint("點兩下看大張的")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("achievement-\(m.id)")
    }
}

/// 貼紙現在轉幾度。x 是上下拖、y 是左右拖
private struct StickerTilt: Equatable {
    /// 各最多轉幾度
    static let most: Double = 24
    /// 手指走一點轉幾度
    static let pace: Double = 0.25

    var x: Double = 0
    var y: Double = 0

    static func from(_ drag: CGSize) -> StickerTilt {
        return StickerTilt(x: clamp(-Double(drag.height) * pace), y: clamp(Double(drag.width) * pace))
    }

    private static func clamp(_ degrees: Double) -> Double {
        return min(most, max(-most, degrees))
    }
}

/// 新貼紙第一次點開那一下：從多大、歪多少、多高的地方貼上去
private enum StickerDrop {
    static let scale: CGFloat = 1.5
    static let turn: Double = -14
    static let rise: CGFloat = -40
    /// 等整頁升上來才貼；貼到的那一刻才震
    static let wait: Double = 0.35
    static let land: Double = 0.16
}

/// 點開的那一張：大貼紙、怎樣拿到、哪天拿到或走到哪。外框跟半頁同一個，右上角一樣是「關閉」。
/// 用整頁不用半頁：半頁往下拉會收掉，會跟拖著轉搶同一根手指
private struct StickerDetail: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    let m: Milestone
    let mark: StickerMark?
    let onSeen: () -> Void
    let onClose: () -> Void
    /// 貼好了沒。還沒看過的一開始是 false，打開時才貼上去
    @State private var stuck: Bool
    /// 放開手（或拖到一半被系統打斷）自己回正
    @GestureState(resetTransaction: Transaction(animation: Motion.settle)) private var tilt: StickerTilt = StickerTilt()

    init(m: Milestone, mark: StickerMark?, onSeen: @escaping () -> Void, onClose: @escaping () -> Void) {
        self.m = m
        self.mark = mark
        self.onSeen = onSeen
        self.onClose = onClose
        self._stuck = State(initialValue: mark?.seen ?? true)
    }

    private var big: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        SheetScaffold(stickerTitle(m), scroll: big, onClose: onClose) {
            stage
            words
        }
        .task {
            await stick()
        }
    }

    /// 放大貼紙的地方，整塊都能拖，手指不用剛好按在貼紙上。輔助大字時這一頁要能捲，就不給拖
    @ViewBuilder private var stage: some View {
        if big {
            sticker
                .frame(maxWidth: STICKER_BIG)
                .frame(maxWidth: .infinity)
        } else {
            sticker
                .frame(maxWidth: STICKER_BIG)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(turn, including: reduceMotion ? .none : .all)
        }
    }

    private var turn: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($tilt) { (drag: DragGesture.Value, now: inout StickerTilt, _: inout Transaction) in
                now = StickerTilt.from(drag.translation)
            }
    }

    private var sticker: some View {
        let on: Bool = stuck || reduceMotion
        return StickerArt(m: m)
            .overlay { glare }
            .rotation3DEffect(.degrees(tilt.y), axis: (x: 0, y: 1, z: 0), perspective: TarotSize.perspective)
            .rotation3DEffect(.degrees(tilt.x), axis: (x: 1, y: 0, z: 0), perspective: TarotSize.perspective)
            .scaleEffect(on ? 1 : StickerDrop.scale)
            .rotationEffect(.degrees(on ? 0 : StickerDrop.turn))
            .offset(y: on ? 0 : StickerDrop.rise)
            .opacity(on ? 1 : 0)
    }

    /// 反光：一條斜的亮帶，左右轉的時候掃過去，只亮在貼紙上。擺正的時候看不到
    private var glare: some View {
        let lean: Double = tilt.y / StickerTilt.most
        let mid: Double = 0.5 + lean / 2
        let light: Color = TarotInk.glint
        let bands: [Gradient.Stop] = [
            Gradient.Stop(color: light.opacity(0), location: 0.35),
            Gradient.Stop(color: light.opacity(0.6), location: 0.5),
            Gradient.Stop(color: light.opacity(0), location: 0.65),
        ]
        return LinearGradient(
            stops: bands, startPoint: UnitPoint(x: mid - 0.5, y: 0), endPoint: UnitPoint(x: mid + 0.5, y: 1)
        )
        .mask { StickerArt(m: m) }
        .opacity(m.done ? abs(lean) : 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var words: some View {
        VStack(spacing: T.Space.s2) {
            DomyText(stickerHow(m), .title3, align: .center)
                .accessibilityIdentifier("achievement-detail")
            if let line = state {
                DomyText(line, .subheadline, tone: .secondary, align: .center)
                    .accessibilityIdentifier("achievement-state")
            }
            if !big && !reduceMotion {
                DomyText("用手指拖著，可以轉一轉", .footnote, tone: .secondary, align: .center)
                    .accessibilityHidden(true)
                    .padding(.top, T.Space.s3)
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// 拿到的寫哪天，不知道哪天的不寫；沒拿到的寫走到哪
    private var state: String? {
        if m.done { return stickerDay(mark) }
        return stickerCount(m) ?? "還沒拿到"
    }

    /// 新拿到的第一次打開，啪一聲貼上去，震一下。開著減少動態就直接是貼好的，也不震
    private func stick() async {
        onSeen()
        if stuck { return }
        if reduceMotion {
            stuck = true
            return
        }
        try? await Task.sleep(for: .seconds(StickerDrop.wait))
        withAnimation(Motion.celebrate) {
            stuck = true
        }
        try? await Task.sleep(for: .seconds(StickerDrop.land))
        if Task.isCancelled { return }
        Haptic.impact(.medium)
    }
}
