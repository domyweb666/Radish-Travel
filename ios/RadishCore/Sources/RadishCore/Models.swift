// 資料型別。照 mobile/src/domain/types.ts 一對一搬過來，欄位名字不改（n、kr、a、s、c…），
// 這樣規則搬過來時可以逐行對照。
// 這個資料夾只准 import Foundation：規則引擎要能在 Linux 上跑測試。
import Foundation

enum Part: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case am, pm, eve
}

enum Cat: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case eat, shop, fun, sight, art, nature, cafe, night, kpop
}

enum FoodKind: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case street, local, famous, fine
}

enum IconKey: String, Codable, CaseIterable, Sendable {
    case eat, shop, fun, sight, art, nature, cafe, night, kpop
    case market, spa, boat, view, pin
}

enum AreaKey: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case A, B, C, D, E, F, G, H, I, K, J
}

enum BaseKey: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case C, D, G, I
}

enum Purpose: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case rest, eat, fun, see
}

/// L 大站、S 小站（TS 的 Size）
enum StopSize: String, Codable, CaseIterable, Sendable {
    case L, S
}

enum StopStatus: String, Codable, Sendable {
    case kept, pulled
}

/// 這趟臨時調整。只改這一趟，不動「我」裡存好的偏好
enum Tweak: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case elder, easy, save, treat
    // 2026-12-29 加的：這趟有人懷孕。只跟這一趟，不進平常的我
    case pregnant
}

enum Pace: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case slow, mid, fast
}

enum Walk: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case less, normal, lots
}

/// 身體上要避開的（TS 的 Body；在 SwiftUI 裡 Body 這個名字有別的意思，所以改名）
enum BodyLimit: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case stairs, heat, cold
    // 2026-12-29 加的。懷孕只會從這趟的調整來（tripSettings），平常的我沒有這一格
    case wheelchair, pregnant
}

/// 住宿偏好：估住宿花費，也送給 AI 讓它推薦旅館。lux（五星級飯店）是 QC-0013 #105 加的，
/// 加在最後面，舊檔的 cheap、mid、nice 照舊讀得回來
enum StayKind: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case cheap, mid, nice, lux
}

/// 排隊願意度。TS 是 'no' | 'some' | 'any'，some 和 any 在 Swift 是保留字，所以換名字、存的字不變
enum QueueKind: String, Codable, CaseIterable, Sendable {
    case no
    case few = "some"
    case all = "any"
}

enum Wake: String, Codable, CaseIterable, Sendable {
    case early, normal, late
}

enum Move: String, Codable, CaseIterable, Sendable {
    case transit, taxi, walk
}

enum LearnKind: String, Codable, Sendable {
    case place, cat, food
}

enum ChatRole: String, Codable, Sendable {
    case me, ai, sys
}

struct Place: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var n: String  // 中文名
    var kr: String  // 當地文字名
    var a: AreaKey
    var s: StopSize
    var c: Cat
    var lat: Double
    var lng: Double
    var b: Bool?  // 要先訂
    var fee: Double?  // 粗估 NT$
    var tip: String?  // 須知
    var l: Bool?  // 輕鬆
    var up: Bool?  // 坡多或階梯多。粗略標的，沒核對
    var f: FoodKind?
    var ic: IconKey?
    var star: Int?  // 第一次來的外國遊客多想去：3 幾乎都會去、2 值得排、1 在地人才會去。估的，見 Stars.swift
}

struct Stop: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var n: String
    var kr: String
    var a: AreaKey?  // 自己加的、AI 加的沒有區域（TS 是空字串）
    var s: StopSize
    var c: Cat
    var lat: Double?
    var lng: Double?
    var b: Bool?
    var fee: Double?
    var tip: String?
    var l: Bool?
    var up: Bool?
    var f: FoodKind?
    var ic: IconKey?
    var status: StopStatus = .kept
    var swaps: Int = 0
    var why: String = ""  // 為什麼排這一站
    var say: String?  // 那一句
    var photos: [String]?  // 自己加的照片，只記檔名。去沒去過都能加（QC-0013 起）
    var mine: Bool?  // 自己加的
    var ai: Bool?  // AI 加的
    // 以下 2026-12-23 加的，舊檔沒有
    var lock: Bool?  // 鎖住：重排、AI 都不動它
    var link: String?  // 使用者貼的連結
    var seen: Bool?  // AI 提的，Apple 地圖查得到位置。true 只有 app 能寫（Chat.swift 的 AI_SEEN_KEY）
    var back: Bool?  // 進過下次再來。那裡的站只有使用者自己排得回來，所以排回來就算他挑的（Seed 放進去時記，dayHeld 看）
    // 2026-12-24 加的，舊檔沒有
    var bookAt: String?  // 訂好的站自己記的時間，「18:30」。使用者自己打的，只拿來顯示，不拿去排順序（Book.swift 的 bookedAt）
    // 2026-12-25 加的（排整趟，WholePlanCheck.swift），舊檔沒有
    var go: String?  // AI 排整趟時寫的「從上一站怎麼來」，估的。前一站換了就清掉，不留過期的
    var aiTip: String?  // AI 排整趟時對資料包地點寫的那句須知，沒核對過。資料包自己的須知還是在 tip
    var goFrom: String?  // go 是從哪一站過來寫的：前一站的代號，那天第一站是 WHOLE_GO_HOME。之後前一站換了，go 就不顯示（WholeGo.swift）
    // 2026-12-29 加的（客群模擬的卡點），舊檔沒有
    var clock: String?  // 使用者自己寫的幾點到，「17:00」。貼行程讀到的放這裡，不黏在站名後面。移到別的時段就清掉。只拿來顯示，不拿去排順序
    var memo: String?  // 使用者自己寫的備註。去過之後那一句是 say，跟這個分開
    var mustBook: Bool?  // true 是使用者自己標要先訂，資料包沒說要訂的站也算（Book.swift 的 needsBook）。沒標是 nil
    var phone: String?  // Apple 地圖上這個地方的電話，拿得到才有。照地圖給的存，不改寫
    var web: String?  // Apple 地圖上這個地方的官網，拿得到才有
}

/// 換住的地方：從第 from 天晚上起住這裡。第一間照舊放在 Trip 的 stayName、staySpot、base，這裡只放第二間以後的
struct TripStay: Codable, Hashable, Sendable {
    var from: Int  // 第幾天晚上起，至少 2
    var name: String?
    var spot: StaySpot?
}

/// 這一段沒空（開會、跟人有約）：AI 不排，手機的規則也不排
struct TripBusy: Codable, Hashable, Sendable {
    var day: Int
    var part: Part
}

/// 這趟住的地方，查到位置的。沒查到位置的只有 stayName
struct StaySpot: Codable, Hashable, Sendable {
    var name: String
    var kr: String  // 韓文地址，沒有就空字串
    var lat: Double
    var lng: Double
    var link: String?  // 從哪個連結貼來的
}

struct Slot: Codable, Hashable, Sendable {
    var day: Int
    var part: Part
    var off: Bool?  // 在路上，不能排
    var rest: Bool = false  // 留白
    var items: [Stop] = []
    // 2026-12-29 加的，舊檔沒有
    var restSaid: Bool?  // 這個留白是誰說的：true 是使用者說要留白；false 是剛好空著（站移走、拿掉、沒空取消、手機沒排到），重排可以補。舊檔是 nil，分不出來，當成他說的

    /// 使用者要留白的（舊檔分不出來的也算）。重排、送給 AI 的都看這個；畫面上照舊看 rest
    var restKept: Bool {
        return rest && restSaid != false
    }

    /// 沒有站了，剛好空著。他說過要留白的照舊留著
    mutating func leftEmpty() {
        if rest && restSaid == true { return }
        rest = true
        restSaid = false
    }

    /// 放了站進來：白天就不是留白了；晚上照舊記著（吃完飯那段），但不算他要留白
    mutating func gotStop() {
        if part != .eve { rest = false }
        restSaid = rest ? false : nil
    }

    /// 打開、空出來，沒有留白
    mutating func clearRest() {
        rest = false
        restSaid = nil
    }
}

struct TripDraft: Codable, Hashable, Sendable {
    var tweaks: [Tweak]?
    var city: String?  // 城市代號。沒寫是首爾。要換城市用 setCity（City.swift），不要自己設
    var base: BaseKey?  // 這趟住哪一帶。沒填就用「我」裡的
    var stayName: String?  // 住宿的名字，使用者自己打的，沒查證
    var name: String?  // 使用者取的名字。沒取就叫「城市幾天」
    var cover: String?  // 封面照片，只記檔名
    var start: String  // YYYY-MM-DD
    var days: Int
    var arrive: Part
    var leave: Part
    var people: Int
    var kind: TripKind?  // 這趟跟誰去。沒選是 nil
    var staySpot: StaySpot?  // 住的地方查到的位置，每天的頭尾從這裡算（hotelPt）。沒查到是 nil，照 base 那一帶算
    var cityInfo: CityInfo?  // 沒有整理好資料的城市：名字、座標跟著行程存。首爾是 nil，舊檔沒有
    // 2026-12-25 加的（排整趟），舊檔沒有。意思跟 Trip 的同名欄位一樣
    var who: [TripWho]?
    var kidAge: String?
    var wish: String?
    // 2026-12-29 加的，舊檔沒有。意思跟 Trip 的同名欄位一樣
    var stays: [TripStay]?
    var early: Bool?
    var drive: Bool?
    var busy: [TripBusy]?
    var hired: Bool?
    var depart: TripDepart?
    // 2026-12-30 加的，舊檔沒有。意思跟 Trip 的同名欄位一樣
    var departWay: DepartWay?
}

/// 一筆花費記的是哪一種錢。存檔裡不另外存這一欄：有 twd 的是台幣，其他都是韓元（舊檔也都是韓元）
enum SpendCur: String, Codable, CaseIterable, Sendable {
    case krw, twd
}

/// 使用者自己記的一筆花費。韓元那一筆金額在 krw；台幣那一筆金額在 twd、krw 是 0，
/// 只加 krw 的舊算法不會把台幣當成韓元加
struct Spend: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var krw: Double
    var note: String?  // 花在哪，使用者自己打的
    var day: Int?  // 旅途中記的才有：第幾天
    var stopId: String?  // 在一站頁記的才有：那一站的代號。舊檔沒有
    var stopName: String?  // 在一站頁記的才有：記的時候那一站叫什麼。站被換掉、拿掉之後還看得出是在哪裡花的
    var twd: Double?  // 台幣那一筆的金額。韓元那一筆是 nil，舊檔沒有
}

/// TS 的 Trip extends TripDraft：這裡把 TripDraft 的欄位攤平寫在前面
struct Trip: Codable, Hashable, Sendable {
    var tweaks: [Tweak]?
    var city: String?
    var base: BaseKey?
    var stayName: String?
    var name: String?
    var cover: String?
    var start: String
    var days: Int
    var arrive: Part
    var leave: Part
    var people: Int
    var slots: [Slot] = []
    var flight: Double = 0
    var spend: [Spend]?  // 實際花的，一筆一筆記
    var rate: Double?  // 1000 韓元換多少台幣。使用者自己填的，app 不抓匯率
    var planBy: PlanBy?  // 這一版是誰排的。nil 當成 app 內建的排法（舊檔、現在的開一趟都是）
    var planAt: String?  // AI 排好的那一天，YYYY-MM-DD。內建的排法不寫
    var planMark: String?  // 剛排好那張卡第一次出現時，這一版的樣子（planMarkOf）。之後對不上就是改過了
    var aiUsed: Int?  // 這趟問了 AI 幾句（AI 有回的才算，見 Chat.swift 的 aiLeft）。只多不少，跟 AppState.aiLog 對
    var id: String?  // 這趟的代號，重排、放一邊、復原都不變，用來認是不是同一趟。syncAIUsed 補上，舊檔沒有
    var planTweaks: [Tweak]?  // 排這一版的時候用的調整。跟 tweaks 不一樣，就是排好之後才說的、還沒照它排。舊檔沒有
    var wish: String?  // 開一趟時寫的「這趟特別想要的」，重排、復原都留著，最多 TRIP_WISH_MAX 個字。沒寫就沒有，舊檔也沒有
    var wishChanges: [String]?  // 這一版裡照那句改了哪些。復原、重排之後就沒有了（重排不帶）
    var wishOff: WishOff?  // 那句還沒送，使用者自己拿掉了，或改過字才講。沒有這回事是 nil，舊檔也沒有
    var pool: [String]?  // 這趟的順路清單：自己加的、不排時間，有空再去。重排、放一邊都留著。空的是 nil，舊檔沒有
    var errands: [Errand]?  // 代購清單：別人託這趟幫買的東西。重排、放一邊都留著。空的是 nil，舊檔沒有
    var kind: TripKind?  // 這趟跟誰去，照哪一套平常的我排的。2026-12-10 加的，舊檔沒有（當成個人遊）
    var kindUnsaid: Bool?  // true 是開一趟時沒選跟誰去，kind 是照現在那一套補的，不能講成使用者選的。選過的、舊檔是 nil
    var nextTime: NextTime?  // 走完問的「下次要記得什麼」答了哪一個（NextTime.swift）。沒答是 nil，舊檔也沒有
    var staySpot: StaySpot?  // 住的地方查到的位置，重排要帶著（draftOf）。沒查到是 nil，舊檔也沒有
    var cityInfo: CityInfo?  // 沒有整理好資料的城市（City.swift）。首爾是 nil，舊檔沒有
    // 2026-12-24 加的，舊檔沒有
    var unpicked: [String]?  // 開一趟選牌時沒留的地點代號：這趟先不排，重排、換一版也不排回來。沒選牌是 nil
    // 2026-12-25 加的（排整趟），舊檔沒有
    var who: [TripWho]?  // 這趟跟誰去，可以好幾個（TripKind.swift 的 TRIP_WHO）。沒選是 nil。跟 kind（照哪一套平常的我排）是兩回事
    var kidAge: String?  // 選了帶小孩才有：小孩幾歲，使用者自己打的短短一句（KID_AGE_MAX）
    var planNotes: WholeNotes?  // AI 排整趟那一版的註記：要先知道的事、排不進去的、手機調過什麼。手機規則重排就沒有了
    // 2026-12-26 加的，舊檔沒有
    var wants: [String]?  // 開這一趟時「下次再來」裡要先排的那幾筆（Seed.id，wantedSeeds 挑的）。排整趟時才送給 AI；沒有是 nil
    // 2026-12-29 加的（客群模擬的卡點），舊檔沒有
    var stays: [TripStay]?  // 中途換住的地方，照 from 由小到大。沒換是 nil。哪一天算哪一間看 Stays.swift
    var early: Bool?  // true 是第一天一早就到：arrive 是 am，而且上午也能排。其他是 nil
    var drive: Bool?  // true 是全程坐車走路上：自己開車，或包車有司機（那時 hired 也是 true）。路程估開車、地圖開開車路線看這個。沒選是 nil
    var busy: [TripBusy]?  // 哪幾段沒空，不排站。沒有是 nil
    var ownChecks: [CheckItem]?  // 使用者自己加的要辦的事和行李（LocalFacts.swift 的 addOwnCheck），接在檢查表後面。沒有是 nil
    var hired: Bool?  // true 是包車有司機，這時 drive 一定也是 true。不用自己開、不用駕照的地方看這個。其他是 nil
    var depart: TripDepart?  // 最後一天幾點的飛機或車、從哪裡走（TripDepart.swift）。沒填是 nil。排得了哪幾段看 leaveNow，不直接看 leave
    // 2026-12-30 加的（客群模擬第三輪），舊檔沒有
    var departWay: DepartWay?  // 去機場或車站路上多久，查到存著（TripDepart.swift）。沒查過是 nil；要用看 departWayNow，改過從哪裡走或住處的不算
}

/// 代購清單的一列：誰託的、買什麼、幾個、買了沒。不算進花費（定稿不做記帳）
struct Errand: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var who: String  // 誰託的，使用者自己打的
    var what: String  // 買什麼
    var qty: Int  // 幾個，至少 1
    var note: String?  // 備註：預算、顏色、尺寸、在哪買，使用者自己打的。沒寫是 nil
    var done: Bool  // 買到了
}

/// 從行程學到的一條：以後不排某一站、某一類、某一種吃的。source 寫明是哪一次學到的
struct Learned: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var kind: LearnKind
    var key: String  // 地點代號、Cat 或 FoodKind 的字
    var n: String  // 給人看的名字
    var source: String
}

struct Settings: Codable, Hashable, Sendable {
    var stay: StayKind = .mid
    var base: BaseKey = .C
    var food: [FoodKind: Int] = [:]  // 0 不要、1 偶爾、2 常常、3 主力
    var allergy: [String] = []  // 過敏，不能出錯。記的是 ALLERGENS 的中文名
    var avoid: [String] = []  // 絕對不吃
    var meh: [String] = []  // 不愛，但可以
    var walk: Walk = .normal  // 一天能走多少
    var body: [BodyLimit] = []  // 身體上要避開的
    var learned: [Learned] = []  // 在行程上說「以後都不排」學到的
    var queue: QueueKind = .few
    var mealMax: Double = 0  // 0 是不限
    var budget: Double = 0  // 一天吃喝
    var play: [Cat: Int] = [:]  // 只會是 1 或 2
    var purposes: [Purpose] = []  // 旅行回來希望怎樣，可以好幾個，空的是都可以
    var tags: [String] = []  // 更細的興趣，先記著，接上 AI 才會用
    var wish: String = ""  // 其他想做的，使用者自己打的
    var pace: Pace = .mid
    var wake: Wake = .normal
    var move: Move = .transit
    var tuned: Bool = false  // 使用者自己回答過偏好了嗎
    var told: [String]? = nil  // 哪幾項是他自己答過的（TravelCard.swift 的 ToldKey）。2026-12-26 加的，舊檔是 nil：分不出來，照 toldOf 的保守做法
    /// 使用者幫這一套的旅行牌取的名字（TravelCard.swift 的 cleanCardName）。沒取是 nil，舊檔也沒有。
    /// 只給人認，不是偏好：不算答過、不會讓行程重排、不送給 AI
    var cardName: String? = nil
    /// 吃素的人吃不吃蛋奶（給店員看的卡上選的）。沒選是 nil，舊檔也沒有。跟絕對不吃的一樣四種共用
    var vegEggs: VegEggs? = nil
}

/// 這趟跟誰去，開一趟時選的，可以選好幾個（.vibe/排整趟規格.md 第 3 節）。只送給 AI 排整趟，不決定照哪一套平常的我
enum TripWho: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case me, partner, friends, kids, elders
}

/// 這趟跟誰去。每一種各存一套平常的我（AppState.kind、kindSettings），開一趟時選，排的時候照那一套。
/// 2026-12-10 多米：「平常的我應該要設成類別，可以選個人遊、親子遊、情侶、多人朋友一起玩」
enum TripKind: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case solo, family, couple, friends
}

extension Settings {
    /// 讀舊檔：少了哪一欄就用 defaultSettings() 的值補，不會因為多了新欄位就整包讀不回來
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        var out = defaultSettings()
        out.stay = try box.decodeIfPresent(StayKind.self, forKey: .stay) ?? out.stay
        out.base = try box.decodeIfPresent(BaseKey.self, forKey: .base) ?? out.base
        out.food = try box.decodeIfPresent([FoodKind: Int].self, forKey: .food) ?? out.food
        out.allergy = try box.decodeIfPresent([String].self, forKey: .allergy) ?? out.allergy
        out.avoid = try box.decodeIfPresent([String].self, forKey: .avoid) ?? out.avoid
        out.meh = try box.decodeIfPresent([String].self, forKey: .meh) ?? out.meh
        out.walk = try box.decodeIfPresent(Walk.self, forKey: .walk) ?? out.walk
        out.body = try box.decodeIfPresent([BodyLimit].self, forKey: .body) ?? out.body
        out.learned = try box.decodeIfPresent([Learned].self, forKey: .learned) ?? out.learned
        out.queue = try box.decodeIfPresent(QueueKind.self, forKey: .queue) ?? out.queue
        out.mealMax = try box.decodeIfPresent(Double.self, forKey: .mealMax) ?? out.mealMax
        out.budget = try box.decodeIfPresent(Double.self, forKey: .budget) ?? out.budget
        out.play = try box.decodeIfPresent([Cat: Int].self, forKey: .play) ?? out.play
        out.purposes = try box.decodeIfPresent([Purpose].self, forKey: .purposes) ?? out.purposes
        out.tags = try box.decodeIfPresent([String].self, forKey: .tags) ?? out.tags
        out.wish = try box.decodeIfPresent(String.self, forKey: .wish) ?? out.wish
        out.pace = try box.decodeIfPresent(Pace.self, forKey: .pace) ?? out.pace
        out.wake = try box.decodeIfPresent(Wake.self, forKey: .wake) ?? out.wake
        out.move = try box.decodeIfPresent(Move.self, forKey: .move) ?? out.move
        out.tuned = try box.decodeIfPresent(Bool.self, forKey: .tuned) ?? out.tuned
        // 讀不懂就當成沒記過，不要讓整包讀不回來
        let told: [String]? = try? box.decodeIfPresent([String].self, forKey: .told)
        out.told = told
        let name: String? = try? box.decodeIfPresent(String.self, forKey: .cardName)
        out.cardName = cleanCardName(name ?? "")
        let eggs: VegEggs? = try? box.decodeIfPresent(VegEggs.self, forKey: .vegEggs)
        out.vegEggs = eggs
        self = out
    }
}

struct SeedFrom: Codable, Hashable, Sendable {
    var day: Int
    var part: Part
}

/// 下次再來：拿掉的站、自己想到還沒排的
struct Seed: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var n: String
    var a: String
    var why: String
    var stop: Stop?
    var from: SeedFrom?
    var city: String?  // 哪個城市的那趟收進來的（CityInfo.key）。舊檔沒有

    init(
        id: String, n: String, a: String, why: String, stop: Stop? = nil, from: SeedFrom? = nil, city: String? = nil
    ) {
        self.id = id
        self.n = n
        self.a = a
        self.why = why
        self.stop = stop
        self.from = from
        self.city = city
        // 之後排回這趟，重排才認得出是使用者自己挑的
        self.stop?.back = true
    }
}

extension Seed {
    /// 讀檔也走上面那個 init：舊檔裡的站沒有 back，讀進來就補上
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try box.decode(String.self, forKey: .id),
            n: try box.decode(String.self, forKey: .n),
            a: try box.decode(String.self, forKey: .a),
            why: try box.decode(String.self, forKey: .why),
            stop: try box.decodeIfPresent(Stop.self, forKey: .stop),
            from: try box.decodeIfPresent(SeedFrom.self, forKey: .from),
            city: try box.decodeIfPresent(String.self, forKey: .city)
        )
    }
}

struct BasketItem: Codable, Hashable, Sendable {
    var id: String?  // 還在行程裡的那一站的代號。收起來之後就只是紀錄
    var n: String
    var s: StopSize
    var c: Cat
    var ic: IconKey?
    var say: String?
    var kr: String?
    var lat: Double?
    var lng: Double?
    var day: Int?  // 第幾天去的
    var photos: [String]?
    // 2026-12-29 加的，舊檔沒有。收起來時從那一站帶過來
    var memo: String?  // 自己寫的備註（Stop.memo）
    var clock: String?  // 自己寫的幾點到（Stop.clock）
    var bookAt: String?  // 訂好的時間（Stop.bookAt）
}

/// 去過的一趟
struct Basket: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var cover: String?
    var items: [BasketItem] = []
    var start: String?
    var days: Int?
    // 以下是收起來時一起留的，舊檔沒有
    var trip: Trip?  // 整趟：花費、匯率、機票、沒去的站都在。去過的站的那一句和照片以 items 為準，這一份裡拿掉
    var chat: [ChatMsg]?  // 這趟跟 AI 講過的
}

struct ChatMsg: Codable, Hashable, Sendable {
    var r: ChatRole
    var t: String
    var changes: [String]?
    var ask: [String]?  // 確認卡上的每一行：這些要使用者按「套用」才改
    var askOps: String?  // 確認卡對應的 op（JSON）。按過或過期了就清掉
    var asked: Bool?  // 按了什麼：true 套用、false 不要；還沒按是 nil
    // 以下是片 2（跟 AI 講）加的，全部可以沒有，舊的存檔照樣讀得出來
    var day: Int?  // 講這句的時候在看第幾天（我說的、回的那一則都記）
    var stop: String?  // 講這句的時候在看哪一站（站的 id）。在看某一天時是 nil
    var local: Bool?  // true：手機自己算的，沒有問 AI
    var at: Double?  // 回的時間（1970 起算的秒數），畫面上寫「剛剛」或幾點
    var failed: String?  // 我說的那句沒有收到回覆。字是錯誤代碼，不知道就是空字串；有回覆了就清掉
    var undo: String?  // 這一輪改動在復原紀錄裡的記號。還是最後一步時才能「復原這次」
    var undone: Bool?  // 這一輪按過「復原這次」了
    var wish: Bool?  // true：我說的這句就是開一趟時寫的「想怎麼玩」，講的是整趟
    var imgs: [String]?  // 我說的這句附的圖（截圖、照片）的檔名。2026-12-10 加的，舊檔沒有
    var rid: String?  // 我說的這句送後端用的代號（UUID）。「再送一次」用同一個，後端才不會算兩句。2026-12-25 加的，舊檔沒有
}

/// 排好了、先放在一邊的一趟。行程、對話、打的勾（要先訂的、檢查表）都跟著它
struct Shelved: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var trip: Trip
    var chat: [ChatMsg] = []
    var checks: [String: Bool] = [:]
    var debugDay: Int?
    var shut: Bool?  // 按了「這趟不排了，收起來」放過來的：不提醒訂位。打開過就清掉
}

/// 要 AI 的句子送去哪一種地方
enum AIKind: String, Codable, Sendable {
    /// 連到的那台電腦上的 Claude CLI（BRIDGE_URL）
    case bridge
    /// 用自己填的金鑰直接打 Anthropic（CLAUDE_KEY）
    case key
    /// 蘿蔔旅行的後端（AI_ENDPOINT）
    case server
}

/// 送去的那一個地方。同意是照這個記的：種類或位址有一樣不同，就是沒同意過的地方。
/// origin 只有 scheme、主機、埠（http://192.168.1.23:8787），不含路徑、密碼、金鑰，所以可以進存檔
struct AIDest: Codable, Hashable, Sendable {
    var kind: AIKind
    var origin: String
}

struct AppState: Codable, Hashable, Sendable {
    var settings: Settings = defaultSettings()
    var trip: Trip?  // 現在打開的這一趟
    var shelf: [Shelved] = []  // 其他排好的
    var seeds: [Seed] = []
    var pool: [String] = []  // 還沒放進哪一趟的順路清單：舊檔不分趟的、不要這一版拿下來的。有了這趟就搬進去（movePool）
    var errands: [Errand] = []  // 還沒放進哪一趟的代購清單：不要這一版拿下來的。有了這趟就搬進去（moveErrands）
    var checks: [String: Bool] = [:]
    /// 沒有現在這趟時，checks 裡留著的勾是哪一趟的（Trip.id）。不要這一版、收起來時記下。
    /// 有現在這趟時不看。沒有這趟、這裡又是 nil：2026-12-21 以前的舊檔，檢查表的勾不分趟，第一個開起來的那一趟接手
    var checksOf: String?
    var chat: [ChatMsg] = []
    var baskets: [Basket] = []
    var settingsDirty: Bool = false  // 設定改過、還沒套到這趟
    var aiAgreed: [AIDest] = []  // 同意過把資料送去哪幾個地方。舊檔的 aiConsent 沒記送去哪，不算數
    var guideSeen: Bool = false  // 「這趟」的操作說明看過了嗎
    var remind: Bool = false  // 出發前提醒還沒訂的站（本機通知）
    var debugDay: Int?  // 測試用：假裝今天是第幾天
    var aiLog: [String: Int] = [:]  // 每一趟問了 AI 幾句，用 Trip.id 記。不進復原紀錄，所以復原退不掉
    var kind: TripKind = .solo  // settings 是哪一種旅行的平常的我。舊檔只有一套，當成個人遊
    var kindSettings: [TripKind: Settings] = [:]  // 其他種旅行的平常的我。現在這一種在 settings，不在這裡
    // 2026-12-24 加的，舊檔沒有
    var tryToday: TryToday?  // 今天試試看：今天翻過哪幾張（TryCards.swift）。只記當天，不累積；不進復原紀錄
    var startCards: StartCards?  // 開一趟選牌選到一半的（CardDeal.swift）。選牌 2026-12-26 退場，不再寫，只有舊檔有；留下的牌由 rescueCards 放進下次再來
    // 2026-12-26 加的旅行牌（TravelCard.swift），舊檔沒有。三個都不進一般的復原紀錄
    var kindTold: Bool?  // 平常跟誰去（kind）是他自己選過的
    var travelAsked: Bool?  // 第一趟之前的旅行牌問過了，做完或跳過都算。之後不再自動跳出來
    var eatShared: Bool = true  // 過敏和絕對不吃的已經併成四種共用一份（TripKind.swift 的 mergeEats）。舊檔沒有這一欄，讀進來時併一次
    var travelHalf: TravelPicks?  // 旅行牌做到一半的。只給下次打開接著做，不算答過、不送給 AI
    // 2026-12-29 加的，舊檔沒有
    var home: String?  // 從哪裡出發，國碼。使用者自己選的才有，沒選照手機的地區（LocalFacts.swift 的 HomeFrom）。只有改它的那一步復原時退（UndoSnap.homeWas）
    var nextTweaks: [Tweak]?  // 旅行牌點了、只算下一趟的（懷孕）。開好下一趟就搬過去清掉（TravelCard.swift 的 takeNextTweaks）
    // 2026-12-28 加的（成就的貼紙，Achievements.swift），舊檔沒有。不進復原紀錄，備份會帶著
    var stickers: [String: StickerMark]?  // 拿到的貼紙，用成就的代號記：哪天拿到、看過了沒。nil 是從來沒記過
}

extension AppState {
    /// 讀舊檔：少了哪一欄就用空白狀態的值補
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        var out = AppState()
        out.settings = try box.decodeIfPresent(Settings.self, forKey: .settings) ?? out.settings
        out.trip = try box.decodeIfPresent(Trip.self, forKey: .trip)
        out.shelf = try box.decodeIfPresent([Shelved].self, forKey: .shelf) ?? []
        out.seeds = try box.decodeIfPresent([Seed].self, forKey: .seeds) ?? []
        out.pool = try box.decodeIfPresent([String].self, forKey: .pool) ?? []
        out.errands = try box.decodeIfPresent([Errand].self, forKey: .errands) ?? []
        out.checks = try box.decodeIfPresent([String: Bool].self, forKey: .checks) ?? [:]
        out.checksOf = try box.decodeIfPresent(String.self, forKey: .checksOf)
        out.chat = try box.decodeIfPresent([ChatMsg].self, forKey: .chat) ?? []
        out.baskets = try box.decodeIfPresent([Basket].self, forKey: .baskets) ?? []
        out.settingsDirty = try box.decodeIfPresent(Bool.self, forKey: .settingsDirty) ?? false
        // 舊檔只有 aiConsent（不知道同意的是送去哪裡），當成沒同意，下次送之前再問。
        // 這一欄讀不懂也當成沒同意，不要讓整包讀不回來
        let agreed: [AIDest]? = try? box.decodeIfPresent([AIDest].self, forKey: .aiAgreed)
        out.aiAgreed = agreed ?? []
        out.guideSeen = try box.decodeIfPresent(Bool.self, forKey: .guideSeen) ?? false
        out.remind = try box.decodeIfPresent(Bool.self, forKey: .remind) ?? false
        out.debugDay = try box.decodeIfPresent(Int.self, forKey: .debugDay)
        out.aiLog = try box.decodeIfPresent([String: Int].self, forKey: .aiLog) ?? [:]
        // 這兩欄讀不懂就當成只有一套，不要讓整包讀不回來
        out.kind = (try? box.decodeIfPresent(TripKind.self, forKey: .kind)) ?? .solo
        out.kindSettings = (try? box.decodeIfPresent([TripKind: Settings].self, forKey: .kindSettings)) ?? [:]
        // 今天翻過的牌讀不懂就當成沒有（明天本來就會清掉），不要讓整包讀不回來
        let tried: TryToday? = try? box.decodeIfPresent(TryToday.self, forKey: .tryToday)
        out.tryToday = tried
        // 選到一半的牌讀不懂就當成還沒選，不要讓整包讀不回來
        let half: StartCards? = try? box.decodeIfPresent(StartCards.self, forKey: .startCards)
        out.startCards = half
        out.kindTold = (try? box.decodeIfPresent(Bool.self, forKey: .kindTold)) ?? nil
        out.travelAsked = (try? box.decodeIfPresent(Bool.self, forKey: .travelAsked)) ?? nil
        let picks: TravelPicks? = try? box.decodeIfPresent(TravelPicks.self, forKey: .travelHalf)
        out.travelHalf = picks
        out.eatShared = (try? box.decodeIfPresent(Bool.self, forKey: .eatShared)) ?? false
        // 貼紙讀不懂就當成沒記過，讀完檔再安靜補一次
        let got: [String: StickerMark]? = try? box.decodeIfPresent([String: StickerMark].self, forKey: .stickers)
        out.stickers = got
        out.home = (try? box.decodeIfPresent(String.self, forKey: .home)) ?? nil
        let next: [Tweak]? = try? box.decodeIfPresent([Tweak].self, forKey: .nextTweaks)
        out.nextTweaks = next
        mergeEats(&out)
        // 舊檔的順路清單不分趟：有現在這趟就放進這趟，沒有就先留著
        movePool(&out)
        moveErrands(&out)
        self = out
    }

    /// 存檔的字轉回狀態。讀不出來就回 nil，由呼叫的人決定怎麼辦（不要默默蓋掉舊檔）
    static func hydrate(_ data: Data?) -> AppState? {
        guard let data else { return AppState() }
        return try? JSONDecoder().decode(AppState.self, from: data)
    }
}
