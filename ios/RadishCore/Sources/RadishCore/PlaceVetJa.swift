// 日文店名像不像同一家。平假名、片假名、漢字、英文會寫在同一個名字裡（「博多らーめんShinShin 博多デイトス店」），
// 不能像韓文那樣一種文字一種文字拆開比，所以整個名字一起比。PlaceVetRules.swift 的 vetMatch 會叫這裡。
// 原則：寧可說不準，也不要把不同的店當成同一家。
//   全形半形、片假名平假名當成一樣；長音「ー」和中點不算字
//   最後的「本店／支店／○○店」是分店：兩邊都寫了分店、又不一樣，就說不準
//   店名前後的種類（らーめん、うどん、とんかつ、骨付鳥）可有可無
import Foundation

/// 平假名、片假名（含半形）
func vetIsKana(_ ch: Character) -> Bool {
    guard let u = ch.unicodeScalars.first?.value else { return false }
    return (0x3041...0x3096).contains(u) || (0x30A1...0x30FA).contains(u) || (0x31F0...0x31FF).contains(u)
        || (0xFF66...0xFF9D).contains(u)
}

func vetHasKana(_ s: String) -> Bool {
    return s.contains { (ch: Character) -> Bool in vetIsKana(ch) }
}

private func vetIsHan(_ ch: Character) -> Bool {
    guard let u = ch.unicodeScalars.first?.value else { return false }
    return (0x4E00...0x9FFF).contains(u) || (0x3400...0x4DBF).contains(u) || u == 0x3005
}

/// 店的種類，比對前都已經轉成平假名、拿掉長音（ラーメン → らめん）。中文那幾個是 AI 翻的中文名會帶的
private let VET_JA_KIND: [String] = [
    "お好み焼き", "中華そば", "たこ焼き", "やきとり", "とんかつ", "ほるもん", "らめん", "うどん", "骨付鳥", "居酒屋", "もつ鍋", "水炊き",
    "焼き鳥", "天ぷら", "うなぎ", "つけ麺", "かふぇ", "べかり", "ほてる", "そば", "蕎麦", "焼肉", "焼鳥", "寿司", "すし", "珈琲", "喫茶",
    "食堂", "餃子", "定食", "麺屋", "鮨",
    "烏龍麵", "蕎麥麵", "拉麵", "燒肉", "壽司", "豬排", "串燒", "咖啡",
].sorted { (a: String, b: String) -> Bool in a.count > b.count }

/// 地名。只有地名不能拿來認一家店
private let VET_JA_AREA: [String] = [
    "鹿児島", "名古屋", "心斎橋", "六本木", "道頓堀", "なんば", "博多", "天神", "中洲", "福岡", "東京", "大阪", "京都", "札幌", "新宿", "渋谷",
    "銀座", "浅草", "梅田", "難波", "祇園", "那覇", "沖縄", "神戸", "横浜", "広島", "仙台", "高松", "金沢", "奈良", "長崎", "熊本", "上野",
    "池袋", "原宿", "函館", "小樽", "日本",
].sorted { (a: String, b: String) -> Bool in a.count > b.count }

/// 最後一段是「○○店」但其實是種類，不是分店
private let VET_JA_SHOP: Set<String> = ["喫茶店", "珈琲店", "書店", "百貨店", "専門店", "商店", "売店", "茶店", "飯店", "酒店", "免税店"]
/// 沒有空格也認得出來的分店字尾
private let VET_JA_HEAD: [String] = ["総本店", "本店", "支店"]
/// 日文地名的結尾：車站、區、町、通
private let VET_JA_AREA_END: Set<Character> = ["駅", "区", "町", "通"]

/// 一段字：片假名轉平假名、拿掉長音；純英文的拿掉重音符號。
/// 有假名的不能拿重音符號（會把濁點一起拿掉，が變か）
private func vetJaFold(_ token: String) -> String {
    var out: String.UnicodeScalarView = String.UnicodeScalarView()
    var plain: Bool = true
    for u in token.unicodeScalars {
        if u.value == 0x30FC { continue }
        if u.value >= 0x250 { plain = false }
        if (0x30A1...0x30F6).contains(u.value), let low = Unicode.Scalar(u.value - 0x60) {
            out.append(low)
        } else {
            out.append(u)
        }
    }
    let text: String = String(out)
    return plain ? text.folding(options: .diacriticInsensitive, locale: nil) : text
}

/// 照空格、符號切成一段一段。全形先轉半形（Ｓ → s、ﾊﾞｽ → ばす）
private func vetJaTokens(_ raw: String) -> [String] {
    let flat: String = raw.precomposedStringWithCompatibilityMapping.lowercased()
    var out: [String] = []
    var now: String = ""
    for ch in flat {
        if ch.isLetter || ch.isNumber {
            now.append(ch)
        } else if !now.isEmpty {
            out.append(now)
            now = ""
        }
    }
    if !now.isEmpty { out.append(now) }
    return out.map { (t: String) -> String in vetJaFold(t) }.filter { (t: String) -> Bool in !t.isEmpty }
}

/// 名字拆成店名和分店。branch 不含最後的「店」（本店 → 本），沒寫分店是 nil
struct VetJaName: Equatable, Sendable {
    var core: String
    var branch: String?
}

func vetJaName(_ raw: String) -> VetJaName {
    var tokens: [String] = vetJaTokens(raw)
    guard let last = tokens.last else { return VetJaName(core: "", branch: nil) }
    if tokens.count >= 2 {
        let shop: Bool = last.count >= 2 && last.hasSuffix("店") && !VET_JA_SHOP.contains(last)
        if shop {
            tokens.removeLast()
            return VetJaName(core: tokens.joined(), branch: String(last.dropLast()))
        }
        if ["本館", "別館", "新館"].contains(last) {
            tokens.removeLast()
            return VetJaName(core: tokens.joined(), branch: last)
        }
    }
    let all: String = tokens.joined()
    for end in VET_JA_HEAD where all.hasSuffix(end) && all.count - end.count >= 2 {
        return VetJaName(core: String(all.dropLast(end.count)), branch: String(end.dropLast()))
    }
    return VetJaName(core: all, branch: nil)
}

/// 兩邊都寫了分店、又不是同一間。AI 有給當地名稱就看當地名稱的，中文名的分店是 AI 翻的，對不上不代表不同間
func vetBranchClash(_ ask: VetAsk, _ found: String) -> Bool {
    guard let there = vetJaName(found).branch else { return false }
    let mine: String? = vetJaName(ask.kr.isEmpty ? ask.n : ask.kr).branch
    guard let mine else { return false }
    return mine != there
}

/// 只是種類或地名
private func vetJaLoose(_ s: String) -> Bool {
    if VET_JA_KIND.contains(s) || VET_JA_AREA.contains(s) || vetLoose(s) { return true }
    guard s.count <= 5, let last = s.last else { return false }
    return VET_JA_AREA_END.contains(last)
}

/// 整段都是種類和地名接起來的（「博多らめん」）
private func vetJaAllLoose(_ s: String) -> Bool {
    var rest: Substring = Substring(s)
    while !rest.isEmpty {
        guard let word = (VET_JA_AREA + VET_JA_KIND).first(where: { (w: String) -> Bool in rest.hasPrefix(w) }) else {
            return vetJaLoose(String(rest))
        }
        rest = rest.dropFirst(word.count)
    }
    return true
}

/// 剩下的夠不夠當店名：至少兩個字，而且不是只有種類或地名
private func vetJaKeeps(_ s: String) -> Bool {
    return s.count >= 2 && !vetJaLoose(s)
}

/// 拿掉店名前面的「（地名）種類」和後面的種類：「博多らめんshinshin」→「shinshin」、「牧のうどん」→「牧の」。
/// 拿完剩不到兩個字、或只剩地名，就不拿。前面只有地名的不拿（「博多一双」的博多是店名的一部分）
private func vetJaBare(_ core: String) -> String {
    var out: String = core
    var head: String = out
    if let area = VET_JA_AREA.first(where: { (w: String) -> Bool in head.hasPrefix(w) }) {
        head = String(head.dropFirst(area.count))
    }
    if let kind = VET_JA_KIND.first(where: { (w: String) -> Bool in head.hasPrefix(w) }) {
        let rest: String = String(head.dropFirst(kind.count))
        if vetJaKeeps(rest) { out = rest }
    }
    if let kind = VET_JA_KIND.first(where: { (w: String) -> Bool in out.hasSuffix(w) }) {
        let rest: String = String(out.dropLast(kind.count))
        if vetJaKeeps(rest) { out = rest }
    }
    return out
}

/// 比完的結果
enum VetJaVerdict: Equatable, Sendable {
    case same
    /// 有像的地方，但不敢說是同一家
    case unsure
    /// 店名沒有一個地方像
    case apart
}

/// 純英文數字的店名要四個字以上才比「包含」，太短容易碰巧
private func vetJaLeast(_ s: String) -> Int {
    let ascii: Bool = s.unicodeScalars.allSatisfy { (u: Unicode.Scalar) -> Bool in u.value < 0x250 }
    return ascii ? 4 : 2
}

/// 一樣，或短的在長的開頭或結尾、剩下的只是地名種類或分店。nil 是這樣看不出來
private func vetJaHold(_ a: String, _ aBranch: String?, _ b: String, _ bBranch: String?) -> VetJaVerdict? {
    let open: Bool = aBranch == nil || bBranch == nil || aBranch == bBranch
    if a == b {
        // 兩邊都只寫了地名或種類：不能說是同一家，也不能說不是
        if a.count < 2 || vetJaLoose(a) { return VetJaVerdict.unsure }
        return open ? VetJaVerdict.same : VetJaVerdict.unsure
    }
    let aShort: Bool = a.count <= b.count
    let short: String = aShort ? a : b
    let long: String = aShort ? b : a
    if short.count < vetJaLeast(short) || vetJaLoose(short) { return nil }
    if long.hasPrefix(short) {
        let rest: String = String(long.dropFirst(short.count))
        if vetJaAllLoose(rest) { return open ? VetJaVerdict.same : VetJaVerdict.unsure }
        // 沒空格的分店：「牧のうどん博多バスターミナル店」。剩下的當成長的那邊的分店
        let longBranch: String? = aShort ? bBranch : aBranch
        let shortBranch: String? = aShort ? aBranch : bBranch
        if longBranch == nil, rest.count >= 2, rest.hasSuffix("店"), !VET_JA_SHOP.contains(rest) {
            let branch: String = String(rest.dropLast())
            if shortBranch == nil || shortBranch == branch { return VetJaVerdict.same }
        }
        return VetJaVerdict.unsure
    }
    if long.hasSuffix(short) {
        let rest: String = String(long.dropLast(short.count))
        if vetJaAllLoose(rest) { return open ? VetJaVerdict.same : VetJaVerdict.unsure }
        return VetJaVerdict.unsure
    }
    return nil
}

/// 把種類和地名換成空格，剩下的才是認店用的字
private func vetJaMeat(_ core: String) -> String {
    var out: String = core
    for word in VET_JA_AREA + VET_JA_KIND {
        out = out.replacingOccurrences(of: word, with: " ")
    }
    return out
}

/// 認店用的字裡，有沒有連續兩個假名或漢字是一樣的
private func vetJaShares(_ a: String, _ b: String) -> Bool {
    let mine: [Character] = Array(vetJaMeat(a))
    let there: String = vetJaMeat(b)
    if mine.count < 2 { return false }
    for i in 0..<(mine.count - 1) {
        let x: Character = mine[i]
        let y: Character = mine[i + 1]
        let okX: Bool = vetIsKana(x) || vetIsHan(x)
        let okY: Bool = vetIsKana(y) || vetIsHan(y)
        if okX && okY && there.contains(String([x, y])) { return true }
    }
    return false
}

/// 兩個名字（原樣，還沒整理過的）像不像同一家
func vetJaMatch(_ mine: String, _ there: String) -> VetJaVerdict {
    let a: VetJaName = vetJaName(mine)
    let b: VetJaName = vetJaName(there)
    if a.core.isEmpty || b.core.isEmpty { return VetJaVerdict.unsure }
    let whole: VetJaVerdict? = vetJaHold(a.core, a.branch, b.core, b.branch)
    if whole == VetJaVerdict.same { return VetJaVerdict.same }
    let bare: VetJaVerdict? = vetJaHold(vetJaBare(a.core), a.branch, vetJaBare(b.core), b.branch)
    if bare == VetJaVerdict.same { return VetJaVerdict.same }
    if whole != nil || bare != nil { return VetJaVerdict.unsure }
    return vetJaShares(a.core, b.core) ? VetJaVerdict.unsure : VetJaVerdict.apart
}

/// 這個名字跟地圖上的名字是同一種寫法、比得出「不是同一家」。
/// 中文名是 AI 翻的，對不上不算；當地名稱（local）和有假名的才算
func vetJaCanDiffer(_ mine: String, local: Bool, _ there: String) -> Bool {
    let thereKana: Bool = vetHasKana(there)
    let thereJa: Bool = thereKana || there.contains { (ch: Character) -> Bool in vetIsHan(ch) }
    if !thereJa { return false }
    return vetHasKana(mine) || (local && thereKana)
}
