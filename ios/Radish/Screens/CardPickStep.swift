// 開一趟第三步的選牌（介面重新規劃片 12，畫面規格 CardPick）：三張牌、這張會排在哪、這趟目前的格子表。
// 發牌、落點的規則在 RadishCore/CardDeal.swift；這裡只畫，選了哪張、留不留由 StartTrip.swift 管。
// 格子表畫的落點就是排的時候放的那一格（同一個 cardBoard 算的），不是示意圖。
// 牌沒有等級，不印星級，也不計分；留幾張、放掉幾張都不拿來講。
import SwiftUI

/// 第三步用選牌，還是片 6 的三組膠囊（跟誰去、步調、吃）。選牌測起來不行，改成 false 就切回去
private let START_CARDS: Bool = true

/// 現在第三步是不是選牌。
/// UI 測試跟正式版一樣照 START_CARDS，測到的才是使用者看到的畫面。
/// 膠囊那一版是退路，要測它另外帶 -uitest-no-cards
var startCardsOn: Bool {
    #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uitest-no-cards") { return false }
    #endif
    return START_CARDS
}

/// 發牌用的亂數。UI 測試固定，每次都發同樣的牌，截圖和斷言才對得上
func cardRoll() -> Double {
    #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uitest") { return 0 }
    #endif
    return Double.random(in: 0..<1)
}

/// 張數用國字
func cardCount(_ n: Int) -> String {
    switch n {
    case 1: return "一"
    case 2: return "兩"
    case 3: return "三"
    default: return " \(n) "
    }
}

/// 這一輪的大標
func cardTitle(_ deal: CardDeal?) -> String {
    guard let deal else { return "想怎麼玩？" }
    guard let round = deal.now else { return deal.kept.isEmpty ? "直接幫你排？" : "選好了，幫你排？" }
    switch round {
    case .big: return "先挑一個主要景點"
    case .eat: return "挑一個想吃的"
    case .day: return "白天想去哪裡晃？"
    case .eve: return "晚上想做什麼？"
    case .last: return "最後一張"
    }
}

/// 大標下面那一行
func cardNote(_ deal: CardDeal?) -> String {
    guard let deal else { return "" }
    if deal.done {
        if deal.kept.isEmpty { return "這趟能排的時段不夠選牌，照一般的排法排。" }
        return deal.stuck == nil ? "剩下的空格會幫你補，排完再改。" : "沒有別的排得進去了，剩下的空格會幫你補。"
    }
    if deal.hand.count == 1 { return "只有這張排得進去。不想去就按「不選了，直接排」。" }
    return "\(cardCount(deal.hand.count))張留一張。沒留的，這趟先不排。"
}

/// 右上角那一行：之後還有幾輪。天數少、格子剛好或不夠放滿五張的，只講最多
func cardLeft(_ deal: CardDeal?) -> String? {
    guard let deal, !deal.done else { return nil }
    let rounds: Int = CardRound.allCases.count - 1 - deal.round
    if rounds <= 0 { return "這是最後一輪" }
    let room: Int = cardRoom(deal)
    if room > rounds { return "這輪之後還有 \(rounds) 輪" }
    return room == 0 ? "這是最後一輪" : "這輪之後最多還有 \(min(room, rounds)) 輪"
}

struct CardPickStep: View {
    let deal: CardDeal
    /// 套過這趟調整的平常的我
    let settings: Settings
    let onPick: (Place) -> Void

    init(deal: CardDeal, settings: Settings, onPick: @escaping (Place) -> Void) {
        self.deal = deal
        self.settings = settings
        self.onPick = onPick
    }

    private func place(_ id: String) -> Place? {
        return PLACES.first { (p: Place) -> Bool in p.id == id }
    }

    var body: some View {
        let hand: [Place] = deal.hand.compactMap { (id: String) -> Place? in place(id) }
        let chosen: Place? = hand.first { (p: Place) -> Bool in p.id == deal.picked }
        let before: CardBoard = cardBoard(deal.kept, deal.terms, settings)
        let ids: [String] = deal.kept + (chosen.map { (p: Place) -> [String] in [p.id] } ?? [])
        let board: CardBoard = chosen == nil ? before : cardBoard(ids, deal.terms, settings)
        VStack(alignment: .leading, spacing: T.Space.s3) {
            if !hand.isEmpty {
                PlaceCardHand(hand, selected: deal.picked, idPrefix: "card-pick", onPick: onPick)
            }
            if let chosen {
                infoCard(chosen, board, before)
            }
            if !before.out.isEmpty {
                Banner(outText(before.out))
                    .accessibilityIdentifier("card-out")
            }
            Card {
                SlotGrid(terms: deal.terms, items: items(board))
                    .accessibilityIdentifier("card-grid")
            }
        }
    }

    private func items(_ board: CardBoard) -> [SlotGridItem] {
        return board.spots.compactMap { (x: CardSpot) -> SlotGridItem? in
            guard let p = place(x.id) else { return nil }
            return SlotGridItem(
                cell: CardCell(day: x.day, part: x.part), name: p.n,
                now: !deal.done && x.id == deal.picked, far: p.a == .J)
        }
    }

    /// 回去改了日期、到離時間才會有：留著的有排不進去的，先講，排完放進下次再來
    private func outText(_ ids: [String]) -> String {
        let names: [String] = ids.compactMap { (id: String) -> String? in place(id)?.n }
        let quoted: String = names.map { (n: String) -> String in "「\(n)」" }.joined(separator: "、")
        return "你留的\(quoted)，照現在的條件排不進去。排好後會放進「下次再來」。"
    }

    private func infoCard(_ p: Place, _ board: CardBoard, _ before: CardBoard) -> some View {
        let more: String = detail(p) + movedText(board, before)
        return Card {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                if let spot = board.spot(p.id) {
                    DomyText(sentenceGlued(whereText(p, spot)), .headline)
                        .accessibilityLabel(whereText(p, spot))
                }
                DomyText(sentenceGlued(more), .subheadline, tone: .secondary)
                    .accessibilityLabel(more)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("card-info")
    }

    /// 「第 2 天上午，鍾路・景福宮一帶」
    private func whereText(_ p: Place, _ spot: CardSpot) -> String {
        let area: String = AREA[need: p.a]
        if p.a == .J { return "第 \(spot.day) 天整個白天，\(area)" }
        return "第 \(spot.day) 天\(PART[need: spot.part])，\(area)一帶"
    }

    /// 停留、花費、要不要先訂、休館日。只寫資料裡有的：沒寫花費的不寫成免費
    private func detail(_ p: Place) -> String {
        var out: String = ""
        // 牌面最多三行，名字長的會被收掉，全名寫在這裡
        if p.n.count > 8 { out += "\(p.n)。" }  // domy-ignore: 牌面一行大約六個字，超過就可能放不下
        if let fee = p.fee, fee != 0 {
            let what: String = p.c == .eat ? "每人" : (p.c == .sight || p.c == .art ? "門票" : "花費")
            out += "\(what)約 \(money(fee))（估）。"
        } else {
            out += "建議停留\(suggestedStay(p))（估）。"
        }
        if p.b == true { out += "要先訂。" }
        let fact: PlaceFact? = factOf(p.id)
        if !(fact?.closed ?? []).isEmpty || !(fact?.closedNth ?? []).isEmpty {
            let word: String = p.c == .eat || p.c == .cafe ? "公休日" : "休館日"
            out += "有固定\(word)，會避開。"
        }
        return out
    }

    /// 選了這張，前面留的有換位置的
    private func movedText(_ board: CardBoard, _ before: CardBoard) -> String {
        let moved: Bool = before.spots.contains { (x: CardSpot) -> Bool in board.spot(x.id) != x }
        return moved ? "選這張，前面留的會跟著換位置。" : ""
    }
}
