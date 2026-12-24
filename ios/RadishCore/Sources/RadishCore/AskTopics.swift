// 這趟問 AI 最多的是什麼。2026-12-10 多米：「我得總結下我這趟旅程用 AI 最多的是什麼」
// 只看我說的那幾句（開一趟時寫的那句想怎麼玩不算），照字猜是哪一類。猜的，畫面上要寫明是照字分的。
// 一句只算一類：照下面的順序，先對到哪一類就算哪一類。
import Foundation

enum AskTopic: String, CaseIterable, Sendable {
    case food, move, plan, place, shop, stay, money, other
}

let ASK_TOPIC: [AskTopic: String] = [
    .food: "吃的",
    .move: "交通",
    .plan: "改行程",
    .place: "去哪玩",
    .shop: "買東西",
    .stay: "住哪裡",
    .money: "錢和花費",
    .other: "其他",
]

/// 每一類對得到的字。順序就是判斷的順序：「明天想吃烤肉」算吃的，「明天去哪好玩」算去哪玩，都不算改行程
private let ASK_WORDS: [(AskTopic, [String])] = [
    (.food, ["吃", "餐", "美食", "咖啡", "甜點", "飲料", "喝", "早午餐", "宵夜", "小吃", "烤肉", "炸雞", "店家推薦"]),
    (.money, ["多少錢", "換錢", "匯率", "刷卡", "現金", "花費", "預算", "退稅", "便宜", "貴"]),
    (.shop, ["買", "購物", "代購", "伴手禮", "免稅", "藥妝", "逛街"]),
    (.stay, ["住", "飯店", "旅館", "民宿", "退房", "入住", "行李"]),
    (.move, ["怎麼去", "交通", "地鐵", "捷運", "公車", "巴士", "計程車", "搭", "轉乘", "機場", "走路", "多久", "多遠"]),
    (.place, ["景點", "去哪", "好玩", "拍照", "看夜景", "附近", "推薦", "值得"]),
    (.plan, ["改", "換", "移", "排", "拿掉", "加一站", "行程", "下一站", "明天", "今天", "早一點", "晚一點", "累", "下雨"]),
]

/// 這一句算哪一類。都對不到是其他
func askTopicOf(_ text: String) -> AskTopic {
    for (topic, words) in ASK_WORDS {
        for w in words where text.contains(w) {
            return topic
        }
    }
    return .other
}

struct AskTopicCount: Equatable, Sendable {
    let topic: AskTopic
    let count: Int
}

/// 我說的每一句照類別數一數，多的在前面；一樣多照 AskTopic 的順序。沒問過的類別不列
func askTopics(_ chat: [ChatMsg]) -> [AskTopicCount] {
    var count: [AskTopic: Int] = [:]
    for m in chat where m.r == .me && m.wish != true {
        let text: String = m.t.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { continue }
        count[askTopicOf(text), default: 0] += 1
    }
    var out: [AskTopicCount] = []
    for k in AskTopic.allCases {
        if let n = count[k], n > 0 { out.append(AskTopicCount(topic: k, count: n)) }
    }
    let order: [AskTopic] = AskTopic.allCases
    out.sort { (a: AskTopicCount, b: AskTopicCount) -> Bool in
        if a.count != b.count { return a.count > b.count }
        return (order.firstIndex(of: a.topic) ?? 0) < (order.firstIndex(of: b.topic) ?? 0)
    }
    return out
}

/// 至少問了幾句才整理。太少的話「最多」沒有意思
let ASK_TOPIC_MIN: Int = 3

/// 一句話的整理：「這趟問最多的是吃的（8 句），再來是交通（5 句）、改行程（3 句）。」問不到 ASK_TOPIC_MIN 句回 nil
func askSummaryLine(_ chat: [ChatMsg]) -> String? {
    let list: [AskTopicCount] = askTopics(chat)
    let total: Int = list.reduce(0) { (sum: Int, x: AskTopicCount) -> Int in sum + x.count }
    guard total >= ASK_TOPIC_MIN, let top = list.first else { return nil }
    var line: String = "這趟問最多的是\(ASK_TOPIC[need: top.topic])（\(top.count) 句）"
    let rest: [String] = list.dropFirst().prefix(2).map { (x: AskTopicCount) -> String in
        "\(ASK_TOPIC[need: x.topic])（\(x.count) 句）"
    }
    if !rest.isEmpty { line += "，再來是" + rest.joined(separator: "、") }
    return line + "。"
}
