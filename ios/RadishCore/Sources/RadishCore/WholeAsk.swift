// 「幫我排」這句話怎麼認、等待畫面和排好之後畫面上的字（.vibe/排整趟規格.md 第 8、9 節）。
// 聊天裡說「幫我排」「重排，這次不要那麼趕」等同按那顆按鈕；認得嚴，一般的問句和只講某一天的不算。
// 純函式，不連網。真的去叫 AI 在 app 的 AppStore+WholePlan.swift。
import Foundation

/* ---------- 聊天裡那句是不是在叫整趟排 ---------- */

/// 聽到的結果：要整趟排，note 是他另外附的一句（沒有是空字串）
struct WholeAsk: Equatable, Sendable {
    var note: String
}

/// 「幫我排」這一類，去掉客氣話、標點之後要剛好是這幾種
private let WHOLE_ASK_CORES: Set<String> = [
    "幫我排", "幫我排行程", "幫我排這趟", "幫我排整趟", "幫我排這趟行程", "幫我排整趟行程",
    "幫我安排", "幫我安排行程", "幫我安排這趟", "幫我安排整趟",
    "幫我排好", "幫我排好行程", "幫我把行程排好", "幫我把這趟排好", "幫我把整趟排好",
]
/// 可以有的客氣話。長的放前面
private let WHOLE_ASK_FILLERS: [String] = ["麻煩你", "麻煩", "可以", "一下", "好了", "請", "吧", "啊", "喔", "啦", "囉"]
/// 有這些字的當成在問事情，不是叫它排
private let WHOLE_ASK_QUESTION: [String] = ["？", "?", "嗎", "呢", "怎麼", "如何", "多久", "為什麼", "能不能", "可不可以", "會不會"]
/// 前半句和附的那一句中間的分隔
private let WHOLE_ASK_BREAKS: Set<Character> = ["，", ",", "。", "；", ";", "：", ":", "\n", "！", "!"]

/// 只留字和數字：空白、標點都不算
private func wholeAskKey(_ s: String) -> String {
    return String(s.filter { (ch: Character) -> Bool in ch.isLetter || ch.isNumber })
}

/// 前半句是不是「幫我排」這一類
private func wholeAskCore(_ head: String) -> Bool {
    var k: String = wholeAskKey(head)
    for w in WHOLE_ASK_FILLERS { k = k.replacingOccurrences(of: w, with: "") }
    return WHOLE_ASK_CORES.contains(k)
}

/// 這句是不是在叫 app 把整趟排一次：「幫我排」「幫我排行程」「重排」「重排，這次不要那麼趕」。
/// 是的話回 WholeAsk（逗號後面那一句當成附的話），不是回 nil。
/// 寧可少認：帶問號、問怎麼排、只講某一天某一站的（「幫我排第 2 天」「幫我排一間咖啡廳」）都不算，照一般的句子處理
func talkWantsPlan(_ raw: String) -> WholeAsk? {
    let text: String = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if text.isEmpty { return nil }
    var head: String = text
    var tail: String = ""
    if let cut = text.firstIndex(where: { (ch: Character) -> Bool in WHOLE_ASK_BREAKS.contains(ch) }) {
        head = String(text[..<cut])
        tail = String(text[text.index(after: cut)...]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    // 整句只叫重排、或前半句是幫我排／重排
    let whole: Bool = talkWantsRegen(text) || wholeAskCore(text)
    if whole { return WholeAsk(note: "") }
    if tail.isEmpty { return nil }
    if !(talkWantsRegen(head) || wholeAskCore(head)) { return nil }
    // 後面那一句是在問事情，就不是附的要求
    if WHOLE_ASK_QUESTION.contains(where: { (w: String) -> Bool in tail.contains(w) }) { return nil }
    return WholeAsk(note: wholeClip(oneLine(tail), WHOLE_NOTE_MAX))
}

/* ---------- 畫面上的字 ---------- */

/// 等待畫面那一句
let WHOLE_WAIT_TEXT: String = "正在排，通常不到一分鐘"
/// 等待畫面退回去的那顆
let WHOLE_WAIT_STOP: String = "先不排"
/// 沒網路時按鈕下面那一句（規格第 8 節）
let WHOLE_OFFLINE_TEXT: String = "現在沒有網路，排不了。可以先自己加站。"
/// 旅途中重排，等待畫面多講的一句：去過的、已經過了的不動
let WHOLE_WAIT_ON_TRIP: String = "去過的不動，只排還沒到的。"

/// 等待畫面下面那行：已經等了幾秒
func wholeWaitedText(_ seconds: Int) -> String {
    return "已經等了 \(max(0, seconds)) 秒"
}

/// 「排不進去的」那一塊要列的：AI 說的加上手機拿掉的。一樣的字只留一次
func wholeLeftLines(_ notes: WholeNotes) -> [String] {
    var out: [String] = []
    for line in notes.left + notes.cut where !line.isEmpty && !out.contains(line) { out.append(line) }
    return out
}

/// 這一份註記的內容，用來認「看過了沒」：看過的下次打開 app 先收起來，內容變了再打開
func wholeNotesMark(_ notes: WholeNotes) -> String {
    return (notes.warn + ["—"] + wholeLeftLines(notes)).joined(separator: "\n")
}

/// 「排不進去的」下面那行小字：手機調過什麼。沒有是 nil
func wholeFixedLine(_ notes: WholeNotes) -> String? {
    let list: [String] = notes.fixed.filter { (s: String) -> Bool in !s.isEmpty }
    if list.isEmpty { return nil }
    return "手機幫你調過：" + list.joined(separator: "；")
}

/// 排好之後提示條那一句
func wholeDoneText(_ trip: Trip, redo: Bool) -> String {
    let stops: Int = allItems(trip).count
    return redo ? "重排好了，\(trip.days) 天 \(stops) 站。" : "排好了，\(trip.days) 天 \(stops) 站。"
}

/// 這趟現在能不能按「幫我排」把整趟排出來：還沒有站、也還沒回來。有站的走重排
func wholeStartable(_ trip: Trip, _ phase: Phase?) -> Bool {
    if phase == Phase.done { return false }
    return allItems(trip).isEmpty
}
