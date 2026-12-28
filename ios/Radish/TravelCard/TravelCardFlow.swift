// 旅行牌：一題一題問、每題發幾張牌、留一張，最後五張合成一張身份牌。蓋滿整個螢幕開（Components/TravelDoor.swift）。
// 照樣張 .uiux/14-身份卡-2026-12-26/index.html 做。這個檔只管畫面怎麼擺；
// 順序和取消在 TarotDirector.swift，飛的路線在 TarotStage.swift，牌的長相在 TarotFaces.swift、TarotArt.swift。
import Combine
import SwiftUI

/// 桌面的座標。量到的位置都用這個
private let tarotTable: String = "tarot-table"

struct TravelCardFlow: View {
    private let onSkip: () -> Void
    private let onDone: (TravelPicks) -> Void
    private let landing: @MainActor () -> CGRect?
    private let onClose: @MainActor (Bool) -> Void
    @State private var d: TarotDirector
    @State private var lowPower: Bool = ProcessInfo.processInfo.isLowPowerModeEnabled
    @Environment(\.travelKeep) private var keep
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase: ScenePhase

    /// onDone 存答案，按下去就叫；onClose 收掉這一張，true 是不要滑下去的動畫。
    /// opened、names 是牌打開時哪一套、四套各自的牌名。
    /// landing 是開一趟那張小牌在螢幕上的位置，nil 就不縮過去
    init(
        picks: TravelPicks, startAtCard: Bool, opened: TripKind?, names: [TripKind: String],
        onSkip: @escaping () -> Void, onDone: @escaping (TravelPicks) -> Void,
        landing: @escaping @MainActor () -> CGRect?, onClose: @escaping @MainActor (Bool) -> Void
    ) {
        self.onSkip = onSkip
        self.onDone = onDone
        self.landing = landing
        self.onClose = onClose
        _d = State(initialValue: TarotDirector(picks: picks, startAtCard: startAtCard, opened: opened, names: names))
    }

    /// 自動測試時不播一直重複的小動作，不然測試等不到畫面停下來。發牌、合成照演。
    /// 測正式版預設的那一條不能帶 -uitest，改帶 -uitest-still：只停這些小動作，其他都照正式版
    private static var testing: Bool {
        #if DEBUG
            let args: [String] = ProcessInfo.processInfo.arguments
            return args.contains("-uitest") || args.contains("-uitest-still")
        #else
            return false
        #endif
    }

    private var calm: Bool {
        return reduceMotion || lowPower || scenePhase != .active || TravelCardFlow.testing
    }

    var body: some View {
        ZStack {
            ZStack {
                TarotInk.night.ignoresSafeArea()
                TarotSky(moving: !calm)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                TarotFlash(count: d.flash)
            }
            .opacity(d.homing ? 0 : 1)
            .animation(TarotMotion.raise, value: d.homing)
            // 鍵盤出來時桌面不跟著縮，格子和牌才不會跳
            TarotTable(d: d, onDone: { use() })
                .ignoresSafeArea(.keyboard, edges: .bottom)
            if d.page == .words {
                TarotWordsPage(d: d)
            }
            TarotTopBar(d: d, onSkip: onSkip)
                .opacity(d.homing ? 0 : 1)
                .animation(TarotMotion.fade, value: d.homing)
            // 改牌名蓋在最上面：這一層會讓開鍵盤，牌名和輸入框才看得到
            ZStack {
                if d.naming {
                    TarotNamePage(d: d)
                        .transition(.opacity)
                }
            }
            .animation(d.still ? nil : TarotMotion.fade, value: d.naming)
        }
        .allowsHitTesting(!d.sent)
        .environment(\.colorScheme, .dark)
        // 背景淡掉、看得到後面那一頁的時候就放開，狀態列跟著那一頁
        .preferredColorScheme(d.homing ? nil : .dark)
        .onAppear {
            sync()
            d.keep = { (p: TravelPicks) in keep(p) }
            d.appear()
        }
        .onDisappear { d.leave() }
        .onChange(of: reduceMotion) { (_: Bool, _: Bool) in sync() }
        .onChange(of: typeSize) { (_: DynamicTypeSize, _: DynamicTypeSize) in sync() }
        .onChange(of: calm) { (_: Bool, _: Bool) in sync() }
        // 牌翻好了：畫面上只有動畫，VoiceOver 要念是哪一張
        .onChange(of: d.late) { (_: Bool, now: Bool) in
            guard now, d.page == .card, let name = TarotBook.idSpoken(d.picks) else { return }
            sayAloud("你的旅行牌，" + name)
        }
        .onReceive(
            NotificationCenter.default.publisher(for: Notification.Name.NSProcessInfoPowerStateDidChange)
                .receive(on: DispatchQueue.main)
        ) { (_: Notification) in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }

    private func use() {
        guard d.canUse else { return }
        onDone(d.picks)
        d.land(on: { landingPose() }, close: { (quick: Bool) in onClose(quick) })
    }

    /// 小牌的位置換成桌面的座標。捲到看不見的不算
    private func landingPose() -> TarotPose? {
        guard let box = landing(), box.width > 0 else { return nil }
        let at: CGPoint = d.layout.origin
        let size: CGSize = d.layout.size
        guard box.minY >= at.y, box.maxY <= at.y + size.height else { return nil }
        return TarotPose(x: box.midX - at.x, y: box.midY - at.y, w: box.width)
    }

    private func sync() {
        d.still = reduceMotion
        d.roomy = typeSize.isAccessibilitySize
        d.calm = calm
    }
}

// MARK: - 桌面

/// 牌、牌堆、格子、閃光疊在一起的那一層。每張牌自己逐格重算，這一層只在換頁、換題時重算
private struct TarotTable: View {
    let d: TarotDirector
    let onDone: () -> Void

    private var asking: Int? {
        if case .ask(let i) = d.page { return i }
        return nil
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            switch d.page {
            case .intro: TarotIntroPage(d: d)
            case .ask(let i): TarotAskPage(d: d, step: i)
            case .card: TarotCardPage(d: d, onDone: onDone)
            case .words: EmptyView()
            }
            if asking != nil || d.page == .words {
                TarotSlots(d: d, now: asking)
            }
            if asking != nil && !d.roomy {
                TarotDeck(nudge: d.nudge)
                    .position(x: d.layout.pose(.deck).x, y: d.layout.pose(.deck).y)
                ForEach(d.cards) { (a: TarotActor) in
                    TarotHandCard(d: d, a: a)
                        .zIndex(a.id == d.chosen ? 2 : (a.leaving ? 0 : 1))
                }
            }
            if d.page == .intro, let box = d.layout.fan {
                TarotFanView(d: d, box: box)
            }
            ForEach(d.loose) { (a: TarotActor) in
                TarotFlying(a: a, layout: d.layout, width: TarotSize.looseW)
                    .zIndex(3)
            }
            TarotBursts(bursts: d.bursts)
                .zIndex(4)
            if d.merging {
                // 合成在演：點哪裡都直接跳到最後。上面那排按鈕在這一層之上，照樣按得到
                Button { d.skipToEnd() } label: {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("跳過動畫")
                .zIndex(5)
            }
        }
        .coordinateSpace(.named(tarotTable))
        .onGeometryChange(for: CGRect.self) { (g: GeometryProxy) -> CGRect in g.frame(in: .global) } action: { (box: CGRect) in
            d.layout.size = box.size
            d.layout.origin = box.origin
        }
    }
}

/// 合成那一刻背景亮一下
private struct TarotFlash: View {
    let count: Int

    var body: some View {
        TarotInk.flash
            .keyframeAnimator(initialValue: 0.0, trigger: count) { content, value in
                content.opacity(value)
            } keyframes: { _ in
                KeyframeTrack(\.self) {
                    MoveKeyframe(0.85)
                    CubicKeyframe(0.0, duration: TarotTime.flash)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// 右上角的牌堆：三張疊著。每發一張抖一下
private struct TarotDeck: View {
    let nudge: Int

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { (i: Int) in
                TarotCard(angle: 0) { EmptyView() }
                    .frame(width: TarotSize.deckW, height: TarotSize.deckW * TarotSize.ratio)
                    .offset(x: -CGFloat(i) * TarotSize.deckStep, y: -CGFloat(i) * TarotSize.deckStep)
            }
        }
        .keyframeAnimator(initialValue: 0.0, trigger: nudge) { content, v in
            content
                .rotationEffect(Angle.degrees(3 * v))
                .offset(x: 2 * v, y: -3 * v)
        } keyframes: { _ in
            KeyframeTrack(\.self) {
                LinearKeyframe(1.0, duration: TarotTime.nudge)
                LinearKeyframe(0.0, duration: TarotTime.nudge)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 下面五個格子
private struct TarotSlots: View {
    let d: TarotDirector
    /// 現在這一題。最後一頁是 nil
    let now: Int?

    var body: some View {
        HStack(spacing: TarotSize.slotGap) {
            ForEach(0..<TarotBook.count, id: \.self) { (i: Int) in
                slot(i)
                    .modifier(TarotEnter(order: i, still: d.still))
            }
        }
        .position(x: d.layout.size.width / 2, y: d.layout.slotY)
        .animation(d.still ? nil : TarotMotion.raise, value: d.layout.raised)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func slot(_ i: Int) -> some View {
        let q: TravelQ = TarotBook.question(i)
        let art: TarotArtKey? = d.laid[q]
        let shape: RoundedRectangle = RoundedRectangle(cornerRadius: T.Radius.sm / 2, style: .continuous)
        return ZStack {
            if let art {
                TarotFace(art: art)
            } else if now == i {
                shape.strokeBorder(TarotInk.gold, lineWidth: TarotSize.slotNowLine)
            } else {
                shape.strokeBorder(
                    TarotInk.hole, style: StrokeStyle(lineWidth: TarotSize.slotLine, dash: [TarotSize.slotDash, TarotSize.slotDash]))
            }
        }
        .frame(width: TarotSize.slotW, height: TarotSize.slotH)
        // 落格那一下：壓扁再彈回來。v 是 0 壓扁、1 原樣
        .keyframeAnimator(initialValue: 1.0, trigger: d.landed[i]) { content, v in
            content.scaleEffect(x: 1 + 0.16 * (1 - v), y: 1 - 0.12 * (1 - v))
        } keyframes: { _ in
            KeyframeTrack(\.self) {
                MoveKeyframe(0.0)
                SpringKeyframe(1.0, duration: TarotTime.squash, spring: TarotMotion.popSpring(TarotTime.squash))
            }
        }
    }
}

// MARK: - 會飛的牌

/// 不能點的牌：合成時的五張
private struct TarotFlying: View {
    let a: TarotActor
    let layout: TarotLayout
    let width: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: !a.running)) { timeline in
            let now: TimeInterval = a.time(timeline.date)
            let p: TarotPose = a.pose(now, layout)
            TarotCard(angle: a.angle(now)) {
                if let art = a.art { TarotFace(art: art) }
            }
            .frame(width: width, height: width * TarotSize.ratio)
            .scaleEffect(p.w / width)
            .rotationEffect(Angle.degrees(p.r))
            .position(x: p.x, y: p.y)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 手上的一張牌
private struct TarotHandCard: View {
    let d: TarotDirector
    let a: TarotActor
    /// 手指按在牌的哪裡，中心是 0，邊是正負 0.5
    @State private var touch: CGPoint = CGPoint.zero

    var body: some View {
        let layout: TarotLayout = d.layout
        let w: CGFloat = layout.handW
        let h: CGFloat = w * TarotSize.ratio
        let open: Bool = d.chosen == nil && !a.leaving
        TimelineView(.animation(minimumInterval: nil, paused: !a.running)) { timeline in
            let now: TimeInterval = a.time(timeline.date)
            let p: TarotPose = a.pose(now, layout)
            let angle: Double = a.angle(now)
            // 飛到位了才點得到，疊在牌堆上的時候不會點錯張
            let near: Bool = a.fly.run.plain(now) >= 0.85
            Button { d.choose(a) } label: {
                TarotCard(angle: angle, sheen: a.glint(now), lifted: a.lifted) {
                    if let art = a.art { TarotFace(art: art, clock: angle >= 90 ? clock : nil) }
                }
                .frame(width: w, height: h)
                .contentShape(Rectangle())
            }
            .buttonStyle(TarotPress(touch: touch, still: d.still))
            .simultaneousGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { (g: DragGesture.Value) in
                        guard open else { return }
                        touch = CGPoint(x: part(g.location.x, w), y: part(g.location.y, h))
                    }
            )
            .allowsHitTesting(open && near)
            .accessibilityLabel(a.option?.name ?? "")
            .accessibilityAddTraits(d.isPicked(a) ? .isSelected : [])
            .accessibilityIdentifier(a.option?.testId ?? "")
            .accessibilityHidden(!near || a.option == nil || a.leaving)
            .scaleEffect(p.w / w * a.near(now))
            .rotationEffect(Angle.degrees(p.r))
            .position(x: p.x, y: p.y)
        }
        .opacity(a.leaving && !a.running ? 0 : 1)
    }

    private var clock: TarotClock? {
        if a.option == nil || a.leaving { return nil }
        var c: TarotClock = a.clock
        // 被留下的那張正在演，小動作一律照播
        c.paused = d.calm && c.picked == nil
        return c
    }

    private func part(_ v: CGFloat, _ all: CGFloat) -> CGFloat {
        return min(0.5, max(-0.5, v / max(1, all) - 0.5))
    }
}

/// 手指壓下去：牌往下沉，朝手指的方向傾
private struct TarotPress: ButtonStyle {
    let touch: CGPoint
    let still: Bool

    func makeBody(configuration: Configuration) -> some View {
        let down: Bool = configuration.isPressed && !still
        configuration.label
            .rotation3DEffect(
                Angle.degrees(down ? -18 * Double(touch.y) : 0), axis: (x: 1, y: 0, z: 0),
                perspective: TarotSize.perspective
            )
            .rotation3DEffect(
                Angle.degrees(down ? 18 * Double(touch.x) : 0), axis: (x: 0, y: 1, z: 0),
                perspective: TarotSize.perspective
            )
            .scaleEffect(down ? 0.955 : 1)
            .opacity(configuration.isPressed && still ? T.Motion.pressedOpacity : 1)
            .animation(TarotMotion.press, value: down)
            .animation(TarotMotion.press, value: touch)
    }
}

/// 開場的牌扇
private struct TarotFanView: View {
    let d: TarotDirector
    let box: CGRect

    var body: some View {
        let show: TarotFanShow = d.fan
        let deck: TarotPose = d.layout.pose(.deck)
        let calm: Bool = d.calm
        let stopped: Bool = show.go == nil && calm && (d.still || d.fanSettled)
        let w: CGFloat = TarotSize.fanW
        TimelineView(.animation(minimumInterval: nil, paused: stopped)) { timeline in
            let now: TimeInterval =
                stopped ? TimeInterval.greatestFiniteMagnitude : timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                ForEach(0..<TarotFanShow.cards, id: \.self) { (i: Int) in
                    let p: TarotPose = show.pose(i, now, box: box, deck: deck, calm: calm)
                    TarotCard(angle: 0) { EmptyView() }
                        .frame(width: w, height: w * TarotSize.ratio)
                        .scaleEffect(p.w / w)
                        .rotationEffect(Angle.degrees(p.r))
                        .position(x: p.x, y: p.y)
                        .zIndex(show.layer(i, now))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - 共用的小東西

/// 最上面那排：返回、第幾題、離開
private struct TarotTopBar: View {
    let d: TarotDirector
    let onSkip: () -> Void

    /// 頭一次做到一半的頁面不放離開（照樣張，按返回退到第一頁再跳過）；接著做的、改牌的每一頁都放
    private var canLeave: Bool {
        switch d.page {
        case .intro: return true
        case .card: return !d.merging
        case .ask, .words: return d.resumed
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: T.Space.s3) {
                if d.page != .intro {
                    Button { d.back() } label: {
                        Image(systemName: "chevron.left")
                            .font(T.TypeScale.headline.font)
                            .foregroundStyle(TarotInk.text)
                            .frame(width: T.Size.iconButton, height: T.Size.iconButton)
                            .background(TarotInk.deep, in: Circle())
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel("上一步")
                    .accessibilityIdentifier("travel-back")
                }
                Spacer(minLength: 0)
                if case .ask(let i) = d.page {
                    DomyText("第 \(i + 1) 題，共 \(TarotBook.count) 題", .callout, weight: .regular, lines: 1, color: TarotInk.soft)
                }
                if canLeave {
                    Button(action: onSkip) {
                        DomyText(
                            d.page == .intro && !d.resumed ? "先跳過" : "先離開", .callout, weight: .regular, lines: 1,
                            color: TarotInk.soft
                        )
                        .padding(.horizontal, T.Space.s2)
                        .frame(minHeight: T.Size.touch)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityIdentifier("travel-skip")
                }
            }
            .frame(height: TarotSize.bar)
            .padding(.top, TarotSize.top)
            .padding(.horizontal, TarotSize.margin)
            // 這排固定高度，字最大到輔助字級第一級
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            Spacer(minLength: 0)
        }
    }
}

/// 橘色的主要按鈕
private struct TarotMainButton: View {
    let title: String
    let testId: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            DomyText(title, .headline, weight: .bold, align: .center, color: TarotInk.onLight)
                .padding(.horizontal, T.Space.s4)
                .controlPad()
                .frame(maxWidth: .infinity)
                .frame(minHeight: T.Size.button)
                .background(TarotInk.button, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier(testId)
    }
}

/// 上面那排按鈕佔的高度
private struct TarotBarRoom: View {
    var body: some View {
        Color.clear.frame(height: TarotSize.top + TarotSize.bar)
    }
}

private struct TarotNote: View {
    let text: String
    var align: TextAlignment = .leading

    init(_ text: String, align: TextAlignment = .leading) {
        self.text = text
        self.align = align
    }

    var body: some View {
        DomyText(text, .callout, weight: .regular, align: align, color: TarotInk.soft)
    }
}

// MARK: - 第一頁

private struct TarotIntroPage: View {
    let d: TarotDirector

    var body: some View {
        let leaving: Bool = d.fan.go != nil
        VStack(spacing: 0) {
            TarotBarRoom()
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(minHeight: 0, maxHeight: d.roomy ? TarotSize.fanRoomy : .infinity)
                .onGeometryChange(for: CGRect.self) { (g: GeometryProxy) -> CGRect in
                    g.frame(in: .named(tarotTable))
                } action: { (box: CGRect) in
                    d.layout.fan = box
                }
            Group {
                if d.roomy {
                    ScrollView { words }
                } else {
                    words
                }
                TarotMainButton(title: "開始", testId: "travel-start") { d.start() }
                    .padding(.top, T.Space.s5)
            }
            .opacity(leaving ? 0 : 1)
            .animation(d.still ? nil : TarotMotion.fade, value: leaving)
            .allowsHitTesting(!leaving)
        }
        .padding(.horizontal, TarotSize.margin)
        .padding(.bottom, TarotSize.bottom)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            TarotTitle(text: "先做一張你的旅行牌", still: true)
            TarotNote("五題，每題留一張。以後每一趟都照這張排。")
        }
        .padding(.top, T.Space.s3)
        .fillLeading()
    }
}

// MARK: - 一題

private struct TarotAskPage: View {
    let d: TarotDirector
    let step: Int

    var body: some View {
        VStack(spacing: 0) {
            TarotBarRoom()
            if d.roomy {
                ScrollView {
                    VStack(alignment: .leading, spacing: T.Space.s4) {
                        head
                        ForEach(d.cards) { (a: TarotActor) in
                            if !a.leaving { row(a) }
                        }
                    }
                    .padding(.bottom, T.Space.s4)
                }
                // 換一題從頭看起
                .id(step)
                .padding(.bottom, TarotSize.bottom + TarotSize.slotH + T.Space.s2)
            } else {
                HStack(alignment: .top, spacing: TarotSize.gap) {
                    head
                    Color.clear.frame(width: TarotSize.deckW, height: 0)
                }
                .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.height } action: { (h: CGFloat) in
                    d.layout.head = h
                }
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, TarotSize.margin)
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            TarotTitle(text: TarotBook.title(TarotBook.question(step)), still: d.still)
                .id(step)
            TarotNote("選一張留下來。")
                .modifier(TarotEnter(order: 0, still: d.still))
        }
        .padding(.top, T.Space.s3)
        .fillLeading()
    }

    /// 大字級：一張牌一列，牌名寫在旁邊，跟著系統字級放大、放不下就換行
    private func row(_ a: TarotActor) -> some View {
        let name: String = a.option?.name ?? ""
        return Button { d.choose(a) } label: {
            HStack(spacing: T.Space.s4) {
                if let art = a.art {
                    TarotFace(art: art)
                        .frame(width: TarotSize.rowCard, height: TarotSize.rowCard * TarotSize.ratio)
                }
                DomyText(name, .title3, color: TarotInk.text)
                    .fillLeading()
            }
            .padding(T.Space.s3)
            .background(TarotInk.deep, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(name)
        .accessibilityAddTraits(d.isPicked(a) ? .isSelected : [])
        .accessibilityIdentifier(a.option?.testId ?? "")
    }
}

// MARK: - 自己打一句

private struct TarotWordsPage: View {
    let d: TarotDirector
    @State private var said: String = ""
    /// 照那一句記上的過敏。那一句刪掉就一起拿掉
    @State private var heard: [String] = []
    @FocusState private var typing: Bool

    /// 照那一句記上、現在還點著的
    private var heardNow: [String] {
        return heard.filter { (x: String) -> Bool in travelAllergyOn(d.picks, x) }
    }

    var body: some View {
        VStack(spacing: 0) {
            TarotBarRoom()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    TarotTitle(text: "還有什麼要先知道的？", still: d.still)
                        .padding(.top, T.Space.s3)
                    TarotNote("不吃的、過敏的、怕累的。沒有就直接按完成。")
                        .padding(.top, T.Space.s1)
                        .modifier(TarotEnter(order: 0, still: d.still))
                    FlowLayout(spacing: T.Space.s2, lineSpacing: T.Space.s2) {
                        ForEach(TravelTag.allCases, id: \.self) { (tag: TravelTag) in
                            let i: Int = TravelTag.allCases.firstIndex(of: tag) ?? 0
                            TarotTagChip(text: travelTagText(tag), on: d.picks.tags.contains(tag), still: d.still) {
                                d.toggle(tag)
                            }
                            .accessibilityIdentifier("travel-tag-\(tag.rawValue)")
                            .modifier(TarotEnter(order: i + 1, still: d.still))
                        }
                        ForEach(travelAllergyChips(d.picks), id: \.self) { (name: String) in
                            TarotTagChip(text: "\(name)過敏", on: travelAllergyOn(d.picks, name), still: d.still) {
                                toggleTravelAllergy(&d.picks, name)
                                d.keep(d.picks)
                            }
                            .accessibilityIdentifier("travel-allergy-\(name)")
                            .modifier(TarotEnter(order: TravelTag.allCases.count, still: d.still))
                        }
                    }
                    .padding(.top, T.Space.s5)
                    field
                        .padding(.top, T.Space.s3)
                        .modifier(TarotEnter(order: TravelTag.allCases.count + 1, still: d.still))
                    if !heardNow.isEmpty {
                        TarotNote("幫你把\(allergyList(heardNow))記成過敏了。不對的話，點上面那一顆拿掉。")
                            .padding(.top, T.Space.s2)
                            .accessibilityIdentifier("travel-heard")
                    }
                }
                .padding(.bottom, T.Space.s4)
                .fillLeading()
            }
            .scrollDismissesKeyboard(.interactively)
            // 五個格子畫在桌面那一層，這裡空出位置。鍵盤出來時格子在鍵盤後面，不用空
            if !KeyboardStage.shared.up {
                Color.clear.frame(height: TarotSize.slotH + T.Space.s5)
            }
            TarotMainButton(title: "完成", testId: "travel-finish") {
                typing = false
                d.finish()
            }
            .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.height } action: { (h: CGFloat) in
                d.layout.button = h
            }
        }
        .padding(.horizontal, TarotSize.margin)
        .padding(.bottom, TarotSize.bottom)
        .onAppear { said = d.picks.said }
    }

    private var field: some View {
        TextField(
            "自己打", text: $said, prompt: Text("例如：愛大吃大喝，不要住太貴").foregroundStyle(TarotInk.hint), axis: .vertical
        )
        .lineLimit(4, reservesSpace: true)
        .font(T.TypeScale.body.font)
        .foregroundStyle(TarotInk.onLight)
        .tint(TarotInk.onLight)
        .focused($typing)
        .padding(T.Space.s4)
        .background(TarotInk.text, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture { typing = true }
        .onChange(of: said) { (_: String, now: String) in
            if now.count > TRAVEL_SAID_MAX {
                said = String(now.prefix(TRAVEL_SAID_MAX))
                return
            }
            // 進這一頁把存著的那句放進框裡也會走到這裡，字一樣就不算改
            let was: String = d.picks.said
            if now != was {
                heard = hearTravelAllergy(&d.picks, was: was, now: now, heard: heard)
            }
            d.say(now)
        }
        .accessibilityLabel("自己打")
        .accessibilityIdentifier("travel-said")
    }
}

private struct TarotTagChip: View {
    let text: String
    let on: Bool
    let still: Bool
    let action: () -> Void

    var body: some View {
        let still: Bool = self.still
        Button(action: action) {
            DomyText(text, .callout, weight: on ? .bold : .regular, color: on ? TarotInk.onLight : TarotInk.text)
                .padding(.horizontal, T.Space.s4)
                .controlPad()
                .frame(minHeight: T.Size.touch)
                .background(on ? TarotInk.text : TarotInk.night.opacity(0), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(on ? TarotInk.text : TarotInk.chipLine, lineWidth: TarotSize.chipLine)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
        .keyframeAnimator(initialValue: 1.0, trigger: on) { content, v in
            content.scaleEffect(CGFloat(still ? 1.0 : v))
        } keyframes: { _ in
            KeyframeTrack(\.self) {
                MoveKeyframe(0.92)
                SpringKeyframe(1.0, duration: TarotTime.chip, spring: TarotMotion.popSpring(TarotTime.chip))
            }
        }
    }
}

// MARK: - 改牌名

/// 上面是牌、下面是輸入框，邊打牌面邊換。按完成、鍵盤的完成、點旁邊都是收起來，打的都算
private struct TarotNamePage: View {
    let d: TarotDirector
    @State private var text: String = ""
    @FocusState private var typing: Bool

    var body: some View {
        ZStack {
            Button { close() } label: {
                TarotInk.veil.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .ignoresSafeArea()
            .accessibilityHidden(true)
            if d.roomy {
                ScrollView {
                    VStack(spacing: T.Space.s5) {
                        editor
                        card.frame(height: TarotSize.bigRoomy)
                    }
                    .padding(.vertical, T.Space.s5)
                    .padding(.horizontal, TarotSize.margin)
                }
            } else {
                VStack(spacing: T.Space.s5) {
                    card.frame(maxHeight: TarotSize.bigRoomy)
                    editor
                }
                .padding(.vertical, T.Space.s5)
                .padding(.horizontal, TarotSize.margin)
            }
        }
        // 旁白只讀這一層。不要在桌面和頂列掛 accessibilityHidden(d.naming)：頂列是滿版的，
        // 掛了會多一層蓋住整個畫面的容器，旁白和自動測試都按不到下面的「開始」
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { close() }
        .onAppear { text = TarotBook.idTitle(d.picks) ?? "" }
        // 剛蓋上來就設常常沒反應，等淡入完再設；沒留住補一次
        .task {
            try? await Task.sleep(for: .seconds(TarotTime.settle))
            if Task.isCancelled { return }
            typing = true
            try? await Task.sleep(for: .seconds(TarotTime.settle))
            if Task.isCancelled || typing { return }
            typing = true
        }
    }

    private var card: some View {
        TarotIdFace(picks: d.picks)
            .aspectRatio(TarotSize.cardW / TarotSize.cardH, contentMode: .fit)
            .allowsHitTesting(false)
    }

    private var editor: some View {
        VStack(spacing: T.Space.s3) {
            field
            TarotNote("最多 \(TRAVEL_NAME_MAX) 個字。清空就用原本的名字。", align: .center)
            TarotMainButton(title: "完成", testId: "travel-name-done") { close() }
        }
    }

    private var field: some View {
        HStack(spacing: 0) {
            // 打的時候不截字：注音還沒選字時會先佔好幾格，截了就打不進去。牌面只放前面幾個字，收起來才照上限存
            TextField(
                "牌的名稱", text: $text, prompt: Text(TarotBook.autoTitle(d.picks) ?? "").foregroundStyle(TarotInk.hint)
            )
            .font(T.TypeScale.body.font)
            .foregroundStyle(TarotInk.onLight)
            .tint(TarotInk.onLight)
            .submitLabel(.done)
            .focused($typing)
            .onSubmit { close() }
            .onChange(of: text) { (_: String, now: String) in d.rename(now) }
            .padding(.leading, T.Space.s4)
            .padding(.vertical, T.Space.s3)
            .accessibilityLabel("牌的名稱")
            .accessibilityIdentifier("travel-name-field")
            Button {
                text = ""
                typing = true
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(T.TypeScale.body.font)
                    .foregroundStyle(TarotInk.hint)
                    .frame(minWidth: T.Size.touch, minHeight: T.Size.touch)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .opacity(text.isEmpty ? 0 : 1)
            .disabled(text.isEmpty)
            .accessibilityHidden(text.isEmpty)
            .accessibilityLabel("清空")
            .accessibilityIdentifier("travel-name-clear")
        }
        .frame(minHeight: T.Size.field)
        .background(TarotInk.text, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
    }

    private func close() {
        guard d.naming else { return }
        typing = false
        d.rename(text)
        d.closeName()
    }
}

// MARK: - 身份牌

private struct TarotCardPage: View {
    let d: TarotDirector
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            TarotBarRoom()
            if d.roomy {
                ScrollView {
                    VStack(spacing: T.Space.s4) {
                        title
                        TarotBigCard(d: d)
                            .frame(height: TarotSize.bigRoomy)
                        rest
                    }
                }
                .scrollClipDisabled()
            } else {
                title
                TarotBigCard(d: d)
                    .overlay { TarotNameSpot(d: d) }
                    .frame(maxHeight: TarotSize.bigMax)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.vertical, T.Space.s3)
                rest
            }
        }
        .padding(.horizontal, TarotSize.margin)
        .padding(.bottom, TarotSize.bottom)
    }

    /// 翻開之後才逐字進場，位置先空著
    private var title: some View {
        ZStack {
            TarotTitle(text: "你的旅行牌", still: true, align: .center)
                .opacity(0)
                .accessibilityHidden(true)
            if d.titled {
                TarotTitle(text: "你的旅行牌", still: d.still, align: .center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, T.Space.s3)
        .opacity(d.homing ? 0 : 1)
        .animation(TarotMotion.fade, value: d.homing)
    }

    private var rest: some View {
        VStack(spacing: T.Space.s3) {
            if d.roomy {
                // 牌面上的字不跟系統字級，大字級時牌名另外寫一次
                TarotNameRow(d: d)
            }
            TarotNote("點一個就能換", align: .center)
                .modifier(TarotRise(on: d.late, order: 0, still: d.still))
            TarotCenterFlow {
                ForEach(TravelQ.allCases, id: \.self) { (q: TravelQ) in
                    chip(q)
                }
            }
            .modifier(TarotRise(on: d.late, order: 1, still: d.still))
            TarotMainButton(title: "用這張開一趟", testId: "travel-use") {
                onDone()
            }
            .padding(.top, T.Space.s1)
            .modifier(TarotRise(on: d.late, order: 2, still: d.still))
        }
        .allowsHitTesting(d.late)
        .accessibilityHidden(!d.late)
    }

    @ViewBuilder
    private func chip(_ q: TravelQ) -> some View {
        if let art = TarotBook.picked(q, d.picks) {
            Button { d.change(q) } label: {
                DomyText(art.name, .subheadline, color: TarotInk.text)
                    .padding(.horizontal, T.Space.s3)
                    .controlPad()
                    .frame(minHeight: T.Size.touch)
                    .background(TarotInk.deep, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(PressStyle())
            .accessibilityHint("點了換一張")
            .accessibilityIdentifier("travel-change-\(q.rawValue)")
        }
    }
}

/// 牌名旁邊的鉛筆：看得出名字能改
private struct TarotPen: View {
    var body: some View {
        Image(systemName: "pencil")
            .font(T.TypeScale.footnote.font)
            .foregroundStyle(TarotInk.text)
            .frame(width: TarotSize.pen, height: TarotSize.pen)
            .background(TarotInk.deep, in: Circle())
            .accessibilityHidden(true)
    }
}

/// 蓋在身份牌的名字上面：點名字或右邊的鉛筆就能改。牌在飛、還沒翻好時不出來
private struct TarotNameSpot: View {
    let d: TarotDirector

    var body: some View {
        GeometryReader { (geo: GeometryProxy) in
            // 鉛筆壓在牌的右邊線上，一半在外面，不蓋到字
            let wide: CGFloat = geo.size.width + TarotSize.pen / 2
            let y: CGFloat = geo.size.height * TarotSize.nameY / TarotSize.cardH
            Button { d.openName() } label: {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    TarotPen()
                }
                .frame(width: wide, height: T.Size.touch)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .modifier(TarotNameWords(d: d))
            .position(x: wide / 2, y: y)
        }
        // 牌面不跟系統字級，鉛筆也不跟
        .dynamicTypeSize(DynamicTypeSize.large)
        .opacity(d.late ? 1 : 0)
        .animation(d.still ? nil : TarotMotion.fade, value: d.late)
        .allowsHitTesting(d.late)
        .accessibilityHidden(!d.late)
    }
}

/// 大字級：牌名寫成一列，跟著系統字級放大
private struct TarotNameRow: View {
    let d: TarotDirector

    var body: some View {
        Button { d.openName() } label: {
            HStack(spacing: T.Space.s2) {
                DomyText(TarotBook.idTitle(d.picks) ?? "", .title3, color: TarotInk.text)
                    .fillLeading()
                TarotPen()
            }
            .padding(T.Space.s3)
            .frame(minHeight: T.Size.touch)
            .background(TarotInk.deep, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .modifier(TarotNameWords(d: d))
    }
}

/// 改牌名那兩顆共用的旁白
private struct TarotNameWords: ViewModifier {
    let d: TarotDirector

    func body(content: Content) -> some View {
        content
            .accessibilityLabel("牌的名稱，可以改")
            .accessibilityValue(TarotBook.idTitle(d.picks) ?? "")
            .accessibilityIdentifier("travel-name")
    }
}

/// 身份牌本人：位置由這一頁的版面決定，飛進來、縮回牌堆用離版面多遠算。放好之後跟著手指傾斜、反光
private struct TarotBigCard: View {
    let d: TarotDirector
    @GestureState private var finger: CGPoint? = nil

    private var leans: Bool {
        return !d.still && !d.roomy && d.late && !d.merging && !d.going
    }

    var body: some View {
        let a: TarotActor = d.big
        let layout: TarotLayout = d.layout
        let box: CGRect = layout.big ?? CGRect.zero
        let lean: CGPoint = finger ?? CGPoint.zero
        Color.clear
            .aspectRatio(TarotSize.cardW / TarotSize.cardH, contentMode: .fit)
            .onGeometryChange(for: CGRect.self) { (g: GeometryProxy) -> CGRect in
                g.frame(in: .named(tarotTable))
            } action: { (now: CGRect) in
                d.layout.big = now
            }
            .overlay {
                TimelineView(.animation(minimumInterval: nil, paused: !a.running)) { timeline in
                    let now: TimeInterval = a.time(timeline.date)
                    let p: TarotPose = a.pose(now, layout)
                    let angle: Double = a.angle(now)
                    let tilted: Double? = finger == nil ? nil : Double(lean.x) * 1.5
                    TarotCard(angle: angle, sheen: a.glint(now) ?? tilted, lifted: true) {
                        TarotIdFace(picks: d.picks, stamped: d.stamped, still: d.still, clock: angle >= 90 ? clock : nil)
                    }
                    .scaleEffect(p.w / max(1, box.width) * a.near(now))
                    .rotationEffect(Angle.degrees(p.r))
                    .offset(x: p.x - box.midX, y: p.y - box.midY)
                }
            }
            .rotation3DEffect(
                Angle.degrees(-26 * Double(lean.y)), axis: (x: 1, y: 0, z: 0), perspective: TarotSize.perspective
            )
            .rotation3DEffect(
                Angle.degrees(26 * Double(lean.x)), axis: (x: 0, y: 1, z: 0), perspective: TarotSize.perspective
            )
            .animation(TarotMotion.tilt, value: finger)
            .opacity(d.bigShown && layout.big != nil ? 1 : 0)
            .contentShape(Rectangle())
            .gesture(tilt(box.size), including: leans ? .all : .none)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TarotBook.idSpoken(d.picks) ?? "旅行牌")
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier("travel-card")
            .accessibilityHidden(!d.late)
    }

    private func tilt(_ size: CGSize) -> some Gesture {
        return DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .updating($finger) { (g: DragGesture.Value, state: inout CGPoint?, _: inout Transaction) in
                let x: CGFloat = g.location.x / max(1, size.width) - 0.5
                let y: CGFloat = g.location.y / max(1, size.height) - 0.5
                state = CGPoint(x: min(0.5, max(-0.5, x)), y: min(0.5, max(-0.5, y)))
            }
    }

    private var clock: TarotClock {
        var c: TarotClock = d.big.clock
        c.paused = d.calm
        return c
    }
}
