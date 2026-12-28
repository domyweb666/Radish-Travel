// 貼上別處排好的行程：把 LINE、備忘錄、ChatGPT 給的一整段字拆成第幾天、哪個時段、哪一站，再加進這趟。
// 只在手機上看字，不連網、不送 AI。連結用 PlaceLink.swift 的 firstLink、readLink，也只看網址。
// 三條規矩：
// 1. 每個有字的行都要在結果裡找得到（pasteText）。看不懂的放 unsure，由使用者選「這是一站」或「不用」。
// 2. 只往這趟加，原本排的一站都不動。已經有的不重複加。
// 3. 天數比這趟多、日期對不上，在按下去之前講（PasteRead.notes、pasteOverLine）。
// 半頁先拿一份複本跑 pasteRun 給使用者看，按下去 applyPaste 再跑一次同一個函式，看到的就是會排成的樣子。
import Foundation

/* ---------- 型別 ---------- */

/// 從貼的字讀到的一站
struct PasteStop: Hashable, Sendable {
    /// 對得上資料包的是資料包的名字，其他照貼的字
    var name: String
    /// 第幾天。可能比這趟的天數多，也可能是出發前（0 或負的）
    var day: Int
    /// 寫了哪個時段。沒寫是 nil，排的時候照順序分
    var part: Part? = nil
    /// 寫的時刻，照原本的寫法，例如「10:00–11:30」
    var clock: String? = nil
    /// 資料包的代號
    var place: String? = nil
    var link: String? = nil
    var kr: String? = nil
    /// 連結給的位置，已經確認在這趟的城市附近
    var lat: Double? = nil
    var lng: Double? = nil
    /// 傳的人自己記的訂位時間，「18:30」。只有這個 app「用文字傳」出來的才有
    /// 從試算表貼的，訂位那一欄的時間也放這裡
    var bookAt: String? = nil
    /// 站名後面的說明。試算表是第三欄以後的
    var memo: String? = nil
    /// 從試算表的一列讀到的：每一格都有地方放，時間是使用者自己記的
    var sheet: Bool = false
    /// 貼的那一行原本寫什麼
    var raw: String
}

/// 貼的字拆開之後的一列。字都是原本那一行
enum PasteLine: Hashable, Sendable {
    /// 第幾天的標題
    case day(Int, String)
    /// 看懂了、不用變成一站的：只有時段、只有時刻、表格的欄名、接在上一站的連結
    case mark(String)
    case stop(PasteStop)
    /// 看不懂的，要使用者決定
    case unsure(String, day: Int, part: Part?)
}

struct PasteRead: Hashable, Sendable {
    var lines: [PasteLine]
    /// 日期對不上時要先講的話
    var notes: [String]
}

/// 要加進去的一站。line 是它在 PasteRead.lines 的位置
struct PastePick: Hashable, Sendable {
    var line: Int
    var stop: PasteStop
}

/// 那一站排到哪裡
enum PasteSpot: Hashable, Sendable {
    /// 排進第幾天的哪個時段
    case slot(day: Int, part: Part)
    /// 那一天不在這趟裡，或那天沒有能排的時段：放順路清單
    case pool
    /// 本來就有了，沒有再加。字是在哪裡
    case dup(String)
}

struct PasteDone: Hashable, Sendable {
    var line: Int
    var stop: PasteStop
    var spot: PasteSpot
    /// 要多講一句的：寫的那個時段不能排、那天休館
    var note: String?
}

let PASTE_LINES_MAX: Int = 200
let PASTE_CHARS_MAX: Int = 20_000
let PASTE_LONG_TEXT: String = "太長了，分兩次貼。"
/// 一站的名字最多幾個字，再長就當成看不懂
private let PASTE_NAME_MAX: Int = 30
/// 「店名：說明」冒號前面最多幾個字才當成店名
private let PASTE_HEAD_MAX: Int = 20

/* ---------- 正規表示式 ---------- */
// 一條一行。字元組裡的 [ ] & - 都要跳脫：ICU 會把沒跳脫的當成集合運算

/// 行首的項目符號、編號、勾選框、Markdown 標題
private let PASTE_LEAD: String = #"^(?:[\s>→]+|#{1,6}\s*|[\-*+•●○◦▪▫‣·・‧∙–—※★☆✦✧◆◇■□▲△▼▽►◎✓✗√]+\s*|\[[xX\s]?\]\s*|\d{1,2}[.)、）](?!\d)\s*|[(（]\d{1,2}[)）]\s*|[①-⑳]\s*)"#
/// 整個包在行首的括號：【上午】
private let PASTE_BRACKET: String = #"^[【〔《〈［\[]([^】〕》〉］\]]{1,30})[】〕》〉］\]]\s*"#
private let PASTE_MDLINK: String = #"\[([^\]]*)\]\((?i:https?)://[^\s]*?\)"#
private let PASTE_URL: String = #"(?i:https?)://[!-~\uAC00-\uD7A3]+"#
private let PASTE_DELIM: String = #"^[\s:：｜|\-–—・,，、~～）)]+"#
private let PASTE_TAIL_MARK: String = #"[\s:：，,、；;|｜\-–—]+$"#
private let PASTE_PAREN: String = #"\s*[（(][^（()）]*[）)]"#

/// 一個時刻。第 1 組是上午下午那種字，2 是幾點，3 是 am、pm，4 是「2 點」的幾點，5、6 是「2pm」
private let PASTE_TIME: String = #"(?:(上午|早上|中午|下午|傍晚|晚上|凌晨)\s*)?(?:([01]?\d|2[0-4]):[0-5]\d(?:\s*((?i:am|pm))(?![A-Za-z]))?|([01]?\d|2[0-4])\s*點(?:\s*(?:半|[0-5]?\d\s*分))?|(1[0-2]|0?[1-9])\s*((?i:am|pm))(?![A-Za-z]))"#
/// 跟上面一樣，不抓組，放在「到幾點」和行尾
private let PASTE_TIME_FLAT: String = #"(?:(?:上午|早上|中午|下午|傍晚|晚上|凌晨)\s*)?(?:(?:[01]?\d|2[0-4]):[0-5]\d(?:\s*(?i:am|pm)(?![A-Za-z]))?|(?:[01]?\d|2[0-4])\s*點(?:\s*(?:半|[0-5]?\d\s*分))?|(?:1[0-2]|0?[1-9])\s*(?i:am|pm)(?![A-Za-z]))"#
private let PASTE_UNTIL: String = #"\s*[\-–—~～〜至到]\s*"#
/// 開頭的時刻或一段時間。第 1 組是整段時刻，後面六組照 PASTE_TIME
private let PASTE_TIME_HEAD: String = pasteJoin([
    #"^[（(]?\s*("#, PASTE_TIME, "(?:", PASTE_UNTIL, "(?:", PASTE_TIME_FLAT, #"|\d{1,2}(?![\d:])))?)"#,
    #"(?!\d)\s*(?:左右|多)?\s*[）)]?"#,
])
/// 行尾的時刻：「景福宮 10:00」。第 1 組是前面的字，第 2 組是時刻
private let PASTE_TIME_TAIL: String = pasteJoin([
    #"^(.*?\S)\s*[（(@]?\s*("#, PASTE_TIME_FLAT, "(?:", PASTE_UNTIL, PASTE_TIME_FLAT, #")?)\s*[）)]?$"#,
])

private func pasteJoin(_ bits: [String]) -> String {
    return bits.joined()
}

private let PASTE_PART: String = #"^(上午|早上|中午|下午(?!茶)|傍晚|晚上)(?!的|市場)"#
private let PASTE_MEAL: String = #"^(早晨|清晨|正午|黃昏|夜晚|晚間|深夜|早餐|早午餐|午餐|午飯|下午茶|晚餐|晚飯|宵夜|消夜)(?=\s|[:：｜|\-–—・,，、（(/]|吃|在|去|到|$)"#
private let PASTE_PART_EN: String = #"^((?i:morning|noon|afternoon|evening|night|breakfast|brunch|lunch|dinner))(?=\s*[:：｜|\-–—]|\s*$|\s+(?i:at)\s)"#
/// 一行裡又換了時段：「中午吃土俗村，下午北村」從逗號切開
private let PASTE_TURN: String = #"[，,；;。]\s*(?=(?:上午|早上|中午|下午(?!茶)|傍晚|晚上|然後|接著|再去|最後去))"#

/// 接著上一句講的
private let PASTE_THEN: String = #"^(?:然後|接著|接下來|再去|再到)"#

private let PASTE_DAY_EN: String = #"^(?i:day\s*[.#]?\s*|d)0?(\d{1,2})(?![0-9A-Za-z:/])"#
private let PASTE_DAY_ZH: String = #"^第\s*(\d{1,2}|[一二三四五六七八九十]{1,3})\s*[天日]"#
private let PASTE_DAY_LAST: String = #"^最後\s*[一1]\s*[天日]"#
private let PASTE_DAY_RANGE: String = #"^\s*[\-–—~～至到]\s*(?:(?i:day|d)\s*\d|第|\d{1,2}(?![\d/.月:]))"#
private let PASTE_ISO: String = #"^(\d{4})-(\d{1,2})-(\d{1,2})(?!\d)"#
private let PASTE_DATE: String = #"^(?:(\d{4})\s*[/.年]\s*)?(\d{1,2})\s*(?:/|月)\s*(\d{1,2})\s*[日號]?(?![\d:/])"#
private let PASTE_DATE_EN: String = #"^(?i:(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?))\.?\s+(\d{1,2})(?![\d:])"#
private let PASTE_DATE_RANGE: String = #"^\s*[\-–—~～至到]\s*\d{1,2}(?![\d:])"#
/// 日期後面的星期幾：（五）、週五、(Fri)
private let PASTE_WEEK: String = #"^\s*(?:[（(\[]\s*(?:週|周|星期|禮拜)?\s*[一二三四五六日天]\s*[）)\]]|(?:週|周|星期|禮拜)\s*[一二三四五六日天]|[（(]?(?i:mon|tues?|wed(?:nes)?|thu(?:rs)?|fri|sat(?:ur)?|sun)(?i:day)?(?![A-Za-z])\.?[）)]?)"#
private let PASTE_DOW: String = #"^(?:週|周|星期|禮拜)([一二三四五六日天])(?=\s|[:：,，｜|（(]|$)"#
private let PASTE_HEAD_GAP: String = #"^[\s:：｜|\-–—・,，、.（(]+"#
private let PASTE_HEAD_TRIM: String = #"^[\s）)\]】:：｜|\-–—・,，、.~]+"#

/// 站名和說明中間的分隔。第 1 組有抓到的是逗號，前面那段不一定是店名
private let PASTE_NOTE: String = #"[:：](?!\d)|\s[\-–—|~]+\s|——|｜|([，,；;])"#
private let PASTE_AND: String = #"\s*(?:、|，|,|/|／|\+|＋|\&|＆|跟|和|與|及|；|;)\s*"#
private let PASTE_AND_SPACE: String = #"(?:\s|、|，|,|/|／|\+|＋|\&|＆|跟|和|與|及|；|;)+"#
private let PASTE_VERB: String = #"^(?:(?:先|再|然後|接著|之後|最後|接下來)\s*)*(?:我想去|我要去|我們去|想去|想逛|要去|前往|參觀|走訪|漫步|造訪|逛逛|逛|去|到|吃|在|(?i:at|visit|go to)\s+)?\s*"#
private let PASTE_VERB_OWN: String = #"^(?:先|再|然後|接著|之後|最後|接下來)*(?:前往|參觀|走訪|漫步|造訪|去(?!過|了)|吃(?=\S{3})|(?i:at|visit)\s+)\s*"#
private let PASTE_DOING: String = #"\s*(?:參觀|逛街|散步|拍照|野餐|半日遊|一日遊|看夜景|夜景|商圈|購物|一帶|周邊)$"#
/// 自己的店名裡不用留的括號：停多久、多少錢、要先訂
private let PASTE_ASIDE: String = #"\s*[（(][^（()）]*(?:分鐘|小時|韓元|韓幣|₩|\d\s*元|要先訂|AI 加的|不開)[^（()）]*[）)]"#
/// 傳的人記的訂位時間（ShareTrip.swift 的 shareBookMark）。第 1 組是幾點
private let PASTE_BOOKED: String = #"\s*[（(]\s*要先訂\s*・\s*訂的時間\s*(\d{1,2}:\d{2})\s*是傳的人自己記的\s*[）)]"#
/// 站名後面接這些，指的是它旁邊的別的地方
private let PASTE_NEAR: String = #"^\s*(?:站|旁|附近|對面|出口|\d+\s*號|周邊|樓下|樓上|裡|內|外|往|到|的|前|後|店)"#

/// LINE 匯出的一則：時間、誰、講什麼，中間是 Tab。第 1 組是誰。只在整份像 LINE 記錄時用（pasteIsChat）
private let PASTE_CHAT_ROW: String = #"^\s*(?:上午|下午)?\s*\d{1,2}:\d{2}\t([^\t]+)\t(?=\S)"#
/// LINE 匯出檔最上面那兩行
private let PASTE_CHAT_TOP: String = #"^\s*(?:\[LINE\]|儲存日期\s*[:：]|Saved on)"#
/// LINE 匯出檔的日期列：「2027/1/5（二）」自己一行
private let PASTE_CHAT_DAY: String = #"^\s*\d{4}[/.]\d{1,2}[/.]\d{1,2}\s*[（(]?\s*(?:週|周|星期)?[一二三四五六日]\s*[）)]?\s*$"#
/// 試算表最上面那行大標題
private let PASTE_SHEET_TITLE: String = #"(?i)天|行程|旅|自由行|計畫|計劃|trip|plan|itinerary|20\d\d"#
/// 一格裡的訂位時間：「18:30 訂位 1 人」「19:00 已付」。第 1 組是幾點
private let PASTE_CELL_BOOK: String = #"^(\d{1,2}:\d{2})\s*(?i:已?訂|已?預約|已付|付款|booked|reserved)"#
/// 「已訂 18:30」。後面接「到幾點」的是一段時間，不算
private let PASTE_CELL_BOOKED: String = #"^(?i:已?訂(?:位|好|票)?了?|已?預約|booked|reserved)[\s:：]*(\d{1,2}:\d{2})(?!\s*[\-–—~～至到])"#

/// 一看就不是地點的開頭
private let PASTE_LABEL: String = #"^(?i:交通|餐費|車資|開銷|費用|花費|預算|門票|票價|預估|總計|合計|小計|住宿|注意|提醒|小提醒|備註|備案|建議|推薦|必吃|必買|必逛|必拍|亮點|特色|停留|地址|電話|營業|開放|休館|穿搭|天氣|行程|時間|活動|地點|重點|理由|原因|貼心|溫馨|出發|抵達|事前|匯率|網路|簽證|人數|日期|天數|去程|回程|小抄|tips?(?![a-z])|notes?(?![a-z])|p\.?s(?![a-z])|d-\d|我|\d{1,4}\s*[/月]\s*\d)"#
/// 交通、住宿、行李、只講多久的
private let PASTE_MOVE: String = #"(?i)^(?:搭|坐|轉乘|步行|走路|地鐵|公車|巴士|計程車|出站|從)|號線|\d\s*分鐘|\d\s*小時|號出口|arex|機場|航班|班機|起飛|降落|登機|check.?in|check.?out|入住|退房|飯店|旅館|民宿|寄放|行李|返台|回台|回家|搭車|搭機|自理|自由活動|自由行|\d\s*天|[一二三四五六七八九十]天[一二三四五六七八九十]夜|休館|公休|站$"#
private let PASTE_MONEY: String = #"^(?i:[\s\d,.~～\-–+約共＝=()（）/]|₩|nt|\$|krw|twd|韓元|韓幣|韓圜|台幣|元|萬|千|每人|一人|人)+$"#
/// 在講話，不是地名
private let PASTE_TALK: String = #"[。！？!?；;…]|記得|可以|建議|希望|如果|我們|你們|大家|覺得|應該|不要|不用|需要|提前|預約|祝你|以下|規劃|看情況|視情況|或是|或者|還沒|再說|討論|要不要|(?:嗎|喔|哦|啦|呢|耶|欸|了|如何|(?<!酒)吧)$"#

/// 整段只有這些字，沒有說是哪裡
private let PASTE_VAGUE: Set<String> = [
    "逛街", "吃飯", "休息", "睡覺", "買東西", "拍照", "購物", "集合", "起床", "打包", "散步", "喝咖啡", "吃早餐", "吃午餐", "吃晚餐", "吃宵夜",
    "留白", "空的", "在路上", "待定", "未定", "ok", "todo", "tbd", "自由時間", "彈性時間", "繼續逛", "逛逛",
]
/// 表格的欄名
private let PASTE_COLUMN: Set<String> = [
    "時間", "時段", "行程", "地點", "景點", "備註", "活動", "交通", "天數", "日期", "說明", "安排", "內容", "花費", "費用", "預算", "停留時間",
    "建議", "上午", "下午", "晚上", "早上", "中午", "早餐", "午餐", "晚餐", "day", "date", "time", "place", "activity", "note", "notes",
    "morning", "afternoon", "evening", "night",
    "店名", "名稱", "日文", "中文", "英文", "韓文", "訂位", "預約", "地址", "電話", "連結", "網址", "營業時間", "星期",
]
/// 欄名裡寫的是時段的。一列裡只有這種，不算欄名那一列
private let PASTE_PART_COLUMN: Set<String> = [
    "上午", "早上", "中午", "下午", "晚上", "早餐", "午餐", "晚餐", "morning", "noon", "afternoon", "evening", "night",
]
/// 試算表訂位那一欄的欄名
private let PASTE_BOOK_COLUMN: Set<String> = ["訂位", "預約", "訂票", "預訂", "訂位時間", "預約時間", "booking", "reservation"]
/// 試算表寫說明的那一欄。這一欄不會是站名
private let PASTE_MEMO_COLUMN: Set<String> = ["備註", "說明", "note", "notes", "memo", "交通", "費用", "花費", "預算", "地址", "電話"]
/// 只寫這些的格子沒講是哪一家：右邊一格有名字就用右邊的
private let PASTE_GENERIC: Set<String> = [
    "早餐", "早午餐", "午餐", "午飯", "下午茶", "晚餐", "晚飯", "宵夜", "消夜", "甜點", "點心", "餐廳", "居酒屋", "酒吧", "咖啡", "咖啡廳",
    "咖啡店", "飯店", "旅館", "住宿", "逛街", "購物", "吃飯", "bar", "cafe", "café", "restaurant", "hotel", "breakfast", "brunch",
    "lunch", "dinner",
]

/* ---------- 認得哪些站 ---------- */

/// 大家常寫的叫法 → 資料包代號。資料包換了、代號不在了就對不到，會當成只記名字
let PASTE_ALIAS: [String: [String]] = [
    "p0": ["Gyeongbokgung", "Gyeongbokgung Palace"],
    "p1": ["國立現代美術館", "MMCA", "MMCA Seoul"],
    "p2": ["北村", "北村韓屋", "北村八景", "Bukchon", "Bukchon Hanok Village"],
    "p3": ["Tongin Market"],
    "p4a": ["土俗村", "土俗村蔘雞湯", "土俗村人蔘雞", "土俗村人蔘雞湯", "Tosokchon"],
    "p6": ["昌德宮", "昌德宮後苑", "昌德宮秘苑", "Changdeokgung", "Changdeokgung Palace"],
    "p7": ["益善洞", "益善洞韓屋村", "益善洞韓屋街", "Ikseon-dong"],
    "p8": ["仁寺洞", "仁寺洞文化街", "Insadong", "Insa-dong"],
    "p9": ["Gwangjang Market"],
    "p10": ["明洞", "明洞街", "明洞購物街", "明洞商圈", "Myeongdong", "Myeong-dong", "Myeongdong Shopping Street"],
    "p11": ["首爾塔", "南山塔", "南山首爾塔", "南山 N 首爾塔", "N Seoul Tower", "Namsan Tower"],
    "p12": ["Namdaemun Market"],
    "p17": ["弘大", "弘大街區", "Hongdae"],
    "p18": ["延南洞", "Yeonnam-dong"],
    "p19": ["Mangwon Market"],
    "p23": ["聖水", "Seongsu", "Seongsu-dong"],
    "p25": ["首爾林公園", "首爾森林", "Seoul Forest"],
    "p27": ["樂天世界樂園", "樂天世界冒險樂園", "Lotte World"],
    "p28": ["Seoul Sky", "樂天塔展望台", "樂天世界塔展望台"],
    "p29": ["石村湖", "石村湖公園", "Seokchon Lake"],
    "p31": ["COEX 星空圖書館", "Starfield Library"],
    "p36": ["Yeouido Hangang Park"],
    "p37": ["The Hyundai", "汝矣島現代百貨"],
    "p39": ["DDP", "東大門設計廣場", "東大門 DDP", "Dongdaemun Design Plaza"],
    "p40": ["清溪川", "Cheonggyecheon"],
    "p42": ["東大門一隻雞街"],
    "p44": ["中央博物館", "National Museum of Korea"],
    "p46": ["梨泰院", "Itaewon"],
    "p50": ["Everland"],
    "p51": ["Nami Island"],
]

/// 指一整區的站。「弘大 某某咖啡」是弘大的一家店，不能當成弘大
private let PASTE_WIDE: Set<String> = [
    "p2", "p7", "p8", "p10", "p17", "p18", "p21", "p23", "p24", "p32", "p40", "p41", "p46", "p48",
]

/// 比對用：只留字母、文字、數字，英文不分大小寫
private func pasteKey(_ text: String) -> String {
    return text.lowercased().filter { (c: Character) -> Bool in c.isLetter || c.isNumber }
}

/// 名字的比對字 → 地點。先放中文名，再放括號拿掉的、常見叫法、韓文名；先放的算
private let PASTE_KEYS: [String: Place] = pasteKeys()

private func pasteKeys() -> [String: Place] {
    var out: [String: Place] = [:]
    func put(_ text: String, _ p: Place) {
        let key: String = pasteKey(text)
        if key.count >= 2 && out[key] == nil { out[key] = p }
    }
    for p in PLACES { put(p.n, p) }
    for p in PLACES { put(pasteBare(p.n), p) }
    for p in PLACES {
        for text in PASTE_ALIAS[p.id] ?? [] { put(text, p) }
    }
    for p in PLACES { put(p.kr, p) }
    return out
}

private func pasteExact(_ text: String) -> Place? {
    return PASTE_KEYS[pasteKey(text)]
}

/// 這段字指的是不是資料包裡的那一站。只認整段對得上的，「明洞餃子」不會變成明洞。沒有資料的城市一律 nil
func pastePlace(_ text: String, city: CityInfo = SEOUL_CITY) -> Place? {
    if !cityHasPack(city.key) { return nil }
    for t in [text, pasteBare(text)] {
        let plain: String = pasteSwap(PASTE_VERB, t, "")
        for one in [t, plain, pasteSwap(PASTE_DOING, plain, "")] {
            if let hit = pasteExact(one) { return hit }
        }
    }
    // 中文、英文、韓文並排寫同一站：「景福宮 Gyeongbokgung Palace」
    for at in text.indices where text[at].isWhitespace {
        if let a = pasteExact(String(text[..<at])), let b = pasteExact(String(text[at...])), a.id == b.id {
            return a
        }
    }
    return nil
}

/// 「景福宮 穿韓服」：前面是一個景點，空白後面是要做什麼。指一整區的不這樣認
private func pasteSight(_ text: String, _ city: CityInfo) -> Place? {
    if !cityHasPack(city.key) { return nil }
    for at in text.indices where text[at].isWhitespace {
        guard let hit = pasteExact(pasteSwap(PASTE_VERB, String(text[..<at]), "")) else { continue }
        if PASTE_WIDE.contains(hit.id) || pasteHas(PASTE_NEAR, String(text[at...])) { return nil }
        return hit
    }
    return nil
}

/* ---------- 字的小工具 ---------- */

/// 第一個符合的地方：每一組在 text 裡的範圍，沒抓到的那一組是 nil
private func pasteFind(_ pattern: String, _ text: String) -> [Range<String.Index>?]? {
    guard let rx = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
    let full: NSRange = NSRange(text.startIndex..<text.endIndex, in: text)
    guard let m = rx.firstMatch(in: text, options: [], range: full) else { return nil }
    var out: [Range<String.Index>?] = []
    for i in 0..<m.numberOfRanges {
        let r: NSRange = m.range(at: i)
        out.append(r.location == NSNotFound ? nil : Range(r, in: text))
    }
    return out
}

private func pasteHas(_ pattern: String, _ text: String) -> Bool {
    return pasteFind(pattern, text) != nil
}

/// 從頭符合的那一段：每一組的字（第 0 個是整段），和它後面剩下的
private func pasteCut(_ pattern: String, _ text: String) -> (groups: [String?], rest: String)? {
    guard let found = pasteFind(pattern, text), let whole = found[0] else { return nil }
    let groups: [String?] = found.map { (r: Range<String.Index>?) -> String? in
        guard let r else { return nil }
        return String(text[r])
    }
    return (groups: groups, rest: String(text[whole.upperBound...]))
}

private func pasteSwap(_ pattern: String, _ text: String, _ with: String) -> String {
    guard let rx = try? NSRegularExpression(pattern: pattern, options: []) else { return text }
    let full: NSRange = NSRange(text.startIndex..<text.endIndex, in: text)
    return rx.stringByReplacingMatches(in: text, options: [], range: full, withTemplate: with)
}

/// 照 pattern 切開，空的那幾段不要，前後的空白拿掉
private func pasteSplit(_ pattern: String, _ text: String) -> [String] {
    var out: [String] = []
    var rest: String = text
    while let found = pasteFind(pattern, rest), let at = found[0], !at.isEmpty {
        out.append(String(rest[..<at.lowerBound]))
        rest = String(rest[at.upperBound...])
    }
    out.append(rest)
    return out.map { (x: String) -> String in pasteTidy(x) }.filter { (x: String) -> Bool in !x.isEmpty }
}

/// 前後和中間多的空白收成一個
private func pasteTidy(_ text: String) -> String {
    let bits: [String] = text.components(separatedBy: .whitespacesAndNewlines)
    return bits.filter { (x: String) -> Bool in !x.isEmpty }.joined(separator: " ")
}

private func pasteBare(_ text: String) -> String {
    return pasteTidy(pasteSwap(PASTE_PAREN, text, " "))
}

/// 有沒有字（文字、字母、數字）。只有分隔線、表情符號的行不算
private func pasteWords(_ text: String) -> Bool {
    return text.contains { (c: Character) -> Bool in c.isLetter || c.isNumber }
}

/// 全形數字換半形、箭頭統一成 →、表情符號拿掉、看不見的字拿掉
private func pasteFlat(_ text: String) -> String {
    var out: String.UnicodeScalarView = String.UnicodeScalarView()
    let space: Unicode.Scalar = " "
    let arrow: Unicode.Scalar = "→"
    let dot: Unicode.Scalar = "."
    for u in text.unicodeScalars {
        let v: UInt32 = u.value
        switch v {
        case 0xFF10...0xFF19:
            out.append(Unicode.Scalar(UInt8(v - 0xFF10 + 0x30)))
        case 0x27A1, 0x2B95, 0x21D2, 0x279C, 0x2794, 0x27F6:
            out.append(arrow)
        case 0x20E3:
            // 數字表情「1️⃣」當成「1.」
            out.append(dot)
            out.append(space)
        case 0x200B...0x200F, 0xFEFF, 0xFE0E, 0xFE0F:
            continue
        case 0x00A0, 0x3000, 0x0009, 0x2139:
            out.append(space)
        default:
            let p: Unicode.Scalar.Properties = u.properties
            // 0x238C 以前的是數字、# 這種平常的字
            if p.isEmojiPresentation || (p.isEmoji && v > 0x238C) {
                out.append(space)
            } else {
                out.append(u)
            }
        }
    }
    var s: String = String(out)
    s = pasteSwap(#"(?<=\d)：(?=\d)"#, s, ":")
    s = pasteSwap(#"-{1,2}>|=>"#, s, "→")
    return pasteSwap(#"(?<=\S)\s+[>＞]\s+"#, s, " → ")
}

/// 拿掉連結、Markdown、項目符號、表情符號，剩下要讀的字
private func pasteClean(_ raw: String) -> String {
    var s: String = pasteSwap(PASTE_MDLINK, pasteFlat(raw), "$1 ")
    s = pasteSwap(PASTE_URL, s, " ")
    s = pasteSwap(#"\*\*|__|~~|`"#, s, "")
    s = pasteSwap(#"[（(]\s*[）)]"#, s, " ")
    for _ in 0..<6 {
        guard let cut = pasteCut(PASTE_LEAD, s) else { break }
        s = cut.rest
    }
    s = pasteSwap(PASTE_BRACKET, s, "$1 ")
    return pasteTidy(s.replacingOccurrences(of: "*", with: ""))
}

/// 給人看的那一行：記號拿掉，連結留著
func pasteShow(_ raw: String) -> String {
    let text: String = pasteClean(raw)
    let link: String = firstLink(raw) ?? ""
    let both: String = [text, link].filter { (x: String) -> Bool in !x.isEmpty }.joined(separator: " ")
    return both.isEmpty ? pasteTidy(raw) : both
}

/// 這一列原本的字
func pasteText(_ line: PasteLine) -> String {
    switch line {
    case .day(_, let raw), .mark(let raw): return raw
    case .stop(let s): return s.raw
    case .unsure(let raw, _, _): return raw
    }
}

/// 這段字裡傳的人記的訂位時間。有兩個以上就分不出是哪一站的，不讀
private func pasteBooked(_ text: String) -> String? {
    guard let cut = pasteCut(PASTE_BOOKED, text), let at = cut.groups[1], !pasteHas(PASTE_BOOKED, cut.rest) else {
        return nil
    }
    return parseBookAt(at)
}

private func pasteIsStop(_ line: PasteLine) -> Bool {
    if case .stop = line { return true }
    return false
}

/* ---------- 時段、時刻 ---------- */

private func pasteWordPart(_ word: String) -> Part {
    switch word.lowercased() {
    case "上午", "早上", "早晨", "清晨", "早餐", "早午餐", "morning", "breakfast", "brunch":
        return .am
    case "中午", "下午", "正午", "午餐", "午飯", "下午茶", "noon", "afternoon", "lunch":
        return .pm
    default:
        return .eve
    }
}

/// 開頭的時刻或一段時間。said 是已經知道的時段（前面寫了「晚上」），用來分「7:00」是早上還是晚上
private func pasteTime(_ text: String, _ said: Part?) -> (clock: String, part: Part, rest: String)? {
    guard let cut = pasteCut(PASTE_TIME_HEAD, text), cut.groups.count == 8, let clock = cut.groups[1] else {
        return nil
    }
    let word: String? = cut.groups[2]
    let digits: String = cut.groups[3] ?? cut.groups[5] ?? cut.groups[6] ?? ""
    let half: String? = (cut.groups[4] ?? cut.groups[7])?.lowercased()
    guard let wrote = Int(digits) else { return nil }
    var hour: Int = wrote
    let near: Part? = word.map { (w: String) -> Part in w == "凌晨" ? Part.am : pasteWordPart(w) }
    if let half {
        if half == "pm" && hour < 12 { hour += 12 }
        if half == "am" && hour == 12 { hour = 0 }
    } else if word == nil && !digits.hasPrefix("0") && hour >= 1 && hour <= 5 {
        // 「2:00 弘大」多半是下午兩點
        hour += 12
    } else if (near ?? said) == Part.eve && hour >= 5 && hour < 12 {
        hour += 12
    } else if near == Part.pm && hour < 11 {
        hour += 12
    }
    var part: Part = hour < 5 ? Part.eve : partAt(hour)
    if let word, word != "凌晨" {
        part = pasteWordPart(word)
    } else if said == Part.eve && hour >= 16 {
        // 寫在「晚上」底下的 17:30 還是晚上
        part = .eve
    }
    var shown: String = pasteTidy(clock)
    // 「上午 10:30」留 10:30 就看得懂，「下午 2:00」要整個留著
    if let word, hour == wrote, shown.hasPrefix(word) { shown = pasteTidy(String(shown.dropFirst(word.count))) }
    return (clock: shown, part: part, rest: cut.rest)
}

/* ---------- 天的標題 ---------- */

private struct PasteHead {
    /// 第幾天
    var no: Int? = nil
    /// 最後一天
    var last: Bool = false
    /// YYYY-MM-DD
    var date: String? = nil
    /// 只寫星期幾，0 是星期日
    var dow: Int? = nil
    /// 標題後面還有的字
    var rest: String = ""
}

private func pasteNumber(_ text: String) -> Int? {
    if let n = Int(text) { return n }
    let digits: [Character: Int] = [
        "一": 1, "二": 2, "三": 3, "四": 4, "五": 5, "六": 6, "七": 7, "八": 8, "九": 9,
    ]
    let chars: [Character] = Array(text)
    guard let ten = chars.firstIndex(of: "十") else {
        return chars.count == 1 ? digits[chars[0]] : nil
    }
    let high: Int = ten == 0 ? 1 : (digits[chars[0]] ?? 1)
    let low: Int = ten + 1 < chars.count ? (digits[chars[ten + 1]] ?? 0) : 0
    return high * 10 + low
}

private func pasteISO(_ year: Int, _ month: Int, _ day: Int) -> String {
    let m: String = month < 10 ? "0\(month)" : "\(month)"
    let d: String = day < 10 ? "0\(day)" : "\(day)"
    return "\(year)-\(m)-\(d)"
}

/// 月、日配上離出發日最近的那一年。不是真的日期回 nil
private func pasteDate(_ year: String?, _ month: Int, _ day: Int, _ start: String) -> String? {
    if month < 1 || month > 12 || day < 1 || day > 31 { return nil }
    if let year, let y = Int(year) { return pasteISO(y, month, day) }
    guard let base = Int(start.prefix(4)) else { return nil }
    var best: String = pasteISO(base, month, day)
    for y in [base - 1, base + 1] {
        let one: String = pasteISO(y, month, day)
        if abs(diffDays(start, one)) < abs(diffDays(start, best)) { best = one }
    }
    return best
}

private let PASTE_MONTHS: [String] = [
    "jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec",
]

/// 開頭是一個日期。是「1/15–1/19」這種一段日期就不算
private func pasteDateAt(_ text: String, _ start: String) -> (date: String, rest: String)? {
    var date: String? = nil
    var rest: String = ""
    if let cut = pasteCut(PASTE_ISO, text) ?? pasteCut(PASTE_DATE, text) {
        if let m = Int(cut.groups[2] ?? ""), let d = Int(cut.groups[3] ?? "") {
            date = pasteDate(cut.groups[1], m, d, start)
        }
        rest = cut.rest
    } else if let cut = pasteCut(PASTE_DATE_EN, text), let d = Int(cut.groups[2] ?? "") {
        let name: String = String((cut.groups[1] ?? "").lowercased().prefix(3))
        if let m = PASTE_MONTHS.firstIndex(of: name) { date = pasteDate(nil, m + 1, d, start) }
        rest = cut.rest
    }
    guard let date else { return nil }
    if let week = pasteCut(PASTE_WEEK, rest) { rest = week.rest }
    if pasteHas(PASTE_DATE_RANGE, rest) { return nil }
    return (date: date, rest: rest)
}

/// 這一行是不是天的標題：「第 3 天」「第三天」「Day 3」「D3」「12/25（五）」「週五」「最後一天」，可以兩種一起寫
private func pasteHead(_ text: String, _ start: String) -> PasteHead? {
    var h: PasteHead = PasteHead()
    var rest: String = text
    var found: Bool = false
    for _ in 0..<2 {
        let t: String = pasteSwap(PASTE_HEAD_GAP, rest, "")
        if h.no == nil && !h.last {
            if let cut = pasteCut(PASTE_DAY_EN, t) ?? pasteCut(PASTE_DAY_ZH, t), let n = pasteNumber(cut.groups[1] ?? "") {
                if pasteHas(PASTE_DAY_RANGE, cut.rest) { return nil }
                h.no = n
                rest = cut.rest
                found = true
                continue
            }
            if let cut = pasteCut(PASTE_DAY_LAST, t) {
                h.last = true
                rest = cut.rest
                found = true
                continue
            }
        }
        if h.date == nil, let hit = pasteDateAt(t, start) {
            h.date = hit.date
            rest = hit.rest
            found = true
            continue
        }
        break
    }
    if !found {
        guard let cut = pasteCut(PASTE_DOW, text), let day = cut.groups[1] else { return nil }
        h.dow = day == "天" ? 0 : (Array("日一二三四五六").firstIndex(of: Character(day)) ?? 0)
        rest = cut.rest
    } else if let week = pasteCut(PASTE_WEEK, rest) {
        rest = week.rest
    }
    // 「第一天的飯店在明洞」是在講第一天，不是標題
    if pasteTidy(rest).hasPrefix("的") { return nil }
    rest = pasteTidy(pasteSwap(PASTE_HEAD_TRIM, rest, ""))
    if let inside = pasteCut(#"^[（(]([^（()）]*)[）)]$"#, rest), let text = inside.groups[1] { rest = text }
    h.rest = pasteWords(rest) ? rest : ""
    return h
}

/* ---------- 一行裡的站名 ---------- */

private struct PasteName {
    var name: String
    var place: String?
    /// 站名後面的說明
    var note: String? = nil
}

private func pasteKnown(_ p: Place) -> PasteName {
    return PasteName(name: p.n, place: p.id)
}

/// 這段字講的是哪幾站。空的就是看不懂。
/// timed 是這一行寫了幾點：逗號後面、「不要」「記得」那種話當成說明，不整行丟掉
private func pasteNames(_ text: String, _ city: CityInfo, timed: Bool) -> [PasteName] {
    let s: String = pasteTidy(pasteSwap(PASTE_TAIL_MARK, text, ""))
    if let p = pastePlace(s, city: city) { return [pasteKnown(p)] }
    // 「景福宮、北村、益善洞」每一個都認得才拆，不然「廣藏市場、綠豆煎餅」會多出一站
    for pattern in [PASTE_AND, PASTE_AND_SPACE] {
        let bits: [String] = pasteSplit(pattern, s)
        let hits: [Place] = bits.compactMap { (x: String) -> Place? in pastePlace(x, city: city) }
        if bits.count > 1 && hits.count == bits.count {
            var out: [PasteName] = []
            for p in hits where !out.contains(where: { (x: PasteName) -> Bool in x.place == p.id }) {
                out.append(pasteKnown(p))
            }
            return out
        }
    }
    var head: String = s
    var comma: Bool = false
    var note: String? = nil
    if let found = pasteFind(PASTE_NOTE, s), let at = found[0] {
        head = pasteTidy(String(s[..<at.lowerBound]))
        comma = found.count > 1 && found[1] != nil
        let tail: String = pasteTidy(String(s[at.upperBound...]))
        if pasteWords(tail) { note = tail }
    }
    if let p = pastePlace(head, city: city) ?? pasteSight(head, city) {
        var one: PasteName = pasteKnown(p)
        one.note = note
        return [one]
    }
    if (comma && !timed) || pasteHas(#"[:：]\s*$"#, text) || pasteHas(PASTE_MONEY, s) { return [] }
    if pasteHas(PASTE_LABEL, head) || pasteHas(PASTE_MOVE, pasteBare(head)) { return [] }
    if head != s && head.count > PASTE_HEAD_MAX { return [] }
    var name: String = pasteTidy(pasteSwap(PASTE_ASIDE, head, ""))
    if timed && pasteHas(PASTE_TALK, name) {
        // 「09:30 龜十 不要排太久」：從講話的那一段開始是說明
        let bits: [String] = name.components(separatedBy: " ")
        let talk: Int? = bits.firstIndex { (x: String) -> Bool in pasteHas(PASTE_TALK, x) }
        if let k = talk, k > 0 {
            name = bits[..<k].joined(separator: " ")
            let said: String = bits[k...].joined(separator: " ")
            note = [said, note ?? ""].filter { (x: String) -> Bool in !x.isEmpty }.joined(separator: "・")
        }
    }
    if pasteHas(PASTE_TALK, name) || PASTE_VAGUE.contains(pasteKey(name)) { return [] }
    let short: String = pasteTidy(pasteSwap(PASTE_VERB_OWN, name, ""))
    if pasteKey(short).count >= 2 { name = short }
    if pasteKey(name).count < 2 || name.count > PASTE_NAME_MAX || PASTE_VAGUE.contains(pasteKey(name)) { return [] }
    return [PasteName(name: name, place: nil, note: note)]
}

/* ---------- 一行 ---------- */

/// 讀到哪裡了：第幾天、哪個時段、上一行單獨寫的時刻
private struct PasteState {
    var day: Int
    var part: Part? = nil
    var clock: String? = nil
    var clockPart: Part? = nil
}

/// 一行（天的標題、項目符號都拿掉了）變成幾站。raw 是原本那一行
private func pasteBody(
    _ text: String, raw: String, ours: Bool, city: CityInfo, _ st: inout PasteState
) -> [PasteLine] {
    var out: [PasteLine] = []
    let segs: [String] = pasteSplit(PASTE_TURN, text)
    for seg in segs {
        let got: [PasteLine] = pasteSeg(seg, raw: raw, bit: segs.count > 1 ? seg : raw, ours: ours, city: city, &st)
        out.append(contentsOf: got)
    }
    if out.count > 1 && !out.contains(where: { (x: PasteLine) -> Bool in pasteIsStop(x) }) {
        // 拆開之後一站都沒有：整行問一次就好
        return [.unsure(raw, day: st.day, part: st.part)]
    }
    return out
}

/// 自己傳的文字版裡一個時段的站，用「、」隔開。後面的（要先訂）（AI 加的）拿掉，寫在名字後面的時刻分出來
private func pasteOwnStops(_ text: String, raw: String, day: Int, part: Part, clock: String?) -> [PasteLine] {
    var out: [PasteLine] = []
    var first: String? = clock
    for one in pasteSplit("、", text) {
        var name: String = pasteTidy(pasteSwap(PASTE_ASIDE, one, ""))
        var time: String? = first
        first = nil
        if time == nil, let cut = pasteCut(PASTE_TIME_TAIL, name),
            let head = cut.groups[1], let tail = cut.groups[2], pasteWords(head), let hit = pasteTime(tail, part)
        {
            time = hit.clock
            name = head
        }
        if !pasteWords(name) { continue }
        out.append(
            .stop(PasteStop(name: name, day: day, part: part, clock: time, bookAt: pasteBooked(one), raw: raw)))
    }
    return out
}

/// 一行裡的一段。bit 是看不懂的時候要給使用者看的字
private func pasteSeg(
    _ text: String, raw: String, bit: String, ours: Bool, city: CityInfo, _ st: inout PasteState
) -> [PasteLine] {
    var rest: String = text
    var said: Part? = nil
    var clock: String? = nil
    var clockPart: Part? = nil
    for _ in 0..<4 {
        rest = pasteSwap(PASTE_DELIM, rest, "")
        if clock == nil, let hit = pasteTime(rest, said ?? st.part) {
            clock = hit.clock
            clockPart = hit.part
            rest = hit.rest
            continue
        }
        if said == nil {
            let cut = pasteCut(PASTE_PART, rest) ?? pasteCut(PASTE_MEAL, rest) ?? pasteCut(PASTE_PART_EN, rest)
            if let cut, let word = cut.groups[1] {
                said = pasteWordPart(word)
                rest = cut.rest
                continue
            }
        }
        break
    }
    if !pasteWords(rest) {
        guard clock != nil || said != nil else { return [.unsure(bit, day: st.day, part: st.part)] }
        // 只有時段或時刻：下面幾行照這個排
        st.part = said ?? clockPart
        st.clock = clock
        st.clockPart = said ?? clockPart
        return [.mark(raw)]
    }
    if ours && ["在路上", "留白", "空的"].contains(rest) { return [.mark(raw)] }
    // 沒有資料的城市、自己傳的那一份：時段後面寫的就是站名，照收，「東京車站」才不會被當成搭車
    if ours, !cityHasPack(city.key), let when = said {
        let own: [PasteLine] = pasteOwnStops(rest, raw: raw, day: st.day, part: when, clock: clock)
        if !own.isEmpty {
            st.part = when
            st.clock = nil
            st.clockPart = nil
            return own
        }
    }
    // 「景福宮 10:00（要先訂）」：先拿掉後面的標記，時刻才認得出來；訂的時間在標記裡，先留一份
    let marked: String = rest
    if clock == nil, let cut = pasteCut(PASTE_TIME_TAIL, pasteTidy(pasteSwap(PASTE_ASIDE, rest, ""))),
        let head = cut.groups[1], let tail = cut.groups[2], pasteWords(head), let hit = pasteTime(tail, said ?? st.part)
    {
        clock = hit.clock
        clockPart = hit.part
        rest = head
    }
    let part: Part? = said ?? clockPart ?? st.clockPart ?? st.part
    let bits: [String] = pasteSplit(ours ? "→|、" : "→", rest)
    var out: [PasteLine] = []
    if bits.count > 1 {
        var inner: PasteState = PasteState(day: st.day, part: part, clock: clock ?? st.clock, clockPart: part)
        for one in bits {
            out.append(contentsOf: pasteSeg(one, raw: raw, bit: one, ours: false, city: city, &inner))
        }
        if !out.contains(where: { (x: PasteLine) -> Bool in pasteIsStop(x) }) {
            out = [.unsure(bit, day: st.day, part: part)]
        }
        if inner.part != nil { st.part = inner.part }
    } else {
        var time: String? = clock ?? st.clock
        let names: [PasteName] = pasteNames(rest, city, timed: time != nil)
        let booked: String? = names.count == 1 ? pasteBooked(marked) : nil
        for one in names {
            out.append(
                .stop(
                    PasteStop(
                        name: one.name, day: st.day, part: part, clock: time, place: one.place, bookAt: booked,
                        memo: one.note, raw: raw)))
            time = nil
        }
        if out.isEmpty { out = [.unsure(bit, day: st.day, part: part)] }
        // 「營業到 22:00」這種看不懂的，不拿來改後面幾行的時段
        if pasteIsStop(out[0]) || said != nil { st.part = part }
    }
    st.clock = nil
    st.clockPart = nil
    return out
}

/// 使用者說看不懂的那一行「這是一站」：名字就用那一行的字，太長的切短
func pasteForce(_ raw: String, day: Int, part: Part?, city: CityInfo = SEOUL_CITY) -> PasteStop {
    let url: String? = firstLink(raw)
    let read: LinkRead? = url.map { (x: String) -> LinkRead in readLink(x) }
    var name: String = pasteClean(raw)
    // 一行好幾站的分不出時間是哪一站的，就不讀
    let booked: String? = name.contains("、") ? nil : pasteBooked(name)
    if booked != nil { name = pasteTidy(pasteSwap(PASTE_BOOKED, name, "")) }
    var clock: String? = nil
    var at: Part? = part
    if let hit = pasteTime(name, part), pasteWords(hit.rest) {
        clock = hit.clock
        at = hit.part
        name = hit.rest
    }
    name = pasteTidy(pasteSwap(PASTE_DELIM, pasteSwap(PASTE_TAIL_MARK, name, ""), ""))
    if !pasteWords(name) { name = read.map { (x: LinkRead) -> String in linkTitle(x) } ?? "" }
    if name.isEmpty { name = url.flatMap { (x: String) -> String? in linkHost(x) } ?? pasteTidy(raw) }
    let hit: Place? = pastePlace(name, city: city)
    var memo: String? = nil
    if let hit {
        name = hit.n
    } else if name.count > PASTE_NAME_MAX {
        // 切短的，整句留在備註
        memo = name
        name = String(name.prefix(PASTE_NAME_MAX - 1)) + "…"
    }
    return PasteStop(
        name: name, day: day, part: at, clock: clock, place: hit?.id, link: read?.link, bookAt: booked, memo: memo,
        raw: raw)
}

/* ---------- 試算表：一格一格用 Tab 隔開 ---------- */

private func pasteCells(_ line: String) -> [String] {
    return line.components(separatedBy: "\t").map { (x: String) -> String in pasteClean(x) }
}

/// 欄名那一列：「時間、地點、日文、備註、訂位」
private func pasteIsHeader(_ cells: [String]) -> Bool {
    let keys: [String] = cells.filter { (x: String) -> Bool in pasteWords(x) }.map { (x: String) -> String in pasteKey(x) }
    let known: Int = keys.filter { (k: String) -> Bool in
        return PASTE_COLUMN.contains(k) && !PASTE_PART_COLUMN.contains(k)
    }.count
    return known >= 2 && known * 2 >= keys.count
}

/// 整格只寫了時段或哪一餐
private func pasteOnlyPart(_ cell: String) -> Part? {
    guard let cut = pasteCut(PASTE_PART, cell) ?? pasteCut(PASTE_MEAL, cell) ?? pasteCut(PASTE_PART_EN, cell) else {
        return nil
    }
    guard let word = cut.groups[1], !pasteWords(cut.rest) else { return nil }
    return pasteWordPart(word)
}

/// 時刻在第幾格。它前面只能是第幾天、日期、時段；沒有是 nil
private func pasteTimeCell(_ cells: [String], _ start: String) -> Int? {
    for (i, cell) in cells.enumerated() where pasteWords(cell) {
        if let hit = pasteTime(cell, nil), !pasteWords(hit.rest) { return i }
        if pasteOnlyPart(cell) != nil { continue }
        guard let h = pasteHead(cell, start), h.rest.isEmpty else { return nil }
    }
    return nil
}

/// 這一格寫的訂位時間。column 是訂位那一欄，只寫「12:30」也算。bare 是這一格除了時間沒有別的字
private func pasteCellBook(_ cell: String, column: Bool) -> (at: String, bare: Bool)? {
    var found: String? = nil
    if let cut = pasteCut(PASTE_CELL_BOOK, cell) ?? pasteCut(PASTE_CELL_BOOKED, cell) { found = cut.groups[1] }
    if found == nil && column, let cut = pasteCut(#"^(\d{1,2}:\d{2})(?!\d)"#, cell) { found = cut.groups[1] }
    guard let text = found, let at = parseBookAt(text) else { return nil }
    return (at: at, bare: !pasteWords(cell.replacingOccurrences(of: text, with: "")))
}

/// 整份是不是 LINE 匯出的聊天記錄。是的話每一則前面的時間是傳訊息的時間，不是行程的。
/// 看檔頭；沒有檔頭就看第二欄是不是同幾個人一直重複。試算表的第二欄是店名，幾乎不重複
private func pasteIsChat(_ lines: [String]) -> Bool {
    if lines.contains(where: { (x: String) -> Bool in pasteHas(PASTE_CHAT_TOP, x) }) { return true }
    var rows: Int = 0
    var places: Int = 0
    var names: Set<String> = []
    for line in lines where line.contains("\t") {
        if pasteIsHeader(pasteCells(line)) { return false }
        guard let cut = pasteCut(PASTE_CHAT_ROW, line), let who = cut.groups[1] else { continue }
        rows += 1
        // 「飯店」「午餐」不是人名，一個算一個，不算重複
        if pasteHas(PASTE_MOVE, who) || PASTE_GENERIC.contains(pasteKey(who)) {
            places += 1
        } else {
            names.insert(pasteTidy(who))
        }
    }
    if rows == 0 { return false }
    let kinds: Int = names.count + places
    if kinds * 2 <= rows { return true }
    let dated: Bool = lines.contains { (x: String) -> Bool in pasteHas(PASTE_CHAT_DAY, x) }
    return dated && places == 0 && (rows <= 2 || kinds * 3 <= rows * 2)
}

/// 整份是不是試算表：有欄名那一列，或有一列是「時刻、站名」一格一格的
private func pasteIsSheet(_ lines: [String], _ start: String) -> Bool {
    return lines.contains { (line: String) -> Bool in
        if !line.contains("\t") { return false }
        let cells: [String] = pasteCells(line)
        return pasteIsHeader(cells) || pasteTimeCell(cells, start) != nil
    }
}

/* ---------- 整段 ---------- */

private struct PasteReader {
    let start: String
    let days: Int
    /// 是這個 app「用文字傳」出來的：一個時段裡的站用「、」隔開
    let ours: Bool
    /// 日期對不上這趟時，整份往前或往後挪幾天
    let shift: Int
    /// 這趟在哪個城市。沒有資料的城市不認首爾的站
    let city: CityInfo
    /// 整份是 LINE 匯出的聊天記錄（pasteIsChat）
    let chat: Bool
    /// 整份是試算表（pasteIsSheet）
    let sheet: Bool
    var st: PasteState
    var out: [PasteLine] = []
    /// 出現過天的標題了
    var headed: Bool = false
    /// 標題寫的第幾天跟日期兜不起來時，要講的那句
    var clash: String? = nil
    /// 這一天的標題在 out 的哪裡、標題後面還有什麼字、標題那行的連結
    var top: Int? = nil
    var topRest: String = ""
    var topLink: String? = nil
    /// 這一天的標題是試算表的一列：後面那幾格是這天的主題，底下有站就不用問
    var topQuiet: Bool = false
    /// 試算表每一欄的欄名（pasteKey 過的）
    var heads: [String] = []
    /// 表格每一欄是哪個時段
    var columns: [Part?] = []

    /// 一行有字的
    mutating func take(_ line: String) {
        var raw: String = line.trimmingCharacters(in: .whitespacesAndNewlines)
        let whole: String = raw
        if ours && ownMemo(whole) { return }
        if chat {
            // 前面的時間和名字是傳訊息的，拿掉
            if let cut = pasteCut(PASTE_CHAT_ROW, raw) { raw = cut.rest }
        } else if sheet && line.contains("\t") && sheetRow(line, whole) {
            columns = []
            return
        }
        let flat: String = pasteTidy(pasteFlat(raw))
        if flat.hasPrefix("|") && flat.hasSuffix("|") && flat.count > 2 {
            row(flat, whole)
            return
        }
        columns = []
        let text: String = pasteClean(raw)
        let url: String? = firstLink(raw)
        if !pasteWords(text) {
            if let url { bareLink(url, whole) } else { out.append(.unsure(whole, day: st.day, part: st.part)) }
            return
        }
        if let h = pasteHead(text, start) {
            heading(h, whole, url)
            topQuiet = sheet && line.contains("\t")
            return
        }
        if sheet && out.isEmpty && url == nil && pasteHas(PASTE_SHEET_TITLE, text) && !nameHasClock(text) {
            // 試算表最上面那行大標題，不用問要不要當成一站
            out.append(.mark(whole))
            return
        }
        followHead(text)
        let before: Part? = st.part
        var got: [PasteLine] = pasteBody(text, raw: whole, ours: ours, city: city, &st)
        // 「# 首爾五天」這種大標題不是一站，除非認得、或寫了時間
        if got.count == 1, case .stop(let s) = got[0], s.place == nil, s.clock == nil, s.part == before,
            pasteHas(#"^\s*#{1,6}\s"#, raw)
        {
            got = [.unsure(whole, day: st.day, part: st.part)]
        }
        out.append(contentsOf: linked(got, url))
    }

    /// 自己傳的文字版裡的備註那一行（ShareTrip.swift 的 SHARE_MEMO_LEAD）：接給上面同名的那一站。找不到就問使用者
    private mutating func ownMemo(_ raw: String) -> Bool {
        guard raw.hasPrefix(SHARE_MEMO_LEAD) else { return false }
        let text: String = String(raw.dropFirst(SHARE_MEMO_LEAD.count))
        var done: Bool = false
        for i in out.indices.reversed() {
            if case .day = out[i] { break }
            guard case .stop(var s) = out[i], s.memo == nil, text.hasPrefix(s.name + "：") else { continue }
            s.memo = String(text.dropFirst(s.name.count + 1))
            out[i] = .stop(s)
            done = true
            break
        }
        out.append(done ? .mark(raw) : .unsure(raw, day: st.day, part: st.part))
        return true
    }

    /// 試算表的一列：「（第幾天）、時刻、站名、其他」。站名後面每一格都放進備註，訂位的時間另外記。
    /// 使用者自己排的表，有時刻就是一站，不挑字。不是這種列的回 false，照平常的一行讀
    private mutating func sheetRow(_ line: String, _ whole: String) -> Bool {
        let cells: [String] = pasteCells(line)
        if pasteIsHeader(cells) {
            heads = cells.map { (x: String) -> String in pasteKey(x) }
            out.append(.mark(whole))
            return true
        }
        let full: [Int] = cells.indices.filter { (i: Int) -> Bool in pasteWords(cells[i]) }
        guard let first = full.first, full.count > 1 else { return false }
        let at: Int? = pasteTimeCell(cells, start)
        if at == nil && pasteHead(cells[first], start) != nil { return false }
        var said: Part? = nil
        var left: [Int] = full
        var dayText: [String] = []
        if let at {
            for i in full where i < at {
                if let p = pasteOnlyPart(cells[i]) { said = p } else { dayText.append(cells[i]) }
            }
            left = full.filter { (i: Int) -> Bool in i > at }
        } else if let p = pasteOnlyPart(cells[first]) {
            said = p
            left = Array(full.dropFirst())
        }
        guard !left.isEmpty else { return false }
        if let h = pasteHead(dayText.joined(separator: " "), start) { heading(h, whole, nil) }
        var notes: [String] = []
        // 「午餐」「Bar」沒講是哪一家，右邊那格才是店名
        if left.count > 1 && PASTE_GENERIC.contains(pasteKey(cells[left[0]])) {
            let next: String = column(left[1])
            if !PASTE_MEMO_COLUMN.contains(next) && !PASTE_BOOK_COLUMN.contains(next) {
                notes.append(cells[left[0]])
                left.removeFirst()
            }
        }
        var name: String = cells[left[0]]
        if let cut = pasteCut(PASTE_MEAL, name), pasteWords(cut.rest) { name = pasteTidy(pasteSwap(PASTE_DELIM, cut.rest, "")) }
        var booked: String? = nil
        for i in left.dropFirst() {
            if booked == nil, let hit = pasteCellBook(cells[i], column: PASTE_BOOK_COLUMN.contains(column(i))) {
                booked = hit.at
                if hit.bare { continue }
            }
            notes.append(cells[i])
        }
        let known: Place? = pastePlace(name, city: city)
        if let known {
            name = known.n
        } else if name.count > PASTE_NAME_MAX {
            notes.insert(name, at: 0)
            name = String(name.prefix(PASTE_NAME_MAX - 1)) + "…"
        }
        let hit: (clock: String, part: Part, rest: String)? = at.flatMap {
            (i: Int) -> (clock: String, part: Part, rest: String)? in pasteTime(cells[i], said)
        }
        let part: Part? = said ?? hit?.part ?? st.part
        let made: PasteStop = PasteStop(
            name: name, day: st.day, part: part, clock: hit?.clock, place: known?.id, bookAt: booked,
            memo: notes.isEmpty ? nil : notes.joined(separator: "・"), sheet: true, raw: whole)
        out.append(contentsOf: linked([.stop(made)], firstLink(line)))
        st.part = part
        st.clock = nil
        st.clockPart = nil
        return true
    }

    /// 試算表第 i 欄的欄名。沒有欄名是空字串
    private func column(_ i: Int) -> String {
        return heads.indices.contains(i) ? heads[i] : ""
    }

    /// 「第二天早上聖水」下一行「然後首爾林」：講了是接著去的，跟標題那行最後的時段。
    /// 沒寫「然後」的看不出是哪個時段，留著不寫，排的時候照順序分
    private mutating func followHead(_ text: String) {
        guard st.part == nil, let at = top, out.count == at + 1, !topRest.isEmpty, pasteHas(PASTE_THEN, text) else {
            return
        }
        var side: PasteState = PasteState(day: st.day)
        let read: [PasteLine] = pasteBody(topRest, raw: topRest, ours: ours, city: city, &side)
        if let last = read.last, case .stop(let s) = last { st.part = s.part }
    }

    /// 連結記在這一行的第一站上
    private func linked(_ got: [PasteLine], _ url: String?) -> [PasteLine] {
        guard let url, let at = got.firstIndex(where: { (x: PasteLine) -> Bool in pasteIsStop(x) }) else { return got }
        guard case .stop(var s) = got[at] else { return got }
        let read: LinkRead = readLink(url)
        s.link = read.link
        if s.place == nil, let lat = read.lat, let lng = read.lng, linkInCity(city, lat, lng) {
            s.lat = lat
            s.lng = lng
        }
        var next: [PasteLine] = got
        next[at] = .stop(s)
        return next
    }

    /// 一行只有連結：上一行的站還沒有連結就接給它，不然看網址讀不讀得出名字
    private mutating func bareLink(_ url: String, _ raw: String) {
        let read: LinkRead = readLink(url)
        let title: String = linkTitle(read)
        let hit: Place? = pastePlace(title, city: city)
        if let last = out.last, case .stop(let s) = last, s.link == nil, hit == nil || hit?.id == s.place {
            let more: [PasteLine] = linked([last], url)
            out[out.count - 1] = more[0]
            out.append(.mark(raw))
            return
        }
        out.append(fromLink(read, title, raw))
    }

    private func fromLink(_ read: LinkRead, _ title: String, _ raw: String) -> PasteLine {
        let hit: Place? = pastePlace(title, city: city)
        var far: Bool = false
        var spot: (lat: Double, lng: Double)? = nil
        if let lat = read.lat, let lng = read.lng {
            if linkInCity(city, lat, lng) { spot = (lat: lat, lng: lng) } else { far = true }
        }
        if title.isEmpty || far || read.hint == .list {
            return .unsure(raw, day: st.day, part: st.part)
        }
        return .stop(
            PasteStop(
                name: hit?.n ?? String(title.prefix(PASTE_NAME_MAX)), day: st.day, part: st.part, place: hit?.id,
                link: read.link, kr: read.kr, lat: hit == nil ? spot?.lat : nil, lng: hit == nil ? spot?.lng : nil,
                raw: raw))
    }

    /// Naver、Kakao 分享的那幾行：開頭、店名、地址、連結。整塊當成一站
    mutating func shared(_ read: LinkRead, _ raw: String) {
        columns = []
        out.append(fromLink(read, linkTitle(read), raw))
    }

    /// 表格的一列
    private mutating func row(_ flat: String, _ raw: String) {
        let inside: String = String(flat.dropFirst().dropLast())
        let cells: [String] = inside.components(separatedBy: "|").map { (x: String) -> String in pasteClean(x) }
        let full: [String] = cells.filter { (x: String) -> Bool in pasteWords(x) }
        if full.allSatisfy({ (x: String) -> Bool in PASTE_COLUMN.contains(pasteKey(x)) }) {
            let parts: Set<String> = ["上午", "早上", "中午", "下午", "晚上", "早餐", "午餐", "晚餐", "morning", "afternoon", "evening", "night"]
            columns = cells.map { (x: String) -> Part? in
                return parts.contains(pasteKey(x)) ? pasteWordPart(pasteKey(x)) : nil
            }
            out.append(.mark(raw))
            return
        }
        let url: String? = firstLink(raw)
        let byColumn: Bool = columns.count == cells.count && columns.contains { (p: Part?) -> Bool in p != nil }
        if let first = cells.first, let h = pasteHead(first, start) {
            var bare: PasteHead = h
            // 一欄一個時段的表格每一格分開讀；其他的接成一行
            if byColumn {
                heading(bare, raw, nil)
            } else {
                let more: [String] = [h.rest] + cells.dropFirst()
                bare.rest = more.filter { (x: String) -> Bool in pasteWords(x) }.joined(separator: " ｜ ")
                heading(bare, raw, url)
                return
            }
        } else if !byColumn {
            // 「10:00｜景福宮｜穿韓服」：時刻後面接的才是站名，pasteSeg 會跳過中間的直線
            var text: String = full.joined(separator: " ｜ ")
            if full.count > 1, pasteHas("^" + PASTE_TIME_FLAT, full[0]) || PASTE_COLUMN.contains(pasteKey(full[0])) {
                text = full[0] + " " + full.dropFirst().joined(separator: " ｜ ")
            }
            let got: [PasteLine] = pasteBody(text, raw: raw, ours: false, city: city, &st)
            out.append(contentsOf: linked(got, url))
            return
        }
        for (i, cell) in cells.enumerated() where pasteWords(cell) {
            if i == 0 && pasteHead(cell, start) != nil { continue }
            var one: PasteState = PasteState(day: st.day, part: columns[i])
            out.append(contentsOf: pasteBody(cell, raw: cell, ours: false, city: city, &one))
        }
    }

    private mutating func heading(_ h: PasteHead, _ raw: String, _ url: String?) {
        var n: Int = st.day
        if let no = h.no {
            n = no
            if let date = h.date, clash == nil, diffDays(start, date) + 1 != no {
                clash = "這份寫第 \(no) 天是 \(fmtDay(date))，這趟第 1 天是 \(fmtDay(start))，日期對不上。先照第幾天放。"
            }
        } else if h.last {
            n = days
        } else if let date = h.date {
            n = diffDays(start, date) + 1 - shift
        } else if let dow = h.dow {
            // 往後找最近的那個星期幾；這趟沒有那一天就問使用者
            let from: Int = headed ? st.day : 1
            let hit: Int? = stride(from: max(1, from), through: days, by: 1).first { (d: Int) -> Bool in
                return dowOf(addDays(start, d - 1)) == dow
            }
            guard let hit else {
                out.append(.unsure(raw, day: st.day, part: st.part))
                return
            }
            n = hit
        }
        closeDay()
        let same: Bool = headed && n == st.day
        st = PasteState(day: n, part: same ? st.part : nil)
        headed = true
        top = out.count
        topRest = h.rest
        topLink = url
        out.append(.day(n, raw))
        // 「第一天 上午」：後面只有時段或時刻，下面幾行照這個排
        var side: PasteState = st
        let read: [PasteLine] = h.rest.isEmpty ? [] : pasteBody(h.rest, raw: h.rest, ours: ours, city: city, &side)
        if read.count == 1, case .mark = read[0] {
            st = side
            topRest = ""
        }
    }

    /// 一天讀完了，回頭看標題後面的字。「D2 景福宮 → 北村」底下沒有別的，就是那天的站；
    /// 底下已經一站一站寫了，標題多半是「古宮一日」這種，認得出來又還沒寫到的才加，其他問使用者
    mutating func closeDay() {
        defer {
            top = nil
            topRest = ""
            topLink = nil
        }
        guard let at = top, !topRest.isEmpty else { return }
        var had: Set<String> = []
        var any: Bool = false
        for line in out.dropFirst(at + 1) {
            guard case .stop(let s) = line else { continue }
            any = true
            if let id = s.place { had.insert(id) }
        }
        var side: PasteState = PasteState(day: st.day)
        let read: [PasteLine] = linked(pasteBody(topRest, raw: topRest, ours: ours, city: city, &side), topLink)
        if !any {
            out.insert(contentsOf: read, at: at + 1)
            return
        }
        var fresh: [PasteLine] = []
        for line in read {
            guard case .stop(let s) = line, s.place != nil || s.clock != nil || s.part != nil else {
                if !topQuiet { out.insert(.unsure(topRest, day: st.day, part: nil), at: at + 1) }
                return
            }
            if let id = s.place, had.contains(id) { continue }
            fresh.append(line)
        }
        out.insert(contentsOf: fresh, at: at + 1)
    }
}

/// 有字的行太多，或字太多
func pasteTooLong(_ text: String) -> Bool {
    if text.count > PASTE_CHARS_MAX { return true }
    let lines: [String] = text.components(separatedBy: .newlines)
    return lines.filter { (x: String) -> Bool in pasteWords(x) }.count > PASTE_LINES_MAX
}

/// 從 at 那一行開始是不是 Naver、Kakao 分享的一塊字。是的話回讀到的東西，和這一塊有幾行
private func pasteSharedAt(_ lines: [String], _ at: Int) -> (read: LinkRead, count: Int)? {
    guard pasteHas(#"^\s*\[[^\]]*(?i:네이버|카카오|지도|naver|kakao)[^\]]*\]"#, lines[at]) else { return nil }
    var block: [String] = []
    for i in at..<min(lines.count, at + 6) {
        block.append(lines[i])
        if firstLink(lines[i]) == nil { continue }
        guard let read = readShared(block.joined(separator: "\n")), !linkTitle(read).isEmpty else { return nil }
        return (read: read, count: block.count)
    }
    return nil
}

/// 把貼的一整段字拆開。start、days 是這趟的出發日和天數；from 是沒寫第幾天的要從哪一天開始放
func readPaste(
    _ text: String, start: String, days: Int, from: Int = 1, city: CityInfo = SEOUL_CITY
) -> PasteRead {
    let lines: [String] = text.components(separatedBy: .newlines).filter { (x: String) -> Bool in pasteWords(x) }
    // 只寫日期、沒寫第幾天的標題。一個都不在這趟裡，就照順序放：最前面那個當第 1 天
    let dates: [String] = lines.compactMap { (x: String) -> String? in
        guard let h = pasteHead(pasteClean(x), start), h.no == nil, !h.last else { return nil }
        return h.date
    }
    let inside: Bool = dates.contains { (x: String) -> Bool in
        let n: Int = diffDays(start, x) + 1
        return n >= 1 && n <= days
    }
    let first: String? = inside ? nil : dates.min()
    // 自己傳的第一行：「東京 3 天　4/12（一）到 4/14（三）」，哪個城市都認，天數後面是全形空白（ShareTrip.swift）
    let ours: Bool = pasteHas(#"^\s*(?:首爾 \d+ 天\s|\S.{0,59} \d+ 天　)"#, lines.first ?? "")
    let chat: Bool = pasteIsChat(lines)
    var reader: PasteReader = PasteReader(
        start: start, days: days, ours: ours, shift: first.map { (x: String) -> Int in diffDays(start, x) } ?? 0,
        city: city, chat: chat, sheet: !chat && pasteIsSheet(lines, start), st: PasteState(day: from))
    var i: Int = 0
    if ours && !cityHasPack(city.key) {
        // 那一行是標題，不用問要不要當成一站
        reader.out.append(.mark(lines[0].trimmingCharacters(in: .whitespacesAndNewlines)))
        i = 1
    }
    while i < lines.count {
        if let block = pasteSharedAt(lines, i) {
            reader.shared(block.read, lines[i..<(i + block.count)].joined(separator: "\n"))
            i += block.count
            continue
        }
        reader.take(lines[i])
        i += 1
    }
    reader.closeDay()
    var notes: [String] = []
    let end: String = addDays(start, days - 1)
    if let first {
        notes.append(
            "這份的日期從 \(fmtDay(first)) 開始，這趟是 \(fmtDay(start)) 到 \(fmtDay(end))，日期對不上。先照順序放，\(fmtDay(first)) 當第 1 天。")
    }
    if let clash = reader.clash { notes.append(clash) }
    return PasteRead(lines: reader.out, notes: notes)
}

/* ---------- 使用者選完、排進去 ---------- */

/// 還沒決定的那幾行（在 lines 的位置）。picks：true 要、false 不要
func pasteOpen(_ lines: [PasteLine], _ picks: [Int: Bool]) -> [Int] {
    return lines.indices.filter { (i: Int) -> Bool in
        guard case .unsure = lines[i] else { return false }
        return picks[i] == nil
    }
}

/// 要加進去的站，照貼的順序。讀懂的預設要，看不懂的選了「這是一站」才要
func pasteChosen(
    _ lines: [PasteLine], _ picks: [Int: Bool], city: CityInfo = SEOUL_CITY
) -> [PastePick] {
    var out: [PastePick] = []
    for (i, line) in lines.enumerated() {
        switch line {
        case .day, .mark:
            continue
        case .stop(let s):
            if picks[i] != false { out.append(PastePick(line: i, stop: s)) }
        case .unsure(let raw, let day, let part):
            if picks[i] == true {
                out.append(PastePick(line: i, stop: pasteForce(raw, day: day, part: part, city: city)))
            }
        }
    }
    return out
}

/// 名字後面接時刻。順路清單只記一行字，用這個時間才不會不見；排進某一天的，時刻另外記在 Stop.clock
func pasteTitle(_ s: PasteStop) -> String {
    guard let clock = s.clock else { return s.name }
    return "\(s.name) \(clock)"
}

/// 拿名字去查地圖時，把接在後面的時刻拿掉：「景福宮 10:00–11:30」查「景福宮」
func pasteLookupName(_ name: String) -> String {
    guard let cut = pasteCut(PASTE_TIME_TAIL, name), let head = cut.groups[1], pasteWords(head) else { return name }
    return head
}

/// 站名裡有沒有寫時刻：「晴空塔 10:00」「10:00 晴空塔」「拉麵 下午 2 點」。
/// 只有數字的（109 百貨）、數字直接接字的（3 點水、滿 100 點）不算
func nameHasClock(_ name: String) -> Bool {
    let text: String = pasteTidy(pasteFlat(name))
    if let cut = pasteCut(PASTE_TIME_TAIL, text), let head = cut.groups[1], let tail = cut.groups[2],
        pasteWords(head), head.last?.isNumber != true, pasteTime(tail, nil) != nil
    {
        return true
    }
    // 「10:00-11」這種後半沒寫幾分的，上面那條認不出來
    for at in text.indices where text[at].isWhitespace {
        let tail: String = pasteTidy(String(text[at...]))
        if let hit = pasteTime(tail, nil), !pasteWords(hit.rest) { return true }
    }
    guard let hit = pasteTime(text, nil), pasteWords(hit.rest) else { return false }
    let lead: String = String(text.dropLast(hit.rest.count))
    return lead.contains(":") || lead.last?.isWhitespace == true
}

/// 原本那一行跟排進去的名字不一樣時，原本寫什麼。一樣就是 nil
func pasteSaid(_ s: PasteStop) -> String? {
    let shown: String = pasteShow(s.raw)
    // 試算表的每一格都放好了，不用再列一次
    if s.sheet { return nil }
    let clock: String = s.clock ?? ""
    let memo: String = s.memo ?? ""
    let same: [String] = [s.name, s.name + clock, clock + s.name, s.name + memo, clock + s.name + memo]
    let key: String = pasteKey(shown)
    return same.contains { (x: String) -> Bool in pasteKey(x) == key } ? nil : shown
}

/// 天數比這趟多、或有出發前的日期，按下去之前要講的那句。都在這趟裡就是 nil
func pasteOverLine(_ lines: [PasteLine], _ days: Int) -> String? {
    var all: Set<Int> = []
    for line in lines {
        switch line {
        case .day(let n, _): all.insert(n)
        case .stop(let s): all.insert(s.day)
        case .unsure(_, let n, _): all.insert(n)
        case .mark: continue
        }
    }
    var out: [String] = []
    let over: [Int] = all.filter { (n: Int) -> Bool in n > days }.sorted()
    if let most = over.last {
        let list: String = over.map { (n: Int) -> String in "\(n)" }.joined(separator: "、")
        // 一天接一天多出來的才講「這份有幾天」；中間跳一個日期的多半是打錯
        let run: Bool = over.count == most - days
        let lead: String = run ? "這份有 \(most) 天，這趟只有 \(days) 天。" : "這趟只有 \(days) 天。"
        out.append("\(lead)第 \(list) 天的先放順路有空再去。")
    }
    if all.contains(where: { (n: Int) -> Bool in n < 1 }) {
        out.append("有幾站的日期在這趟出發之前，先放順路有空再去。")
    }
    if out.isEmpty { return nil }
    return out.joined(separator: "")
}

private func pastePartIndex(_ p: Part) -> Int {
    return PARTS.firstIndex(of: p) ?? 0
}

/// 沒寫時段的站照貼的順序分到那天能排的時段：前後有寫時段的，就排在它們中間
private func pasteParts(_ t: Trip, _ picks: [PastePick], _ now: TripNow?) -> [Part?] {
    var out: [Part?] = picks.map { (x: PastePick) -> Part? in x.stop.part }
    let days: Set<Int> = Set<Int>(picks.map { (x: PastePick) -> Int in x.stop.day })
    for day in days {
        let at: [Int] = picks.indices.filter { (i: Int) -> Bool in picks[i].stop.day == day }
        let open: [Part] = PARTS.filter { (p: Part) -> Bool in ownPartBlock(t, day, p, now) == nil }
        if open.isEmpty { continue }
        var k: Int = 0
        while k < at.count {
            if out[at[k]] != nil {
                k += 1
                continue
            }
            var end: Int = k
            while end < at.count && out[at[end]] == nil { end += 1 }
            let before: Part? = k > 0 ? out[at[k - 1]] : nil
            let after: Part? = end < at.count ? out[at[end]] : nil
            let low: Int = before.map { (p: Part) -> Int in pastePartIndex(p) } ?? 0
            let high: Int = after.map { (p: Part) -> Int in pastePartIndex(p) } ?? 2
            var room: [Part] = open.filter { (p: Part) -> Bool in
                let i: Int = pastePartIndex(p)
                return i >= low && i <= high
            }
            if room.isEmpty { room = open }
            let n: Int = end - k
            if n == 1 {
                out[at[k]] = pasteEmptiest(t, day, room)
            } else {
                for j in 0..<n { out[at[k + j]] = room[j * room.count / n] }
            }
            k = end
        }
    }
    return out
}

/// 這幾個時段裡站最少的，先看白天
private func pasteEmptiest(_ t: Trip, _ day: Int, _ room: [Part]) -> Part? {
    let light: [Part] = room.filter { (p: Part) -> Bool in p != .eve }
    var best: Part? = nil
    var least: Int = Int.max
    for p in light.isEmpty ? room : light {
        guard let si = slotAt(t, day, p) else { continue }
        let n: Int = t.slots[si].items.count
        if n < least {
            best = p
            least = n
        }
    }
    return best
}

/// 這趟已經有同一站：資料包的看代號，自己打的看名字。old 是貼之前就有的站。
/// 自己打的名字在貼的字裡出現兩天（每天都去的那家早餐），兩天都加
private func pasteTwin(_ t: Trip, _ s: PasteStop, _ old: Set<String>) -> Found? {
    if let id = s.place { return findItem(t, id) }
    let keys: Set<String> = [pasteKey(s.name), pasteKey(pasteTitle(s))]
    return allItems(t).first { (x: Found) -> Bool in
        return keys.contains(pasteKey(x.it.n)) && (old.contains(x.it.id) || x.s.day == s.day)
    }
}

/// 一站一站加進這趟，回每一站排到哪。原本排的都不動。
/// 那一天不在這趟裡、整天都在路上或已經過了的，名字放進順路清單，不塞到別天
func pasteRun(_ d: inout AppState, _ picks: [PastePick], _ now: TripNow? = nil) -> [PasteDone] {
    guard var trip = d.trip else { return [] }
    var seeds: [Seed] = d.seeds
    let old: Set<String> = usedIds(trip)
    let parts: [Part?] = pasteParts(trip, picks, now)
    var out: [PasteDone] = []
    var later: [String] = []
    for (i, pick) in picks.enumerated() {
        let s: PasteStop = pick.stop
        if let x = pasteTwin(trip, s, old) {
            let place: String = "第 \(x.s.day) 天\(PART[need: x.s.part])"
            out.append(PasteDone(line: pick.line, stop: s, spot: .dup(place), note: nil))
            continue
        }
        let fits: Bool = s.day >= 1 && s.day <= trip.days
        guard fits, let part = ownDefaultPart(trip, s.day, now, want: parts[i]) else {
            let title: String = pasteTitle(s)
            if poolHas(trip, title) || later.contains(title) {
                out.append(PasteDone(line: pick.line, stop: s, spot: .dup("順路有空再去"), note: nil))
            } else {
                later.append(title)
                let note: String? = fits ? "第 \(s.day) 天沒有能排的時段" : nil
                out.append(PasteDone(line: pick.line, stop: s, spot: .pool, note: note))
            }
            continue
        }
        pasteAdd(&trip, &seeds, s, part, now)
        out.append(
            PasteDone(
                line: pick.line, stop: s, spot: .slot(day: s.day, part: part), note: pasteWarn(trip, s, part, now)))
    }
    d.trip = trip
    d.seeds = seeds
    for name in later { addToPool(&d, name) }
    return out
}

private func pasteAdd(
    _ trip: inout Trip, _ seeds: inout [Seed], _ s: PasteStop, _ part: Part, _ now: TripNow?
) {
    let had: Set<String> = usedIds(trip)
    let known: Place? = s.place.flatMap { (id: String) -> Place? in placeOf(id, trip) }
    if let known {
        _ = addKnown(&trip, &seeds, known, s.day, now, part: part, link: s.link)
    } else if let lat = s.lat, let lng = s.lng {
        _ = addLinked(
            &trip, &seeds, s.name, kr: s.kr ?? "", lat: lat, lng: lng, s.day, now, part: part, link: s.link)
    } else {
        _ = addOwn(&trip, &seeds, s.name, s.day, now, part: part, link: s.link)
    }
    // 改排到別的時段，寫的時刻就不對了，原文留在備註
    let moved: Bool = s.clock != nil && s.part != nil && s.part != part
    let was: String = moved ? "原本寫 \(s.clock ?? "")" : ""
    let memo: String = [was, s.memo ?? ""].filter { (x: String) -> Bool in !x.isEmpty }.joined(separator: "・")
    // 三個函式都不回新站的代號，用「剛剛還沒有的那一站」找。時刻、備註各記各的，韓文地址補上
    for x in allItems(trip) where !had.contains(x.it.id) {
        trip.slots[x.si].items[x.ii].n = s.name
        trip.slots[x.si].items[x.ii].clock = moved ? nil : s.clock
        trip.slots[x.si].items[x.ii].memo = memo.isEmpty ? nil : memo
        if x.it.kr.isEmpty, let kr = s.kr { trip.slots[x.si].items[x.ii].kr = kr }
        // 記的時間留著，但不替使用者標訂好了：標了才會顯示（bookedAt）。
        // 有訂位時間的就是要先訂的，沒標過的標上，行李箱才看得到
        if let at = s.bookAt {
            trip.slots[x.si].items[x.ii].bookAt = at
            if !needsBook(trip.slots[x.si].items[x.ii]) { markNeed(&trip.slots[x.si].items[x.ii], true) }
        }
    }
}

/// 排進去了，但要多講一句的
private func pasteWarn(_ t: Trip, _ s: PasteStop, _ part: Part, _ now: TripNow?) -> String? {
    if let want = s.part, want != part, let why = ownPartBlock(t, s.day, want, now) {
        let word: String = why == "在路上" ? "你在路上" : "已經過了"
        return "\(PART[need: want])\(word)，改排\(PART[need: part])"
    }
    guard let id = s.place, let x = findItem(t, id) else { return nil }
    if let why = closedOnTripDay(t.start, s.day, id, closedByFacts) {
        return "那天它\(closedWord(x.it.c))（\(why)）"
    }
    if let why = closedAtTripPart(t.start, s.day, part, id, partClosedByFacts) {
        return "那時候它不開（\(why)）"
    }
    return nil
}

/// 傳的人記的訂位時間會怎樣，排進去之前先講。沒有記就是 nil
func pasteBookLine(_ x: PasteDone) -> String? {
    guard let at = x.stop.bookAt else { return nil }
    if x.stop.sheet {
        switch x.spot {
        case .slot: return "訂位 \(at)，標成要先訂。訂好了到行李箱打勾"
        case .pool: return "訂位時間 \(at) 不會留，這份清單只記名字"
        case .dup: return "訂位時間 \(at) 不會放進去，這站照你原本的"
        }
    }
    switch x.spot {
    case .slot: return "傳的人自己記的時間 \(at)，你標訂好了才會顯示"
    case .pool: return "傳的人自己記的時間 \(at) 不會留，這份清單只記名字"
    case .dup: return "傳的人自己記的時間 \(at) 不會放進去，這站照你原本的"
    }
}

/// 有沒有真的會加進去的（排進某一天或放進順路清單）
func pasteAdds(_ done: [PasteDone]) -> Bool {
    return done.contains { (x: PasteDone) -> Bool in
        if case .dup = x.spot { return false }
        return true
    }
}

/// 排進這趟，回提示條那一句。沒有這趟回 nil。包在一次 act 裡，復原一次整包退掉
func applyPaste(_ d: inout AppState, _ picks: [PastePick], _ now: TripNow? = nil) -> String? {
    if d.trip == nil { return nil }
    var slots: Int = 0
    var pool: Int = 0
    var dups: Int = 0
    for x in pasteRun(&d, picks, now) {
        switch x.spot {
        case .slot: slots += 1
        case .pool: pool += 1
        case .dup: dups += 1
        }
    }
    var bits: [String] = []
    if slots > 0 { bits.append("加了 \(slots) 站") }
    if pool > 0 { bits.append("\(pool) 站放進順路有空再去") }
    if bits.isEmpty { return "這幾站這趟都有了，沒有再加一次。" }
    if dups > 0 { bits.append("\(dups) 站本來就有，沒有重複加") }
    return bits.joined(separator: "，") + "。"
}
