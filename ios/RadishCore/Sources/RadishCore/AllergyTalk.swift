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
    (name: "牛奶", words: ["牛奶", "奶製品", "乳製品", "鮮奶", "奶類"]),
    (name: "小麥", words: ["小麥", "麩質", "麵粉", "麥麩"]),
    (name: "大豆", words: ["大豆", "黃豆", "豆漿", "豆製品"]),
    (name: "芝麻", words: ["芝麻"]),
    (name: "蕎麥", words: ["蕎麥"]),
]

/// 說沒有過敏的寫法
private let ALLERGY_NONE: [String] = ["沒有過敏", "沒過敏", "不過敏", "不會過敏", "無過敏", "沒有任何過敏", "沒有什麼過敏"]

/// 這幾種過敏跟吃的沒關係，不往旁邊找吃的
private let ALLERGY_OTHER: [String] = ["花粉", "塵", "皮膚", "鼻", "貓", "狗", "藥", "金屬", "蜂"]

private func allergyNames(_ part: String) -> Set<String> {
    var out: Set<String> = []
    for row in ALLERGY_WORDS where row.words.contains(where: { (w: String) -> Bool in part.contains(w) }) {
        out.insert(row.name)
    }
    return out
}

/// 一句話裡講到的過敏，照 ALLERGENS 的順序。過敏原的名字要跟「過敏」在同一小段才算；
/// 那一小段只有「都過敏」的，往前找連著寫的（花生，蛋，都過敏），前面沒有就往後找（有過敏，花生和蛋）。
/// 「不過敏」「沒有過敏」的不算
func allergyWords(in text: String) -> [String] {
    if !text.contains("過敏") { return [] }
    var hit: Set<String> = []
    for line in text.components(separatedBy: CharacterSet(charactersIn: "。！？!?；;\n")) {
        let parts: [String] = line.components(separatedBy: CharacterSet(charactersIn: "，,"))
        for (i, part) in parts.enumerated() where part.contains("過敏") {
            if ALLERGY_NONE.contains(where: { (w: String) -> Bool in part.contains(w) }) { continue }
            let here: Set<String> = allergyNames(part)
            if !here.isEmpty {
                hit.formUnion(here)
                continue
            }
            if ALLERGY_OTHER.contains(where: { (w: String) -> Bool in part.contains(w) }) { continue }
            var near: Set<String> = []
            var j: Int = i - 1
            while j >= 0 {
                let names: Set<String> = allergyNames(parts[j])
                if names.isEmpty || parts[j].contains("過敏") { break }
                near.formUnion(names)
                j -= 1
            }
            if near.isEmpty {
                j = i + 1
                while j < parts.count {
                    let names: Set<String> = allergyNames(parts[j])
                    if names.isEmpty || parts[j].contains("過敏") { break }
                    near.formUnion(names)
                    j += 1
                }
            }
            hit.formUnion(near)
        }
    }
    return ALLERGENS.map { (a: Allergen) -> String in a.n }.filter { (n: String) -> Bool in hit.contains(n) }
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
enum VegEggs: String, CaseIterable, Sendable {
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
