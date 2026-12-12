// 一趟的基本資料，一頁填完：去哪、哪天去哪天回來、幾點到幾點走、幾個人、住哪、名稱、封面。
// 出發和回來都在月曆上點（QC-0013 #104）：第一下出發日、第二下回來那天，存的還是出發日＋天數。
// 開一趟時填一次，排好之後在「行程設定」可以回來改。用講的改行程時 AI 也看得到這些。
// 對應 mobile/src/components/TripForm.tsx。
import SwiftUI

private let ARRIVE: [(Part, String)] = [(.am, "中午前"), (.pm, "下午"), (.eve, "晚上")]
private let LEAVE: [(Part, String)] = [(.am, "上午"), (.pm, "下午"), (.eve, "晚上")]
private let PEOPLE: [(Int, String)] = [(1, "我一個人"), (2, "兩個人"), (4, "三四個人")]
/// TS 是 Object.keys(HOTEL)，順序是 C、D、G、I，跟 BaseKey 宣告的順序一樣
private let BASES: [BaseKey] = BaseKey.allCases
private let COVER_H: CGFloat = T.Size.heroButton * 2  // domy-ignore: 封面照的高度，只有這裡用
private let STAY_NAME_MAX: Int = 40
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
}

extension TripFormValue {
    /// TS 的 form.stayName.trim() || undefined
    var cleanStayName: String? {
        let text: String = stayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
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
        kind: t.kind
    )
}

/// 還沒填的必填欄位，用來告訴使用者為什麼還不能按
func missingOf(_ v: TripFormValue) -> [String] {
    var out: [String] = []
    if (v.start ?? "").isEmpty { out.append("出發日") }
    if (v.days ?? 0) == 0 { out.append("回來那天") }
    if v.arrive == nil { out.append("第一天幾點到") }
    if v.leave == nil { out.append("最後一天幾點走") }
    if (v.people ?? 0) == 0 { out.append("幾個人") }
    if !v.baseDone { out.append("住哪一帶") }
    return out
}

/// 一個欄位：小標在上，內容在下
private struct FormField<Content: View>: View {
    let label: String
    @ViewBuilder var content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            FieldLabel(label)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 想怎麼玩那一格（線框 New-Form）：多行，正在打的時候右上角有「收鍵盤」
private struct WishField: View {
    @Binding var text: String
    let helper: String
    @FocusState private var focused: Bool

    init(text: Binding<String>, helper: String) {
        self._text = text
        self.helper = helper
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            HStack(alignment: .center, spacing: T.Space.s2) {
                DomyText("想怎麼玩（可以不填）", .subheadline, weight: .semibold)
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
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var input: some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
        let hint: Text = Text("例如：想去弘大和聖水逛街，晚上吃烤肉").foregroundStyle(C.textSecondary)
        return TextField("", text: $text, prompt: hint, axis: .vertical)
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
            .overlay(
                shape.strokeBorder(
                    focused ? C.accent : C.fieldBorder,
                    lineWidth: focused ? T.Size.hairline * 1.5 : T.Size.hairline)
            )
            .accessibilityLabel("想怎麼玩（可以不填）")
            .accessibilityHint(helper)
            .accessibilityIdentifier("start-wish")
    }
}

struct TripForm: View {
    @Environment(AppStore.self) private var store
    @Binding var value: TripFormValue
    let minStart: String
    let fallbackBase: BaseKey
    /// 要不要放「想怎麼玩」那一格。開一趟放，行程設定不放
    let showWish: Bool
    /// 月曆上剛剛那一下沒選上的原因（太近、太遠）。選上了就清掉
    @State private var rangeNote: String?

    init(value: Binding<TripFormValue>, minStart: String, fallbackBase: BaseKey, showWish: Bool = false) {
        self._value = value
        self.minStart = minStart
        self.fallbackBase = fallbackBase
        self.showWish = showWish
    }

    /// 字數上限跟講的那一列一樣
    private var wishText: Binding<String> {
        return Binding<String>(
            get: { value.wish },
            set: { (text: String) in value.wish = String(text.prefix(TALK_MAX)) }
        )
    }

    /// 那一格下面：誰排、什麼時候會送出去、沒送成會怎樣
    private var wishHelper: String {
        if value.wish.count >= TALK_MAX { return "最多 \(TALK_MAX) 個字，後面打的不會留。" }
        if !store.aiOn { return "現在沒有接 AI：行程照下面選的排，這句先留著，之後可以再送。" }
        var out: String = "行程先由手機照下面選的排好，再把這句送給 AI 照著改。"
        if !store.aiAgreedHere { out += "送之前會先問你。" }
        return out + "沒送成的話，這句會留著。"
    }

    /// 月曆下面那行：剛剛沒選上的原因，或下一下要點什麼
    private var rangeHelper: String {
        if let note = rangeNote { return note }
        switch rangeStep(value.start, value.days) {
        case .end:
            return "一趟 \(TRIP_DAYS_MIN) 到 \(TRIP_DAYS_MAX) 天。點比出發日早的日子，就改成從那天出發。"
        case .start:
            if rangeEnd(value.start, value.days) != nil { return "要改日子的話，再點一下就從出發日重新選。" }
            return "先點出發那天，再點回來那天。"
        }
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

    private var baseNote: String {
        let head: String = "每天的路線會從住的地方出發、再回來。"
        if value.baseDone && value.base == nil {
            return head + "還沒決定的話，先當作住\(HOTEL[need: fallbackBase].n)。"
        }
        return head
    }

    private var stayNameText: Binding<String> {
        return Binding<String>(
            get: { value.stayName },
            set: { (text: String) in value.stayName = String(text.prefix(STAY_NAME_MAX)) }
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
            whereField
            if showWish {
                kindField
                WishField(text: wishText, helper: wishHelper)
            }
            rangeField
            arriveField
            leaveField
            peopleField
            baseField
            tweakField
            stayNameField
            nameField
            coverField
        }
    }

    private var whereField: some View {
        FormField("去哪") {
            ChipRow {
                Chip("首爾", selected: true)
            }
            DomyText("現在只有首爾，其他城市之後開放。", .footnote, tone: .secondary)
        }
    }

    /// 跟誰去：每一種有自己的一套平常的我（2026-12-10 多米：平常的我要分個人遊、親子遊、情侶、朋友多人）
    private var kindField: some View {
        FormField("跟誰去（可以不選）") {
            ChipRow {
                ForEach(TripKind.allCases, id: \.self) { (k: TripKind) in
                    Chip(TRIP_KIND[need: k], selected: value.kind == k) {
                        if value.kind == k {
                            value.kind = nil
                            return
                        }
                        value.kind = k
                        // 還沒選人數的話，先幫忙填這種旅行通常的人數
                        if value.people == nil, let n = TRIP_KIND_PEOPLE[k] {
                            value.people = n
                        }
                    }
                    .accessibilityIdentifier("kind-\(k.rawValue)")
                }
            }
            DomyText(kindHelper, .footnote, tone: .secondary)
        }
    }

    private var kindHelper: String {
        let now: String = TRIP_KIND[need: store.s.kind]
        guard let k = value.kind else { return "沒選就照現在的平常的我（\(now)）排。" }
        if k == store.s.kind || store.s.kindSettings[k] != nil {
            return "照「\(TRIP_KIND[need: k])」那一套平常的我排。"
        }
        return "「\(TRIP_KIND[need: k])」還沒設過，先照現在這一套排，之後在「我」裡可以改。"
    }

    private var rangeField: some View {
        let start: String? = value.start
        let waiting: Bool = rangeStep(start, value.days) == .end
        let reach: ClosedRange<String>? =
            waiting ? start.map { (s: String) -> ClosedRange<String> in rangeReach(s) } : nil
        return FormField("哪天出發、哪天回來") {
            DomyText(rangeLine(start, value.days), .headline)
                .accessibilityIdentifier("trip-range")
            CalendarGrid(
                min: minStart, value: start, end: rangeEnd(start, value.days), reach: reach
            ) { (iso: String) in
                pick(iso)
            }
            DomyText(rangeHelper, .footnote, tone: rangeNote != nil ? .destructive : .secondary)
                .accessibilityIdentifier("trip-range-note")
        }
        // 外面清掉或換了日子（開好了、出發日過期被清掉、復原換趟）：剛剛那句原因不算了
        .onChange(of: value.start) { (_: String?, _: String?) in rangeNote = nil }
        .onChange(of: value.days) { (_: Int?, _: Int?) in rangeNote = nil }
    }

    private var arriveField: some View {
        FormField("第一天幾點到") {
            ChipRow {
                ForEach(ARRIVE.indices, id: \.self) { (index: Int) in
                    let option: (Part, String) = ARRIVE[index]
                    Chip(option.1, selected: value.arrive == option.0) {
                        value.arrive = option.0
                    }
                    .accessibilityIdentifier("arrive-\(option.0.rawValue)")
                }
            }
        }
    }

    private var leaveField: some View {
        FormField("最後一天幾點走") {
            ChipRow {
                ForEach(LEAVE.indices, id: \.self) { (index: Int) in
                    let option: (Part, String) = LEAVE[index]
                    Chip(option.1, selected: value.leave == option.0) {
                        value.leave = option.0
                    }
                    .accessibilityIdentifier("leave-\(option.0.rawValue)")
                }
            }
        }
    }

    private var peopleField: some View {
        FormField("幾個人去") {
            ChipRow {
                ForEach(PEOPLE.indices, id: \.self) { (index: Int) in
                    let option: (Int, String) = PEOPLE[index]
                    Chip(option.1, selected: value.people == option.0) {
                        value.people = option.0
                    }
                    .accessibilityIdentifier("people-\(option.0)")
                }
            }
        }
    }

    private var baseField: some View {
        FormField("住哪一帶") {
            ChipRow {
                ForEach(BASES, id: \.self) { (k: BaseKey) in
                    Chip(HOTEL[need: k].n, selected: value.baseDone && value.base == k) {
                        value.base = k
                        value.baseDone = true
                    }
                    .accessibilityIdentifier("base-\(k.rawValue)")
                }
                Chip("還沒決定", selected: value.baseDone && value.base == nil) {
                    value.base = nil
                    value.baseDone = true
                }
                .accessibilityIdentifier("base-none")
            }
            DomyText(baseNote, .footnote, tone: .secondary)
        }
    }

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

    private var stayNameField: some View {
        DomyTextField(
            "住宿名稱（可以不填）",
            text: stayNameText,
            placeholder: "例如：明洞某某飯店",
            helper: "先記著，還不會用它算路線。路線照上面選的那一帶估。"
        )
    }

    private var nameField: some View {
        DomyTextField(
            "幫這趟取個名字（可以不填）",
            text: nameText,
            placeholder: "例如：跟媽媽的首爾",
            helper: "不填的話就叫「首爾幾天」。"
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
            DomyText("會顯示在「旅行」分頁這一趟的旁邊。照片存在這支手機裡，不會上傳。", .footnote, tone: .secondary)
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
