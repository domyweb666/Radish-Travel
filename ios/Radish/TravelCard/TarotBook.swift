// 旅行牌的五題十九張：題目、選項、牌面上的字。字照樣張，資料的型別在 RadishCore 的 TravelCard.swift。
import Foundation

/// 十九張牌，順序就是牌上的羅馬數字
enum TarotArtKey: Int, CaseIterable, Hashable {
    case solo, couple, family, friends
    case eat, rest, fun, see
    case street, local, famous, fine
    case cheap, mid, nice, lux
    case slow, steady, fast

    private static let numerals: [String] = [
        "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X",
        "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX",
    ]

    var numeral: String {
        return TarotArtKey.numerals[rawValue]
    }

    var name: String {
        switch self {
        case .solo: return "自己一個人"
        case .couple: return "另一半"
        case .family: return "帶小孩"
        case .friends: return "一群朋友"
        case .eat: return "吃到爽"
        case .rest: return "放鬆回來"
        case .fun: return "玩到盡興"
        case .see: return "看到想看的"
        case .street: return "路邊小吃"
        case .local: return "在地小館"
        case .famous: return "排隊名店"
        case .fine: return "精緻餐廳"
        case .cheap: return "便宜就好"
        case .mid: return "一般旅館"
        case .nice: return "舒服一點"
        case .lux: return "五星飯店"
        case .slow: return "輕鬆"
        case .steady: return "剛好"
        case .fast: return "排滿"
        }
    }
}

/// 一個選項：哪一題、存的字（rawValue）、畫哪一張
struct TarotOption: Hashable {
    let q: TravelQ
    let raw: String
    let art: TarotArtKey

    var name: String { return art.name }
    var testId: String { return "travel-pick-\(q.rawValue)-\(raw)" }
}

enum TarotBook {
    static let count: Int = TravelQ.allCases.count

    static func question(_ i: Int) -> TravelQ {
        return TravelQ.allCases[min(max(0, i), count - 1)]
    }

    static func title(_ q: TravelQ) -> String {
        switch q {
        case .who: return "通常跟誰出去？"
        case .why: return "出國最想做什麼？"
        case .food: return "吃的，偏好哪種？"
        case .stay: return "住哪種地方？"
        case .pace: return "一天想走多滿？"
        }
    }

    static func options(_ q: TravelQ) -> [TarotOption] {
        switch q {
        case .who:
            let all: [TripKind] = [.solo, .couple, .family, .friends]
            return all.map { (k: TripKind) -> TarotOption in TarotOption(q: q, raw: k.rawValue, art: art(k)) }
        case .why:
            let all: [Purpose] = [.eat, .rest, .fun, .see]
            return all.map { (k: Purpose) -> TarotOption in TarotOption(q: q, raw: k.rawValue, art: art(k)) }
        case .food:
            let all: [FoodKind] = [.street, .local, .famous, .fine]
            return all.map { (k: FoodKind) -> TarotOption in TarotOption(q: q, raw: k.rawValue, art: art(k)) }
        case .stay:
            let all: [StayKind] = [.cheap, .mid, .nice, .lux]
            return all.map { (k: StayKind) -> TarotOption in TarotOption(q: q, raw: k.rawValue, art: art(k)) }
        case .pace:
            let all: [Pace] = [.slow, .mid, .fast]
            return all.map { (k: Pace) -> TarotOption in TarotOption(q: q, raw: k.rawValue, art: art(k)) }
        }
    }

    /// 這一題選了哪一張。還沒答是 nil
    static func picked(_ q: TravelQ, _ p: TravelPicks) -> TarotArtKey? {
        switch q {
        case .who: return p.who.map { (k: TripKind) -> TarotArtKey in art(k) }
        case .why: return p.why.map { (k: Purpose) -> TarotArtKey in art(k) }
        case .food: return p.food.map { (k: FoodKind) -> TarotArtKey in art(k) }
        case .stay: return p.stay.map { (k: StayKind) -> TarotArtKey in art(k) }
        case .pace: return p.pace.map { (k: Pace) -> TarotArtKey in art(k) }
        }
    }

    static func choose(_ o: TarotOption, _ p: inout TravelPicks) {
        switch o.q {
        case .who: p.who = TripKind(rawValue: o.raw)
        case .why: p.why = Purpose(rawValue: o.raw)
        case .food: p.food = FoodKind(rawValue: o.raw)
        case .stay: p.stay = StayKind(rawValue: o.raw)
        case .pace: p.pace = Pace(rawValue: o.raw)
        }
    }

    static func clear(_ q: TravelQ, _ p: inout TravelPicks) {
        switch q {
        case .who: p.who = nil
        case .why: p.why = nil
        case .food: p.food = nil
        case .stay: p.stay = nil
        case .pace: p.pace = nil
        }
    }

    /// 第一個沒答的是第幾題。都答了是 nil
    static func firstOpen(_ p: TravelPicks) -> Int? {
        return TravelQ.allCases.firstIndex { (q: TravelQ) -> Bool in picked(q, p) == nil }
    }

    static func laid(_ p: TravelPicks) -> [TravelQ: TarotArtKey] {
        var out: [TravelQ: TarotArtKey] = [:]
        for q in TravelQ.allCases {
            if let a = picked(q, p) { out[q] = a }
        }
        return out
    }

    /// 身份牌下面那行：自己取的名字，沒取就用自動組的。沒做完是 nil
    static func idTitle(_ p: TravelPicks) -> String? {
        guard let auto = autoTitle(p) else { return nil }
        return p.name ?? auto
    }

    /// 旁白讀的：取了名字的，名字後面照樣講跟誰、想做什麼
    static func idSpoken(_ p: TravelPicks) -> String? {
        guard let auto = autoTitle(p, "，") else { return nil }
        guard let name = p.name else { return auto }
        return name + "，" + auto
    }

    /// 自動組的牌名：「一個人・放鬆回來」。沒做完是 nil
    static func autoTitle(_ p: TravelPicks, _ joint: String = "・") -> String? {
        guard let who = p.who, let why = p.why else { return nil }
        return travelWord(who) + joint + art(why).name
    }

    private static func art(_ k: TripKind) -> TarotArtKey {
        switch k {
        case .solo: return .solo
        case .couple: return .couple
        case .family: return .family
        case .friends: return .friends
        }
    }

    private static func art(_ k: Purpose) -> TarotArtKey {
        switch k {
        case .eat: return .eat
        case .rest: return .rest
        case .fun: return .fun
        case .see: return .see
        }
    }

    private static func art(_ k: FoodKind) -> TarotArtKey {
        switch k {
        case .street: return .street
        case .local: return .local
        case .famous: return .famous
        case .fine: return .fine
        }
    }

    private static func art(_ k: StayKind) -> TarotArtKey {
        switch k {
        case .cheap: return .cheap
        case .mid: return .mid
        case .nice: return .nice
        case .lux: return .lux
        }
    }

    private static func art(_ k: Pace) -> TarotArtKey {
        switch k {
        case .slow: return .slow
        case .mid: return .steady
        case .fast: return .fast
        }
    }
}
