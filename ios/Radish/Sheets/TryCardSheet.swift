// 今天試試看的半頁（2026-12-24 介面重新規劃片 11，畫面規格的 CardFlip）：選人在哪的膠囊、一張牌、「做了」，下面「換一張」「等一下再做」。
// 從今日那一列打開（Components/TryCardRow.swift）。抽牌的規則、哪些牌會出在 RadishCore/TryCards.swift。
// 牌先蓋著，點一下翻開。「做了」收掉這張、今天不再出，再發一張蓋著的；「換一張」直接翻出下一張；
// 「等一下再做」關掉半頁，下次打開先出這張（留到做了或換掉為止）。
// 不做成癮機制：不計張數、沒有相簿、沒有稀有牌、做了也不放煙火。今天翻過哪幾張只記當天（AppState.tryToday）。
// 這裡不改行程，所以不留復原。
// 牌上沒有圖：試玩稿的場景圖 app 還沒有（片 10 的 SceneArt 還沒做），先只放字。帶韓文的牌還沒核對，Core 那邊就不出，這裡也沒有畫韓文那一塊。
import Observation
import SwiftUI

/// 牌側過去多斜算翻過去。轉到剛好 90 度系統會算不出變形、閃一下平的（跟換一版的 foldAngle 同一個理由）
private let turnAngle: Double = 89
/// 翻的時候遠近差多少。太大整張會歪
private let turnDepth: CGFloat = 0.4

/// UI 測試開的場景（帶 -uitest-scene）不用亂數，每次都出候選裡的第一張，截圖和斷言才會固定
private var tryFixed: Bool {
    #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-uitest-scene")
    #else
        return false
    #endif
}

/// 畫面上現在畫的是哪一張、哪一面。按下去那一刻資料就換好存好了，這裡只是讓牌側過去、換好、再轉回來，
/// 所以翻到一半關掉半頁也不會掉東西。連按兩次：前一次還沒轉回來，就直接換成最新的那一張
@MainActor
@Observable
private final class TryTurn {
    private(set) var card: TryCard? = nil
    /// 畫的是翻開那一面
    private(set) var open: Bool = false
    /// 牌側過去了沒
    private(set) var folded: Bool = false
    @ObservationIgnored private var task: Task<Void, Never>? = nil

    init() {}

    /// 直接換，不演：第一次擺上去、換場合、開著「減少動態效果」
    func set(_ card: TryCard?, open: Bool) {
        task?.cancel()
        task = nil
        self.card = card
        self.open = open
        folded = false
    }

    /// 側過去（Motion.flip），到一半換成新的，再轉回來
    func turn(_ card: TryCard?, open: Bool) {
        task?.cancel()
        withAnimation(Motion.flip) {
            folded = true
        }
        task = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Motion.flipHalf))
            if Task.isCancelled { return }
            self?.land(card, open)
        }
    }

    private func land(_ card: TryCard?, _ open: Bool) {
        self.card = card
        self.open = open
        withAnimation(Motion.flip) {
            folded = false
        }
        task = nil
    }
}

struct TryCardSheet: View {
    private let onClose: () -> Void

    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion: Bool
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    /// 選的場合
    @State private var at: TryPlace = TryPlace.market
    /// 現在手上這張。nil 是這個場合今天的都做了
    @State private var card: TryCard? = nil
    /// 翻開了沒
    @State private var open: Bool = false
    /// 第一張擺上去了沒。還沒擺的那一下不畫牌，不會先閃一下「都做了」
    @State private var started: Bool = false
    @State private var turn: TryTurn = TryTurn()

    init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    /// 輔助使用的大字：一開就是整張高，牌和三顆按鈕才看得完
    private var detents: Set<PresentationDetent> {
        if typeSize.isAccessibilitySize { return [.large] }
        return [.fraction(0.75), .large]  // domy-ignore: 規格的半頁約 640 高
    }

    var body: some View {
        Group {
            if let trip = store.s.trip {
                page(trip)
            } else {
                SheetScaffold("今天試試看", onClose: onClose) {
                    DomyText("現在沒有這趟。", .body, tone: .secondary)
                }
            }
        }
        .presentationDetents(detents)
    }

    private func page(_ trip: Trip) -> some View {
        let all: [TryCard] = tryCardsFor(trip)
        let today: TryToday = tryTodayOf(store.s, trip, store.tripToday)
        // 這個場合今天還有沒有別張可以換
        let other: Bool = card.map { (now: TryCard) -> Bool in
            tryPool(all, at, today).contains { (k: TryCard) -> Bool in k.id != now.id }
        } ?? false
        return SheetScaffold("今天試試看", onClose: onClose) {
            DomyText("選你人在哪，翻一張。", .subheadline, tone: .secondary)
                // 接在標題下面。不能往上縮：這是捲動區第一塊，負的留白會被捲動區的上緣切掉
            ChipRow {
                ForEach(TRY_PLACES, id: \.self) { (p: TryPlace) in
                    Chip(tryPlaceName(p), selected: p == at) {
                        pick(trip, p)
                    }
                    .accessibilityIdentifier("try-place-\(p.rawValue)")
                }
            }
            face(trip)
            actions(trip, other)
        }
        .onAppear {
            start(trip)
        }
    }

    /* ---------- 牌 ---------- */

    private var cardShape: RoundedRectangle {
        return RoundedRectangle(cornerRadius: T.Radius.xxl, style: .continuous)
    }

    private func face(_ trip: Trip) -> some View {
        return ZStack {
            if !started {
                Color.clear
                    .frame(minHeight: TryLook.cardHeight)
            } else if let shown = turn.card {
                if turn.open {
                    front(shown, trip)
                } else {
                    back(trip)
                }
            } else {
                empty
            }
        }
        .frame(maxWidth: .infinity)
        .rotation3DEffect(
            Angle.degrees(turn.folded ? turnAngle : 0), axis: (x: 0, y: 1, z: 0), perspective: turnDepth)
    }

    /// 翻開那一面：標題、怎麼做。照試玩稿的原文，是建議，不寫成一定做得到
    private func front(_ k: TryCard, _ trip: Trip) -> some View {
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(sentenceGlued(k.t), .title2)
                .accessibilityLabel(k.t)
            DomyText(sentenceGlued(tryHow(k, trip)), .subheadline)
                .accessibilityLabel(tryHow(k, trip))
        }
        .padding(T.Space.s4)
        .frame(maxWidth: .infinity, minHeight: TryLook.cardHeight, alignment: .leading)
        .background(C.surface, in: cardShape)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("try-card")
    }

    /// 蓋著那一面：橘底、裡面一圈白框，不放蘿蔔人。整張能點
    private func back(_ trip: Trip) -> some View {
        return Button {
            if TouchTravel.dragged { return }
            flip(trip)
        } label: {
            DomyText("點一下翻開", .headline, color: C.onBright)
                .padding(T.Space.s5)
                .frame(maxWidth: .infinity, minHeight: TryLook.cardHeight)
                .background(C.bright, in: cardShape)
                .overlay {
                    RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous)
                        .strokeBorder(RadishColors.big, lineWidth: TryLook.frameLine)
                        .padding(T.Space.s2)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("牌蓋著，點一下翻開")
        .accessibilityIdentifier("try-card-back")
    }

    /// 這個場合今天能出的都按過「做了」
    private var empty: some View {
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText("這裡今天的都做了", .title3)
            DomyText("換個地方再翻。", .subheadline, tone: .secondary)
        }
        .padding(T.Space.s4)
        .frame(maxWidth: .infinity, minHeight: TryLook.cardHeight, alignment: .leading)
        .background(C.surface, in: cardShape)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("try-empty")
    }

    /// 三顆按鈕。牌翻開了才有得按；還沒翻開先留著位置，翻開時下面不會跳
    private func actions(_ trip: Trip, _ other: Bool) -> some View {
        let ready: Bool = open && card != nil
        return VStack(alignment: .leading, spacing: T.Space.s3) {
            DomyButton("做了", fullWidth: true) {
                did(trip)
            }
            .accessibilityIdentifier("try-did")
            PairLayout(spacing: T.Space.s3) {
                DomyButton("換一張", variant: .secondary, size: .compact, disabled: !other, fullWidth: true) {
                    another(trip)
                }
                .accessibilityIdentifier("try-next")
                DomyButton("等一下再做", variant: .secondary, size: .compact, fullWidth: true) {
                    keep(trip)
                }
                .accessibilityIdentifier("try-later")
            }
            // 「換一張」按不了的時候用字講為什麼，不只靠變淡
            if ready && !other {
                DomyText("這裡今天只剩這一張。", .footnote, tone: .secondary)
                    .padding(.horizontal, T.Space.s1)
                    .accessibilityIdentifier("try-only")
            }
        }
        .opacity(ready ? 1 : 0)
        .allowsHitTesting(ready)
        .accessibilityHidden(!ready)
        .animation(Motion.change, value: ready)
    }

    /* ---------- 動作 ---------- */

    /// 今天的紀錄改一下再存，回 change 的結果。只記當天，不改行程，所以不留復原
    @discardableResult
    private func edit<R>(_ trip: Trip, _ change: (inout TryToday) -> R) -> R {
        var x: TryToday = tryTodayOf(store.s, trip, store.tripToday)
        let out: R = change(&x)
        let next: TryToday = x
        if store.s.tryToday != next {
            store.mutate { (d: inout AppState) -> Void in
                d.tryToday = next
            }
        }
        return out
    }

    /// 候選有 n 張，出第幾張。測試固定出第一張
    private func roll(_ n: Int) -> Int {
        if tryFixed || n <= 1 { return 0 }
        return Int.random(in: 0..<n)
    }

    private func show(_ k: TryCard?, _ faceUp: Bool, animated: Bool) {
        if animated && !reduceMotion {
            turn.turn(k, open: faceUp)
        } else {
            turn.set(k, open: faceUp)
        }
    }

    /// 半頁打開：有「等一下再做」留著的就先出那張（翻開的）；沒有就在上次選的場合發一張蓋著的
    private func start(_ trip: Trip) {
        if started { return }
        started = true
        let all: [TryCard] = tryCardsFor(trip)
        let today: TryToday = tryTodayOf(store.s, trip, store.tripToday)
        if let held = tryHeld(all, today) {
            at = held.at
            card = held
            open = true
            turn.set(held, open: true)
            return
        }
        var place: TryPlace = TryPlace.market
        if let last = today.at, TRY_PLACES.contains(last) { place = last }
        at = place
        deal(trip, place, animated: false)
    }

    /// 在這個場合發一張蓋著的。今天的都做了就沒有牌
    private func deal(_ trip: Trip, _ place: TryPlace, animated: Bool) {
        let all: [TryCard] = tryCardsFor(trip)
        let people: Int = trip.people
        let next: TryCard? = edit(trip) { (x: inout TryToday) -> TryCard? in
            x.at = place
            return tryDraw(all, place, &x, last: nil, people: people, roll: roll)
        }
        card = next
        open = false
        show(next, false, animated: animated)
    }

    private func pick(_ trip: Trip, _ place: TryPlace) {
        if place == at { return }
        at = place
        deal(trip, place, animated: false)
    }

    private func flip(_ trip: Trip) {
        guard let now = card, !open else { return }
        open = true
        Haptic.select()
        edit(trip) { (x: inout TryToday) -> Void in
            trySeen(&x, now.id)
        }
        show(now, true, animated: true)
    }

    /// 換一張：直接翻出下一張。換掉的那張如果是「等一下再做」留著的，就不再留
    private func another(_ trip: Trip) {
        guard let now = card, open else { return }
        let all: [TryCard] = tryCardsFor(trip)
        let people: Int = trip.people
        let place: TryPlace = at
        let next: TryCard? = edit(trip) { (x: inout TryToday) -> TryCard? in
            guard let got = tryDraw(all, place, &x, last: now.id, people: people, roll: roll) else { return nil }
            trySeen(&x, got.id)
            if x.later == now.id { x.later = nil }
            return got
        }
        guard let next else { return }
        card = next
        Haptic.select()
        show(next, true, animated: true)
    }

    /// 做了：收掉這張，今天不再出。不計張數、不留相簿，再發一張蓋著的
    private func did(_ trip: Trip) {
        guard let now = card, open else { return }
        let all: [TryCard] = tryCardsFor(trip)
        let people: Int = trip.people
        let place: TryPlace = at
        let next: TryCard? = edit(trip) { (x: inout TryToday) -> TryCard? in
            tryDone(&x, now.id)
            return tryDraw(all, place, &x, last: nil, people: people, roll: roll)
        }
        card = next
        open = false
        show(next, false, animated: true)
    }

    /// 等一下再做：記下這張、關掉半頁，下次打開先出它
    private func keep(_ trip: Trip) {
        guard let now = card, open else { return }
        edit(trip) { (x: inout TryToday) -> Void in
            x.later = now.id
        }
        onClose()
        store.say("這張先留著，下次打開先出它。")
    }
}
