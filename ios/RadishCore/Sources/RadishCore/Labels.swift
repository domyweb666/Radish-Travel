// 給人看的選項文字。「我」和「開一趟」共用，改一個地方兩邊都會變。
// 照 mobile/src/domain/labels.ts 搬。
import Foundation

/// TS 的 { name, note }
struct LabelText: Hashable, Sendable {
    let name: String
    let note: String
}

/// TS 的 { name, note, example }
struct PaceLabel: Hashable, Sendable {
    let name: String
    let note: String
    let example: String
}

/// 一天能走多少。會改「走路還是搭車」的界線，要少走的半天只排一站
let WALK_TEXT: [Walk: LabelText] = [
    .less: LabelText(name: "少走一點", note: "站和站之間超過 500 公尺就搭車，半天只排一站，優先排輕鬆的"),
    .normal: LabelText(name: "普通", note: "1 公里內用走的"),
    .lots: LabelText(name: "很能走", note: "2 公里內都用走的"),
]
let WALKS: [Walk] = [.less, .normal, .lots]

/// 身體上要避開的
let BODY_TEXT: [BodyLimit: String] = [
    .stairs: "不爬長階梯和陡坡",
    .heat: "怕熱",
    .cold: "怕冷",
    .wheelchair: "坐輪椅",
    .pregnant: "有人懷孕",
]
let BODY_NOTE: [BodyLimit: String] = [
    .stairs: "首爾標了坡多或階梯多的站不排，只標了幾個最明顯的。其他城市沒有標階梯，AI 會避，去之前自己確認。",
    .heat: "會告訴 AI。手機自己排首爾的時候，6 到 9 月少排整段在戶外的站，只看月份，不是天氣預報。",
    .cold: "會告訴 AI。手機自己排首爾的時候，12 到 2 月少排整段在戶外的站，只看月份，不是天氣預報。",
    .wheelchair: "會請 AI 避開階梯、長坡，找有電梯的車站，換車多留時間。入口有沒有階梯 app 沒查過，去之前先問店家。",
    .pregnant: "只算這一趟。會請 AI 不排生食、酒、刺激的活動，少坐顛簸的車，多留休息。",
]
/// 平常的我列的。懷孕只跟著一趟走，在旅行牌和這趟的設定裡點
let BODIES: [BodyLimit] = [.stairs, .wheelchair, .heat, .cold]

/// 送給 AI 的講法。輪椅、懷孕要講清楚是什麼意思
func bodyAsk(_ k: BodyLimit) -> String {
    switch k {
    case .wheelchair:
        return "坐輪椅（避開階梯、長坡、沒有電梯的樓層；搭車找有電梯的站，哪個出口有電梯不確定就寫要先問；換車多留時間）"
    case .pregnant:
        return "這趟有人懷孕（不排生食、酒、刺激的活動，少顛簸；怕熱，多留休息的時間）"
    case .stairs, .heat, .cold:
        return BODY_TEXT[need: k]
    }
}

/// 這趟臨時調整。note 寫的是這趟實際會改成什麼
let TWEAK_TEXT: [Tweak: LabelText] = [
    .elder: LabelText(name: "帶長輩", note: "少走路，不排坡多階梯多的站，不會排到最滿"),
    .easy: LabelText(name: "想輕鬆一點", note: "一天排得比平常鬆一級"),
    .save: LabelText(name: "想省一點", note: "晚餐不排精緻餐廳、少排名店；花費改用便宜住宿、一天吃喝 NT$ 1,000 來估"),
    .treat: LabelText(name: "有要慶祝的事", note: "會跟 AI 說這趟有要慶祝的事，哪一天、怎麼排由它挑。要指定日期，寫在「這趟特別想要的」"),
    .pregnant: LabelText(name: "有人懷孕", note: "會請 AI 不排生食、酒、刺激的活動，少坐顛簸的車，多留休息"),
]
let TWEAKS: [Tweak] = [.elder, .easy, .save, .treat, .pregnant]
/// 後端認得的那幾個。沒列的送過去整包會被退回，它的意思寫在 habit 裡（bodyAsk）
let SERVER_TWEAKS: Set<Tweak> = [.elder, .easy, .save, .treat]

/// 節奏。不用「大站／小站」這種要先學才懂的詞，直接講一天會排多少
let PACE_TEXT: [Pace: PaceLabel] = [
    .slow: PaceLabel(name: "輕鬆", note: "一天只排一個主要景點，下午空著", example: "上午景福宮，下午回去休息，晚上吃飯"),
    .mid: PaceLabel(name: "剛好", note: "一天兩個主要景點，每三天有一天排得很鬆", example: "上午景福宮，下午逛仁寺洞，晚上吃飯"),
    .fast: PaceLabel(name: "排滿", note: "一天兩個主要景點，空檔再加小地方", example: "上午景福宮加北村，下午仁寺洞加益善洞，晚上吃飯再逛市場"),
]
let PACES: [Pace] = [.slow, .mid, .fast]

/// 更細的興趣。現在的首爾資料沒有分到這麼細，所以只先記著，接上 AI 後才會照這個排
let INTEREST_TAGS: [String] = [
    "傳統市場", "韓服體驗", "汗蒸幕", "韓劇場景", "美妝保養", "文具雜貨", "選物店", "看夜景",
    "爬山健行", "看展覽", "看表演", "拍照景點", "帶小孩", "帶長輩", "下雨也能去",
]
