// 開一趟：拆成三步，一步一屏（介面重新規劃片 6，2026-12-24），每個城市都一樣（2026-12-26，.vibe/每個城市拉齊-施工規格.md 第四步）。
//   1. 去哪、哪幾天　2. 幾點到、住哪、幾個人　3. 這趟的事（跟誰去可複選、這趟特別想要的）
// 外框（圓點、返回、釘在下面的按鈕）在 StartSteps.swift，前兩步的欄位在 Components/TripForm.swift（TripFormPart）。
// 第二步的四題先給一個答案（到離先選下午、住哪先當還沒決定、兩個人），不確定的可以直接按下一步；幫忙選的旁邊會寫。
// 按「幫我排」：叫得到 AI（store.wholeOn）先開一趟空的，再請 AI 排整趟（AppStore+WholePlan.swift）。
// 叫不到的，首爾用手機的規則排（RadishCore 的 phonePlan），卡上寫明是手機排的；別的城市開空白的並講原因。
// 首爾排完再把「特別想要的」那句當第一句問（AppStore.talkWish）；沒接 AI、手機也聽不懂就不跳半頁，那句先存著。
// 放在「下次再來」的站這趟會先排（RadishCore 的 WantedStops.swift），第三步最上面講一聲。
// 填到一半的（含走到第幾步）放在 AppStore.startDraft，切分頁、按返回再回來都還在。
// 第三步的選牌、步調和吃的膠囊 2026-12-26 退場。舊存檔選牌選到一半的，前兩步和那句帶進表單，留下的牌進下次再來（bringBack）。
// 2026-12-26：第一趟之前先蓋滿整頁做一張旅行牌（Components/TravelDoor.swift、TravelCard/），跳過就直接開一趟、不再自動問；
// 第一步最上面一直放那張小牌，點了改。答案寫進平常的我，叫不叫得到 AI、哪個城市都一樣。
// 對應 mobile/src/screens/StartTrip.tsx。
import SwiftUI
import UIKit

/// 第二步「幾個人」先幫忙選的數字（兩個人）
private let START_PEOPLE_GUESS: Int = 2

/// 排好之後改這些條件的地方，畫面上叫什麼（詞彙表 2026-12-24）
private let SETTINGS_NAME: String = "這趟的設定"

/// 開一趟填到一半的，放在 AppStore
struct StartDraft {
    var form: TripFormValue = blankForm()
    /// 選好的出發日放到過期了：哪一天。畫面上要講
    var expired: String?
    /// 剛排好那張卡按「回去改條件」帶回來的：原本那一趟的代號（Trip.id）。
    /// 那一趟復原回來了，這份草稿就清掉（RadishApp.swift 的 DayWatch），下次開一趟不會看到上一趟的條件。
    /// 再排的時候靠它把那一趟打的勾帶過來（TripActions.swift 的 giveChecks）
    var from: String?
    /// 原本那一趟要先訂的每一站哪天去（bookVisits）。再排的時候，去的日期沒變的站才帶著「訂好了」
    var fromVisits: [String: String] = [:]
    /// 走到第幾步（從 1 算）。跟著草稿留著，切分頁再回來還在同一步
    var step: Int = 1
    /// 舊存檔選牌選到一半的，剛剛把留下的牌放進下次再來：講的那一句
    var rescued: String?
}

/// 一題：題目在上，選項在下（TS 的 Group；SwiftUI 已經有 Group，所以改名）。題目的字級跟 TripForm 開一趟那幾題一樣
private struct PrefGroup<Content: View>: View {
    let label: String
    @ViewBuilder var content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(label, .headline)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 第三步最後那一格：這趟特別想要的。多行，正在打的時候右上角有「收鍵盤」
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

struct StartTrip: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    /// 還沒選的那一格要捲到哪（FormSpot）。捲完放掉，下次點同一格還會捲
    @State private var scrollTarget: String? = nil
    /// 按了下一步但這一步還有沒選的：下面那一條寫缺什麼。選好了就收掉
    @State private var nagged: Bool = false
    /// 旅行牌開著的那一次
    @State private var travel: TravelOpen? = nil
    /// 第一步上面那張小牌在哪，旅行牌收掉時縮過去
    @State private var travelSpot: TravelSpot = TravelSpot()

    init() {}

    private var form: TripFormValue {
        return store.startDraft.form
    }

    private var formBinding: Binding<TripFormValue> {
        return Binding<TripFormValue>(
            get: { store.startDraft.form },
            set: { (v: TripFormValue) in store.startDraft.form = v }
        )
    }

    /// 選的城市有沒有整理好的資料（還沒選也是沒有）。叫不到 AI 時，有的手機能排，沒有的從空白開始
    private var pack: Bool {
        return form.hasPack  // city-ok: 叫不到 AI 時手機排不排得了，三步每個城市都一樣
    }

    /* ---------- 旅行牌 ---------- */

    /// 第一趟之前該自動跳出來了。要真的看著這一頁、沒有別的半頁開著才跳，不然會蓋到別的分頁上
    private var asksTravel: Bool {
        return TravelGate.auto && nav.tab == .trip && nav.trip.isEmpty && sheets.req == nil && needsTravelCard(store.s)
    }

    /// 自動跳的那一次不演滑上來：一打開看到的就是它，不會先閃一下月曆
    private func askTravel() {
        guard asksTravel, travel == nil else { return }
        var quick: Transaction = Transaction()
        quick.disablesAnimations = true
        withTransaction(quick) {
            travel = TravelOpen(store)
        }
    }

    /* ---------- 第幾步 ---------- */

    /// 叫得到 AI：按「幫我排」是請 AI 排整趟，哪個城市都一樣
    private var whole: Bool {
        return store.wholeOn
    }

    /// 每個城市都是三步
    private let stepCount: Int = 3

    /// 現在在第幾步
    private var step: Int {
        return max(1, min(store.startDraft.step, stepCount))
    }

    /// 這一步還沒選的必選項目
    private func missing(_ now: Int) -> [String] {
        switch now {
        case 1: return missingDates(form)
        case 2: return missingBasics(form)
        default: return []
        }
    }

    private func title(_ now: Int) -> String {
        switch now {
        case 1: return "要去哪、哪幾天？"
        case 2: return pack ? "幾點到、住哪一帶？" : "幾點到、住哪裡？"
        default: return "跟誰去、特別想要什麼？"
        }
    }

    /// 大標下面那一行。叫不到 AI 的先講清楚按了會怎樣
    private func note(_ now: Int) -> String {
        switch now {
        case 1:
            // 叫不到 AI 時，手機排不排得了要看選了哪裡
            if form.city == nil && !whole { return "先選去哪和日期。開好隨時能改。" }
            return (pack || whole) ? "回答三題，幫你把整趟排好。排完隨時能改。" : "回答三題就開好。開好隨時能改。"
        case 2:
            return "不確定的先不用改，之後在「\(SETTINGS_NAME)」補。"
        default:
            if whole { return "兩樣都可以跳過。跳過就照「平常的我」排。" }
            if pack { return "現在沒接 AI，會用手機裡的資料照「平常的我」排。這一頁寫的先記在這趟。" }
            return "現在沒接 AI，會先開一趟空的，站由你自己加。這一頁寫的先記在這趟，接上 AI 再按「幫我排」。"
        }
    }

    /// 第一步沒有返回
    private func backAction(_ now: Int) -> (() -> Void)? {
        if now <= 1 { return nil }
        return { back() }
    }

    private func back() {
        Haptic.select()
        nagged = false
        store.startDraft.step = max(1, step - 1)
    }

    /// 下一步。這一步還有沒選的就不走，講缺什麼
    private func next() {
        let now: Int = step
        if !missing(now).isEmpty {
            nag()
            return
        }
        if now == 1 {
            store.refreshToday()
            if let start = form.start, start < store.today {
                rejectPast(start)
                return
            }
            guessBasics()
        }
        Haptic.select()
        nagged = false
        store.startDraft.step = now + 1
    }

    /// 第二步的四題先給一個答案，不確定的可以直接按下一步。已經選過的不動。
    /// 到離時間、人數旁邊會寫是先幫忙選的；住哪先當「還沒決定」，下面那行自己會講先當作住哪
    private func guessBasics() {
        var f: TripFormValue = store.startDraft.form
        if f.arrive == nil {
            f.arrive = Part.pm
            f.arriveGuess = true
        }
        if f.leave == nil {
            f.leave = Part.pm
            f.leaveGuess = true
        }
        if f.hasPack && !f.baseDone {  // city-ok: 住哪一帶只有首爾有分區
            f.baseDone = true
        }
        if f.people == nil {
            f.people = START_PEOPLE_GUESS
            f.peopleGuess = true
        }
        store.startDraft.form = f
    }

    /// 這一步還有沒選的：下面那一條寫出來、念出來，捲到那一格
    private func nag() {
        let lack: [String] = missing(step)
        Haptic.notify(.warning)
        nagged = true
        UIAccessibility.post(notification: .announcement, argument: "還沒選：\(lack.joined(separator: "、"))")
        jump()
    }

    /// 排之前發現前面有沒選的（草稿是別處帶進來的才會）：回那一步講缺什麼
    private func backTo(_ target: Int) {
        store.startDraft.step = target
        nag()
    }

    /// 放在「下次再來」、這趟會先排的站名。跟 go() 記在這趟上的是同一份（wantedSeeds）。
    /// 叫不到 AI 時手機只認得資料包裡的，別的城市手機不排，就不講會先排
    private var wantedNames: [String] {
        guard let city = form.city, !store.s.seeds.isEmpty, whole || pack else { return [] }
        var draft: TripDraft = TripDraft(
            start: form.start ?? store.today, days: max(form.days ?? 1, 1), arrive: .am, leave: .pm, people: 1)
        draft.setCity(city)
        let seeds: [Seed] = wantedSeeds(store.s, blankTrip(draft), sameTrip: store.startDraft.from != nil)
        if whole { return seeds.map { (x: Seed) -> String in x.n } }
        let known: Set<String> = wantedPack(store.s, seeds.map { (x: Seed) -> String in x.id })
        return seeds.filter { (x: Seed) -> Bool in known.contains(x.stop?.id ?? "") }.map { (x: Seed) -> String in x.n }
    }

    /// 只講會先排，排不排得進去要排了才知道
    private func wantedText(_ names: [String]) -> String {
        let quoted: [String] = names.map { (n: String) -> String in "「\(n)」" }
        let what: String = names.count <= 2 ? quoted.joined(separator: "、") : " \(names.count) 站"
        return "放在「下次再來」的\(what)這趟會先排。排不進去的還留著。"
    }

    /// 選好的出發日已經過了（選了今天，放過午夜才按）：不排，回第一步請他重選
    private func rejectPast(_ start: String) {
        Haptic.notify(.error)
        store.startDraft.form.start = nil
        store.startDraft.expired = start
        store.startDraft.step = 1
        store.say("你選的 \(fmtDay(start))已經過了，這趟還沒排。重選一次出發日。")
        jump()
    }

    /// 捲到第一個還沒選的必選欄位
    private func jump() {
        guard let spot = missingSpot(form) else { return }
        scrollTarget = spot
        // 外框只在值變了才捲：等它捲完放掉，下次點同一格還會捲
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(T.Motion.transition))
            if scrollTarget == spot {
                scrollTarget = nil
            }
        }
    }

    /* ---------- 舊存檔：選牌選到一半的 ---------- */

    /// 選牌退場之前選到一半的人：留下的牌先放進下次再來（放好才清掉那一份），再把前兩步和想要的那句帶進表單，城市設首爾。
    /// 這次已經開始填了就不蓋掉。出發日過了的，牌照樣救，回第一步請他重選日期
    private func bringBack() {
        guard let saved = store.s.startCards else { return }
        store.refreshToday()
        var count: Int = 0
        store.act(animated: false) { (d: inout AppState) -> String? in
            count = rescueCards(&d)
            return nil
        }
        let now: StartDraft = store.startDraft
        if now.step == 1 && now.from == nil && now.expired == nil && now.form == blankForm() {
            let past: Bool = saved.draft.start < store.today
            var f: TripFormValue = blankForm()
            f.city = SEOUL_CITY  // city-ok: 選牌只有首爾有過，舊檔一定是首爾
            f.start = past ? nil : saved.draft.start
            f.days = saved.draft.days
            f.arrive = saved.draft.arrive
            f.leave = saved.draft.leave
            f.people = saved.draft.people
            f.base = saved.draft.base
            f.baseDone = true
            f.stayName = saved.draft.stayName ?? ""
            f.staySpot = saved.draft.staySpot
            f.tweaks = saved.draft.tweaks ?? []
            f.wish = saved.wish
            f.arriveGuess = saved.arriveGuess
            f.leaveGuess = saved.leaveGuess
            f.peopleGuess = saved.peopleGuess
            store.startDraft.form = f
            store.startDraft.expired = past ? saved.draft.start : nil
            store.startDraft.step = past ? 1 : stepCount
        }
        if count > 0 {
            store.startDraft.rescued = "開一趟不用選牌了。你選的 \(count) 站放在「下次再來」。"
        }
    }

    /* ---------- 幫我排 ---------- */

    /// 先開一趟空的（到離時間該在路上的時段已經關好），跟誰去、想要的、下次再來要先排哪幾站都記在這趟上。
    /// 叫得到 AI：再交給 AI。排好是另一步可以復原的動作，按復原回到這趟空的樣子；沒網路、沒排成時自己加站照樣能用。
    /// 叫不到：首爾同一步就用手機排好，別的城市留著空的
    private func go() {
        store.refreshToday()
        if !missingDates(form).isEmpty {
            backTo(1)
            return
        }
        if !missingBasics(form).isEmpty {
            backTo(2)
            return
        }
        guard let city = form.city,
            let start = form.start, !start.isEmpty,
            let days = form.days, days != 0,
            let arrive = form.arrive,
            let leave = form.leave,
            let people = form.people, people != 0
        else { return }
        if start < store.today {
            rejectPast(start)
            return
        }
        let byAI: Bool = whole
        let byPhone: Bool = !byAI && pack
        if byAI {
            Haptic.select()
        } else {
            Haptic.notify(.success)
        }
        let filled: TripFormValue = form
        let who: (who: [TripWho]?, kidAge: String?) = cleanWho(filled.who, kidAge: filled.kidAge)
        let wish: String? = cleanWish(String(filled.wish.prefix(TRIP_WISH_MAX)))
        let from: String? = store.startDraft.from
        let visits: [String: String] = store.startDraft.fromVisits
        // 出發前第一眼就是「排好了，5 天 N 站」那張卡，上面寫了是手機排的，提示條不用再講一次。今天就出發的沒有那張卡，照講
        let cardSays: Bool = start > store.today
        // 後面可能還要蓋上等待那一頁、升起半頁，兩個動畫不要撞在一起
        store.act(animated: !byAI && !(byPhone && wish != nil)) { (d: inout AppState) -> String? in
            var draft: TripDraft = TripDraft(
                tweaks: filled.cleanTweaks, base: filled.base,
                stayName: filled.cleanStayName, name: filled.cleanName, cover: filled.cover,
                start: start, days: days, arrive: arrive, leave: leave, people: people,
                kind: d.kind, staySpot: filled.cleanStaySpot
            )
            draft.setCity(city)
            draft.who = who.who
            draft.kidAge = who.kidAge
            draft.wish = wish
            var trip: Trip = blankTrip(draft)
            trip.planTweaks = draft.tweaks ?? []
            // 沒問照哪一套平常的我：旅行牌上答過的才算他說的。這趟另外選了跟誰去，就只講這趟的
            trip.kindUnsaid = who.who == nil && kindSaid(d) ? nil : true
            let wants: [String] = wantedSeeds(d, trip, sameTrip: from != nil).map { (x: Seed) -> String in x.id }
            trip.wants = wants.isEmpty ? nil : wants
            giveChecks(&d, to: trip, from: from, visits: visits)
            d.trip = trip
            d.chat = []
            d.settingsDirty = false
            d.debugDay = nil
            if byAI { return nil }
            guard byPhone, let said = phonePlan(&d) else {
                return "開好了，從加一站開始。現在沒接 AI，沒辦法幫你排。"
            }
            return said.isEmpty && cardSays ? nil : PHONE_PLAN_SAID + said
        }
        store.startDraft = StartDraft()
        nagged = false
        if byAI {
            store.wholeStart()
            return
        }
        // 手機排好了，再問那句。送不送得出去都不影響行程
        if byPhone && store.talkWish() {
            if store.talkStage == TalkStage.wishHeld(WishHold.noAI) {
                // 沒接 AI、手機也聽不懂：不跳半頁，第一眼就是行程。那句先存著，剛排好那張卡上有一行講
                store.talkDismiss()
            } else {
                // 手機答了、改了：照舊升半頁講清楚
                sheets.open(.reply)
            }
        }
    }

    /// 跟誰去點一顆：選了再點是取消
    private func toggleWho(_ k: TripWho) {
        Haptic.select()
        var list: [TripWho] = store.startDraft.form.who
        if let i = list.firstIndex(of: k) {
            list.remove(at: i)
        } else {
            list.append(k)
        }
        store.startDraft.form.who = list
    }

    private var kidAgeText: Binding<String> {
        return Binding<String>(
            get: { store.startDraft.form.kidAge },
            set: { (text: String) in store.startDraft.form.kidAge = String(text.prefix(KID_AGE_MAX)) }
        )
    }

    /// 這趟特別想要的：上限 200 個字（TRIP_WISH_MAX）
    private var wholeWishText: Binding<String> {
        return Binding<String>(
            get: { store.startDraft.form.wish },
            set: { (text: String) in store.startDraft.form.wish = String(text.prefix(TRIP_WISH_MAX)) }
        )
    }

    private var wholeWishHelper: String {
        if form.wish.count >= TRIP_WISH_MAX { return "最多 \(TRIP_WISH_MAX) 個字，後面打的不會留。" }
        return whole ? "一起去的人不吃什麼也寫這裡，AI 會照著排。" : "沒接 AI，這句先存著。"
    }

    /// 第三步：下次再來會先排的那一句，跟誰去可以選好幾個，選了帶小孩多一格幾歲；再一格這趟特別想要的。兩樣都可以跳過
    private var wholeStep: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            wantedNote
            PrefGroup("跟誰去（可以選好幾個）") {
                ChipRow {
                    ForEach(TRIP_WHOS, id: \.self) { (k: TripWho) in
                        Chip(TRIP_WHO[need: k], selected: form.who.contains(k)) {
                            toggleWho(k)
                        }
                        .accessibilityIdentifier("who-\(k.rawValue)")
                    }
                }
            }
            if form.who.contains(TripWho.kids) {
                DomyTextField("小孩幾歲", text: kidAgeText, placeholder: "例如：5 歲和 8 歲", showDone: true)
                    .accessibilityIdentifier("who-kid-age")
            }
            WishField(text: wholeWishText, helper: wholeWishHelper)
        }
    }

    var body: some View {
        let now: Int = step
        StartStepShell(
            step: now, count: stepCount, title: title(now), note: note(now), onBack: backAction(now),
            scrollTo: scrollTarget
        ) {
            stepContent(now)
        } bar: {
            bar(now)
        }
        .modifier(TravelCover(open: $travel, spot: travelSpot))
        .onChange(of: asksTravel, initial: true) { (_: Bool, _: Bool) in
            askTravel()
        }
        // 舊存檔、剛匯入的備份裡有選牌選到一半的
        .onChange(of: store.s.startCards == nil, initial: true) { (_: Bool, _: Bool) in
            bringBack()
        }
        // 缺的補上了：那一行收掉，之後又少了什麼要再按一次下一步才講
        .onChange(of: missing(now).isEmpty) { (_: Bool, done: Bool) in
            if done {
                nagged = false
            }
        }
    }

    /* ---------- 每一步的內容 ---------- */

    private func stepContent(_ now: Int) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            if let said = store.startDraft.rescued {
                Banner(said)
                    .accessibilityIdentifier("start-rescued")
            }
            switch now {
            case 1: datesStep
            case 2: formParts(TRIP_FORM_BASICS)
            default: wholeStep
            }
        }
    }

    /// 表單的幾段（欄位在 TripForm.swift）
    private func formParts(_ parts: Set<TripFormPart>) -> some View {
        return TripForm(
            value: formBinding, minStart: store.today, fallbackBase: store.s.settings.base,
            starting: true, parts: parts)
    }

    /// 第一步：去哪、月曆。最下面是不常用的兩顆（拿回剛剛那一趟、回原本那一趟）
    private var datesStep: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            TravelRow(spot: travelSpot) { travel = TravelOpen(store) }
            formParts([.dates])
            extras
        }
    }

    @ViewBuilder
    private var wantedNote: some View {
        let names: [String] = wantedNames
        if !names.isEmpty {
            Banner(wantedText(names))
                .accessibilityIdentifier("start-wanted")
        }
    }

    /* ---------- 釘在下面那一條 ---------- */

    /// 出發日過期的那句、還沒選什麼（按過下一步才講，點了捲過去）、這一步的按鈕。外框和高度回報在 StartSteps.swift 的 StartBar
    @ViewBuilder
    private func bar(_ now: Int) -> some View {
        let lack: [String] = missing(now)
        let showLack: Bool = nagged && !lack.isEmpty
        // 這兩行字都靠左：兩行時置中會變成第一行滿版、第二行縮在中間，看起來像兩種對齊
        if now == 1, let past = store.startDraft.expired, form.start == nil {
            DomyText("你選的 \(fmtDay(past))已經過了，這趟還沒排。重選一次出發日。", .footnote, tone: .destructive)
                .fillLeading()
                // 離按鈕補到 s3（StartBar 本身隔 s1）。下面還有「還沒選」那行時，它的點擊範圍已經隔開了
                .padding(.bottom, showLack ? 0 : T.Space.s2)
                .accessibilityIdentifier("start-expired")
        }
        if showLack {
            // 項目多的時候要換行，DomyButton 只有一行，所以自己組
            Button {
                Haptic.select()
                jump()
            } label: {
                DomyText("還沒選：\(lack.joined(separator: "、"))", .footnote, tone: .destructive)
                    .fillLeading()
                    .frame(minHeight: T.Size.touch)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityHint("點了捲到還沒選的那一格")
            .accessibilityIdentifier("start-missing")
        }
        if now >= stepCount {
            // 叫不到 AI、手機也沒有那裡的資料：按了是開空的，按鈕就照實寫
            DomyButton(whole || pack ? "幫我排" : "先開一趟空的", fullWidth: true) {
                go()
            }
            .accessibilityIdentifier("start-go")
        } else {
            DomyButton("下一步", fullWidth: true) {
                next()
            }
            .accessibilityIdentifier("start-next")
        }
    }

    /* ---------- 第一步最下面不常用的兩顆 ---------- */

    /// 拿回剛剛那一趟、回原本那一趟。第一次打開兩顆都沒有
    @ViewBuilder
    private var extras: some View {
        if store.undoTrip != nil || store.s.shelf.first != nil {
            VStack(spacing: T.Space.s2) {
                undoButton
                returnButton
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
                store.undoToTrip()
            }
            .accessibilityIdentifier("start-undo")
        }
    }

    /// 從我的旅行按開新的一趟進來的：原本那趟在「其他排好的」最上面，可以直接回去。
    /// 識別碼原本是 start-back，2026-12-24 讓給左上角的返回鈕
    @ViewBuilder
    private var returnButton: some View {
        if let back = store.s.shelf.first {
            let backId: String = back.id
            DomyButton(
                "回到 \(shortDay(back.trip)) 那趟",
                variant: .plain,
                fullWidth: true,
                label: "回到「\(tripTitle(back.trip))・\(fmtDay(back.trip.start))出發」"
            ) {
                store.act(undoable: true) { (d: inout AppState) -> String? in
                    return openShelved(&d, backId)
                }
            }
            .accessibilityIdentifier("start-return")
        }
    }
}
