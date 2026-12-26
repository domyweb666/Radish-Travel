// 牌桌：每個東西的位置怎麼算、一張牌怎麼從一處飛到另一處。
// 位置存的是「牌堆」「第幾格」這種名字，畫的時候才換成座標，所以版面中途變了牌也不會停在舊位置。
// 每張牌記著「幾點開始、多久、從哪到哪」，畫面照現在的時間算出樣子；時間過了就停下來不再重畫。
import SwiftUI

/// 一張牌在桌上的樣子：中心、寬、歪幾度
struct TarotPose: Equatable {
    var x: CGFloat
    var y: CGFloat
    var w: CGFloat
    var r: Double = 0
}

enum TarotSpot: Equatable {
    case deck
    case hand(Int)
    /// 手牌那一區的正中間，留下的那張升到這裡
    case middle
    case slot(Int)
    case big
    case at(TarotPose)
}

/// 桌面的尺寸。題目那塊、身份牌、牌扇、完成鈕的高度是畫面量了報進來的，其他照固定值算
struct TarotLayout: Equatable {
    var size: CGSize = CGSize.zero
    /// 桌面左上角在整個螢幕的哪裡。縮到開一趟那張小牌時換算用
    var origin: CGPoint = CGPoint.zero
    /// 題目那一塊多高
    var head: CGFloat = TarotSize.headMin
    /// 這一題幾張牌
    var hand: Int = 4
    /// 「完成」那顆多高
    var button: CGFloat = T.Size.button
    /// 格子抬到「完成」上面了沒
    var raised: Bool = false
    var fan: CGRect? = nil
    var big: CGRect? = nil

    /// 上面那排按鈕的下緣
    var barEnd: CGFloat { return TarotSize.top + TarotSize.bar }

    var slotY: CGFloat {
        let lift: CGFloat = raised ? button + T.Space.s5 : 0
        return size.height - TarotSize.bottom - TarotSize.slotH / 2 - lift
    }

    private var handBox: CGRect {
        let top: CGFloat = barEnd + max(TarotSize.headMin, head) + T.Space.s2
        let end: CGFloat = size.height - TarotSize.bottom - TarotSize.slotH - T.Space.s3
        return CGRect(x: TarotSize.margin, y: top, width: max(1, size.width - TarotSize.margin * 2), height: max(1, end - top))
    }

    /// 手牌一張多寬：兩張一排、排兩排放得下，最高到 handMax
    var handW: CGFloat {
        let box: CGRect = handBox
        let tall: CGFloat = min(TarotSize.handMax, (box.height - TarotSize.gap) / 2)
        return max(1, min(tall / TarotSize.ratio, (box.width - TarotSize.gap) / 2))
    }

    /// 第 n 張放哪。三張的時候最後一張置中
    private func handPose(_ n: Int) -> TarotPose {
        let box: CGRect = handBox
        let w: CGFloat = handW
        let h: CGFloat = w * TarotSize.ratio
        let rows: Int = max(1, (hand + 1) / 2)
        let row: Int = n / 2
        let inRow: Int = min(2, hand - row * 2)
        let col: CGFloat = CGFloat(n % 2) - CGFloat(max(1, inRow) - 1) / 2
        let down: CGFloat = CGFloat(row) - CGFloat(rows - 1) / 2
        return TarotPose(x: box.midX + col * (w + TarotSize.gap), y: box.midY + down * (h + TarotSize.gap), w: w)
    }

    func pose(_ spot: TarotSpot) -> TarotPose {
        switch spot {
        case .deck:
            let x: CGFloat = size.width - TarotSize.margin - TarotSize.deckW / 2
            let y: CGFloat = barEnd + TarotSize.deckStep + TarotSize.deckW * TarotSize.ratio / 2
            return TarotPose(x: x, y: y, w: TarotSize.deckW)
        case .hand(let n):
            return handPose(n)
        case .middle:
            let box: CGRect = handBox
            return TarotPose(x: box.midX, y: box.midY, w: handW * 1.22)
        case .slot(let i):
            let step: CGFloat = TarotSize.slotW + TarotSize.slotGap
            let x: CGFloat = size.width / 2 + (CGFloat(i) - CGFloat(TarotBook.count - 1) / 2) * step
            return TarotPose(x: x, y: slotY, w: TarotSize.slotW)
        case .big:
            guard let box = big else { return pose(TarotSpot.deck) }
            return TarotPose(x: box.midX, y: box.midY, w: box.width)
        case .at(let p):
            return p
        }
    }
}

/// 一段時間：幾點開始、多久、走哪條曲線
struct TarotRun: Equatable {
    var start: TimeInterval
    var seconds: Double
    var ease: TarotEase = .out

    var end: TimeInterval { return start + seconds }

    /// 沒套曲線的進度，0 到 1
    func plain(_ now: TimeInterval) -> Double {
        if now >= end { return 1 }
        return max(0, (now - start) / seconds)
    }

    func at(_ now: TimeInterval) -> Double {
        return ease.at(plain(now))
    }
}

/// 沿弧線飛：中途抬高、帶一點轉，落地時角度回正
struct TarotFly: Equatable {
    var run: TarotRun
    var from: TarotSpot
    var to: TarotSpot
    var lift: Double = 0
    var turn: Double = 0
    /// 飛到一半放大多少（牌寬的幾分之幾）
    var swell: Double = 0
}

struct TarotFlip: Equatable {
    var run: TarotRun
    /// 從幾度開始。翻到正面從 0，蓋回去從現在的角度
    var from: Double
    var up: Bool
}

/// 一張在桌上的牌。數值換了才叫畫面重算，飛的過程由 TimelineView 逐格問
@MainActor
@Observable
final class TarotActor: Identifiable {
    let id: Int
    /// 手牌是一個選項；身份牌、收回去的牌不能點，是 nil
    let option: TarotOption?
    let art: TarotArtKey?
    private(set) var fly: TarotFly
    private(set) var flip: TarotFlip? = nil
    private(set) var sheen: TarotRun? = nil
    /// 還有東西在動。停了就不用再逐格重畫
    private(set) var running: Bool = false
    var front: Bool
    var lifted: Bool = false
    var leaving: Bool = false
    var clock: TarotClock
    /// 合成繞圈：第幾張、什麼時候開始
    private(set) var orbit: TarotRun? = nil
    let order: Int
    @ObservationIgnored private var until: TimeInterval = 0
    @ObservationIgnored private var stopper: Task<Void, Never>? = nil

    init(id: Int, option: TarotOption?, art: TarotArtKey?, order: Int, at spot: TarotSpot, front: Bool) {
        self.id = id
        self.option = option
        self.art = art
        self.order = order
        self.front = front
        self.fly = TarotFly(run: TarotRun(start: 0, seconds: 1), from: spot, to: spot)
        self.clock = TarotClock(born: tarotNow())
    }

    // MARK: 開始動

    func go(_ next: TarotFly) {
        fly = next
        keepRunning(next.run.end)
    }

    /// 翻到正面，翻到一半反光掃過去
    func open(_ seconds: Double, at start: TimeInterval) {
        flip = TarotFlip(run: TarotRun(start: start, seconds: seconds, ease: .turn), from: 0, up: true)
        front = true
        clock.born = start
        shine(TarotTime.sheen, at: start + seconds * 0.55)
        keepRunning(start + seconds)
    }

    /// 翻回背面，從現在的角度接著翻
    func close(at start: TimeInterval) {
        let now: Double = angle(tarotNow())
        guard now > 0 else { return }
        flip = TarotFlip(run: TarotRun(start: start, seconds: TarotTime.hide, ease: .fall), from: now, up: false)
        front = false
        sheen = nil
        keepRunning(start + TarotTime.hide)
    }

    func shine(_ seconds: Double, at start: TimeInterval) {
        let run: TarotRun = TarotRun(start: start, seconds: seconds, ease: .sheen)
        sheen = run
        keepRunning(run.end)
    }

    func circle(at start: TimeInterval) {
        let run: TarotRun = TarotRun(start: start, seconds: TarotTime.orbit, ease: .line)
        orbit = run
        keepRunning(run.end)
    }

    /// 直接到最後的樣子
    func settle() {
        stopper?.cancel()
        stopper = nil
        until = 0
        running = false
    }

    func place(_ spot: TarotSpot, front: Bool) {
        settle()
        fly = TarotFly(run: TarotRun(start: 0, seconds: 1), from: spot, to: spot)
        flip = nil
        sheen = nil
        self.front = front
    }

    private func keepRunning(_ end: TimeInterval) {
        guard end > until else {
            running = until > tarotNow()
            return
        }
        until = end
        running = true
        stopper?.cancel()
        let wait: Double = max(0, end - tarotNow()) + TarotTime.layoutTick * 2
        stopper = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(wait))
            } catch {
                return
            }
            // 剛好等完才被取消的：新的一段已經接手，不能把它停掉
            guard !Task.isCancelled else { return }
            self?.running = false
        }
    }

    // MARK: 某一刻的樣子

    /// 停了之後不看時鐘，一律用最後的樣子
    func time(_ date: Date) -> TimeInterval {
        return running ? date.timeIntervalSinceReferenceDate : TimeInterval.greatestFiniteMagnitude
    }

    func pose(_ now: TimeInterval, _ layout: TarotLayout) -> TarotPose {
        if let orbit { return orbiting(orbit, now, layout) }
        let a: TarotPose = layout.pose(fly.from)
        let b: TarotPose = layout.pose(fly.to)
        let t: Double = fly.run.at(now)
        let u: Double = 1 - t
        let hump: Double = max(0, 4 * t * u)
        let x: Double = Double(a.x) * u + Double(b.x) * t
        let y: Double = Double(a.y) * u + Double(b.y) * t - fly.lift * hump
        let w: Double = Double(a.w) * u + Double(b.w) * t + fly.swell * hump * Double(max(a.w, b.w))
        let r: Double = a.r * u + b.r * t + fly.turn * hump
        return TarotPose(x: CGFloat(x), y: CGFloat(y), w: CGFloat(max(1, w)), r: r)
    }

    func angle(_ now: TimeInterval) -> Double {
        guard let flip else { return front ? 180 : 0 }
        let e: Double = flip.run.at(now)
        if !flip.up { return flip.from * (1 - e) }
        return e < 0.45 ? 96 * e / 0.45 : 96 + 84 * (e - 0.45) / 0.55
    }

    /// 翻到一半牌離桌面近一點，看起來大一點
    func near(_ now: TimeInterval) -> CGFloat {
        guard let flip, flip.up else { return 1 }
        let e: Double = flip.run.at(now)
        let z: Double = e < 0.45 ? 34 * e / 0.45 : 34 * (1 - e) / 0.55
        return CGFloat(900 / (900 - z))
    }

    func glint(_ now: TimeInterval) -> Double? {
        guard let sheen, now > sheen.start, now < sheen.end else { return nil }
        return -1.3 + 2.6 * sheen.at(now)
    }

    /// 從格子升起、排成一圈，再繞著中心收攏
    private func orbiting(_ run: TarotRun, _ now: TimeInterval, _ layout: TarotLayout) -> TarotPose {
        let c: TarotPose = layout.pose(TarotSpot.big)
        let s: TarotPose = layout.pose(fly.from)
        let t: Double = run.plain(now)
        let wide: Double = Double(TarotSize.looseW)
        let far: Double = Double(TarotSize.orbit)
        let first: Double = -Double.pi / 2 + Double(order - 2) * 0.62
        let degrees: Double = 180 / Double.pi
        if t < 0.34 {
            let u: Double = 1 - t / 0.34
            let e: Double = 1 - u * u * u
            let tx: Double = Double(c.x) + cos(first) * far
            let ty: Double = Double(c.y) + sin(first) * far
            let x: Double = Double(s.x) + (tx - Double(s.x)) * e
            let y: Double = Double(s.y) + (ty - Double(s.y)) * e
            let w: Double = Double(s.w) + (wide * 0.8 - Double(s.w)) * e
            return TarotPose(x: CGFloat(x), y: CGFloat(y), w: CGFloat(w), r: (first + Double.pi / 2) * degrees * e)
        }
        let u: Double = (t - 0.34) / 0.66
        let cube: Double = u * u * u
        let g: Double = first + cube * Double.pi * 3.2 + u * 0.5
        let radius: Double = far * (1 - cube * u)
        let x: Double = Double(c.x) + cos(g) * radius
        let y: Double = Double(c.y) + sin(g) * radius
        let w: Double = wide * (0.8 + 0.25 * cube)
        return TarotPose(x: CGFloat(x), y: CGFloat(y), w: CGFloat(w), r: (g + Double.pi / 2) * degrees)
    }
}

func tarotNow() -> TimeInterval {
    return Date().timeIntervalSinceReferenceDate
}

/// 開場那把牌扇：升起、呼吸、收攏、洗兩次、飛去當牌堆。全部是時間的函式
struct TarotFanShow: Equatable {
    var enter: TimeInterval
    /// 從牌堆攤回來（第一題按返回）。平常從畫面下面升起
    var fromDeck: Bool = false
    /// 按了開始的時間
    var go: TimeInterval? = nil

    static let cards: Int = 5
    /// 按開始到落在牌堆
    static let whole: Double = TarotTime.gatherHold + TarotTime.shuffleHold * 2 + TarotTime.toDeck
    static let entering: Double = TarotTime.fanEnter + TarotTime.fanEnterStep * Double(cards)

    /// 洗第二次時上下順序倒過來
    func layer(_ i: Int, _ now: TimeInterval) -> Double {
        guard let go, now >= go + TarotTime.gatherHold + TarotTime.shuffleHold else { return Double(i) }
        return Double(TarotFanShow.cards - i)
    }

    /// 第 i 張。box 是牌扇的位置，calm 是不呼吸
    func pose(_ i: Int, _ now: TimeInterval, box: CGRect, deck: TarotPose, calm: Bool) -> TarotPose {
        let full: CGFloat = TarotSize.fanW * TarotSize.ratio
        let k: Double = Double(min(1, max(0.2, box.height / (full + TarotSize.fanRoom))))
        let wide: Double = Double(TarotSize.fanW) * k
        guard let go, now >= go else {
            return at(box, fanned(i, now, calm: calm, k: k, box: box, deck: deck), wide)
        }
        let t: Double = now - go
        let stack: Double = -1.5 * Double(i) * k
        let pile: Bend = Bend(x: stack, y: stack, r: 0)
        if t < TarotTime.gatherHold {
            let from: Bend = fanned(i, go, calm: calm, k: k, box: box, deck: deck)
            return at(box, from.mix(pile, TarotEase.inOut.at(t / TarotTime.gather)), wide)
        }
        let s: Double = t - TarotTime.gatherHold
        if s < TarotTime.shuffleHold * 2 {
            let round: Int = s < TarotTime.shuffleHold ? 0 : 1
            let mine: Double = s - TarotTime.shuffleHold * Double(round) - TarotTime.shuffleStep * Double(i)
            let side: Double = (i + round) % 2 == 1 ? 1 : -1
            let apart: Bend = Bend(x: side * 82 * k, y: (-8 + Double(i) * 3) * k, r: side * 9)
            let p: Double = TarotEase.out.at(mine / TarotTime.shuffle)
            if p < 0.45 { return at(box, pile.mix(apart, p / 0.45), wide) }
            return at(box, apart.mix(pile, TarotEase.shuffle.at((p - 0.45) / 0.55)), wide)
        }
        // 整疊一起沿弧線飛去右上角，每張之間的錯開跟著縮
        let e: Double = TarotEase.inOut.at((s - TarotTime.shuffleHold * 2) / TarotTime.toDeck)
        let hump: Double = 4 * e * (1 - e)
        let w: Double = wide + (Double(deck.w) - wide) * e
        let small: Double = w / wide
        let x: Double = Double(box.midX) + Double(deck.x - box.midX) * e + stack * small
        let y: Double = Double(box.midY) + Double(deck.y - box.midY) * e - 40 * hump + stack * small
        return TarotPose(x: CGFloat(x), y: CGFloat(y), w: CGFloat(w), r: -8 * hump)
    }

    /// 離牌扇中心多遠、歪幾度、多大
    private struct Bend {
        var x: Double
        var y: Double
        var r: Double
        var s: Double = 1

        func mix(_ to: Bend, _ t: Double) -> Bend {
            let u: Double = 1 - t
            return Bend(x: x * u + to.x * t, y: y * u + to.y * t, r: r * u + to.r * t, s: s * u + to.s * t)
        }
    }

    private func at(_ box: CGRect, _ b: Bend, _ wide: Double) -> TarotPose {
        return TarotPose(x: box.midX + CGFloat(b.x), y: box.midY + CGFloat(b.y), w: CGFloat(max(1, wide * b.s)), r: b.r)
    }

    /// 攤開的樣子：繞著牌下方的一點轉開，輕輕呼吸；剛進來的時候一張一張到位
    private func fanned(_ i: Int, _ now: TimeInterval, calm: Bool, k: Double, box: CGRect, deck: TarotPose) -> Bend {
        let breath: Double
        if calm {
            breath = 0
        } else {
            let phase: Double = (now - enter + Double(i) * TarotTime.breatheStep) / TarotTime.breathe
            breath = (1 - cos(phase * 2 * Double.pi)) / 2
        }
        let degrees: Double = Double(i - 2) * 8 * (1 + 0.18 * breath)
        let a: Double = degrees * Double.pi / 180
        let arm: Double = Double(TarotSize.fanW * TarotSize.ratio) * 0.7 * k
        let home: Bend = Bend(x: arm * sin(a), y: arm * (1 - cos(a)) - 5 * breath * k, r: degrees)
        let t: Double = (now - enter - Double(i) * TarotTime.fanEnterStep) / TarotTime.fanEnter
        if t >= 1 { return home }
        let away: Bend
        if fromDeck {
            away = Bend(
                x: Double(deck.x - box.midX), y: Double(deck.y - box.midY), r: 0,
                s: Double(deck.w) / (Double(TarotSize.fanW) * k))
        } else {
            away = Bend(x: home.x, y: home.y + 500, r: degrees + 20)
        }
        return away.mix(home, TarotEase.soft.at(t))
    }
}
