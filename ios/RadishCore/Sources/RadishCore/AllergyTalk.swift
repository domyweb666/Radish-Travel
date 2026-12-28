// 過敏和吃素：從自己打的那句認出過敏、這趟要提醒的有哪些、給店員看的卡（2026-12-29，客群模擬卡點第 2、10 條）。
// 認字寧可多認：多記的看得到、可以拿掉，漏掉的沒有人會發現。
// 卡片：韓文過敏那張照舊用 allergyCard（Prefs.swift），其他語言是 app 翻的，沒有當地人核對過，畫面要講。
import Foundation

/* ---------- 從一句話認出過敏 ---------- */

/// 一種過敏原，平常人會怎麼寫。名字跟 ALLERGENS 的一樣
private let ALLERGY_WORDS: [(name: String, words: [String])] = [
    (name: "花生", words: ["花生"]),
    (name: "堅果", words: ["堅果", "核桃", "腰果", "杏仁", "榛果", "開心果"]),
    (name: "蝦蟹", words: ["蝦", "蟹", "甲殼", "海鮮"]),
    (name: "貝類", words: ["貝", "蛤", "牡蠣", "蚵", "蠔", "海鮮"]),
    (name: "魚", words: ["魚", "海鮮"]),
    (name: "蛋", words: ["蛋"]),
    (name: "牛奶", words: ["牛奶", "蛋奶", "奶蛋", "乳糖", "奶製品", "乳製品", "鮮奶", "奶類"]),
    (name: "小麥", words: ["小麥", "麩質", "麵粉", "麥麩"]),
    (name: "大豆", words: ["大豆", "黃豆", "豆漿", "豆製品"]),
    (name: "芝麻", words: ["芝麻"]),
    (name: "蕎麥", words: ["蕎麥"]),
]

/// 這幾種過敏跟吃的沒關係，不往旁邊找吃的
private let ALLERGY_OTHER: [String] = ["花粉", "塵", "皮膚", "肌膚", "鼻", "貓", "狗", "藥", "金屬", "蜂", "陽光", "價"]

/// 講到過敏的幾種寫法。香港、馬來西亞說「敏感」
private let ALLERGY_ASK: [String] = ["過敏", "敏感", "不能碰"]

/// 這幾個字出現在旁邊那一小段，就不是在列過敏的東西（愛吃魚、蛋可以）
private let ALLERGY_LIKE: [String] = [
    "愛", "喜歡", "想", "可以", "能", "OK", "ok", "沒", "無", "不怕", "要", "買", "逛", "看", "去", "吃",
]
/// 這幾種是在講不能吃，比上面那一排先看
private let ALLERGY_NOT_EAT: [String] = ["不可以吃", "不可以", "不能吃", "不敢吃", "不能", "不吃", "不要"]

/// 列東西時中間的字，拿掉之後什麼都不剩，才算純粹在列名字
private let ALLERGY_JOIN: [String] = [
    "也不行", "也是", "也會", "還有", "以及", "和", "跟", "與", "及", "類", "也", "都", "等", " ",
]

private func allergyClean(_ part: String) -> String {
    return part.replacingOccurrences(of: "寶貝", with: "")
}

private func allergyNames(_ part: String) -> Set<String> {
    let text: String = allergyClean(part)
    var out: Set<String> = []
    for row in ALLERGY_WORDS where row.words.contains(where: { (w: String) -> Bool in text.contains(w) }) {
        out.insert(row.name)
    }
    return out
}

/// 這一小段像在列過敏的東西：有名字，沒有愛吃、可以這種字
private func allergyListy(_ part: String) -> Bool {
    if allergyNames(part).isEmpty { return false }
    var text: String = part
    for w in ALLERGY_NOT_EAT { text = text.replacingOccurrences(of: w, with: "") }
    return !ALLERGY_LIKE.contains { (w: String) -> Bool in text.contains(w) }
}

/// 這一小段除了名字什麼都沒有（「蛋」「牛奶也是」）
private func allergyPure(_ part: String) -> Bool {
    if allergyNames(part).isEmpty { return false }
    var text: String = part
    for row in ALLERGY_WORDS {
        for w in row.words.sorted(by: { (a: String, b: String) -> Bool in a.count > b.count }) {
            text = text.replacingOccurrences(of: w, with: "")
        }
    }
    for w in ALLERGY_JOIN { text = text.replacingOccurrences(of: w, with: "") }
    return text.isEmpty
}

/// 「沒有過敏」「沒有人對花生過敏」「不過敏」。最後要剛好停在過敏那兩個字
private let ALLERGY_NO: String = {
    let names: [String] = ALLERGY_WORDS.flatMap { (r: (name: String, words: [String])) -> [String] in r.words }
    let gap: String =
        "有|任何|什麼|甚麼|人|誰|會|食物|飲食|特別|明顯|對|吃的|的|東西|大家|家人|小孩|和|跟|或|、|類|" + names.joined(separator: "|")
    return "((沒有|沒|無|不會|不是)(\(gap))*(過敏|敏感|不能碰)|不(太|怎麼)?(過敏|敏感))$"
}()

/// 一小段。glued 是用頓號跟前一段連著的
private struct AllergyPart {
    var text: String
    var glued: Bool
}

private func allergyParts(_ line: String) -> [AllergyPart] {
    var flat: String = line
    for w in ["但是", "可是", "但"] { flat = flat.replacingOccurrences(of: w, with: "，") }
    var out: [AllergyPart] = []
    for chunk in flat.components(separatedBy: CharacterSet(charactersIn: "，,")) {
        for (i, x) in chunk.components(separatedBy: "、").enumerated() {
            out.append(AllergyPart(text: x, glued: i > 0))
        }
    }
    return out
}

/// 這一小段最後一次講到過敏的地方
private func allergyAsk(_ text: String) -> Range<String.Index>? {
    var best: Range<String.Index>? = nil
    for w in ALLERGY_ASK {
        guard let r = text.range(of: w, options: .backwards) else { continue }
        if let b = best, b.lowerBound >= r.lowerBound { continue }
        best = r
    }
    return best
}

/// 第 i 段旁邊連著列的。back 往前找；glued 只收頓號接的；pure 只收純粹的名字
private func allergyNear(_ parts: [AllergyPart], _ i: Int, back: Bool, glued: Bool, pure: Bool) -> Set<String> {
    var out: Set<String> = []
    var j: Int = back ? i - 1 : i + 1
    while parts.indices.contains(j) {
        let joined: Bool = back ? parts[j + 1].glued : parts[j].glued
        if glued && !joined { break }
        let text: String = parts[j].text
        if allergyAsk(text) != nil { break }
        if !(pure ? allergyPure(text) : allergyListy(text)) { break }
        out.formUnion(allergyNames(text))
        j += back ? -1 : 1
    }
    return out
}

/// 一句話看完：認得出是哪幾種的，和有沒有講到有人過敏（沒講哪一種也算）
private func allergyScan(_ text: String) -> (names: Set<String>, said: Bool) {
    var hit: Set<String> = []
    var said: Bool = false
    for line in text.components(separatedBy: CharacterSet(charactersIn: "。！？!?；;\n")) {
        let parts: [AllergyPart] = allergyParts(line)
        for i in parts.indices {
            let part: String = parts[i].text
            guard let at = allergyAsk(part) else { continue }
            // 沒有花生、蛋過敏：頓號前面那段的「沒有」也管到這裡
            var start: Int = i
            while start > 0 && parts[start].glued { start -= 1 }
            let lead: [String] = parts[start..<i].map { (x: AllergyPart) -> String in x.text }
            let upTo: String = (lead + [String(part[..<at.upperBound])]).joined(separator: "、")
            if upTo.range(of: ALLERGY_NO, options: .regularExpression) != nil { continue }
            let word: String = String(part[at])
            let pre: String = String(part[..<at.lowerBound])
            let post: String = String(part[at.upperBound...])
            let to: Range<String.Index>? = pre.range(of: "對", options: .backwards)
            let head: String = to.map { (r: Range<String.Index>) -> String in String(pre[r.upperBound...]) } ?? pre
            var here: Set<String> = allergyNames(head)
            if !here.isEmpty {
                if to == nil { here.formUnion(allergyNear(parts, i, back: true, glued: true, pure: false)) }
            } else if allergyListy(post) {
                here = allergyNames(post)
            }
            if !here.isEmpty {
                here.formUnion(allergyNear(parts, i, back: false, glued: true, pure: true))
                hit.formUnion(here)
                said = true
                continue
            }
            if ALLERGY_OTHER.contains(where: { (w: String) -> Bool in part.contains(w) }) { continue }
            // 「敏感」「不能碰」自己一段的，講的不一定是吃的
            if word != "過敏" && !part.contains("食物") && !part.contains("都") { continue }
            if word == "過敏" || part.contains("食物") { said = true }
            var near: Set<String> = allergyNear(parts, i, back: true, glued: false, pure: false)
            if near.isEmpty { near = allergyNear(parts, i, back: false, glued: false, pure: false) }
            hit.formUnion(near)
            if !near.isEmpty { said = true }
        }
    }
    return (names: hit, said: said)
}

/// 一句話裡講到的過敏，照 ALLERGENS 的順序。一小段一小段看：頓號接的同類才一起算（花生、蛋過敏）；
/// 那一小段只有「都過敏」的，往前找連著寫的（花生，蛋，都過敏），前面沒有就往後找（有過敏，花生和蛋）。
/// 「不過敏」「沒有人過敏」「喜歡吃海鮮」「蛋可以」不算
func allergyWords(in text: String) -> [String] {
    let hit: Set<String> = allergyScan(text).names
    if hit.isEmpty { return [] }
    return ALLERGENS.map { (a: Allergen) -> String in a.n }.filter { (n: String) -> Bool in hit.contains(n) }
}

/// 這句有沒有講到誰過敏。沒寫哪一種也算，「沒有過敏」不算
func saysAllergy(_ text: String) -> Bool {
    return allergyScan(text).said
}

/* ---------- 同行的人：吃素、不吃牛、懷孕 ---------- */

enum TripDiet: String, CaseIterable, Sendable {
    case veg, noBeef, pregnant
}

private let DIET_WORDS: [(kind: TripDiet, words: [String])] = [
    (kind: .veg, words: ["吃素", "素食", "茹素", "全素", "蛋奶素"]),
    (kind: .noBeef, words: ["不吃牛", "不能吃牛", "不可以吃牛", "不敢吃牛", "不碰牛"]),
    (kind: .pregnant, words: ["懷孕", "孕婦", "有孕", "孕期", "大肚子"]),
]

/// 前面剛好是這幾個字的，講的是沒有
private let DIET_NO: [String] = ["沒有人是", "沒人是", "沒有人", "沒人", "沒有", "沒", "不是", "無", "不", "非"]

/// 一句話裡寫到的吃素、不吃牛、懷孕
func dietWords(in text: String) -> [TripDiet] {
    let parts: [String] = text.components(separatedBy: CharacterSet(charactersIn: "。！？!?；;\n，,、"))
    return DIET_WORDS.filter { (row: (kind: TripDiet, words: [String])) -> Bool in
        return parts.contains { (part: String) -> Bool in
            return row.words.contains { (w: String) -> Bool in
                guard let r = part.range(of: w) else { return false }
                let pre: String = String(part[..<r.lowerBound])
                return !DIET_NO.contains { (no: String) -> Bool in pre.hasSuffix(no) }
            }
        }
    }.map { (row: (kind: TripDiet, words: [String])) -> TripDiet in row.kind }
}

/// 這趟同行的人要注意的：「這趟特別想要的」那句寫到的，加上這趟記著有人懷孕。平常的我自己勾的不在這裡
func tripDiets(_ t: Trip) -> [TripDiet] {
    var out: [TripDiet] = dietWords(in: t.wish ?? "")
    if tripPregnant(t) && !out.contains(.pregnant) { out.append(.pregnant) }
    return out
}

/// 這趟有人懷孕：旅行牌點的（只記在這趟），或那句寫到的
func tripPregnant(_ t: Trip) -> Bool {
    return (t.tweaks ?? []).contains(.pregnant) || dietWords(in: t.wish ?? "").contains(.pregnant)
}

/// 吃的站提醒的那一句：「這趟有人：吃素、懷孕（生食、酒）」。沒有是 nil
func tripDietLine(_ t: Trip) -> String? {
    let bits: [String] = tripDiets(t).map { (k: TripDiet) -> String in
        switch k {
        case .veg: return "吃素"
        case .noBeef: return "不吃牛"
        case .pregnant: return "懷孕（生食、酒）"
        }
    }
    return bits.isEmpty ? nil : "這趟有人：" + bits.joined(separator: "、")
}

/// 吃的站一句講完：「你有過敏：花生・這趟有人：吃素」。都沒有是 nil。
/// 都是自己勾的寫「你有過敏」；那句寫到的可能是同行的人，寫「這趟有人過敏」
func eatWarnText(_ t: Trip?, _ st: Settings) -> String? {
    let words: [String] = t.map { (x: Trip) -> [String] in tripAllergyWords(x, st) } ?? st.allergy
    var out: [String] = []
    if !words.isEmpty {
        let own: Bool = words.allSatisfy { (x: String) -> Bool in st.allergy.contains(x) }
        out.append("\(own ? "你有過敏" : "這趟有人過敏")：\(allergyList(words))")
    }
    if eatsVeg(st) { out.append("你吃素") }
    if let line = t.flatMap({ (x: Trip) -> String? in tripDietLine(x) }) { out.append(line) }
    return out.isEmpty ? nil : out.joined(separator: "・")
}

/// 吃素的卡要不要出現：自己吃素，或這趟有人吃素
func tripVeg(_ t: Trip?, _ st: Settings) -> Bool {
    return eatsVeg(st) || (t.map { (x: Trip) -> Bool in tripDiets(x).contains(.veg) } ?? false)
}

/// 有沒有任何一張給店員看的卡：過敏、吃素、坐輪椅、懷孕
func tripHasCards(_ t: Trip?, _ st: Settings) -> Bool {
    if tripVeg(t, st) || st.body.contains(.wheelchair) { return true }
    guard let t else { return !st.allergy.isEmpty }
    return !tripAllergyWords(t, st).isEmpty || tripPregnant(t)
}

/// 「花生、蛋」
func allergyList(_ names: [String]) -> String {
    return names.joined(separator: "、")
}

/// 這趟吃的站要提醒的過敏：平常的我勾的，加上「這趟特別想要的」那句寫到的（同行的人的，不進平常的我）
func tripAllergyWords(_ t: Trip, _ st: Settings) -> [String] {
    var out: [String] = tripSettings(st, t.tweaks).allergy
    for x in allergyWords(in: t.wish ?? "") where !out.contains(x) { out.append(x) }
    return out
}

/// 平常的我勾了吃素
func eatsVeg(_ st: Settings) -> Bool {
    return st.avoid.contains(AVOID_VEG)
}

/* ---------- 給店員看的卡 ---------- */

/// 卡片用哪一種文字
enum CardLang: String, CaseIterable, Sendable {
    case ko, ja, en, th, vi, fr, de, it, es, hant, hans

    var name: String {
        switch self {
        case .ko: return "韓文"
        case .ja: return "日文"
        case .en: return "英文"
        case .th: return "泰文"
        case .vi: return "越南文"
        case .fr: return "法文"
        case .de: return "德文"
        case .it: return "義大利文"
        case .es: return "西班牙文"
        case .hant: return "中文"
        case .hans: return "簡體中文"
        }
    }

    /// 中文的卡自己看得懂，不用再寫中文意思，也不用說沒人核對過
    var chinese: Bool {
        return self == .hant || self == .hans
    }
}

/// 這個國家的卡用哪一種。沒有準備的、好幾種官方語言的用英文
func cardLang(_ cc: String?) -> CardLang {
    switch (cc ?? "").uppercased() {
    case "KR": return .ko
    case "JP": return .ja
    case "TH": return .th
    case "VN": return .vi
    case "FR": return .fr
    case "DE", "AT": return .de
    case "IT": return .it
    case "ES": return .es
    case "TW", "HK", "MO": return .hant
    case "CN": return .hans
    default: return .en
    }
}

/// 一張給店員看的卡
struct FoodCard: Hashable, Sendable {
    var lang: CardLang
    /// 當地話
    var text: String
    /// 中文意思
    var zh: String
    /// 英文，一起給店員看。卡片本來就是英文、中文的沒有
    var en: String?
}

/// 過敏原的名字。順序跟 ALLERGENS 一樣：花生、堅果、蝦蟹、貝類、魚、蛋、牛奶、小麥、大豆、芝麻、蕎麥。韓文在資料包裡（Allergen.kr）
private let ALLERGEN_NAMES: [CardLang: [String: String]] = [
    .ja: [
        "花生": "ピーナッツ（落花生）", "堅果": "ナッツ類（くるみ、カシューナッツ、アーモンドなど）", "蝦蟹": "えび、かに", "貝類": "貝類",
        "魚": "魚", "蛋": "卵", "牛奶": "牛乳、乳製品", "小麥": "小麦", "大豆": "大豆", "芝麻": "ごま", "蕎麥": "そば",
    ],
    .en: [
        "花生": "peanuts", "堅果": "tree nuts (walnuts, cashews, almonds)", "蝦蟹": "shrimp and crab",
        "貝類": "clams, oysters and other shellfish", "魚": "fish", "蛋": "eggs", "牛奶": "milk and dairy", "小麥": "wheat",
        "大豆": "soy", "芝麻": "sesame", "蕎麥": "buckwheat",
    ],
    .th: [
        "花生": "ถั่วลิสง", "堅果": "ถั่วเปลือกแข็ง (อัลมอนด์ เม็ดมะม่วงหิมพานต์ วอลนัท)", "蝦蟹": "กุ้ง ปู", "貝類": "หอย",
        "魚": "ปลา", "蛋": "ไข่", "牛奶": "นมวัว", "小麥": "ข้าวสาลี", "大豆": "ถั่วเหลือง", "芝麻": "งา", "蕎麥": "บัควีท",
    ],
    .vi: [
        "花生": "đậu phộng (lạc)", "堅果": "các loại hạt (hạt điều, óc chó, hạnh nhân)", "蝦蟹": "tôm, cua",
        "貝類": "nghêu, sò, hàu", "魚": "cá", "蛋": "trứng", "牛奶": "sữa bò", "小麥": "lúa mì", "大豆": "đậu nành",
        "芝麻": "mè (vừng)", "蕎麥": "kiều mạch",
    ],
    .fr: [
        "花生": "arachides (cacahuètes)", "堅果": "fruits à coque (noix, noix de cajou, amandes)",
        "蝦蟹": "crustacés (crevettes, crabe)", "貝類": "coquillages (moules, huîtres, palourdes)", "魚": "poisson", "蛋": "œufs",
        "牛奶": "lait et produits laitiers", "小麥": "blé", "大豆": "soja", "芝麻": "sésame", "蕎麥": "sarrasin",
    ],
    .de: [
        "花生": "Erdnüsse", "堅果": "Schalenfrüchte (Walnüsse, Cashews, Mandeln)", "蝦蟹": "Krebstiere (Garnelen, Krabben)",
        "貝類": "Muscheln und Austern", "魚": "Fisch", "蛋": "Eier", "牛奶": "Milch und Milchprodukte", "小麥": "Weizen",
        "大豆": "Soja", "芝麻": "Sesam", "蕎麥": "Buchweizen",
    ],
    .it: [
        "花生": "arachidi", "堅果": "frutta a guscio (noci, anacardi, mandorle)", "蝦蟹": "crostacei (gamberi, granchi)",
        "貝類": "molluschi (vongole, cozze, ostriche)", "魚": "pesce", "蛋": "uova", "牛奶": "latte e latticini", "小麥": "grano",
        "大豆": "soia", "芝麻": "sesamo", "蕎麥": "grano saraceno",
    ],
    .es: [
        "花生": "cacahuetes", "堅果": "frutos secos (nueces, anacardos, almendras)", "蝦蟹": "crustáceos (gambas, cangrejo)",
        "貝類": "moluscos (almejas, mejillones, ostras)", "魚": "pescado", "蛋": "huevos", "牛奶": "leche y lácteos",
        "小麥": "trigo", "大豆": "soja", "芝麻": "sésamo", "蕎麥": "trigo sarraceno",
    ],
    .hant: [
        "花生": "花生", "堅果": "堅果（核桃、腰果、杏仁）", "蝦蟹": "蝦、蟹", "貝類": "貝類", "魚": "魚", "蛋": "雞蛋", "牛奶": "牛奶、奶製品",
        "小麥": "小麥", "大豆": "大豆", "芝麻": "芝麻", "蕎麥": "蕎麥",
    ],
    .hans: [
        "花生": "花生", "堅果": "坚果（核桃、腰果、杏仁）", "蝦蟹": "虾、蟹", "貝類": "贝类", "魚": "鱼", "蛋": "鸡蛋", "牛奶": "牛奶、奶制品",
        "小麥": "小麦", "大豆": "大豆", "芝麻": "芝麻", "蕎麥": "荞麦",
    ],
]

/// 過敏卡的句子：頭、尾。中間一行一種過敏原
private func allergyFrame(_ lang: CardLang) -> (head: String, tail: String) {
    switch lang {
    case .ja:
        return (
            head: "食物アレルギーがあります。\n次のものは食べられません。",
            tail: "この料理に入っていますか？\nだしやソースに少し入っているだけでも食べられません。"
        )
    case .th:
        return (
            head: "ฉันแพ้อาหาร\nฉันกินสิ่งเหล่านี้ไม่ได้",
            tail: "อาหารจานนี้มีส่วนผสมเหล่านี้ไหม\nแม้มีเพียงเล็กน้อยในน้ำซุปหรือซอสก็กินไม่ได้"
        )
    case .vi:
        return (
            head: "Tôi bị dị ứng thực phẩm.\nTôi không được ăn:",
            tail: "Món này có những thứ đó không?\nChỉ một chút trong nước dùng hoặc nước sốt cũng không được."
        )
    case .fr:
        return (
            head: "J'ai une allergie alimentaire.\nJe ne peux pas manger :",
            tail: "Est-ce qu'il y en a dans ce plat ?\nMême une petite quantité dans le bouillon ou la sauce est dangereuse pour moi."
        )
    case .de:
        return (
            head: "Ich habe eine Lebensmittelallergie.\nIch darf Folgendes nicht essen:",
            tail: "Ist etwas davon in diesem Gericht?\nAuch kleine Mengen in Brühe oder Soße sind für mich gefährlich."
        )
    case .it:
        return (
            head: "Ho un'allergia alimentare.\nNon posso mangiare:",
            tail: "Ci sono in questo piatto?\nAnche una piccola quantità nel brodo o nella salsa è pericolosa per me."
        )
    case .es:
        return (
            head: "Tengo alergia alimentaria.\nNo puedo comer:",
            tail: "¿Este plato lleva algo de esto?\nIncluso una pequeña cantidad en el caldo o la salsa es peligrosa para mí."
        )
    case .hant:
        return (head: "我有食物過敏，不能吃：", tail: "請問這道菜裡面有嗎？\n湯底或醬料裡只有一點點也不行。")
    case .hans:
        return (head: "我对食物过敏，不能吃：", tail: "请问这道菜里面有吗？\n汤底或酱料里只有一点点也不行。")
    case .en, .ko:
        return (
            head: "I have a food allergy.\nI cannot eat:",
            tail: "Is any of this in this dish?\nEven a small amount in the broth or sauce is dangerous for me."
        )
    }
}

private func allergyText(_ names: [String], _ lang: CardLang) -> String {
    let words: [String: String] = ALLERGEN_NAMES[lang] ?? [:]
    let lines: [String] = names.map { (n: String) -> String in words[n] ?? n }
    let frame: (head: String, tail: String) = allergyFrame(lang)
    return "\(frame.head)\n\(lines.joined(separator: "\n"))\n\(frame.tail)"
}

/// 給店員看的過敏卡，照國家換文字。一種都沒選是 nil
func foodAllergyCard(_ list: [String], cc: String?) -> FoodCard? {
    // 認得的才放，順序照 ALLERGENS。中文意思跟韓文那張同一句
    guard let old = allergyCard(list) else { return nil }
    let names: [String] = ALLERGENS.map { (a: Allergen) -> String in a.n }
        .filter { (n: String) -> Bool in list.contains(n) }
    let lang: CardLang = cardLang(cc)
    let text: String = lang == .ko ? old.kr : allergyText(names, lang)
    let alone: Bool = lang == .en || lang.chinese
    return FoodCard(lang: lang, text: text, zh: old.zh, en: alone ? nil : allergyText(names, .en))
}

/// 吃素的人吃不吃蛋奶。沒說的卡上就不寫那一行
enum VegEggs: String, Codable, CaseIterable, Sendable {
    case unsaid, yes, no
}

private struct VegWords {
    var head: String
    var yes: String
    var no: String
    var ask: String
}

private func vegWords(_ lang: CardLang) -> VegWords {
    switch lang {
    case .ko:
        return VegWords(
            head: "저는 채식주의자입니다.\n고기, 생선, 해산물을 먹지 않습니다.\n고기나 생선 육수, 액젓도 안 됩니다.",
            yes: "계란과 유제품은 먹습니다.", no: "계란과 유제품도 먹지 않습니다.", ask: "제가 먹을 수 있는 음식인가요?")
    case .ja:
        return VegWords(
            head: "私はベジタリアンです。\n肉、魚、魚介類は食べません。\n肉や魚のだし、かつおぶし、ラードも食べられません。",
            yes: "卵と乳製品は食べられます。", no: "卵と乳製品も食べません。", ask: "この料理は食べられますか？")
    case .th:
        return VegWords(
            head: "ฉันกินมังสวิรัติ\nฉันไม่กินเนื้อสัตว์ ปลา และอาหารทะเล\nน้ำซุปกระดูก น้ำปลา กะปิ และน้ำมันหมูก็กินไม่ได้",
            yes: "กินไข่และนมได้", no: "ไข่และนมก็ไม่กิน", ask: "อาหารจานนี้ฉันกินได้ไหม")
    case .vi:
        return VegWords(
            head: "Tôi ăn chay.\nTôi không ăn thịt, cá và hải sản.\nNước dùng từ thịt hoặc cá, nước mắm và mỡ heo cũng không được.",
            yes: "Tôi ăn được trứng và sữa.", no: "Tôi cũng không ăn trứng và sữa.", ask: "Tôi ăn món này được không?")
    case .fr:
        return VegWords(
            head:
                "Je suis un régime végétarien.\nJe ne mange ni viande, ni poisson, ni fruits de mer.\nPas de bouillon de viande ou de poisson, ni de saindoux non plus.",
            yes: "Je peux manger des œufs et des produits laitiers.",
            no: "Je ne mange pas non plus d'œufs ni de produits laitiers.", ask: "Est-ce que je peux manger ce plat ?")
    case .de:
        return VegWords(
            head:
                "Ich ernähre mich vegetarisch.\nIch esse kein Fleisch, keinen Fisch und keine Meeresfrüchte.\nAuch keine Fleisch- oder Fischbrühe und kein Schmalz.",
            yes: "Eier und Milchprodukte kann ich essen.", no: "Ich esse auch keine Eier und keine Milchprodukte.",
            ask: "Kann ich dieses Gericht essen?")
    case .it:
        return VegWords(
            head:
                "Seguo una dieta vegetariana.\nNon mangio carne, pesce né frutti di mare.\nNemmeno brodo di carne o di pesce, né strutto.",
            yes: "Posso mangiare uova e latticini.", no: "Non mangio nemmeno uova e latticini.",
            ask: "Posso mangiare questo piatto?")
    case .es:
        return VegWords(
            head:
                "Sigo una dieta vegetariana.\nNo como carne, pescado ni marisco.\nTampoco caldo de carne o de pescado, ni manteca de cerdo.",
            yes: "Puedo comer huevos y lácteos.", no: "Tampoco como huevos ni lácteos.", ask: "¿Puedo comer este plato?")
    case .hant:
        return VegWords(
            head: "我吃素。\n不吃肉、魚和海鮮。\n肉湯、魚露、豬油也不行。", yes: "蛋和奶可以。", no: "蛋和奶也不吃。",
            ask: "請問這道菜我可以吃嗎？")
    case .hans:
        return VegWords(
            head: "我吃素。\n不吃肉、鱼和海鲜。\n肉汤、鱼露、猪油也不行。", yes: "蛋和奶可以。", no: "蛋和奶也不吃。",
            ask: "请问这道菜我可以吃吗？")
    case .en:
        return VegWords(
            head: "I am vegetarian.\nI do not eat meat, fish or seafood.\nNo meat or fish broth, fish sauce or lard either.",
            yes: "I can eat eggs and dairy.", no: "I do not eat eggs or dairy either.", ask: "Can I eat this dish?")
    }
}

private func vegText(_ eggs: VegEggs, _ lang: CardLang) -> String {
    let w: VegWords = vegWords(lang)
    var lines: [String] = [w.head]
    if eggs == .yes { lines.append(w.yes) }
    if eggs == .no { lines.append(w.no) }
    lines.append(w.ask)
    return lines.joined(separator: "\n")
}

/// 給店員看的吃素卡，照國家換文字
func vegCard(_ eggs: VegEggs, cc: String?) -> FoodCard {
    let lang: CardLang = cardLang(cc)
    let zh: String = vegText(eggs, .hant).replacingOccurrences(of: "\n", with: "")
    let alone: Bool = lang == .en || lang.chinese
    return FoodCard(lang: lang, text: vegText(eggs, lang), zh: zh, en: alone ? nil : vegText(eggs, .en))
}

/* ---------- 坐輪椅、懷孕的卡 ---------- */

enum BodyCard: String, CaseIterable, Sendable {
    case wheelchair, pregnant
}

private func bodyCardText(_ kind: BodyCard, _ lang: CardLang) -> String {
    let chair: Bool = kind == .wheelchair
    switch lang {
    case .ko:
        return chair
            ? "저는 휠체어를 사용합니다.\n계단이 없는 입구가 있나요?\n엘리베이터는 어디에 있나요?"
            : "저는 임신 중입니다.\n날음식을 먹지 않습니다.\n술도 마시지 않습니다.\n이 음식은 완전히 익힌 것인가요?"
    case .ja:
        return chair
            ? "車いすを使っています。\n段差のない入口はありますか？\nエレベーターはどこですか？"
            : "妊娠中です。\n生ものは食べません。\nお酒も飲みません。\nこの料理は中まで火が通っていますか？"
    case .en:
        return chair
            ? "I use a wheelchair.\nIs there an entrance without steps?\nWhere is the elevator?"
            : "I am pregnant.\nI do not eat raw food.\nI do not drink alcohol.\nIs this dish fully cooked?"
    case .th:
        return chair
            ? "ฉันใช้รถเข็นวีลแชร์\nมีทางเข้าที่ไม่มีบันไดไหม\nลิฟต์อยู่ที่ไหน"
            : "ฉันกำลังตั้งครรภ์\nฉันไม่กินอาหารดิบ\nฉันไม่ดื่มแอลกอฮอล์\nอาหารจานนี้ปรุงสุกทั้งหมดไหม"
    case .vi:
        return chair
            ? "Tôi đi xe lăn.\nCó lối vào không có bậc thang không?\nThang máy ở đâu?"
            : "Tôi đang mang thai.\nTôi không ăn đồ sống.\nTôi không uống rượu bia.\nMón này đã nấu chín hẳn chưa?"
    case .fr:
        return chair
            ? "Je suis en fauteuil roulant.\nY a-t-il une entrée sans marches ?\nOù est l'ascenseur ?"
            : "Je suis enceinte.\nJe ne mange pas d'aliments crus.\nJe ne bois pas d'alcool.\nCe plat est-il bien cuit ?"
    case .de:
        return chair
            ? "Ich sitze im Rollstuhl.\nGibt es einen Eingang ohne Stufen?\nWo ist der Aufzug?"
            : "Ich bin schwanger.\nIch esse nichts Rohes.\nIch trinke keinen Alkohol.\nIst dieses Gericht ganz durchgegart?"
    case .it:
        return chair
            ? "Sono in sedia a rotelle.\nC'è un ingresso senza gradini?\nDov'è l'ascensore?"
            : "Sono incinta.\nNon mangio cibi crudi.\nNon bevo alcolici.\nQuesto piatto è ben cotto?"
    case .es:
        return chair
            ? "Uso silla de ruedas.\n¿Hay una entrada sin escalones?\n¿Dónde está el ascensor?"
            : "Estoy embarazada.\nNo como alimentos crudos.\nNo bebo alcohol.\n¿Este plato está bien cocido?"
    case .hant:
        return chair
            ? "我坐輪椅。\n請問哪裡有不用爬階梯的入口？\n電梯在哪裡？"
            : "我懷孕了。\n不吃生的，不喝酒。\n請問這道菜有全熟嗎？"
    case .hans:
        return chair
            ? "我坐轮椅。\n请问哪里有不用爬台阶的入口？\n电梯在哪里？"
            : "我怀孕了。\n不吃生的，不喝酒。\n请问这道菜全熟吗？"
    }
}

/// 給店員看的輪椅、懷孕卡，照國家換文字
func bodyCard(_ kind: BodyCard, cc: String?) -> FoodCard {
    let lang: CardLang = cardLang(cc)
    let zh: String = bodyCardText(kind, .hant).replacingOccurrences(of: "\n", with: "")
    let alone: Bool = lang == .en || lang.chinese
    return FoodCard(lang: lang, text: bodyCardText(kind, lang), zh: zh, en: alone ? nil : bodyCardText(kind, .en))
}

/// 這段字是哪一種語言，給 VoiceOver 換念法用（BCP 47）
func cardSpeech(_ lang: CardLang) -> String {
    switch lang {
    case .ko: return "ko-KR"
    case .ja: return "ja-JP"
    case .en: return "en-US"
    case .th: return "th-TH"
    case .vi: return "vi-VN"
    case .fr: return "fr-FR"
    case .de: return "de-DE"
    case .it: return "it-IT"
    case .es: return "es-ES"
    case .hant: return "zh-TW"
    case .hans: return "zh-CN"
    }
}
