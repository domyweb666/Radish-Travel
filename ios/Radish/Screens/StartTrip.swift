// 開一趟：基本資料一頁填完（TripForm），按「幫我排」。
// 第一趟在表單下面多問四題偏好（存進「我」），第二趟起照「平常的我」。
// 最後一格「想怎麼玩」可以不填（線框 New-Form）：有填就先照表單排好，再把那句當第一句問 AI（AppStore.talkWish）；
// 沒接 AI、手機也聽不懂的時候不跳半頁，那句先存著，剛排好那張卡上有一行講。
// 「還沒填」和「幫我排」釘在分頁列上方（start-bar，2026-12-15），高度寫進 PinnedBarHeight 讓提示條讓開。
// 填到一半的放在 AppStore.startDraft，切分頁再回來還在。鍵盤出來時輸入框會被往上推，不會被蓋住。
// 2026-12-23：可以選首爾以外的城市。沒有整理好資料的從空白開始，不問偏好那四題和想怎麼玩，按鈕寫「開一趟」。
// 對應 mobile/src/screens/StartTrip.tsx。
import SwiftUI

enum Lean: String, CaseIterable {
    case street, local, famous, mix
}

/// TS 的 { label, food }
private struct LeanInfo {
    let label: String
    let food: [FoodKind: Int]
}

private let LEAN: [Lean: LeanInfo] = [
    .street: LeanInfo(label: "市場和路邊小吃為主", food: [.street: 3, .local: 2, .famous: 0, .fine: 0]),
    .local: LeanInfo(label: "在地人常去的小館為主", food: [.street: 1, .local: 3, .famous: 1, .fine: 0]),
    .famous: LeanInfo(label: "排隊名店也想吃", food: [.street: 1, .local: 2, .famous: 3, .fine: 1]),
    .mix: LeanInfo(label: "都來一點", food: [.street: 2, .local: 2, .famous: 2, .fine: 1]),
]
private let LEANS: [Lean] = [.street, .local, .famous, .mix]

/// 第一趟多問的四題（TS 的 Prefs）。nil 是那一題還沒動過
struct StartPrefs {
    var purposes: [Purpose]?
    var pace: Pace?
    var lean: Lean?
    var likes: [Cat]?
}

/// 開一趟填到一半的，放在 AppStore
struct StartDraft {
    var form: TripFormValue = blankForm()
    var prefs: StartPrefs = StartPrefs()
    /// 這是不是第一趟（要不要問四題）。進這一頁時定住，中間去平常的我改東西也不會變
    var first: Bool?
    /// 選好的出發日放到過期了：哪一天。畫面上要講
    var expired: String?
    /// 剛排好那張卡按「回去改條件」帶回來的：原本那一趟的代號（Trip.id）。
    /// 那一趟復原回來了，這份草稿就清掉（RadishApp.swift 的 DayWatch），下次開一趟不會看到上一趟的條件。
    /// 再排的時候靠它把那一趟打的勾帶過來（TripActions.swift 的 giveChecks）
    var from: String?
    /// 原本那一趟要先訂的每一站哪天去（bookVisits）。再排的時候，去的日期沒變的站才帶著「訂好了」
    var fromVisits: [String: String] = [:]
}

/// 可以選好幾個：點了會亮，再點一次取消。只放在白卡上（firstCard），所以沒選的用灰底
private struct Multi<K: Hashable>: View {
    let options: [(K, String)]
    let value: [K]
    let onChange: ([K]) -> Void

    private func toggle(_ k: K) {
        if value.contains(k) {
            onChange(value.filter { (x: K) -> Bool in x != k })
        } else {
            onChange(value + [k])
        }
    }

    var body: some View {
        ChipRow {
            ForEach(options.indices, id: \.self) { (index: Int) in
                let option: (K, String) = options[index]
                Chip(option.1, selected: value.contains(option.0), onSurface: true) {
                    toggle(option.0)
                }
            }
        }
    }
}

/// 一題：小標在上，選項在下（TS 的 Group；SwiftUI 已經有 Group，所以改名）
private struct PrefGroup<Content: View>: View {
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

/// 想怎麼玩那一格（線框 New-Form）：多行，正在打的時候右上角有「收鍵盤」。
/// 2026-12-15 從 TripForm.swift 搬過來：只有開一趟有，放在表單最後、「幫我排」上面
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
                .accessibilityIdentifier("start-wish-note")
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
            // 沒在打字時用能按的框色（C.controlBorder）：fieldBorder 對白底只有 1.5:1，看不出這裡可以打字
            .overlay(
                shape.strokeBorder(
                    focused ? C.accent : C.controlBorder,
                    lineWidth: focused ? T.Size.hairline * 1.5 : T.Size.hairline)
            )
            .accessibilityLabel("想怎麼玩（可以不填）")
            .accessibilityHint(helper)
            .accessibilityIdentifier("start-wish")
    }
}

struct StartTrip: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let goSettings: () -> Void
    /// 「還沒填」點了要捲到哪一格（FormSpot）。捲完放掉，下次點同一格還會捲
    @State private var scrollTarget: String? = nil
    /// 釘在下面那一條量到多高。切到別的分頁再回來，照這個寫回 PinnedBarHeight
    @State private var barHeight: CGFloat = 0

    init(goSettings: @escaping () -> Void) {
        self.goSettings = goSettings
    }

    private var form: TripFormValue {
        return store.startDraft.form
    }

    private var formBinding: Binding<TripFormValue> {
        return Binding<TripFormValue>(
            get: { store.startDraft.form },
            set: { (v: TripFormValue) in store.startDraft.form = v }
        )
    }

    private var first: Bool {
        return store.startDraft.first ?? !tuned
    }

    /// 進這一頁時定住是不是第一趟
    private func holdFirst() {
        if store.startDraft.first == nil {
            store.startDraft.first = !tuned
        }
    }

    /* 四題現在顯示的答案，按「幫我排」存的也是這一份。
       沒動過的：平常的我還沒設過就是一般的排法；填到一半跑去平常的我設了，就是那邊設的 */

    private var tuned: Bool {
        return store.s.settings.tuned
    }

    private var shownPurposes: [Purpose] {
        if let picked = store.startDraft.prefs.purposes { return picked }
        return tuned ? store.s.settings.purposes : []
    }

    private var shownPace: Pace {
        if let picked = store.startDraft.prefs.pace { return picked }
        return tuned ? store.s.settings.pace : Pace.mid
    }

    /// 平常的我設的吃法跟四種都對不上就是 nil，不動它
    private var shownLean: Lean? {
        if let picked = store.startDraft.prefs.lean { return picked }
        if !tuned { return Lean.local }
        let food: [FoodKind: Int] = store.s.settings.food
        return LEANS.first { (k: Lean) -> Bool in LEAN[need: k].food == food }
    }

    private var shownLikes: [Cat] {
        if let picked = store.startDraft.prefs.likes { return picked }
        if !tuned { return [] }
        let play: [Cat: Int] = store.s.settings.play
        return Cat.allCases.filter { (c: Cat) -> Bool in (play[c] ?? 0) > 0 }
    }

    /// 選的城市有沒有整理好的資料。沒有的從空白開始，不問挑地方才用得到的
    private var pack: Bool {
        return form.hasPack
    }

    private var missing: [String] {
        return missingOf(form)
    }

    /// 字數上限跟講的那一列一樣
    private var wishText: Binding<String> {
        return Binding<String>(
            get: { store.startDraft.form.wish },
            set: { (text: String) in store.startDraft.form.wish = String(text.prefix(TALK_MAX)) }
        )
    }

    /// 那一格下面一行：這句會怎樣。沒接 AI 不講成會有人照著改
    private var wishHelper: String {
        if form.wish.count >= TALK_MAX { return "最多 \(TALK_MAX) 個字，後面打的不會留。" }
        return store.aiOn ? "排好後再請 AI 照這句改。" : "沒接 AI，這句先存著。"
    }

    /// 選好的出發日已經過了（選了今天，放過午夜才按）：不排，請他重選
    private func rejectPast(_ start: String) {
        Haptic.notify(.error)
        store.startDraft.form.start = nil
        store.startDraft.expired = start
        store.say("你選的 \(fmtDay(start))已經過了，行程還沒排。重選一次出發日。")
        jump()
    }

    /// 捲到第一個還沒填的必填欄位
    private func jump() {
        guard let spot = missingSpot(form) else { return }
        scrollTarget = spot
        // Screen 只在值變了才捲：等它捲完放掉，下次點同一格還會捲
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(T.Motion.transition))
            if scrollTarget == spot {
                scrollTarget = nil
            }
        }
    }

    private func go() {
        // 先定住：下面會把 tuned 變成 true
        holdFirst()
        store.refreshToday()
        guard let start = form.start, !start.isEmpty,
            let days = form.days, days != 0,
            let arrive = form.arrive,
            let leave = form.leave,
            let people = form.people, people != 0
        else { return }
        if start < store.today {
            rejectPast(start)
            return
        }
        Haptic.notify(.success)
        // 沒資料的城市沒問那四題，不能當成答過了
        let hasPack: Bool = pack
        let isFirst: Bool = first && hasPack
        let wasTuned: Bool = tuned
        let purposes: [Purpose] = shownPurposes
        let pace: Pace = shownPace
        let lean: Lean? = shownLean
        let likes: [Cat] = shownLikes
        let filled: TripFormValue = form
        let from: String? = store.startDraft.from
        let visits: [String: String] = store.startDraft.fromVisits
        let wish: String? = hasPack ? cleanWish(filled.wish) : nil
        // 沒寫 undoable，提示條不放「復原」；換了一趟，act 照樣會留一步。
        // 有寫那句的話，同一下可能還要升半頁，兩個動畫不要撞在一起
        store.act(animated: wish == nil) { (d: inout AppState) -> String? in
            // 選的那一種有沒有自己的一套平常的我（要在換過去之前看）。沒有的是照現在這一套抄的，不講成「那一套」
            var own: Bool = false
            if let k = filled.kind {
                own = k == d.kind || d.kindSettings[k] != nil
                // 先換成那一種的平常的我，下面照那一套排
                switchKind(&d, k)
            }
            if isFirst {
                var play: [Cat: Int] = [:]
                for k in likes {
                    play[k] = wasTuned ? (d.settings.play[k] ?? 1) : 1
                }
                d.settings.purposes = purposes
                d.settings.pace = pace
                if let lean { d.settings.food = LEAN[need: lean].food }
                d.settings.play = play
                d.settings.tuned = true
            }
            var draft: TripDraft = TripDraft(
                tweaks: hasPack ? filled.cleanTweaks : nil, base: filled.base,
                stayName: filled.cleanStayName, name: filled.cleanName, cover: filled.cover,
                start: start, days: days, arrive: arrive, leave: leave, people: people,
                kind: filled.kind ?? d.kind, staySpot: filled.cleanStaySpot
            )
            draft.setCity(filled.city)
            // 以前收起來的旅行裡去過的，這趟往後排；一個都沒有就是第一次來，熱門的先排
            // 放在「下次再來」的先排
            let want: Set<String> = wantedIds(d, sameTrip: from != nil)
            var trip: Trip = generate(draft, d.settings, visited: visitedOf(d.baskets), want: want)
            let wantedSaid: String = settleWanted(&d, &trip, want)
            trip.planTweaks = draft.tweaks ?? []
            trip.wish = wish
            // 沒選跟誰去：照現在那一套排，但不講成使用者選的（TripKind.swift 的 saidKind）
            trip.kindUnsaid = filled.kind == nil ? true : nil
            // 回去改條件再排的是同一趟，打的勾帶過來（要先訂的只帶去的日期沒變的）；開新的一趟是空的
            giveChecks(&d, to: trip, from: from, visits: visits)
            d.trip = trip
            d.chat = []
            d.settingsDirty = false
            d.debugDay = nil
            if !hasPack { return "開好了，從加一站開始。" }
            // 第一趟剛答完四題、選的那一種還沒有自己的一套：只說排好了
            if let k = filled.kind, own, !isFirst {
                return "排好了，照「\(TRIP_KIND[need: k])」那一套平常的我排的。" + wantedSaid
            }
            return "排好了。" + wantedSaid
        }
        store.startDraft = StartDraft()
        // 行程已經有了，再問那句。送不送得出去都不影響行程
        if store.talkWish() {
            if store.talkStage == TalkStage.wishHeld(WishHold.noAI) {
                // 沒接 AI、手機也聽不懂：不跳半頁，第一眼就是行程。那句先存著，剛排好那張卡上有一行講
                store.talkDismiss()
            } else {
                // 要先同意、沒網路、句數用完、送出去了：照舊升半頁講清楚
                sheets.open(.reply)
            }
        }
    }

    var body: some View {
        Screen("開一趟", scrollTo: scrollTarget, actions: { TopActions() }) {
            VStack(alignment: .leading, spacing: T.Space.s5) {
                TripForm(
                    value: formBinding, minStart: store.today, fallbackBase: store.s.settings.base,
                    starting: true, first: first)
                // 第二趟起照哪一套平常的我排，跟誰去下面那行已經講了，這裡不再寫一次
                if first && pack {
                    firstCard
                }
                if pack {
                    WishField(text: wishText, helper: wishHelper)
                }
                extras
            }
        }
        // 「還沒填」和「幫我排」釘在分頁列上方，表單捲到哪都看得到。鍵盤出來時收起來，不擋正在打的那一格
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !KeyboardStage.shared.up {
                bar
            }
        }
        // 清掉之後（開好了、匯入）也要重新定
        .onChange(of: store.startDraft.first == nil, initial: true) { (_: Bool, _: Bool) in
            holdFirst()
        }
        .onDisappear {
            pin(0, on: false)
        }
    }

    /// 釘在下面那一條多高，告訴提示條（PinnedBarHeight）：提示條要讓到它上面。on 是 false 就是那一條不在了
    private func pin(_ height: CGFloat, on: Bool) {
        let bar: PinnedBarHeight = PinnedBarHeight.shared
        bar.height = on ? height : 0
        bar.tab = on ? TabKey.trip : nil
    }

    private var firstCard: some View {
        Card {
            DomyText("第一次排，多問四題（可以不選）", .headline)
            // 題跟題 20，比題目裡面的空大，一天排多少那句才看得出是上一題的
            VStack(alignment: .leading, spacing: T.Space.s5) {
                purposeGroup
                paceGroup
                leanGroup
                likesGroup
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("start-first")
    }

    private var purposeGroup: some View {
        let options: [(Purpose, String)] = Purpose.allCases.map { (k: Purpose) -> (Purpose, String) in
            return (k, PURPOSE[need: k])
        }
        return PrefGroup("旅行回來，你希望怎樣？可以選好幾個") {
            Multi<Purpose>(options: options, value: shownPurposes) { (v: [Purpose]) in
                store.startDraft.prefs.purposes = v
            }
        }
    }

    /// 三顆排一列，選中的那一顆下面一行寫一天會排多少
    private var paceGroup: some View {
        PrefGroup("一天想排多滿") {
            ChipRow {
                ForEach(PACES, id: \.self) { (k: Pace) in
                    Chip(PACE_TEXT[need: k].name, selected: shownPace == k, onSurface: true) {
                        store.startDraft.prefs.pace = k
                    }
                    .accessibilityIdentifier("pace-\(k.rawValue)")
                }
            }
            DomyText("\(PACE_TEXT[need: shownPace].note)。", .footnote, tone: .secondary)
                // 膠囊下面本來就有 4 的點擊空間，扣掉才是 8
                .padding(.top, -T.Space.s1)
        }
    }

    private var leanGroup: some View {
        PrefGroup("吃的方面，比較偏哪一種") {
            ChipRow {
                ForEach(LEANS, id: \.self) { (k: Lean) in
                    Chip(LEAN[need: k].label, selected: shownLean == k, onSurface: true) {
                        store.startDraft.prefs.lean = k
                    }
                    .accessibilityIdentifier("lean-\(k.rawValue)")
                }
            }
        }
    }

    private var likesGroup: some View {
        let options: [(Cat, String)] = Cat.allCases.map { (k: Cat) -> (Cat, String) in
            return (k, CAT[need: k])
        }
        return PrefGroup("喜歡做什麼？可以選好幾個") {
            Multi<Cat>(options: options, value: shownLikes) { (v: [Cat]) in
                store.startDraft.prefs.likes = v
            }
        }
    }

    /// 釘在分頁列上方的那一條：出發日過期的那句、還沒填什麼（點了捲過去）、幫我排
    private var bar: some View {
        let lack: [String] = missing
        // 這兩行字都靠左：兩行時置中會變成第一行滿版、第二行縮在中間，看起來像兩種對齊
        return VStack(spacing: T.Space.s1) {
            if let past = store.startDraft.expired, form.start == nil {
                DomyText("你選的 \(fmtDay(past))已經過了，行程還沒排。重選一次出發日。", .footnote, tone: .destructive)
                    .fillLeading()
                    .accessibilityIdentifier("start-expired")
            }
            if !lack.isEmpty {
                // 欄位多的時候要換行，DomyButton 只有一行，所以自己組
                Button {
                    Haptic.select()
                    jump()
                } label: {
                    DomyText("還沒填：\(lack.joined(separator: "、"))", .footnote, tone: .secondary)
                        .fillLeading()
                        .frame(minHeight: T.Size.touch)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityHint("點了捲到還沒填的那一格")
                .accessibilityIdentifier("start-missing")
            }
            DomyButton(pack ? "幫我排" : "開一趟", disabled: !lack.isEmpty, fullWidth: true) {
                go()
            }
            .accessibilityIdentifier("start-go")
        }
        .padding(.horizontal, T.Size.screenMargin)
        .padding(.vertical, T.Space.s2)
        .frame(maxWidth: .infinity)
        .background(C.canvas)
        // 上緣淡出：捲到這一條底下的字不會一刀切
        .overlay(alignment: .top) {
            LinearGradient(colors: [C.canvas.opacity(0), C.canvas], startPoint: .top, endPoint: .bottom)
                .frame(height: T.Space.s4)
                .offset(y: -T.Space.s4)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("start-bar")
        .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.height } action: { (h: CGFloat) in
            barHeight = h
            pin(h, on: true)
        }
        .onAppear {
            pin(barHeight, on: true)
        }
        .onDisappear {
            pin(0, on: false)
        }
    }

    /// 表單最下面不常用的幾顆：先去改平常的我、拿回剛剛那一趟、回原本那一趟
    @ViewBuilder
    private var extras: some View {
        if !first || store.undoTrip != nil || store.s.shelf.first != nil {
            VStack(spacing: T.Space.s2) {
                if !first {
                    DomyButton("先去改平常的我", variant: .plain, fullWidth: true) {
                        goSettings()
                    }
                    .accessibilityIdentifier("start-settings")
                }
                undoButton
                backButton
            }
        }
    }

    /// 按鈕上講是哪一趟，只寫出發日（例：12/23）：名字加星期一行放不下會被切。名字和星期給 VoiceOver 念
    private func shortDay(_ trip: Trip) -> String {
        let text: String = fmtDay(trip.start)
        return text.components(separatedBy: "（").first ?? text
    }

    /// 剛拿掉的那一版、剛收進去過的旅行的那一趟：提示條過了，這裡還拿得回來
    @ViewBuilder
    private var undoButton: some View {
        if let trip = store.undoTrip {
            DomyButton(
                "復原，拿回 \(shortDay(trip)) 那趟",
                variant: .plain,
                fullWidth: true,
                label: "復原，拿回「\(tripTitle(trip))・\(fmtDay(trip.start))出發」"
            ) {
                store.undo()
            }
            .accessibilityIdentifier("start-undo")
        }
    }

    /// 從我的旅行按開新的一趟進來的：原本那趟在「其他排好的」最上面，可以直接回去
    @ViewBuilder
    private var backButton: some View {
        if let back = store.s.shelf.first {
            let backId: String = back.id
            DomyButton(
                "不排了，回 \(shortDay(back.trip)) 那趟",
                variant: .plain,
                fullWidth: true,
                label: "不排了，回「\(tripTitle(back.trip))・\(fmtDay(back.trip.start))出發」"
            ) {
                store.act(undoable: true) { (d: inout AppState) -> String? in
                    return openShelved(&d, backId)
                }
            }
            .accessibilityIdentifier("start-back")
        }
    }
}
