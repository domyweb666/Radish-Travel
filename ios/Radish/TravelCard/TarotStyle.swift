// 旅行牌的顏色、尺寸、秒數、曲線。這個資料夾裡的色碼和數字只准寫在這個檔。
// 樣張：.uiux/14-身份卡-2026-12-26/index.html，數值照它搬。
// 深藍底是這個流程自己的固定配色，淺色深色用同一組；牌上的顏色沿用場景圖的 SceneInk。
// 名字一律 Tarot 開頭：TravelCard.swift（RadishCore）管資料，這裡只管畫面。
import SwiftUI

enum TarotInk {
    static let night = Color(domyLight: 0x23275C, domyDark: 0x23275C)  // domy-ignore: 旅行牌固定的底色
    /// 圓鈕、小膠囊的底
    static let deep = Color(domyLight: 0x191C47, domyDark: 0x191C47)  // domy-ignore: 旅行牌固定配色
    /// 說明的字。對底 8.6:1
    static let soft = Color(domyLight: 0xC9CBEA, domyDark: 0xC9CBEA)  // domy-ignore: 旅行牌固定配色
    /// 空格子的虛線
    static let hole = Color(domyLight: 0x6A6EAE, domyDark: 0x6A6EAE)  // domy-ignore: 旅行牌固定配色
    /// 能按的膠囊外框。對底 3.7:1
    static let chipLine = Color(domyLight: 0x7A7EBD, domyDark: 0x7A7EBD)  // domy-ignore: 旅行牌固定配色
    /// 輸入框裡的提示字。樣張是 8A6F55，對米色只有 4.3:1，調深一點
    static let hint = Color(domyLight: 0x7A6048, domyDark: 0x7A6048)  // domy-ignore: 旅行牌固定配色
    /// 合成亮一下時蓋上去的亮藍（底色乘 1.9）
    static let flash = Color(domyLight: 0x424AAE, domyDark: 0x424AAE)  // domy-ignore: 旅行牌固定配色
    static let shade = Color(domyLight: 0x000000, domyDark: 0x000000)  // domy-ignore: 牌的影子
    static let glint = Color(domyLight: 0xFFFFFF, domyDark: 0xFFFFFF)  // domy-ignore: 牌面反光
    static let glintWarm = Color(domyLight: 0xFFE9A8, domyDark: 0xFFE9A8)  // domy-ignore: 牌面反光
    static let text = SceneInk.cream.color
    static let onLight = SceneInk.brown.color
    static let gold = SceneInk.yellow.color
    /// 改牌名時蓋住後面那一頁
    static let veil = night.opacity(0.94)
    static let button = SceneInk.orange.color
}

enum TarotSize {
    /// 牌自己的格子：每張牌都畫在 160×236 裡再放大縮小
    static let cardW: CGFloat = 160
    static let cardH: CGFloat = 236
    static let ratio: CGFloat = cardH / cardW
    /// 圓角是牌寬的幾分之幾
    static let corner: CGFloat = 0.07

    /// 牌面上名字的中心在格子裡多高、最寬多少
    static let nameY: CGFloat = 210
    static let nameWidth: CGFloat = 134
    /// 牌名旁邊那顆鉛筆的圓底
    static let pen: CGFloat = 28

    static let margin: CGFloat = T.Size.screenMargin
    static let gap: CGFloat = T.Space.s3
    /// 最上面那排離安全區、最下面離安全區
    static let top: CGFloat = T.Space.s2
    static let bottom: CGFloat = T.Space.s4
    static let bar: CGFloat = T.Size.touch

    /// 右上角的牌堆
    static let deckW: CGFloat = 52
    static let deckStep: CGFloat = 2
    /// 題目那一塊至少多高（讓牌堆放得下）
    static let headMin: CGFloat = deckStep + deckW * ratio
    /// 下面五個格子
    static let slotRow: CGFloat = 236
    static let slotGap: CGFloat = T.Space.s2
    static let slotW: CGFloat = (slotRow - slotGap * 4) / 5
    static let slotH: CGFloat = slotW * ratio
    static let slotLine: CGFloat = 1.5
    static let slotNowLine: CGFloat = 2
    static let slotDash: CGFloat = 4

    /// 四張牌每張最高
    static let handMax: CGFloat = 250
    /// 開場的牌扇：一張多寬，整把上下要留多少
    static let fanW: CGFloat = 200
    static let fanRoom: CGFloat = 80
    /// 大字級時牌扇和身份牌固定多高、牌的寬
    static let fanRoomy: CGFloat = 180
    static let bigRoomy: CGFloat = 330
    static let rowCard: CGFloat = 92
    /// 成就頁：一張牌最少多寬（一排放幾張照這個算）、點開那張半頁裡的牌多寬
    static let medalMin: CGFloat = 100
    static let medalBig: CGFloat = 140
    /// 身份牌最高
    static let bigMax: CGFloat = 440

    /// 合成時繞圈的牌多寬、圈多大
    static let looseW: CGFloat = 112
    static let orbit: CGFloat = 118
    static let sparkFar: CGFloat = 90
    static let sparkBig: CGFloat = 120

    static let ringLine: CGFloat = 3
    static let rise: CGFloat = 18
    static let letterRise: CGFloat = 14
    static let chipLine: CGFloat = 1.5
    static let shadow: CGFloat = 8
    static let shadowDrop: CGFloat = 6
    static let shadowLifted: CGFloat = 22
    static let shadowAlpha: Double = 0.4
    static let shadowLiftedAlpha: Double = 0.55
    /// 立體翻面的透視
    static let perspective: CGFloat = 0.35
}

/// 每一段多久（秒），照樣張的毫秒
enum TarotTime {
    static let fade: Double = 0.18
    static let fanEnter: Double = 0.76
    static let fanEnterStep: Double = 0.07
    static let breathe: Double = 3.6
    static let breatheStep: Double = 0.35
    static let gather: Double = 0.3
    static let gatherHold: Double = 0.31
    static let shuffle: Double = 0.36
    static let shuffleStep: Double = 0.022
    static let shuffleHold: Double = 0.41
    static let toDeck: Double = 0.42

    static let dealWait: Double = 0.06
    static let dealStep: Double = 0.085
    static let deal: Double = 0.44
    static let flipWait: Double = 0.43
    static let flipStep: Double = 0.095
    static let flip: Double = 0.56
    static let sheen: Double = 0.62
    static let sheenKeep: Double = 0.56
    static let nudge: Double = 0.07
    static let press: Double = 0.18

    static let hide: Double = 0.24
    static let back: Double = 0.36
    static let backWait: Double = 0.09
    static let backStep: Double = 0.055
    /// 退一題：手上的牌收得差不多了再發新的
    static let backThenDeal: Double = 0.34
    static let flipFast: Double = 0.3
    static let rise: Double = 0.44
    static let riseFlash: Double = 0.17
    static let riseHold: Double = 0.52
    static let land: Double = 0.43
    static let landHold: Double = 0.42
    static let squash: Double = 0.42
    static let next: Double = 0.09
    static let nextFix: Double = 0.3
    /// 留下的那張，插畫的小動作快幾倍
    static let hurry: Double = 5
    static let launch: Double = 1.5

    static let orbit: Double = 1.5
    static let orbitStep: Double = 0.045
    static let orbitHold: Double = 1.61
    static let pop: Double = 0.64
    static let popHold: Double = 0.72
    static let bigFlip: Double = 0.82
    static let bigFlipHold: Double = 0.56
    static let lateHold: Double = 0.62
    static let lastHold: Double = 0.2
    static let quickFlip: Double = 0.42
    static let quickFlipWait: Double = 0.3
    static let flash: Double = 0.52

    static let ring: Double = 0.52
    static let spark: Double = 0.62
    static let sparkMore: Double = 0.26
    static let burstGone: Double = 1
    static let letter: Double = 0.38
    static let letterStep: Double = 0.022
    static let enter: Double = 0.42
    static let enterStep: Double = 0.06
    static let tilt: Double = 0.25
    static let stamp: Double = 0.5
    static let chip: Double = 0.36
    static let raise: Double = 0.4
    /// 插畫小動作一秒畫幾格的間隔
    static let artFrame: Double = 1.0 / 30
    static let layoutTick: Double = 0.016
    /// 換了一頁之後多久內的點擊不算：連點兩下，第二下不會落在新的一頁上
    static let settle: Double = 0.3
}

/// 樣張的曲線。吃 0 到 1，回走到哪；彈的那兩條會超過 1
enum TarotEase: Hashable {
    case line, soft, pop, out, inOut, deal, back, land, turn, fall, sheen, shuffle, launch

    private static let outCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.2, y: 0.8), endControlPoint: UnitPoint(x: 0.2, y: 1))
    private static let inOutCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.6, y: 0), endControlPoint: UnitPoint(x: 0.2, y: 1))
    private static let dealCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.25, y: 0.6), endControlPoint: UnitPoint(x: 0.25, y: 1))
    private static let backCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.5, y: 0), endControlPoint: UnitPoint(x: 0.4, y: 1))
    private static let landCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.45, y: 0), endControlPoint: UnitPoint(x: 0.35, y: 1))
    private static let turnCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.4, y: 0.1), endControlPoint: UnitPoint(x: 0.2, y: 1))
    private static let fallCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.42, y: 0), endControlPoint: UnitPoint(x: 1, y: 1))
    private static let sheenCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0, y: 0), endControlPoint: UnitPoint(x: 0.58, y: 1))
    private static let shuffleCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.5, y: 0), endControlPoint: UnitPoint(x: 0.6, y: 1))
    private static let launchCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.6, y: 0), endControlPoint: UnitPoint(x: 0.9, y: 0.5))

    func at(_ raw: Double) -> Double {
        let t: Double = min(1, max(0, raw))
        if t <= 0 { return 0 }
        if t >= 1 { return 1 }
        switch self {
        case .line: return t
        case .soft: return TarotEase.spring(0.72, 9, t)
        case .pop: return TarotEase.spring(0.5, 11, t)
        case .out: return TarotEase.outCurve.value(at: t)
        case .inOut: return TarotEase.inOutCurve.value(at: t)
        case .deal: return TarotEase.dealCurve.value(at: t)
        case .back: return TarotEase.backCurve.value(at: t)
        case .land: return TarotEase.landCurve.value(at: t)
        case .turn: return TarotEase.turnCurve.value(at: t)
        case .fall: return TarotEase.fallCurve.value(at: t)
        case .sheen: return TarotEase.sheenCurve.value(at: t)
        case .shuffle: return TarotEase.shuffleCurve.value(at: t)
        case .launch: return TarotEase.launchCurve.value(at: t)
        }
    }

    private static func spring(_ z: Double, _ w: Double, _ t: Double) -> Double {
        let d: Double = w * (1 - z * z).squareRoot()
        let swing: Double = cos(d * t) + z * w / d * sin(d * t)
        return 1 - exp(-z * w * t) * swing
    }
}

/// 交給 SwiftUI 自己跑的動畫。彈簧由樣張的「幾秒內走完」換算成 response
enum TarotMotion {
    static let fade = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: TarotTime.fade)
    static let flash = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: TarotTime.flash)
    static let press = Animation.timingCurve(0.25, 0.1, 0.25, 1, duration: TarotTime.press)
    static let tilt = Animation.timingCurve(0, 0, 0.58, 1, duration: TarotTime.tilt)
    static let stamp = Animation.timingCurve(0.3, 1.7, 0.5, 1, duration: TarotTime.stamp)
    static let raise = Animation.timingCurve(0.6, 0, 0.2, 1, duration: TarotTime.raise)

    static func soft(_ seconds: Double) -> Animation {
        return Animation.spring(response: 2 * Double.pi * seconds / 9, dampingFraction: 0.72)
    }

    /// 落格、點膠囊那一下的彈
    static func popSpring(_ seconds: Double) -> Spring {
        return Spring(response: 2 * Double.pi * seconds / 11, dampingRatio: 0.5)
    }

    static func steady(_ seconds: Double) -> Animation {
        return Animation.linear(duration: seconds)  // domy-ignore: 題目逐字進場的時鐘，每個字的彈自己算
    }
}

/// 牌上印的字：大小跟著牌一起縮放，不跟系統字級（大字級時牌名另外寫在牌旁邊）
enum TarotFont {
    static let number = Font.system(size: 13, weight: .bold, design: .serif)  // domy-ignore: 牌的格子裡的字
    static let name = Font.system(size: 19, weight: .heavy)  // domy-ignore: 牌的格子裡的字
    static let longName = Font.system(size: 15, weight: .heavy)  // domy-ignore: 牌的格子裡的字
}
