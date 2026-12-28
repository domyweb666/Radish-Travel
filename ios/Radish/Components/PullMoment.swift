// 收一張牌的那一下。按「去過了，收起來」之後蓋滿整個畫面：
// 牌背浮在打開的行李箱上面 → 拿起來（輕震）→ 翻面，變成這一站的牌（中震，站名和那一句出現）→
// 掉進箱子（重震），箱子輕輕一沉 → 成功的震動。
// 整段大約兩秒，點一下可以提早關掉。開著 VoiceOver 時不自己關，等他按（2026-12-29：聽不完就關掉，焦點跳到下一站的「去過了」）。開著「減少動態效果」時不翻不掉、字不往上滑，直接淡入牌已經在箱子裡的樣子。
// 2026-12-28 多米選的甲案，取代拔蘿蔔；樣張 .uiux/15-改名Deckaway-2026-12-28/取代蘿蔔-樣張.png。
// 字的順序照線框 A10（S08）：站名、那一句、最下面「點一下關掉」；前後沒有 AI 的話。
// 用法：放在 `.fullScreenCover` 裡，外面加 `.presentationBackground(Color.clear)`，出現和收掉都關掉系統的滑入動畫
// （淡入淡出這裡自己做）。底是不透明的畫布色，淡入完就看不到後面的畫面。
import SwiftUI
import UIKit

/// 這一段動畫自己的節奏（秒），只在這裡用。加起來跟拔蘿蔔那時一樣約 2.2 秒
private enum PullMS {
    static let fade: Double = 0.16  // domy-ignore: 這一段動畫自己的節奏，只在這裡用
    static let lift: Double = 0.16  // domy-ignore: 同上
    static let flip: Double = 0.36  // domy-ignore: 同上
    static let look: Double = 0.1  // domy-ignore: 同上。翻開之後停一下，看清楚是哪一張
    static let drop: Double = 0.24  // domy-ignore: 同上
    static let sink: Double = 0.08  // domy-ignore: 同上
    static let settle: Double = 0.16  // domy-ignore: 同上
    static let text: Double = 0.2  // domy-ignore: 同上
    static let hold: Double = 0.7  // domy-ignore: 同上
    static let still: Double = 1.1  // domy-ignore: 減少動態效果時停多久
    static let out: Double = 0.22  // domy-ignore: 同上
}

/// 牌和箱子的位置，單位是箱子自己的格子（CaseFront.arrival，寬 300）。高低從箱口的上緣算，負的在上面
private enum PullSpot {
    static let scrim: Double = 1  // domy-ignore: 底的濃度。1 是完全不透明，後面的畫面不會透出來
    static let head: CGFloat = 264  // domy-ignore: 箱口上面留多高，牌拿到最高也不出去
    static let rest: CGFloat = -122  // domy-ignore: 牌一開始在哪，下緣剛好在箱口上面
    static let up: CGFloat = -140  // domy-ignore: 拿起來之後在哪
    static let inside: CGFloat = -15  // domy-ignore: 插進箱子之後在哪，下面四成在箱口後面
    static let insideScale: CGFloat = 0.8  // domy-ignore: 插進箱子之後的大小
    static let sink: CGFloat = 7  // domy-ignore: 牌掉進去，箱子往下沉多少
    static let oldX: CGFloat = 54  // domy-ignore: 先前那兩張離中間多遠
    static let oldY: CGFloat = -21  // domy-ignore: 先前那兩張在哪
    static let oldScale: CGFloat = 0.62  // domy-ignore: 先前那兩張多大
    static let oldTilt: Double = 14  // domy-ignore: 先前那兩張歪幾度
    static let bigType: CGFloat = 0.8  // domy-ignore: 輔助大字時整塊縮小，留位置給字
}

/// 等幾秒。等的時候畫面收掉了就回 false
private func pullPause(_ seconds: Double) async -> Bool {
    let nanos: UInt64 = UInt64(max(0, seconds) * 1_000_000_000)
    try? await Task.sleep(nanoseconds: nanos)
    return !Task.isCancelled
}

/// 正在收的那張牌。翻面的途中每一格都要重算露出哪一面，所以角度自己跟著動畫走
private struct PullCard: View, Animatable {
    var angle: Double
    let card: VisitedCard
    let lifted: Bool

    var animatableData: Double {
        get { return angle }
        set { angle = newValue }
    }

    var body: some View {
        TarotCard(angle: angle, lifted: lifted) {
            StopFace(card: card)
        }
    }
}

struct PullMoment: View {
    let name: String
    let line: String
    /// 這一站的牌
    let card: VisitedCard
    /// 箱子裡先前就有的牌，最多畫兩張
    let earlier: [VisitedCard]
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver: Bool
    @State private var fade: Double = 0
    @State private var angle: Double = 0
    @State private var y: CGFloat = PullSpot.rest
    @State private var scale: CGFloat = 1
    @State private var lifted: Bool = false
    @State private var sink: CGFloat = 0
    @State private var text: Double = 0
    @State private var closing: Bool = false

    init(name: String, line: String, card: VisitedCard, earlier: [VisitedCard] = [], onDone: @escaping () -> Void) {
        self.name = name
        self.line = line
        self.card = card
        self.earlier = Array(earlier.prefix(2))
        self.onDone = onDone
    }

    var body: some View {
        ZStack {
            C.canvas
                .opacity(fade * PullSpot.scrim)
                .ignoresSafeArea()
            VStack(spacing: T.Space.s5) {
                stage
                words
            }
            .padding(T.Space.s6)
            .opacity(fade)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            close()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name)，\(line)點一下關掉")
        .accessibilityAddTraits([.isButton, .isModal])
        .accessibilityAction {
            close()
        }
        .accessibilityIdentifier("pull-moment")
        .task {
            // 只在出現的那一刻跑一次
            await run()
        }
    }

    /// 先前的牌、這一站的牌、箱子的正面，由後往前疊
    private var stage: some View {
        let front: CaseFront = CaseFront.arrival
        let wide: CGFloat = T.Size.heroRing * (typeSize.isAccessibilitySize ? PullSpot.bigType : 1)
        let k: CGFloat = wide / front.width
        let mid: CGFloat = wide / 2
        let cardW: CGFloat = TarotSize.cardW * k
        return ZStack {
            ForEach(Array(earlier.enumerated()), id: \.offset) { (i: Int, old: VisitedCard) in
                oldCard(old, side: i == 0 ? -1 : 1, mid: mid, k: k)
            }
            PullCard(angle: angle, card: card, lifted: lifted)
                .frame(width: cardW, height: cardW * TarotSize.ratio)
                .scaleEffect(scale)
                .position(x: mid, y: (PullSpot.head + y) * k)
            OpenCase(look: front, width: wide)
                .position(x: mid, y: (PullSpot.head + front.tall / 2) * k)
        }
        .frame(width: wide, height: (PullSpot.head + front.tall) * k)
        .offset(y: sink * k)
    }

    private func oldCard(_ old: VisitedCard, side: CGFloat, mid: CGFloat, k: CGFloat) -> some View {
        let w: CGFloat = TarotSize.cardW * PullSpot.oldScale * k
        return StopFace(card: old, named: false)
            .frame(width: w, height: w * TarotSize.ratio)
            .rotationEffect(Angle.degrees(PullSpot.oldTilt * Double(side)))
            .position(x: mid + side * PullSpot.oldX * k, y: (PullSpot.head + PullSpot.oldY) * k)
    }

    /// 站名、那一句、點一下關掉。照線框 A10 的順序
    private var words: some View {
        VStack(spacing: T.Space.s2) {
            DomyText(nameGlued(name), .title2, align: .center)
            // 「多一張牌」不從中間斷。念的是外面整塊的原字
            DomyText(sentenceGlued(line), .largeTitle, align: .center)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            DomyText("點一下關掉", .footnote, tone: .secondary, align: .center)
                .padding(.top, T.Space.s3)
        }
        .opacity(text)
        .offset(y: reduceMotion ? 0 : CGFloat(1 - text) * T.Space.s3)
    }

    private func close() {
        if closing { return }
        closing = true
        withAnimation(.easeOut(duration: PullMS.out)) {
            fade = 0
        }
        let done: () -> Void = onDone
        Task { @MainActor in
            let nanos: UInt64 = UInt64(PullMS.out * 1_000_000_000)
            try? await Task.sleep(nanoseconds: nanos)
            done()
        }
    }

    /// 等幾秒再演下一步。畫面收掉了、或點一下關掉了就回 false，後面的震動也不再出來
    private func step(_ seconds: Double) async -> Bool {
        let here: Bool = await pullPause(seconds)
        return here && !closing
    }

    private func run() async {
        if reduceMotion {
            angle = 180
            y = PullSpot.inside
            scale = PullSpot.insideScale
            withAnimation(.easeOut(duration: PullMS.fade)) {
                fade = 1
            }
            withAnimation(.easeOut(duration: PullMS.text)) {
                text = 1
            }
            Haptic.notify(.success)
            guard await step(PullMS.still + PullMS.fade) else { return }
            if !voiceOver { close() }
            return
        }

        withAnimation(.easeOut(duration: PullMS.fade)) {
            fade = 1
        }
        guard await step(PullMS.fade) else { return }

        // 拿起來
        Haptic.impact(.light)
        withAnimation(.easeOut(duration: PullMS.lift)) {
            y = PullSpot.up
            lifted = true
        }
        guard await step(PullMS.lift) else { return }

        // 翻面。翻到一半這一站的圖露出來，站名和那一句跟著出現
        withAnimation(.easeInOut(duration: PullMS.flip)) {
            angle = 180
        }
        guard await step(PullMS.flip / 2) else { return }
        Haptic.impact(.medium)
        withAnimation(.easeOut(duration: PullMS.text)) {
            text = 1
        }
        guard await step(PullMS.flip / 2 + PullMS.look) else { return }

        // 掉進箱子
        withAnimation(.easeIn(duration: PullMS.drop)) {
            y = PullSpot.inside
            scale = PullSpot.insideScale
            lifted = false
        }
        guard await step(PullMS.drop) else { return }

        // 箱子輕輕一沉，回到原位就停，不來回彈
        Haptic.impact(.heavy)
        withAnimation(.easeOut(duration: PullMS.sink)) {
            sink = PullSpot.sink
        }
        guard await step(PullMS.sink) else { return }
        withAnimation(.easeOut(duration: PullMS.settle)) {
            sink = 0
        }
        guard await step(PullMS.settle) else { return }
        Haptic.notify(.success)
        guard await step(PullMS.hold) else { return }
        if !voiceOver { close() }
    }
}
