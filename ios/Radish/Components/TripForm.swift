// 一趟的基本資料，一頁填完：去哪、哪天去哪天回來、幾點到幾點走、幾個人、住哪、名稱、封面。
// 出發和回來都在月曆上點（QC-0013 #104）：第一下出發日、第二下回來那天，存的還是出發日＋天數。
// 開一趟時填一次，排好之後在「行程設定」可以回來改。用講的改行程時 AI 也看得到這些。
// 2026-12-15：開一趟（starting）只放必填的和兩題可以不選的，順序是月曆、幾點到、幾點走、住哪一帶、跟誰去、幾個人去、
// 這趟有什麼不一樣；去哪、住宿名稱、取名字、封面只在行程設定放。「想怎麼玩」那一格搬到 StartTrip.swift。
// 2026-12-23：住宿多一列「查它在哪」（StayPick.swift）。開一趟放在住哪一帶下面，行程設定放在住宿名稱下面。
// 2026-12-23：去哪可以選別的城市（CityPick.swift）。沒有整理好資料的城市不問住哪一帶、這趟有什麼不一樣；行程設定只顯示城市，不能換。
// 2026-12-24（介面重新規劃片 6）：表單分成幾段（TripFormPart）。開一趟一步放一段（StartTrip.swift），行程設定把全部接成一頁；
// 開一趟不再問「這趟有什麼不一樣」，跟誰去搬到第三步；第一天幾點到、最後一天幾點走可以先幫忙選下午，旁邊會寫。
// 對應 mobile/src/components/TripForm.tsx。
import SwiftUI

private let ARRIVE: [(Part, String)] = [(.am, "中午前"), (.pm, "下午"), (.eve, "晚上")]
private let LEAVE: [(Part, String)] = [(.am, "上午"), (.pm, "下午"), (.eve, "晚上")]
private let PEOPLE: [(Int, String)] = [(1, "我一個人"), (2, "兩個人"), (4, "三四個人")]
/// TS 是 Object.keys(HOTEL)，順序是 C、D、G、I，跟 BaseKey 宣告的順序一樣
private let BASES: [BaseKey] = BaseKey.allCases
private let COVER_H: CGFloat = T.Size.heroButton * 2  // domy-ignore: 封面照的高度，只有這裡用
private let TRIP_NAME_MAX: Int = 20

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
    /// 想怎麼玩（可以不填）。只有開一趟有這一格
    var wish: String = ""
    /// 跟誰去：個人遊、親子遊、情侶、朋友多人。沒選是 nil，照現在那一套平常的我
    var kind: TripKind?
    /// 幾個人是選了跟誰去之後先幫忙選的（TRIP_KIND_PEOPLE），旁邊要寫「先幫你選的」。自己點過人數就不是了
    var peopleGuess: Bool = false
    /// 住的地方查到的位置。沒查到是 nil，照住哪一帶算
    var staySpot: StaySpot?
    /// 去哪個城市。開一趟才能選，排好之後不能換。還沒選是 nil，不先當成哪一個
    var city: CityInfo?
    /// 第一天幾點到是開一趟先幫忙選的（下午），旁邊要寫。自己點過就不是了
    var arriveGuess: Bool = false
    /// 最後一天幾點走是開一趟先幫忙選的（下午）
    var leaveGuess: Bool = false
    /// 這趟跟誰去，可以選好幾個（RadishCore 的 TRIP_WHO）。只有叫得到 AI 的開一趟會問，沒選是空的
    var who: [TripWho] = []
    /// 選了帶小孩才問：小孩幾歲
    var kidAge: String = ""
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
    /// 想怎麼玩：開一趟是跟誰去，行程設定是這趟有什麼不一樣
    case style
    /// 名字和封面，只有行程設定有
    case look
}

/// 每一段都放
let TRIP_FORM_ALL: Set<TripFormPart> = Set<TripFormPart>(TripFormPart.allCases)

/// 開一趟第二步放的幾段。這趟的設定是一列只開一段
let TRIP_FORM_BASICS: Set<TripFormPart> = [.ends, .stay, .people]

/// 幾點到、幾點走寫成一行，用的字跟表單上的膠囊一樣（例：下午到、上午走）
func tripEndsLine(_ arrive: Part, _ leave: Part) -> String {
    let come: String = ARRIVE.first { (option: (Part, String)) -> Bool in option.0 == arrive }?.1 ?? PART[need: arrive]
    let go: String = LEAVE.first { (option: (Part, String)) -> Bool in option.0 == leave }?.1 ?? PART[need: leave]
    return "\(come)到、\(go)走"
}

/// 幾個人，用的字跟表單上的膠囊一樣（例：三四個人）。表上沒有的照數字寫
func tripPeopleLine(_ n: Int) -> String {
    let found: (Int, String)? = PEOPLE.first { (option: (Int, String)) -> Bool in option.0 == n }
    return found?.1 ?? "\(n) 個人"
}

extension TripFormValue {
    /// 這個城市有沒有整理好的資料。還沒選城市就是沒有：不能直接問 cityHasPack(nil)，那是舊檔沒寫城市，會回有
    var hasPack: Bool {
        guard let city else { return false }
        return cityHasPack(city.key)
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
        kind: t.kindUnsaid == true ? nil : t.kind,
        staySpot: t.staySpot,
        city: t.cityNow
    )
}

/// 去哪、哪幾天那一段還沒選的
func missingDates(_ v: TripFormValue) -> [String] {
    var out: [String] = []
    if v.city == nil { out.append("去哪") }
    if (v.start ?? "").isEmpty { out.append("出發日") }
    if (v.days ?? 0) == 0 { out.append("回來那天") }
    return out
}

/// 幾點到、住哪、幾個人那一段還沒選的
func missingBasics(_ v: TripFormValue) -> [String] {
    var out: [String] = []
    if v.arrive == nil { out.append("第一天幾點到") }
    if v.leave == nil { out.append("最後一天幾點走") }
    // 住哪一帶只有首爾有
    if v.hasPack && !v.baseDone { out.append("住哪一帶") }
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
    if v.hasPack && !v.baseDone { return FormSpot.base }
    if (v.people ?? 0) == 0 { return FormSpot.people }
    return nil
}

/// 一個欄位：小標在上，內容在下
private struct FormField<Content: View>: View {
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

/// 開一趟先幫忙選到離時間時，題目旁邊寫的那句
private let ENDS_GUESS_NOTE: String = "先幫你選下午"

struct TripForm: View {
    @Environment(AppStore.self) private var store
    @Binding var value: TripFormValue
    let minStart: String
    let fallbackBase: BaseKey
    /// 開一趟的表單：只放必填的和跟誰去。false 是行程設定，多了住宿名稱、這趟有什麼不一樣、取名字、封面，沒有跟誰去，城市不能換
    let starting: Bool
    /// 第一次開一趟：還沒有哪一套平常的我可以講，不放跟誰去下面那行說明
    let first: Bool
    /// 放哪幾段。沒給就是全部
    let parts: Set<TripFormPart>
    /// 月曆上剛剛那一下沒選上的原因（太近、太遠）。選上了就清掉
    @State private var rangeNote: String?
    /// 剛剛手動改了住哪一帶，住宿的位置跟著拿掉了：講的那句
    @State private var stayGone: String?
    /// 改了住宿名稱，查到的位置跟著拿掉了：改成的那個名稱。跟現在的名稱一樣才講
    @State private var stayRenamed: String?

    init(
        value: Binding<TripFormValue>, minStart: String, fallbackBase: BaseKey, starting: Bool = false,
        first: Bool = false, parts: Set<TripFormPart> = TRIP_FORM_ALL
    ) {
        self._value = value
        self.minStart = minStart
        self.fallbackBase = fallbackBase
        self.starting = starting
        self.first = first
        self.parts = parts
    }

    /// 月曆點了一下：照 RadishCore 的 pickRange 算出發日和天數
    private func pick(_ iso: String) {
        let r: RangePick = pickRange(value.start, value.days, tapped: iso)
        rangeNote = r.note
        if r.note != nil {
            Haptic.notify(.warning)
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
                rangeField
                    .id(FormSpot.range)
            }
            if parts.contains(.ends) {
                arriveField
                    .id(FormSpot.arrive)
                leaveField
                    .id(FormSpot.leave)
            }
            if parts.contains(.stay) {
                if value.hasPack {
                    baseField
                        .id(FormSpot.base)
                } else if starting {
                    stayField
                }
                if !starting {
                    stayNameField
                }
            }
            if parts.contains(.people) {
                peopleField
                    .id(FormSpot.people)
            }
            if parts.contains(.style) {
                if starting {
                    kindField
                } else if value.hasPack {
                    // 這幾樣是挑地方的時候照的，沒資料的城市不挑
                    tweakField
                }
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
                DomyText("要去別的城市，開新的一趟。", .footnote, tone: .secondary)
            }
        }
    }

    /// 沒有整理好資料的城市：沒有哪一帶可以選，只留「查它在哪」
    private var stayField: some View {
        FormField("住的地方（可以不填）", strong: starting) {
            StayPickRow(value: $value, fallbackBase: fallbackBase, starting: true)
        }
    }

    /// 跟誰去：每一種有自己的一套平常的我（2026-12-10 多米：平常的我要分個人遊、親子遊、情侶、朋友多人）。
    /// 只有開一趟有，在第三步；整頁的說明已經講可以都不選，題目不再寫一次
    private var kindField: some View {
        FormField("跟誰去", strong: true) {
            ChipRow {
                ForEach(TripKind.allCases, id: \.self) { (k: TripKind) in
                    Chip(TRIP_KIND[need: k], selected: value.kind == k) {
                        if value.kind == k {
                            value.kind = nil
                            return
                        }
                        value.kind = k
                        // 還沒選人數（或上一次也是幫忙選的）：先幫忙選這種旅行通常的人數，人數那一格會寫「先幫你選的」
                        if value.people == nil || value.peopleGuess, let n = TRIP_KIND_PEOPLE[k] {
                            value.people = n
                            value.peopleGuess = true
                        }
                    }
                    .accessibilityIdentifier("kind-\(k.rawValue)")
                }
            }
            // 第一趟還沒有哪一套平常的我可以講，不放這行
            // 沒資料的城市從空白開始，不照哪一套排
            if !first && value.hasPack {
                DomyText(sentenceGlued(kindHelper), .footnote, tone: .secondary)
                    .accessibilityLabel(kindHelper)
                    .accessibilityIdentifier("kind-note")
            }
            // 幾個人在上一步，這裡看不到：跟著改了人數要講一聲
            if value.peopleGuess, let k = value.kind, let n = value.people, TRIP_KIND_PEOPLE[k] == n {
                DomyText("幾個人先幫你選「\(tripPeopleLine(n))」，回上一步可以改。", .footnote, tone: .secondary)
                    .accessibilityIdentifier("kind-people")
            }
        }
    }

    private var kindHelper: String {
        let now: String = TRIP_KIND[need: store.s.kind]
        guard let k = value.kind else { return "沒選就照現在的平常的我（\(now)）排。" }
        if k == store.s.kind || store.s.kindSettings[k] != nil {
            return "照「\(TRIP_KIND[need: k])」那一套平常的我排。"
        }
        return "「\(TRIP_KIND[need: k])」還沒設過，先照現在這一套排，之後在「我」的平常的我可以改。"
    }

    private var rangeField: some View {
        let start: String? = value.start
        let waiting: Bool = rangeStep(start, value.days) == .end
        let reach: ClosedRange<String>? =
            waiting ? start.map { (s: String) -> ClosedRange<String> in rangeReach(s) } : nil
        // 沒有小標：上面那一行自己會講下一下要點什麼（點出發那天、再點回來那天）
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            // 日期黏成一段，大字換行時「（四）」不會自己掉到下一行。念的照原字
            DomyText(
                nameGlued(rangeLine(start, value.days)).replacingOccurrences(of: "共 ", with: "共\u{00A0}"), .headline
            )
                .accessibilityLabel(rangeLine(start, value.days))
                .accessibilityIdentifier("trip-range")
            CalendarGrid(
                min: minStart, value: start, end: rangeEnd(start, value.days), reach: reach
            ) { (iso: String) in
                pick(iso)
            }
            // 只有剛剛那一下沒選上（太近、太遠）才講原因
            if let note = rangeNote {
                DomyText(note, .footnote, tone: .destructive)
                    .accessibilityIdentifier("trip-range-note")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // 外面清掉或換了日子（開好了、出發日過期被清掉、復原換趟）：剛剛那句原因不算了
        .onChange(of: value.start) { (_: String?, _: String?) in rangeNote = nil }
        .onChange(of: value.days) { (_: Int?, _: Int?) in rangeNote = nil }
    }

    /// 先幫忙選的（開一趟的下午）題目旁邊寫一句；自己點過任何一顆就不寫了
    private var arriveField: some View {
        FormField(
            "第一天幾點到", strong: starting,
            aside: value.arriveGuess && value.arrive != nil ? ENDS_GUESS_NOTE : nil, asideId: "arrive-guess"
        ) {
            ChipRow {
                ForEach(ARRIVE.indices, id: \.self) { (index: Int) in
                    let option: (Part, String) = ARRIVE[index]
                    Chip(option.1, selected: value.arrive == option.0) {
                        value.arrive = option.0
                        value.arriveGuess = false
                    }
                    .accessibilityIdentifier("arrive-\(option.0.rawValue)")
                }
            }
        }
    }

    private var leaveField: some View {
        FormField(
            "最後一天幾點走", strong: starting,
            aside: value.leaveGuess && value.leave != nil ? ENDS_GUESS_NOTE : nil, asideId: "leave-guess"
        ) {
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
        }
    }

    /// 這趟的設定只開這一段時，半頁的標題就是「幾個人」，不再放一次小標
    private var peopleField: some View {
        let alone: Bool = !starting && parts == [.people]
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
            }
        }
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
            DomyText("只改這一趟，不會動到「平常的我」裡存好的偏好。", .footnote, tone: .secondary)
        }
    }

    private var tweakNotes: some View {
        let picked: [Tweak] = TWEAKS.filter { (k: Tweak) -> Bool in value.tweaks.contains(k) }
        return VStack(alignment: .leading, spacing: T.Space.s1) {
            FieldLabel("這趟會改成")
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
                placeholder: value.hasPack ? "例如：明洞某某飯店" : "例如：某某飯店"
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
            DomyText("會顯示在「我」的我的旅行，這一趟旁邊。照片存在這支手機裡，不會上傳。", .footnote, tone: .secondary)
        }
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
