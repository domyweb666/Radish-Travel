// 一趟的基本資料，一頁填完：去哪、哪天去哪天回來、幾點到幾點走、幾個人、住哪、名稱、封面。
// 到和回來都在月曆上點（QC-0013 #104）：第一下抵達當地那天、第二下回來那天，存的是到的那天＋天數。
// 開一趟時填一次，排好之後在「行程設定」可以回來改。用講的改行程時 AI 也看得到這些。
// 2026-12-15：開一趟（starting）只放必填的和兩題可以不選的，順序是月曆、幾點到、幾點走、住哪一帶、跟誰去、幾個人去、
// 這趟有什麼不一樣；去哪、住宿名稱、取名字、封面只在行程設定放。「想怎麼玩」那一格搬到 StartTrip.swift。
// 2026-12-23：住宿多一列「查它在哪」（StayPick.swift）。開一趟放在住哪一帶下面，行程設定放在住宿名稱下面。
// 2026-12-23：去哪可以選別的城市（CityPick.swift）。沒有整理好資料的城市不問住哪一帶、這趟有什麼不一樣；行程設定只顯示城市，不能換。
// 2026-12-24（介面重新規劃片 6）：表單分成幾段（TripFormPart）。開一趟一步放一段（StartTrip.swift），行程設定把全部接成一頁；
// 開一趟不再問「這趟有什麼不一樣」，跟誰去搬到第三步；第一天幾點到、最後一天幾點走可以先幫忙選下午，旁邊會寫。
// 2026-12-26：這趟有什麼不一樣每個城市都能選（請 AI 排、重排時照著）；開一趟的跟誰去改在 StartTrip.swift 的第三步。
// 2026-12-29（客群模擬的卡點）：多了一早就到、五個人以上、中途換住的地方、自己開車、哪幾段沒空；
// 跟誰去、特別想要的從 StartTrip.swift 搬來，開一趟第三步和這趟的設定用同一份。規則在 RadishCore 的 TripSetup.swift。
// 2026-12-30：今天就出發的單頁（Screens/StartQuick.swift）借「去哪」「住哪」兩段用（quick）：到的那天固定是今天，不放月曆；
// 中途換住的地方不問，排好再到這趟的設定加。
// 對應 mobile/src/components/TripForm.tsx。
import SwiftUI

private let ARRIVE: [(Part, String)] = [(.am, "中午前"), (.pm, "下午"), (.eve, "晚上")]
private let LEAVE: [(Part, String)] = [(.am, "上午"), (.pm, "下午"), (.eve, "晚上")]
private let ARRIVE_EARLY: String = "一早就到"
private let PEOPLE: [(Int, String)] = [(1, "我一個人"), (2, "兩個人"), (3, "三個人"), (4, "四個人")]
/// 膠囊只放到四個人，再多的按「更多」用加減的，從這個數字開始
private let PEOPLE_MORE: Int = 5
/// TS 是 Object.keys(HOTEL)，順序是 C、D、G、I，跟 BaseKey 宣告的順序一樣
private let BASES: [BaseKey] = BaseKey.allCases
private let COVER_H: CGFloat = T.Size.heroButton * 2  // domy-ignore: 封面照的高度，只有這裡用
private let TRIP_NAME_MAX: Int = 20
/// 「從哪裡走」停了幾秒沒再打字才去查它在哪
private let DEPART_LOOK_WAIT: Double = 0.8

struct TripFormValue: Equatable {
    var name: String = ""
    var cover: String?
    var start: String?
    var days: Int?
    var arrive: Part?
    var leave: Part?
    var people: Int?
    /// 住哪一帶。baseDone 為 true 而 base 是空的，代表「還沒決定」
    var base: BaseKey?
    var baseDone: Bool = false
    var stayName: String = ""
    var tweaks: [Tweak] = []
    /// 這趟特別想要的（可以不填）
    var wish: String = ""
    /// 幾個人是開一趟先幫忙選的，旁邊要寫「先幫你選的」。自己點過人數就不是了
    var peopleGuess: Bool = false
    /// 住的地方查到的位置。沒查到是 nil，照住哪一帶算
    var staySpot: StaySpot?
    /// 去哪個城市。開一趟才能選，排好之後不能換。還沒選是 nil，不先當成哪一個
    var city: CityInfo?
    /// 第一天幾點到是開一趟先幫忙選的（下午），旁邊要寫。自己點過就不是了
    var arriveGuess: Bool = false
    /// 最後一天幾點走是開一趟先幫忙選的（下午）
    var leaveGuess: Bool = false
    /// 這趟跟誰去，可以選好幾個（RadishCore 的 TRIP_WHO）。沒選是空的
    var who: [TripWho] = []
    /// 跟誰去是開一趟先幫忙選的（照旅行牌、或第二步選的我一個人），旁邊要寫。自己點過就不是了
    var whoGuess: Bool = false
    /// 跟誰去那一格自己點過了：開一趟不再幫忙選（全部取消也算點過）
    var whoPicked: Bool = false
    /// 選了帶小孩才問：小孩幾歲
    var kidAge: String = ""
    /// 中途換住的地方，照先後排好。超過天數的先留著不顯示，存的時候才拿掉（cleanStays）
    var stays: [TripStay] = []
    /// 第一天一早就到，上午也排。只有 arrive 是 am 才會是 true
    var early: Bool = false
    /// 自己開車
    var drive: Bool = false
    /// 哪幾段沒空，照先後排好
    var busy: [TripBusy] = []
    /// 包車有司機。跟 drive 只會有一個是 true，存進這趟時兩個都記（cleanDrive）
    var hired: Bool = false
    /// 最後一天幾點的飛機或車、從哪裡走，可以不填。填了 leave 會跟著改，排得了哪幾段看 leaveNow
    var depart: TripDepart?
    /// 去機場或車站路上多久，表單上查到的（估）。對不上現在的從哪裡走和住處就不算（departWayMin）
    var departWay: DepartWay?
}

/// 表單的幾段。開一趟一步放一段，行程設定全部接成一頁；只想開其中一段，就只給那一段
enum TripFormPart: Hashable, CaseIterable {
    /// 去哪、哪幾天
    case dates
    /// 第一天幾點到、最後一天幾點走
    case ends
    /// 住哪一帶（行程設定多一格住宿名稱）
    case stay
    /// 幾個人
    case people
    /// 跟誰去、小孩幾歲
    case who
    /// 這趟特別想要的那句
    case wish
    /// 怎麼移動：大眾運輸、自己開車、包車
    case drive
    /// 哪幾段沒空
    case busy
    /// 這趟有什麼不一樣，只有行程設定有
    case style
    /// 名字和封面，只有行程設定有
    case look
}

/// 每一段都放
let TRIP_FORM_ALL: Set<TripFormPart> = Set<TripFormPart>(TripFormPart.allCases)

/// 開一趟第二步放的幾段。這趟的設定是一列只開一段
let TRIP_FORM_BASICS: Set<TripFormPart> = [.ends, .stay, .people]

/// 開一趟第三步放的幾段，都可以跳過
let TRIP_FORM_EXTRAS: Set<TripFormPart> = [.who, .wish, .drive, .busy]

/// 幾點到、幾點走寫成一行，用的字跟表單上的膠囊一樣（例：下午到、上午走）。early 是一早就到。
/// 填了飛機或車的寫幾點（例：下午到、20:00 的飛機）
func tripEndsLine(_ arrive: Part, _ leave: Part, early: Bool = false, depart: TripDepart? = nil) -> String {
    let word: String = LEAVE.first { (option: (Part, String)) -> Bool in option.0 == leave }?.1 ?? PART[need: leave]
    let go: String = depart.map { (d: TripDepart) -> String in departWhat(d) } ?? "\(word)走"
    if early && arrive == .am { return "\(ARRIVE_EARLY)、\(go)" }
    let come: String = ARRIVE.first { (option: (Part, String)) -> Bool in option.0 == arrive }?.1 ?? PART[need: arrive]
    return "\(come)到、\(go)"
}

/// 幾個人，用的字跟表單上的膠囊一樣（例：三個人）。表上沒有的照數字寫
func tripPeopleLine(_ n: Int) -> String {
    let found: (Int, String)? = PEOPLE.first { (option: (Int, String)) -> Bool in option.0 == n }
    return found?.1 ?? "\(n) 個人"
}

/// 怎麼移動，用的字跟表單上的膠囊一樣
func rideLine(_ t: Trip) -> String {
    if t.hired == true { return RIDE_HIRED }
    return t.drive == true ? RIDE_DRIVE : RIDE_TRANSIT
}

private let RIDE_TRANSIT: String = "大眾運輸"
private let RIDE_DRIVE: String = "自己開車"
private let RIDE_HIRED: String = "包車有司機"

extension TripFormValue {
    /// 這個城市有沒有整理好的資料。還沒選城市就是沒有：不能直接問 cityHasPack(nil)，那是舊檔沒寫城市，會回有
    var hasPack: Bool {  // city-ok: 這裡是表單自己的 hasPack
        guard let city else { return false }
        return cityHasPack(city.key)  // city-ok: 同上，只回有沒有資料
    }

    /// TS 的 form.stayName.trim() || undefined
    var cleanStayName: String? {
        let text: String = stayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    /// 存進這趟的住宿位置。名稱已經不是查到的那一家就不存，存檔都要拿這個，不要直接拿 staySpot
    var cleanStaySpot: StaySpot? {
        return stayAfterName(staySpot, stayName)
    }

    /// TS 的 form.name.trim() || undefined
    var cleanName: String? {
        let text: String = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    /// TS 的 form.tweaks.length ? form.tweaks : undefined
    var cleanTweaks: [Tweak]? {
        return tweaks.isEmpty ? nil : tweaks
    }

    /// 存進這趟的「一早就到」：不是就是 nil
    var cleanEarly: Bool? {
        return early && arrive == .am ? true : nil
    }

    /// 存進這趟的「走路上」：自己開車、包車都算，路程才會照開車估。沒選是 nil
    var cleanDrive: Bool? {
        return drive || hired ? true : nil
    }

    /// 存進這趟的「包車有司機」：不是就是 nil
    var cleanHired: Bool? {
        return hired ? true : nil
    }

    /// 存進這趟的換住的地方，照現在選的天數整理
    var cleanStays: [TripStay]? {
        return staysClean(stays, days: days ?? 0)
    }

    /// 存進這趟的飛機或車。沒填是 nil
    var cleanDepart: TripDepart? {
        return departClean(depart?.at, depart?.from)
    }

    /// 最後一天哪幾段排得了：填了飛機的照幾點前要出發，沒填就是他選的
    var leaveNow: Part? {
        guard let leave else { return nil }
        let pack: Bool = hasPack  // city-ok: 只差路上抓幾分鐘
        return leaveBy(leave, cleanDepart, pack: pack, way: departWayMin, oneDay: days == 1)
    }

    /// 現在這一組「從哪裡走」和住處的記號，跟存進這趟之後的 Trip.departWayKeyNow 同一個算法。不用查是 nil
    var departWayKeyNow: String? {
        let pack: Bool = hasPack  // city-ok: 首爾兩個機場照表不用查
        return departWayKey(
            cleanDepart, pack: pack, staySpot: cleanStaySpot, stays: cleanStays, days: days ?? 0, drive: cleanDrive)
    }

    /// 估出來的路上幾分鐘。還沒查到、改過從哪裡走或住處的是 nil，照固定值
    var departWayMin: Int? {
        guard let way = departWay, let key = departWayKeyNow, way.key == key else { return nil }
        return way.min
    }

    /// 存進這趟的沒空的時段，照現在選的天數和到離時間整理
    var cleanBusy: [TripBusy]? {
        guard let days, let arrive, let leaveNow else { return nil }
        return busyClean(busy, days: days, arrive: arrive, leave: leaveNow, early: early)
    }
}

func blankForm() -> TripFormValue {
    return TripFormValue()
}

func formOf(_ t: Trip) -> TripFormValue {
    return TripFormValue(
        name: t.name ?? "",
        cover: t.cover,
        start: t.start,
        days: t.days,
        arrive: t.arrive,
        leave: t.leave,
        people: t.people,
        base: t.base,
        baseDone: true,
        stayName: t.stayName ?? "",
        tweaks: t.tweaks ?? [],
        wish: t.wish ?? "",
        staySpot: t.staySpot,
        city: t.cityNow,
        who: t.who ?? [],
        kidAge: t.kidAge ?? "",
        stays: t.stays ?? [],
        early: t.early == true && t.arrive == .am,
        drive: t.drive == true && t.hired != true,
        busy: t.busy ?? [],
        hired: t.hired == true,
        depart: t.depart,
        departWay: t.departWay
    )
}

/// 去哪、哪幾天那一段還沒選的
func missingDates(_ v: TripFormValue) -> [String] {
    var out: [String] = []
    if v.city == nil { out.append("去哪") }
    if (v.start ?? "").isEmpty { out.append("到的那天") }
    if (v.days ?? 0) == 0 { out.append("回來那天") }
    return out
}

/// 幾點到、住哪、幾個人那一段還沒選的
func missingBasics(_ v: TripFormValue) -> [String] {
    var out: [String] = []
    // 只有一天的行程：到的那天就是走的那天，不講第一天、最後一天
    let oneDay: Bool = v.days == 1
    if v.arrive == nil { out.append(oneDay ? "幾點到" : "第一天幾點到") }
    if v.leave == nil { out.append(oneDay ? "幾點走" : "最後一天幾點走") }
    // 住哪一帶只有首爾有
    if v.hasPack && !v.baseDone { out.append("住哪一帶") }  // city-ok: 住哪一帶只有首爾有分區
    if (v.people ?? 0) == 0 { out.append("幾個人") }
    return out
}

/// 還沒填的必填欄位，用來告訴使用者為什麼還不能按。順序照畫面上由上到下
func missingOf(_ v: TripFormValue) -> [String] {
    return missingDates(v) + missingBasics(v)
}

/// 必填欄位在頁面上的代號（.id）。開一趟釘在下面的「還沒填」點了捲到這裡；行程設定也掛著，要捲可以用
enum FormSpot {
    static let city: String = "form-city"
    static let range: String = "form-range"
    static let arrive: String = "form-arrive"
    static let leave: String = "form-leave"
    static let base: String = "form-base"
    static let people: String = "form-people"
}

/// 第一個還沒填的必填欄位在哪（FormSpot）。都填了是 nil。順序照開一趟畫面上由上到下
func missingSpot(_ v: TripFormValue) -> String? {
    if v.city == nil { return FormSpot.city }
    if (v.start ?? "").isEmpty || (v.days ?? 0) == 0 { return FormSpot.range }
    if v.arrive == nil { return FormSpot.arrive }
    if v.leave == nil { return FormSpot.leave }
    if v.hasPack && !v.baseDone { return FormSpot.base }  // city-ok: 住哪一帶只有首爾有分區
    if (v.people ?? 0) == 0 { return FormSpot.people }
    return nil
}

/// 一個欄位：小標在上，內容在下。今天就出發的單頁（StartQuick.swift）也用，所以不是 private
struct FormField<Content: View>: View {
    /// 沒給就不放小標（半頁的標題已經寫了）
    let label: String?
    /// 開一趟一步只有幾題，題目用大一級的字；行程設定欄位多，照舊用小標
    var strong: Bool = false
    /// 題目右邊的小字（例：先幫你選下午）。沒有就不放
    var aside: String?
    var asideId: String = ""
    @ViewBuilder var content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    init(
        _ label: String?, strong: Bool = false, aside: String? = nil, asideId: String = "",
        @ViewBuilder content: () -> Content
    ) {
        self.label = label
        self.strong = strong
        self.aside = aside
        self.asideId = asideId
        self.content = content()
    }

    /// 題目和旁邊的小字。輔助使用的大字並排放不下，題目會斷成「幾／點走」，小字改放題目下面
    private var headRow: AnyLayout {
        if typeSize.isAccessibilitySize {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: T.Space.s1))
        }
        return AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: T.Space.s2))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            if let label {
                headRow {
                    if strong {
                        DomyText(label, .headline)
                            .accessibilityAddTraits(.isHeader)
                            .fillLeading()
                    } else {
                        FieldLabel(label)
                            .fillLeading()
                    }
                    if let aside {
                        DomyText(aside, .footnote, tone: .secondary)
                            .accessibilityIdentifier(asideId)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 開一趟先幫忙選到離時間、跟誰去時，題目旁邊寫的那句。選的是哪一顆看膠囊：
/// 到的那天是今天先選一早就到，不然先選下午（StartTrip.swift 的 guessBasics），所以這裡不寫是哪一顆
private let ENDS_GUESS_NOTE: String = "先幫你選的"

struct TripForm: View {
    @Environment(AppStore.self) private var store
    @Binding var value: TripFormValue
    let minStart: String
    let fallbackBase: BaseKey
    /// 開一趟的表單：只放必填的。false 是行程設定，多了住宿名稱、這趟有什麼不一樣、取名字、封面，城市不能換
    let starting: Bool
    /// 放哪幾段。沒給就是全部
    let parts: Set<TripFormPart>
    /// 今天就出發的單頁：「去哪、哪幾天」那一段只放去哪（到的那天固定是今天），住哪那一段不放中途換住的地方
    let quick: Bool
    /// 月曆上剛剛那一下沒選上的原因（太近、太遠）。選上了就清掉
    @State private var rangeNote: String?
    /// 剛剛手動改了住哪一帶，住宿的位置跟著拿掉了：講的那句
    @State private var stayGone: String?
    /// 改了住宿名稱，查到的位置跟著拿掉了：改成的那個名稱。跟現在的名稱一樣才講
    @State private var stayRenamed: String?
    /// 按過「選時段」：哪幾段沒空攤開來
    @State private var busyOpen: Bool = false

    init(
        value: Binding<TripFormValue>, minStart: String, fallbackBase: BaseKey, starting: Bool = false,
        parts: Set<TripFormPart> = TRIP_FORM_ALL, quick: Bool = false
    ) {
        self._value = value
        self.minStart = minStart
        self.fallbackBase = fallbackBase
        self.starting = starting
        self.parts = parts
        self.quick = quick
    }

    /// 月曆點了一下：照 RadishCore 的 pickRange 算到的那天和天數
    private func pick(_ iso: String) {
        let r: RangePick = pickRange(value.start, value.days, tapped: iso)
        rangeNote = r.note
        if let why = r.note {
            Haptic.notify(.warning)
            sayAloud(why)
            return
        }
        Haptic.select()
        var next: TripFormValue = value
        next.start = r.start
        next.days = r.days
        value = next
    }

    /// 選城市。住的地方是上一個城市的，一起拿掉；住哪一帶、想怎麼玩先留著，換回首爾還在
    private func pickCity(_ c: CityInfo) {
        if c.key == value.city?.key { return }
        Haptic.select()
        stayGone = nil
        stayRenamed = nil
        var next: TripFormValue = value
        next.city = c
        next.stayName = ""
        next.staySpot = nil
        next.stays = []
        next.depart?.from = nil
        value = next
    }

    /// 選住哪一帶。換到別帶，住宿查到的位置就對不起來了，一起拿掉
    private func pickBase(_ k: BaseKey?) {
        let spot: StaySpot? = stayAfterBase(value.staySpot, from: value.base, to: k)
        if value.staySpot != nil && spot == nil {
            let word: String = k.map { (x: BaseKey) -> String in "\(HOTEL[need: x].n)一帶" } ?? "還沒決定"
            stayGone = "改成\(word)了，剛才那個位置拿掉了。"
        } else {
            stayGone = nil
        }
        var next: TripFormValue = value
        next.base = k
        next.baseDone = true
        next.staySpot = spot
        value = next
    }

    private var baseNote: String {
        if value.staySpot != nil, let k = value.base {
            return "離\(HOTEL[need: k].n)最近，先算\(HOTEL[need: k].n)一帶。"
        }
        if let stayGone { return stayGone }
        if value.baseDone && value.base == nil {
            return "先當作住\(HOTEL[need: fallbackBase].n)，之後可以改。"
        }
        return "住別區就選最近的，之後可以改。"
    }

    private var stayNameText: Binding<String> {
        return Binding<String>(
            get: { value.stayName },
            set: { (text: String) in
                var next: TripFormValue = value
                next.stayName = String(text.prefix(STAY_NAME_MAX))
                // 名稱改了或清空了，查到的位置不是這一家的，一起拿掉
                next.staySpot = next.cleanStaySpot
                if next.staySpot != nil || next.cleanStayName == nil {
                    stayRenamed = nil
                } else if value.staySpot != nil || stayRenamed != nil {
                    stayRenamed = next.stayName
                }
                value = next
            }
        )
    }

    private var nameText: Binding<String> {
        return Binding<String>(
            get: { value.name },
            set: { (text: String) in value.name = String(text.prefix(TRIP_NAME_MAX)) }
        )
    }

    private func toggleTweak(_ k: Tweak) {
        if value.tweaks.contains(k) {
            value.tweaks = value.tweaks.filter { (x: Tweak) -> Bool in x != k }
        } else {
            value.tweaks = value.tweaks + [k]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            if parts.contains(.dates) {
                whereField
                    .id(FormSpot.city)
                if !quick {
                    rangeField
                        .id(FormSpot.range)
                }
            }
            if parts.contains(.ends) {
                arriveField
                    .id(FormSpot.arrive)
                leaveField
                    .id(FormSpot.leave)
            }
            if parts.contains(.stay) {
                if value.hasPack {  // city-ok: 首爾多四個區可以快選，別的城市查住宿
                    baseField
                        .id(FormSpot.base)
                } else if starting {
                    stayField
                }
                if !starting {
                    stayNameField
                }
                if !quick {
                    MoreStays(value: $value, starting: starting)
                }
            }
            if parts.contains(.people) {
                peopleField
                    .id(FormSpot.people)
            }
            if parts.contains(.who) {
                whoField
            }
            if parts.contains(.wish) {
                WishField(text: wishText, helper: wishHelper)
            }
            if parts.contains(.drive) {
                driveField
            }
            if parts.contains(.busy) {
                busyField
            }
            if parts.contains(.style) && !starting {
                tweakField
            }
            if parts.contains(.look) && !starting {
                nameField
                coverField
            }
        }
        // 又選好位置了：上次「位置拿掉了」那句不算了
        .onChange(of: value.staySpot) { (_: StaySpot?, next: StaySpot?) in
            if next != nil {
                stayGone = nil
                stayRenamed = nil
            }
        }
        // 「從哪裡走」或住處換了：等他打完，查一次路上多久（估），AI 第一次排就用得到
        .task(id: value.departWayKeyNow) {
            await lookDepartWay()
        }
    }

    /// 查「從哪裡走」在哪，從住的地方估路上幾分鐘，記在表單上（規則在 RadishCore 的 TripDepart.swift）。
    /// 已經查過這一組、不用查的（沒寫從哪裡走、首爾兩個機場照表）馬上回來。
    /// 查不了（斷線、UI 測試）就不記，照固定值；開好之後 AppStore 的 departWayWake 會再試
    @MainActor
    private func lookDepartWay() async {
        guard let key = value.departWayKeyNow, value.departWay?.key != key,
            let from = value.cleanDepart?.from
        else { return }
        try? await Task.sleep(for: .seconds(DEPART_LOOK_WAIT))
        if Task.isCancelled { return }
        let hit: MapLookup = await lookupPlace(from, near: nil, city: value.city ?? NO_CITY)
        if Task.isCancelled || value.departWayKeyNow != key { return }
        let home: StaySpot? = departHomeSpot(
            staySpot: value.cleanStaySpot, stays: value.cleanStays, days: value.days ?? 0)
        let drive: Bool = value.cleanDrive == true
        switch hit {
        case MapLookup.failed:
            return
        case MapLookup.none:
            // 這個城市附近沒有這個地方：照樣記著查過了，路上的時間照固定值
            value.departWay = departWayOf(key: key, home: home, lat: nil, lng: nil, store.s.settings, drive: drive)
        case MapLookup.found(let place):
            value.departWay = departWayOf(
                key: key, home: home, lat: place.lat, lng: place.lng, store.s.settings, drive: drive)
        }
    }

    /// 開一趟是一列（小標「去哪」在列裡面），點了換城市；行程設定只顯示，不能換
    @ViewBuilder
    private var whereField: some View {
        if starting {
            CityChoice(city: value.city) { (c: CityInfo) -> Void in
                pickCity(c)
            }
        } else {
            FormField("去哪") {
                if let city = value.city {
                    ChipRow {
                        Chip(city.name, selected: true)
                    }
                }
                sentenceText(otherCityNote, .footnote, tone: .secondary)
                    .accessibilityIdentifier("form-other-city")
            }
        }
    }

    /// 這趟收得到多遠的地方（跟自己加一站、貼連結收的範圍同一個數字），再遠的要另開一趟
    private var otherCityNote: String {
        guard let city = value.city, city.isLocated else { return "城市開好就不能換。要去別的城市，再開一趟。" }
        let far: Int = Int(cityReachKm(city))
        return "城市開好就不能換。離\(city.name) \(far) 公里內的城市放同一趟就好，更遠的再開一趟。"
    }

    /// 沒有整理好資料的城市：沒有哪一帶可以選，只留「查它在哪」
    private var stayField: some View {
        FormField("住的地方（可以不填）", strong: starting) {
            StayPickRow(value: $value, fallbackBase: fallbackBase, starting: true)
        }
    }

    private var rangeField: some View {
        let start: String? = value.start
        let waiting: Bool = rangeStep(start, value.days) == .end
        let reach: ClosedRange<String>? =
            waiting ? start.map { (s: String) -> ClosedRange<String> in rangeReach(s) } : nil
        // 沒有小標：上面那一行自己會講下一下要點什麼（點到的那天、再點回來那天）
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            // 日期黏成一段，大字換行時「（四）」不會自己掉到下一行。念的照原字
            DomyText(
                nameGlued(rangeLine(start, value.days)).replacingOccurrences(of: "共 ", with: "共\u{00A0}"), .headline
            )
                .accessibilityLabel(rangeLine(start, value.days))
                .accessibilityIdentifier("trip-range")
            // 一直都在：點了才收起來的話，月曆會跳一下
            sentenceText(RANGE_LAND_NOTE, .footnote, tone: .secondary)
                .accessibilityIdentifier("trip-range-land")
            // 只有剛剛那一下沒選上（太近、太遠）才講原因。放月曆上面：放下面會被「下一步」上緣的淡出蓋掉
            if let note = rangeNote {
                DomyText(note, .footnote, tone: .destructive)
                    .accessibilityIdentifier("trip-range-note")
            }
            CalendarGrid(
                min: minStart, value: start, end: rangeEnd(start, value.days), reach: reach
            ) { (iso: String) in
                pick(iso)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // 外面清掉或換了日子（開好了、選的日子過期被清掉、復原換趟）：剛剛那句原因不算了
        .onChange(of: value.start) { (_: String?, _: String?) in rangeNote = nil }
        .onChange(of: value.days) { (_: Int?, _: Int?) in rangeNote = nil }
    }

    /// 先幫忙選的（開一趟的下午）題目旁邊寫一句；自己點過任何一顆就不寫了
    private var arriveField: some View {
        FormField(
            value.days == 1 ? "幾點到" : "第一天幾點到", strong: starting,
            aside: value.arriveGuess && value.arrive != nil ? ENDS_GUESS_NOTE : nil, asideId: "arrive-guess"
        ) {
            ChipRow {
                Chip(ARRIVE_EARLY, selected: value.arrive == .am && value.early) {
                    pickArrive(.am, early: true)
                }
                .accessibilityIdentifier("arrive-early")
                ForEach(ARRIVE.indices, id: \.self) { (index: Int) in
                    let option: (Part, String) = ARRIVE[index]
                    Chip(option.1, selected: value.arrive == option.0 && !value.early) {
                        pickArrive(option.0, early: false)
                    }
                    .accessibilityIdentifier("arrive-\(option.0.rawValue)")
                }
            }
            if value.arrive == .am {
                DomyText(arriveNote, .footnote, tone: .secondary)
                    .accessibilityIdentifier("arrive-note")
            }
        }
    }

    /// 中午前到的下面那一行。只有一天的行程不講「第一天」
    private var arriveNote: String {
        let day: String = value.days == 1 ? "" : "第一天"
        return value.early ? "\(day)上午也會排。" : "\(day)從下午開始排。"
    }

    private func pickArrive(_ part: Part, early: Bool) {
        var next: TripFormValue = value
        next.arrive = part
        next.early = early
        next.arriveGuess = false
        value = next
    }

    private var leaveField: some View {
        FormField(
            value.days == 1 ? "幾點走" : "最後一天幾點走", strong: starting,
            aside: value.leaveGuess && value.leave != nil ? ENDS_GUESS_NOTE : nil, asideId: "leave-guess"
        ) {
            if let depart = value.depart {
                departPart(depart)
            } else {
                ChipRow {
                    ForEach(LEAVE.indices, id: \.self) { (index: Int) in
                        let option: (Part, String) = LEAVE[index]
                        Chip(option.1, selected: value.leave == option.0) {
                            value.leave = option.0
                            value.leaveGuess = false
                        }
                        .accessibilityIdentifier("leave-\(option.0.rawValue)")
                    }
                }
                DomyButton("寫幾點的飛機或車（可以不填）", variant: .secondary, size: .compact) {
                    setDepart(departStart(value.leave))
                }
                .padding(.top, T.Space.s1)
                .accessibilityIdentifier("depart-open")
            }
        }
    }

    /* ---------- 幾點的飛機或車 ---------- */

    /// 有寫幾點就不用選上午、下午、晚上，換成滾輪。半夜的班次多問一題是哪一天
    private func departPart(_ depart: TripDepart) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            // en_GB 只是要 24 小時制的兩個輪，做法同一站頁的「幾點到」（StopScreenMine.swift）
            DatePicker("幾點的飛機或車", selection: departDate, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "en_GB"))
                .frame(maxWidth: .infinity, alignment: .center)
                .accessibilityIdentifier("depart-wheel")
            if departSmall(depart.at) {
                VStack(alignment: .leading, spacing: T.Space.s2) {
                    FieldLabel("哪一天的凌晨")
                    ChipRow {
                        Chip(departDay(0), selected: value.leave != .eve) {
                            value.leave = .am
                        }
                        .accessibilityIdentifier("depart-same-day")
                        Chip(departDay(1), selected: value.leave == .eve) {
                            value.leave = .eve
                        }
                        .accessibilityIdentifier("depart-next-day")
                    }
                }
            }
            VStack(alignment: .leading, spacing: T.Space.s2) {
                DomyTextField("從哪裡走（可以不填）", text: departFrom, placeholder: "例如：哪個機場、車站、港口", showDone: true)
                    .accessibilityIdentifier("depart-from")
                if value.hasPack {  // city-ok: 首爾多兩個機場可以快選，別的城市自己打
                    ChipRow {
                        ForEach([DEPART_INCHEON, DEPART_GIMPO], id: \.self) { (name: String) in
                            Chip(name, selected: depart.from == name) {
                                value.depart?.from = depart.from == name ? nil : name
                            }
                            .accessibilityIdentifier(name == DEPART_GIMPO ? "depart-gimpo" : "depart-incheon")
                        }
                    }
                }
            }
            if let note = departText {
                sentenceText(note, .footnote, tone: .secondary)
                    .accessibilityIdentifier("depart-note")
            }
            DomyButton("不填了", variant: .plain, fullWidth: true) {
                value.depart = nil
            }
            .accessibilityIdentifier("depart-clear")
        }
    }

    /// 什麼時候要出發（估）、最後一天哪幾段排得了
    private var departText: String? {
        guard let d = value.cleanDepart, let leave = value.leave else { return nil }
        let pack: Bool = value.hasPack  // city-ok: 只差路上抓幾分鐘
        return departNote(d, leave: leave, pack: pack, way: value.departWayMin, oneDay: value.days == 1)
    }

    /// 最後一天往後第 add 天的日期。還沒選日期就寫最後一天、隔天
    private func departDay(_ add: Int) -> String {
        guard let start = value.start, !start.isEmpty, let days = value.days, days > 0 else {
            if value.days == 1 { return add == 0 ? "當天" : "隔天" }
            return add == 0 ? "最後一天" : "最後一天的隔天"
        }
        return fmtDay(addDays(start, days - 1 + add))
    }

    /// 改幾點。「最後一天幾點走」跟著換，拿掉飛機之後才不會對不起來
    private func setDepart(_ at: String) {
        var next: TripFormValue = value
        next.leave = departLeave(at, was: value.depart, leave: value.leave)
        next.leaveGuess = false
        next.depart = TripDepart(at: at, from: value.depart?.from)
        value = next
    }

    private var departDate: Binding<Date> {
        return Binding<Date>(
            get: {
                // 日期固定在沒有日光節約的一天，只看幾點幾分
                let minutes: Int = bookMinutes(value.depart?.at ?? "") ?? 0
                var bits: DateComponents = DateComponents()
                bits.year = 2001
                bits.month = 1
                bits.day = 1
                bits.hour = minutes / 60
                bits.minute = minutes % 60
                return Calendar.current.date(from: bits) ?? Date()
            },
            set: { (date: Date) in
                let bits: DateComponents = Calendar.current.dateComponents([.hour, .minute], from: date)
                guard value.depart != nil, let hour = bits.hour, let minute = bits.minute else { return }
                setDepart(bookClock(hour * 60 + minute))
            }
        )
    }

    private var departFrom: Binding<String> {
        return Binding<String>(
            get: { value.depart?.from ?? "" },
            set: { (text: String) in
                value.depart?.from = text.isEmpty ? nil : String(text.prefix(DEPART_FROM_MAX))
            }
        )
    }

    /// 這趟的設定只開這一段時，半頁的標題就是「幾個人」，不再放一次小標
    private var peopleField: some View {
        let alone: Bool = !starting && parts == [.people]
        let many: Bool = (value.people ?? 0) >= PEOPLE_MORE
        return FormField(
            alone ? nil : "幾個人去", strong: starting,
            aside: value.peopleGuess && value.people != nil ? "先幫你選的" : nil, asideId: "people-guess"
        ) {
            ChipRow {
                ForEach(PEOPLE.indices, id: \.self) { (index: Int) in
                    let option: (Int, String) = PEOPLE[index]
                    Chip(option.1, selected: value.people == option.0) {
                        value.people = option.0
                        value.peopleGuess = false
                    }
                    .accessibilityIdentifier("people-\(option.0)")
                }
                Chip("更多", selected: many) {
                    if many { return }
                    value.people = PEOPLE_MORE
                    value.peopleGuess = false
                }
                .accessibilityIdentifier("people-more")
            }
            if many {
                Stepper(value: manyPeople, in: PEOPLE_MORE...TRIP_PEOPLE_MAX) {
                    DomyText("\(value.people ?? PEOPLE_MORE) 個人", .body, numeric: true)
                }
                .frame(minHeight: T.Size.touch)
                .accessibilityIdentifier("people-count")
            }
        }
    }

    private var manyPeople: Binding<Int> {
        return Binding<Int>(
            get: { min(max(value.people ?? PEOPLE_MORE, PEOPLE_MORE), TRIP_PEOPLE_MAX) },
            set: { (n: Int) in value.people = n }
        )
    }

    /* ---------- 跟誰去、特別想要的、自己開車、哪幾段沒空 ---------- */

    /// 跟誰去可以選好幾個，選了帶小孩多一格幾歲。只開這一段時半頁標題就是「跟誰去」，不再放小標
    @ViewBuilder
    private var whoField: some View {
        let alone: Bool = !starting && parts == [.who]
        FormField(
            alone ? nil : "跟誰去（可以選好幾個）", strong: starting,
            aside: value.whoGuess && !value.who.isEmpty ? ENDS_GUESS_NOTE : nil, asideId: "who-guess"
        ) {
            ChipRow {
                ForEach(TRIP_WHOS, id: \.self) { (k: TripWho) in
                    Chip(TRIP_WHO[need: k], selected: value.who.contains(k)) {
                        toggleWho(k)
                    }
                    .accessibilityIdentifier("who-\(k.rawValue)")
                }
            }
        }
        if value.who.contains(TripWho.kids) {
            DomyTextField("小孩幾歲", text: kidAgeText, placeholder: "例如：5 歲和 8 歲", showDone: true)
                .accessibilityIdentifier("who-kid-age")
        }
    }

    /// 點一顆：選了再點是取消。照畫面的順序放，選回原本那幾個就不算改過
    private func toggleWho(_ k: TripWho) {
        Haptic.select()
        let was: [TripWho] = value.who
        var next: TripFormValue = value
        next.who = TRIP_WHOS.filter { (x: TripWho) -> Bool in
            return x == k ? !was.contains(x) : was.contains(x)
        }
        // 只有開一趟記「自己點過」。這趟的設定拿整份表單比有沒有改過，多記一筆會變成選回原樣也算改過
        if starting {
            next.whoGuess = false
            next.whoPicked = true
        }
        value = next
    }

    private var kidAgeText: Binding<String> {
        return Binding<String>(
            get: { value.kidAge },
            set: { (text: String) in value.kidAge = String(text.prefix(KID_AGE_MAX)) }
        )
    }

    /// 上限 200 個字（TRIP_WISH_MAX）
    private var wishText: Binding<String> {
        return Binding<String>(
            get: { value.wish },
            set: { (text: String) in value.wish = String(text.prefix(TRIP_WISH_MAX)) }
        )
    }

    private var wishHelper: String {
        if value.wish.count >= TRIP_WISH_MAX { return "最多 \(TRIP_WISH_MAX) 個字，後面打的不會留。" }
        return store.wholeOn ? "一起去的人不吃什麼也寫這裡，AI 會照著排。" : "沒接 AI，這句先存著。"
    }

    /// 三選一。沒點過就是大眾運輸，不算沒填。只開這一段時半頁標題就是「怎麼移動」，不再放小標
    private var driveField: some View {
        let alone: Bool = !starting && parts == [.drive]
        let transit: Bool = !value.drive && !value.hired
        return FormField(alone ? nil : "怎麼移動", strong: starting) {
            ChipRow {
                Chip(RIDE_TRANSIT, selected: transit) {
                    pickRide(drive: false, hired: false)
                }
                .accessibilityIdentifier("trip-transit")
                Chip(RIDE_DRIVE, selected: value.drive && !value.hired) {
                    pickRide(drive: true, hired: false)
                }
                .accessibilityIdentifier("trip-drive")
                Chip(RIDE_HIRED, selected: value.hired) {
                    pickRide(drive: false, hired: true)
                }
                .accessibilityIdentifier("trip-hired")
            }
            if !transit {
                sentenceText(
                    value.hired ? "站和站之間照開車估，不用準備駕照。" : "站和站之間照開車估，騎機車也選這個。", .footnote,
                    tone: .secondary
                )
                .accessibilityIdentifier("trip-ride-note")
            }
        }
    }

    private func pickRide(drive: Bool, hired: Bool) {
        Haptic.select()
        var next: TripFormValue = value
        next.drive = drive
        next.hired = hired
        value = next
    }

    /// 哪幾段沒空：先收著，按了才一天一列攤開。只開這一段、或已經選過的，直接攤開
    @ViewBuilder
    private var busyField: some View {
        if let days = value.days, days > 0, let arrive = value.arrive, let leave = value.leaveNow {
            let alone: Bool = !starting && parts == [.busy]
            let picked: [TripBusy]? = value.cleanBusy
            FormField(alone ? nil : "哪幾段沒空（可以不選）", strong: starting) {
                if alone || busyOpen || picked != nil {
                    sentenceText(
                        "開會、有約的時段點起來，不會幫你排站。整天要做的事（滑雪、潛水）寫在上面「這趟特別想要的」那格，會排進去。",
                        .footnote, tone: .secondary)
                    VStack(alignment: .leading, spacing: T.Space.s4) {
                        ForEach(1...days, id: \.self) { (day: Int) in
                            busyDay(day, endsOpenParts(days, arrive, leave, day, early: value.early))
                        }
                    }
                    .padding(.top, T.Space.s1)
                } else {
                    DomyButton("選時段", variant: .secondary, size: .compact, label: "選哪幾段沒空") {
                        busyOpen = true
                    }
                    .accessibilityIdentifier("busy-open")
                }
            }
        }
    }

    /// 一天一列。整天在路上的那天不放
    @ViewBuilder
    private func busyDay(_ day: Int, _ open: [Part]) -> some View {
        if !open.isEmpty {
            let date: String = value.start.map { (s: String) -> String in " " + fmtDay(addDays(s, day - 1)) } ?? ""
            VStack(alignment: .leading, spacing: T.Space.s2) {
                DomyText("第 \(day) 天\(date)", .subheadline, weight: .semibold)
                ChipRow {
                    ForEach(open, id: \.self) { (part: Part) in
                        Chip(PART[need: part], selected: busyAt(value.busy, day, part)) {
                            toggleBusy(day, part)
                        }
                        .accessibilityLabel("第 \(day) 天\(PART[need: part])沒空")
                        .accessibilityIdentifier("busy-\(day)-\(part.rawValue)")
                    }
                }
            }
        }
    }

    private func toggleBusy(_ day: Int, _ part: Part) {
        Haptic.select()
        // 全部取消也不要收回去，不然手指下面的東西會跳走
        busyOpen = true
        let one: TripBusy = TripBusy(day: day, part: part)
        var next: TripFormValue = value
        if busyAt(value.busy, day, part) {
            next.busy = value.busy.filter { (x: TripBusy) -> Bool in x != one }
        } else {
            next.busy = value.busy + [one]
        }
        next.busy = next.cleanBusy ?? []
        value = next
    }

    private var baseField: some View {
        FormField("住哪一帶", strong: starting) {
            ChipRow {
                ForEach(BASES, id: \.self) { (k: BaseKey) in
                    Chip(HOTEL[need: k].n, selected: value.baseDone && value.base == k) {
                        pickBase(k)
                    }
                    .accessibilityIdentifier("base-\(k.rawValue)")
                }
                Chip("還沒決定", selected: value.baseDone && value.base == nil) {
                    pickBase(nil)
                }
                .accessibilityIdentifier("base-none")
            }
            DomyText(baseNote, .footnote, tone: .secondary)
                .accessibilityIdentifier("base-note")
            if starting {
                StayPickRow(value: $value, fallbackBase: fallbackBase, starting: true)
                    .padding(.top, T.Space.s1)
            }
        }
    }

    /// 只有行程設定有（2026-12-24 起開一趟不問，排好再來這裡改）
    private var tweakField: some View {
        FormField("這趟有什麼不一樣（可以不選）") {
            ChipRow {
                ForEach(TWEAKS, id: \.self) { (k: Tweak) in
                    Chip(TWEAK_TEXT[need: k].name, selected: value.tweaks.contains(k)) {
                        toggleTweak(k)
                    }
                    .accessibilityIdentifier("tweak-\(k.rawValue)")
                }
            }
            if !value.tweaks.isEmpty {
                tweakNotes
            }
            sentenceText("只改這一趟，不會動到「平常的我」裡存好的偏好。", .footnote, tone: .secondary)
        }
    }

    private var tweakNotes: some View {
        let picked: [Tweak] = TWEAKS.filter { (k: Tweak) -> Bool in value.tweaks.contains(k) }
        return VStack(alignment: .leading, spacing: T.Space.s1) {
            FieldLabel("排這趟的時候會照")
            ForEach(picked, id: \.self) { (k: Tweak) in
                let label: LabelText = TWEAK_TEXT[need: k]
                DomyText("\(label.name)：\(label.note)。", .subheadline)
            }
        }
    }

    /// 住宿名稱和它在哪。路線照哪裡估寫在下面那一列
    private var stayNameField: some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            DomyTextField(
                "住宿名稱（可以不填）",
                text: stayNameText,
                placeholder: value.hasPack ? "例如：明洞某某飯店" : "例如：某某飯店"  // city-ok: 只換提示字的例子
            )
            if value.staySpot == nil, let renamed = stayRenamed, renamed == value.stayName {
                DomyText("名稱改了，之前查到的位置拿掉了。要從新的住處算，點下面的「查它在哪」再查一次。", .footnote, tone: .secondary)
                    .accessibilityIdentifier("stay-renamed")
            }
            StayPickRow(value: $value, fallbackBase: fallbackBase, starting: false)
        }
    }

    private var nameField: some View {
        // 這一格只有行程設定有，城市一定有了；沒有就只講「旅行」
        let place: String = value.city?.name ?? "旅行"
        return DomyTextField(
            "幫這趟取個名字（可以不填）",
            text: nameText,
            placeholder: "例如：跟媽媽的\(place)",
            helper: "不填的話就叫「\(place)幾天」。"
        )
    }

    private var coverField: some View {
        FormField("封面照片（可以不放）") {
            if let cover = value.cover {
                CoverPhoto(ref: cover)
            }
            HStack(spacing: T.Space.s2) {
                PhotoAddButton(
                    value.cover != nil ? "換一張" : "從相簿挑一張",
                    onPicked: { (name: String) in value.cover = name },
                    onFailed: { store.say("這張照片放不進來，換一張試試。") }
                )
                if value.cover != nil {
                    DomyButton("不放了", variant: .plain, size: .compact) {
                        value.cover = nil
                    }
                }
            }
            sentenceText("會顯示在「我」的我的旅行，這一趟旁邊。照片存在這支手機裡，不會上傳。", .footnote, tone: .secondary)
        }
    }
}

/// 這趟特別想要的。多行，正在打的時候右上角有「收鍵盤」
private struct WishField: View {
    @Binding var text: String
    let helper: String
    private let label: String = "這趟特別想要的（可以不填）"
    @FocusState private var focused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    /// 輔助大字級框裡只放得下兩行，長的會截成「…」，換短的
    private var hint: String {
        return typeSize.isAccessibilitySize ? "想去的、不吃的" : "想去的、有人不吃的、要注意的，想到什麼打什麼"
    }

    init(text: Binding<String>, helper: String) {
        self._text = text
        self.helper = helper
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            HStack(alignment: .center, spacing: T.Space.s2) {
                DomyText(label, .headline)
                    .fillLeading()
                if focused {
                    DomyButton("收鍵盤", variant: .plain, size: .compact) {
                        focused = false
                    }
                    .padding(.vertical, -T.Space.s3)
                    .padding(.trailing, -T.Space.s4)
                    .accessibilityIdentifier("start-wish-done")
                }
            }
            input
            DomyText(helper, .footnote, tone: .secondary)
                .accessibilityIdentifier("start-wish-note")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var input: some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
        let prompt: Text = Text(hint).foregroundStyle(C.textSecondary)
        return TextField("", text: $text, prompt: prompt, axis: .vertical)
            .lineLimit(3...5)  // domy-ignore: 線框這一格三行，多的在框裡捲
            .font(T.TypeScale.body.font)
            .foregroundStyle(C.textPrimary)
            .tint(C.accent)
            .focused($focused)
            .padding(.horizontal, T.Space.s4)
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.field)
            // 框的邊邊（字以外的留白）點了也要能打字
            .background {
                shape.fill(C.surface)
                    .onTapGesture { focused = true }
                    .accessibilityHidden(true)
            }
            // 沒在打字時用能按的框色（C.controlBorder）：fieldBorder 對白底只有 1.5:1，看不出這裡可以打字
            .overlay(
                shape.strokeBorder(
                    focused ? C.accent : C.controlBorder,
                    lineWidth: focused ? T.Size.hairline * 1.5 : T.Size.hairline)
            )
            .accessibilityLabel(label)
            .accessibilityHint(helper)
            .accessibilityIdentifier("start-wish")
    }
}

/// 封面照片：整列寬、固定高度，裁滿。檔案讀不到時顯示灰底，不讓版面跳掉
private struct CoverPhoto: View {
    let ref: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous)
        C.surfaceMuted
            .frame(maxWidth: .infinity)
            .frame(height: COVER_H)
            .overlay {
                PhotoImage(ref: ref)
            }
            .clipShape(shape)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("這趟的封面照片")
            .accessibilityAddTraits(.isImage)
    }
}
