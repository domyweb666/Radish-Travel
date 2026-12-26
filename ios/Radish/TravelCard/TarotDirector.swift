// 旅行牌的流程：現在在哪一頁、桌上有哪些牌、下一步演什麼。
// 一次只有一段在演（script）。換一段、離開畫面都先取消上一段；答案在點下去的當下就記好，動畫只是跟著走，取消也不會掉。
import SwiftUI
import UIKit

enum TarotPage: Equatable {
    case intro
    case ask(Int)
    case words
    case card
}

/// 一次閃光：一圈外框放大淡掉，加上往外飛的星星
struct TarotBurst: Identifiable {
    struct Spark {
        let angle: Double
        let far: Double
        let size: Double
        let seconds: Double
        let gold: Bool
    }

    let id: Int
    let start: TimeInterval
    let pose: TarotPose
    let grow: Double
    let sparks: [Spark]
}

@MainActor
@Observable
final class TarotDirector {
    private(set) var page: TarotPage
    var picks: TravelPicks
    var layout: TarotLayout = TarotLayout()

    /// 桌上的牌：正在選的這一手，加上還在往牌堆收的
    private(set) var cards: [TarotActor] = []
    /// 合成時從格子升起的五張
    private(set) var loose: [TarotActor] = []
    /// 身份牌
    private(set) var big: TarotActor
    private(set) var bigShown: Bool = false
    /// 格子裡現在放著哪張。留下的那張落地才放進來
    private(set) var laid: [TravelQ: TarotArtKey]
    /// 每一格落過幾次，換了就擠一下
    private(set) var landed: [Int]
    private(set) var fan: TarotFanShow
    /// 牌扇都到位了
    private(set) var fanSettled: Bool = false
    private(set) var bursts: [TarotBurst] = []
    private(set) var nudge: Int = 0
    /// 合成亮一下：數字變了就亮
    private(set) var flash: Int = 0
    /// 這一手留了哪張
    private(set) var chosen: Int? = nil
    /// 合成在演，點一下跳到最後
    private(set) var merging: Bool = false
    private(set) var stamped: Bool = false
    private(set) var titled: Bool = false
    /// 身份牌下面那些字和按鈕出來了沒
    private(set) var late: Bool = false
    /// 從身份牌點了要換哪一題
    private(set) var fixing: Bool = false
    /// 身份牌正在飛回牌堆，等一下換頁
    private(set) var going: Bool = false
    /// 按了「用這張開一趟」：答案存好了，之後點什麼都不算
    private(set) var sent: Bool = false
    /// 身份牌正縮到開一趟那張小牌的位置，背景跟著淡掉
    private(set) var homing: Bool = false
    /// 正在改牌名
    private(set) var naming: Bool = false
    /// 不是從頭開始的（接著做、改牌）：每一頁都給離開的路
    let resumed: Bool

    /// 開著「減少動態效果」：全部直接換畫面
    var still: Bool = false
    /// 大字級：手牌改成清單，一題一題直接換
    var roomy: Bool = false
    /// 不播一直重複的小動作（減少動態、低耗電、不在前景）
    var calm: Bool = false

    @ObservationIgnored var keep: @MainActor (TravelPicks) -> Void = { (_: TravelPicks) in }
    @ObservationIgnored private var script: Task<Void, Never>? = nil
    @ObservationIgnored private var serial: Int = 0
    @ObservationIgnored private var away: Bool = false
    /// 這一頁幾點開始收點擊（hush）
    @ObservationIgnored private var openAt: TimeInterval = 0
    @ObservationIgnored private var began: Bool = false
    /// 牌打開時是哪一套、四套各自的牌名、上一次自動放上去的牌名（travelNameAfter）
    @ObservationIgnored private let opened: TripKind?
    @ObservationIgnored private let names: [TripKind: String]
    @ObservationIgnored private var loadedName: String?

    /// 手牌那幾頁不演
    private var flat: Bool { return still || roomy }

    init(picks: TravelPicks, startAtCard: Bool, opened: TripKind?, names: [TripKind: String]) {
        self.picks = picks
        self.opened = opened
        self.names = names
        self.loadedName = opened.flatMap { (k: TripKind) -> String? in names[k] }
        self.laid = TarotBook.laid(picks)
        self.landed = Array(repeating: 0, count: TarotBook.count)
        self.fan = TarotFanShow(enter: tarotNow())
        self.big = TarotActor(id: 0, option: nil, art: nil, order: 0, at: TarotSpot.big, front: false)
        let anyDone: Bool = TravelQ.allCases.contains { (q: TravelQ) -> Bool in TarotBook.picked(q, picks) != nil }
        self.resumed = anyDone
        if startAtCard && picks.done {
            self.page = .card
        } else if !anyDone {
            self.page = .intro
        } else if let i = TarotBook.firstOpen(picks) {
            self.page = .ask(i)
        } else {
            self.page = .words
        }
    }

    // MARK: 進出

    /// 畫面出來了，或切出去再回來
    func appear() {
        guard !began || away else { return }
        began = true
        away = false
        switch page {
        case .intro:
            openFan(fromDeck: false)
        case .ask:
            if fixing {
                restCard()
            } else if let i = TarotBook.firstOpen(picks) {
                ask(i)
            } else {
                words()
            }
        case .words:
            words()
        case .card:
            restCard()
        }
    }

    /// 離開畫面：停掉在演的，答案都記著
    func leave() {
        away = true
        stop()
        cards = []
        loose = []
        bursts = []
        laid = TarotBook.laid(picks)
    }

    /// 停掉在演的那一段，牌留在現在飛到的地方，接下去的動作從那裡接手
    private func cut() {
        script?.cancel()
        script = nil
    }

    private func stop() {
        cut()
        for a in cards { a.settle() }
        for a in loose { a.settle() }
        big.settle()
        merging = false
        going = false
    }

    private func play(_ steps: @escaping @MainActor () async throws -> Void) {
        script?.cancel()
        script = Task {
            do {
                try Task.checkCancellation()
                try await steps()
            } catch {
                // 被下一段或離開畫面取消了
            }
        }
    }

    private func pause(_ seconds: Double) async throws {
        try await Task.sleep(for: .seconds(seconds))
        // 剛好睡完、還沒輪到就被取消的，sleep 不會丟錯，要自己看
        try Task.checkCancellation()
    }

    /// 剛換一頁：先不收點擊。減少動態、大字級是直接換畫面，連點的第二下會點到下一頁同一個位置的東西
    private func hush() {
        openAt = tarotNow() + TarotTime.settle
    }

    private var awake: Bool { return tarotNow() >= openAt }

    private func nextId() -> Int {
        serial += 1
        return serial
    }

    // MARK: 開場

    private func openFan(fromDeck: Bool) {
        stop()
        page = .intro
        layout.raised = false
        fan = TarotFanShow(enter: tarotNow(), fromDeck: fromDeck)
        fanSettled = still
        guard !still else { return }
        play { [self] in
            try await pause(TarotFanShow.entering)
            fanSettled = true
        }
    }

    /// 開始：收攏、洗牌、飛到右上角當牌堆
    func start() {
        guard page == .intro, fan.go == nil else { return }
        let first: Int? = TarotBook.firstOpen(picks)
        guard !flat else {
            next(first)
            return
        }
        fan.go = tarotNow()
        play { [self] in
            try await pause(TarotFanShow.whole)
            next(first)
        }
    }

    private func next(_ i: Int?) {
        if let i {
            ask(i)
        } else {
            words()
        }
    }

    // MARK: 一題

    private func ask(_ i: Int, wait: Double = 0) {
        let q: TravelQ = TarotBook.question(i)
        let options: [TarotOption] = TarotBook.options(q)
        chosen = nil
        layout.raised = false
        layout.hand = options.count
        page = .ask(i)
        hush()
        // 還在往牌堆收的留著收完，其他的換掉
        cards = cards.filter { (a: TarotActor) -> Bool in a.leaving && a.running }
        let flat: Bool = self.flat
        let begin: TimeInterval = tarotNow() + wait + TarotTime.dealWait
        var hand: [TarotActor] = []
        for (n, o) in options.enumerated() {
            let from: TarotSpot = flat ? TarotSpot.hand(n) : TarotSpot.deck
            let a: TarotActor = TarotActor(id: nextId(), option: o, art: o.art, order: n, at: from, front: flat)
            if !flat {
                let run: TarotRun = TarotRun(start: begin + Double(n) * TarotTime.dealStep, seconds: TarotTime.deal, ease: .deal)
                a.go(TarotFly(run: run, from: .deck, to: .hand(n), lift: 26, turn: n % 2 == 1 ? 10 : -14, swell: 0.06))
            }
            hand.append(a)
        }
        cards += hand
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
        guard !flat else {
            script?.cancel()
            return
        }
        let dealt: [TarotActor] = hand
        play { [self] in
            try await pause(wait + TarotTime.dealWait)
            for n in dealt.indices {
                nudge += 1
                Haptic.impact(.light)
                if n < dealt.count - 1 { try await pause(TarotTime.dealStep) }
            }
            let spent: Double = TarotTime.dealStep * Double(max(0, dealt.count - 1))
            try await pause(max(0, TarotTime.flipWait - TarotTime.dealWait - spent))
            for a in dealt {
                a.open(TarotTime.flip, at: tarotNow())
                try await pause(TarotTime.flipStep)
            }
        }
    }

    /// 這張選了沒：剛留下的，或改牌時原本就是這張
    func isPicked(_ a: TarotActor) -> Bool {
        if let chosen { return chosen == a.id }
        guard fixing, let o = a.option else { return false }
        return TarotBook.picked(o.q, picks) == o.art
    }

    /// 留一張。同一手只認第一下
    func choose(_ a: TarotActor) {
        guard case .ask(let i) = page, awake, chosen == nil, !a.leaving, let o = a.option else { return }
        chosen = a.id
        TarotBook.choose(o, &picks)
        if o.q == .who { followName() }
        keep(picks)
        Haptic.impact(.medium)
        AccessibilityNotification.Announcement("留下\(o.name)").post()
        guard !flat else {
            laid[o.q] = o.art
            advance()
            return
        }
        let now: TimeInterval = tarotNow()
        var order: Int = 0
        for x in cards where x.id != a.id && !x.leaving {
            recall(x, after: TarotTime.backWait + Double(order) * TarotTime.backStep)
            order += 1
        }
        // 還沒翻開就被點了：邊升起邊翻
        if !a.front { a.open(TarotTime.flipFast, at: now) }
        a.lifted = true
        a.clock.picked = now
        let up: TarotRun = TarotRun(start: now, seconds: TarotTime.rise, ease: .soft)
        a.go(TarotFly(run: up, from: .at(a.pose(now, layout)), to: .middle, lift: 10, swell: 0.05))
        play { [self] in
            try await pause(TarotTime.riseFlash)
            burst(layout.pose(.middle), grow: 1.35, count: 14, far: TarotSize.sparkFar)
            a.shine(TarotTime.sheenKeep, at: tarotNow())
            try await pause(TarotTime.riseHold)
            let down: TarotRun = TarotRun(start: tarotNow(), seconds: TarotTime.land, ease: .land)
            a.go(TarotFly(run: down, from: .middle, to: .slot(i), lift: 46, turn: i < 2 ? -12 : 12))
            try await pause(TarotTime.landHold)
            laid[o.q] = o.art
            landed[i] += 1
            cards.removeAll { (x: TarotActor) -> Bool in x.id == a.id }
            burst(layout.pose(.slot(i)), grow: 1.7, count: 0, far: 0)
            try await pause(fixing ? TarotTime.nextFix : TarotTime.next)
            advance()
        }
    }

    private func advance() {
        if fixing {
            fixing = false
            showCard()
        } else {
            next(TarotBook.firstOpen(picks))
        }
    }

    /// 收進牌堆：正面朝上的邊飛邊蓋回去
    private func recall(_ a: TarotActor, after wait: Double) {
        let now: TimeInterval = tarotNow()
        let from: TarotPose = a.pose(now, layout)
        a.leaving = true
        a.lifted = false
        a.clock.picked = nil
        a.close(at: now)
        let run: TarotRun = TarotRun(start: now + wait, seconds: TarotTime.back, ease: .back)
        a.go(TarotFly(run: run, from: .at(from), to: .deck, lift: 18, turn: -8))
    }

    /// 格子裡那張拿出來，收回牌堆
    private func takeBack(_ i: Int) {
        let q: TravelQ = TarotBook.question(i)
        guard let art = laid[q] else { return }
        laid[q] = nil
        guard !flat else { return }
        let a: TarotActor = TarotActor(
            id: nextId(), option: nil, art: art, order: 0, at: .at(layout.pose(.slot(i))), front: true)
        cards.append(a)
        recall(a, after: 0)
    }

    // MARK: 返回

    /// 左上角的返回，什麼時候都能按
    func back() {
        switch page {
        case .intro:
            return
        case .ask(let i):
            if fixing {
                stop()
                fixing = false
                cards = []
                laid = TarotBook.laid(picks)
                showCard()
            } else {
                goBack(to: i - 1)
            }
        case .words:
            goBack(to: TarotBook.count - 1)
        case .card:
            fixing = false
            words()
        }
    }

    /// 退到第 i 題：這題和後面的答案拿掉，牌收回牌堆再重發。-1 是退到開場
    private func goBack(to i: Int) {
        cut()
        if !flat {
            var order: Int = 0
            for a in cards where !a.leaving {
                recall(a, after: Double(order) * TarotTime.backStep)
                order += 1
            }
        }
        for j in max(0, i)..<TarotBook.count {
            takeBack(j)
            TarotBook.clear(TarotBook.question(j), &picks)
        }
        // 收回的也要存：不然這時 app 被關掉，再開會跳過剛退回來的那一題
        keep(picks)
        guard i >= 0 else {
            cards = []
            openFan(fromDeck: true)
            return
        }
        ask(i, wait: flat ? 0 : TarotTime.backThenDeal)
    }

    // MARK: 最後一頁

    private func words() {
        stop()
        cards = []
        loose = []
        bigShown = false
        laid = TarotBook.laid(picks)
        page = .words
        hush()
        layout.raised = true
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
    }

    func toggle(_ tag: TravelTag) {
        guard awake else { return }
        if picks.tags.contains(tag) {
            picks.tags.remove(tag)
        } else {
            picks.tags.insert(tag)
        }
        keep(picks)
    }

    func say(_ text: String) {
        let cut: String = String(text.prefix(TRAVEL_SAID_MAX))
        guard cut != picks.said else { return }
        picks.said = cut
        keep(picks)
    }

    // MARK: 合成

    /// 完成：五張從格子升起、繞圈收攏、亮一下、翻面，小圖一個一個蓋上去
    func finish() {
        guard page == .words, awake, picks.done else { return }
        keep(picks)
        guard !still else {
            restCard()
            Haptic.notify(.success)
            return
        }
        var five: [TarotActor] = []
        for (n, q) in TravelQ.allCases.enumerated() {
            guard let art = laid[q] else { continue }
            let spot: TarotSpot = .at(layout.pose(.slot(n)))
            five.append(TarotActor(id: nextId(), option: nil, art: art, order: n, at: spot, front: true))
        }
        loose = five
        openCardPage()
        merging = true
        play { [self] in
            try await waitForBig()
            let now: TimeInterval = tarotNow()
            for a in five { a.circle(at: now + Double(a.order) * TarotTime.orbitStep) }
            try await pause(TarotTime.orbitHold)
            loose = []
            let home: TarotPose = layout.pose(.big)
            burst(home, grow: 1.5, count: 24, far: TarotSize.sparkBig)
            flash += 1
            let small: TarotPose = TarotPose(x: home.x, y: home.y, w: home.w * 0.42, r: -10)
            let run: TarotRun = TarotRun(start: tarotNow(), seconds: TarotTime.pop, ease: .soft)
            big.go(TarotFly(run: run, from: .at(small), to: .big))
            bigShown = true
            try await pause(TarotTime.popHold)
            big.open(TarotTime.bigFlip, at: tarotNow())
            Haptic.notify(.success)
            try await pause(TarotTime.bigFlipHold)
            titled = true
            stamped = true
            try await pause(TarotTime.lateHold)
            late = true
            try await pause(TarotTime.lastHold)
            merging = false
        }
    }

    /// 合成演到一半點一下：直接到最後
    func skipToEnd() {
        guard merging, awake else { return }
        let opened: Bool = big.front
        restCard()
        if !opened { Haptic.notify(.success) }
    }

    private func openCardPage() {
        stop()
        cards = []
        layout.big = nil
        layout.raised = false
        big.place(.big, front: false)
        bigShown = false
        stamped = false
        titled = false
        late = false
        page = .card
        hush()
    }

    /// 身份牌那頁，全部到位、不演
    private func restCard() {
        stop()
        cards = []
        loose = []
        fixing = false
        layout.raised = false
        big.place(.big, front: true)
        bigShown = true
        stamped = true
        titled = true
        late = true
        page = .card
        hush()
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
    }

    /// 換好一張回來：身份牌從牌堆飛回中間，再翻開
    private func showCard() {
        guard !flat else {
            restCard()
            return
        }
        openCardPage()
        stamped = true
        play { [self] in
            try await waitForBig()
            let run: TarotRun = TarotRun(start: tarotNow(), seconds: TarotTime.toDeck, ease: .inOut)
            big.go(TarotFly(run: run, from: .deck, to: .big, lift: 40, turn: 8))
            bigShown = true
            titled = true
            late = true
            try await pause(TarotTime.quickFlipWait)
            big.open(TarotTime.quickFlip, at: tarotNow())
        }
    }

    /// 身份牌的位置要等那一頁排好才知道。等不到（不該發生）就照牌堆的位置演，不卡住
    private func waitForBig() async throws {
        for _ in 0..<30 {
            if layout.big != nil { return }
            try await pause(TarotTime.layoutTick)
        }
    }

    /// 點一個換一張：身份牌蓋回去、飛回牌堆，再發那一題
    func change(_ q: TravelQ) {
        guard page == .card, awake, !sent, !merging, !going, let i = TravelQ.allCases.firstIndex(of: q) else { return }
        cut()
        guard !flat else {
            fixing = true
            laid = TarotBook.laid(picks)
            ask(i)
            return
        }
        going = true
        late = false
        titled = false
        let now: TimeInterval = tarotNow()
        let from: TarotPose = big.pose(now, layout)
        big.close(at: now)
        let run: TarotRun = TarotRun(start: now, seconds: TarotTime.toDeck, ease: .inOut)
        big.go(TarotFly(run: run, from: .at(from), to: .deck, lift: 40, turn: -8))
        play { [self] in
            try await pause(TarotTime.toDeck)
            going = false
            bigShown = false
            fixing = true
            laid = TarotBook.laid(picks)
            ask(i)
        }
    }

    // MARK: 牌名

    /// 換了跟誰去：這次沒改過牌名的，換成那一套自己的
    private func followName() {
        guard let who = picks.who else { return }
        let next: String? = travelNameAfter(picks.name, loaded: loadedName, who: who, opened: opened, names: names)
        if picks.name == loadedName { loadedName = next }
        picks.name = next
    }

    func openName() {
        guard canUse, !merging, !going, !naming else { return }
        naming = true
    }

    /// 打一個字叫一次，牌面跟著換。空的、跟自動組的一樣，就是用自動的
    func rename(_ raw: String) {
        let clean: String? = cleanCardName(raw)
        let next: String? = clean == TarotBook.autoTitle(picks) ? nil : clean
        guard next != picks.name else { return }
        picks.name = next
        keep(picks)
    }

    func closeName() {
        guard naming else { return }
        naming = false
        hush()
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
    }

    // MARK: 收掉

    /// 「用這張開一趟」現在按得下去嗎
    var canUse: Bool { return page == .card && late && !sent && awake }

    /// 答案存好之後收掉：身份牌縮到開一趟上面那張小牌的位置、背景淡掉，再關。
    /// place 每次問都是現在的位置，nil 是沒有那張小牌或看不到，那就照平常滑下去。close 給 true 是已經縮到位
    func land(on place: @escaping @MainActor () -> TarotPose?, close: @escaping @MainActor (Bool) -> Void) {
        sent = true
        guard !flat, layout.big != nil, place() != nil else {
            close(false)
            return
        }
        play { [self] in
            // 答案剛存，等小牌那一列照新的字排好
            try await pause(TarotTime.layoutTick * 3)
            guard let home = place() else {
                close(false)
                return
            }
            let now: TimeInterval = tarotNow()
            let from: TarotPose = big.pose(now, layout)
            // 換好一張剛飛回來、還沒翻開就按了
            if !big.front { big.open(TarotTime.quickFlip, at: now) }
            let run: TarotRun = TarotRun(start: now, seconds: TarotTime.toDeck, ease: .inOut)
            big.go(TarotFly(run: run, from: .at(from), to: .at(home), lift: 40, turn: -8))
            homing = true
            late = false
            try await pause(TarotTime.toDeck)
            close(true)
        }
    }

    // MARK: 閃光

    private func burst(_ pose: TarotPose, grow: Double, count: Int, far: CGFloat) {
        var sparks: [TarotBurst.Spark] = []
        for i in 0..<count {
            let a: Double = Double(i) / Double(count) * 2 * Double.pi + Double.random(in: 0...0.3)
            sparks.append(
                TarotBurst.Spark(
                    angle: a, far: Double(far) * Double.random(in: 1...1.7), size: Double.random(in: 6...16),
                    seconds: TarotTime.spark + Double.random(in: 0...TarotTime.sparkMore), gold: i % 3 != 0))
        }
        let one: TarotBurst = TarotBurst(id: nextId(), start: tarotNow(), pose: pose, grow: grow, sparks: sparks)
        bursts.append(one)
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(TarotTime.burstGone))
            self?.bursts.removeAll { (b: TarotBurst) -> Bool in b.id == one.id }
        }
    }
}
