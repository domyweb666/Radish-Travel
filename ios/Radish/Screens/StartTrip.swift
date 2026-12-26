// 開一趟：拆成三步，一步一屏（介面重新規劃片 6，2026-12-24；畫面規格 Start1 到 Start3）。
//   1. 去哪、哪幾天　2. 幾點到、住哪、幾個人　3. 想怎麼玩（跟誰去、步調、吃，加一格想去的不想去的）
// 外框（圓點、返回、釘在下面的按鈕）在 StartSteps.swift，每一步的欄位在 Components/TripForm.swift（TripFormPart）。
// 沒有整理好資料的城市只有兩步：不問想怎麼玩，第二步的按鈕寫「開一趟」，從空白開始（2026-12-23 任何城市那條線定的）。
// 第二步的四題先給一個答案（到離先選下午、住哪先當還沒決定、兩個人），不確定的可以直接按下一步；幫忙選的旁邊會寫。
// 膠囊版第一趟在第三步問步調和吃（存進「我」），第二趟起照「平常的我」；選牌版不問，也就不寫進「我」（startAsksStyle）。
// 目的、喜歡做什麼、這趟有什麼不一樣不在這裡問了，排完在平常的我和這趟的設定改。
// 放在「下次再來」的站這趟會先排（RadishCore 的 WantedStops.swift），第三步最上面講一聲。
// 「還有想去的、不想去的」可以不填：有填就先照表單排好，再把那句當第一句問 AI（AppStore.talkWish）；
// 沒接 AI、手機也聽不懂的時候不跳半頁，那句先存著，剛排好那張卡上有一行講。
// 填到一半的（含走到第幾步）放在 AppStore.startDraft，切分頁、按返回再回來都還在。
// 片 12（2026-12-24）起第三步是選牌（Screens/CardPickStep.swift，規則在 RadishCore/CardDeal.swift）：五輪，發三張留一張，
// 隨時可以「不選了，直接排」，已經留的照樣排進去。左上角的返回先退回上一輪，退到第一輪再按才回第二步（2026-12-25）。跟誰去、步調、吃那三組膠囊的版本留著（styleStep），用 startCardsOn 切。
// 選到一半的另外存一份進存檔（AppState.startCards），app 被關掉再開也接得上（resumeCards）。
// 2026-12-25（.vibe/排整趟規格.md 第 2、3 節）：叫得到 AI 的時候（store.wholeOn）第三步換成「這趟的事」：跟誰去（可複選）、
// 這趟特別想要的，所有城市都問；按「幫我排」先開一趟空的，再請 AI 排整趟（AppStore+WholePlan.swift）。
// 叫不到 AI 整個照舊：首爾走選牌和手機規則排，別的城市開空白的。選牌那幾段一行都沒動。
// 2026-12-26：第一趟之前先蓋滿整頁做一張旅行牌（Components/TravelDoor.swift、TravelCard/），跳過就直接開一趟、不再自動問；
// 第一步最上面一直放那張小牌，點了改。答案寫進平常的我，叫不叫得到 AI、哪個城市都一樣。
// 對應 mobile/src/screens/StartTrip.tsx。
import SwiftUI
import UIKit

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

/// 第二步「幾個人」先幫忙選的數字（兩個人）
private let START_PEOPLE_GUESS: Int = 2

/// 排好之後改這些條件的地方，畫面上叫什麼（詞彙表 2026-12-24）
private let SETTINGS_NAME: String = "這趟的設定"

/// 第一趟問的偏好（TS 的 Prefs）。nil 是那一題還沒動過。
/// 2026-12-24 起畫面只問步調和吃；目的和喜歡做什麼不問了，一直是 nil，照預設或平常的我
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
    /// 這是不是第一趟（第三步要不要問步調和吃）。進這一頁時定住，中間去平常的我改東西也不會變
    var first: Bool?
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
    /// 第三步的選牌選到哪。還沒走到第三步是 nil；回前兩步改條件也留著
    var cards: CardDeal?
}

/// 選牌照著哪些東西發。有一樣變了（前兩步改了、去平常的我改了設定）就要對一次手上的牌
private struct CardWatch: Equatable {
    let terms: CardTerms
    let rules: CardRules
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

/// 第三步最後那一格：還有想去的、不想去的。多行，正在打的時候右上角有「收鍵盤」
private struct WishField: View {
    @Binding var text: String
    let helper: String
    /// 標題和框裡的提示字。請 AI 排整趟的那一版問的是「這趟特別想要的」
    let label: String
    let hint: String
    @FocusState private var focused: Bool

    init(
        text: Binding<String>, helper: String, label: String = "還有想去的、不想去的（可以不填）",
        hint: String = "例如：想去弘大和聖水逛街，晚上吃烤肉"
    ) {
        self._text = text
        self.helper = helper
        self.label = label
        self.hint = hint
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
    let goSettings: () -> Void
    /// 還沒選的那一格要捲到哪（FormSpot）。捲完放掉，下次點同一格還會捲
    @State private var scrollTarget: String? = nil
    /// 按了下一步但這一步還有沒選的：下面那一條寫缺什麼。選好了就收掉
    @State private var nagged: Bool = false
    /// 旅行牌開著的那一次
    @State private var travel: TravelOpen? = nil
    /// 第一步上面那張小牌在哪，旅行牌收掉時縮過去
    @State private var travelSpot: TravelSpot = TravelSpot()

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

    private var tuned: Bool {
        return store.s.settings.tuned
    }

    /// 選的城市有沒有整理好的資料（還沒選也是沒有）。沒有的從空白開始，不問挑地方才用得到的
    private var pack: Bool {
        return form.hasPack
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

    /// 叫得到 AI：按「幫我排」是請 AI 排整趟，第三步問跟誰去和這趟特別想要的，哪個城市都一樣。
    /// 叫不到的整個照舊
    private var whole: Bool {
        return store.wholeOn
    }

    /// 沒資料的城市不問想怎麼玩，只有兩步。請 AI 排整趟的每個城市都有第三步
    /// 還沒選城市先算三步，選了沒資料的才變兩步
    private var stepCount: Int {
        return (form.city == nil || pack || whole) ? 3 : 2
    }

    /// 現在在第幾步。草稿裡記的超過這個城市的步數（第三步之後換成沒資料的城市）就停在最後一步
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
        default:
            if whole { return "跟誰去、特別想要什麼？" }
            return cardsOn ? cardTitle(store.startDraft.cards) : "想怎麼玩？"
        }
    }

    /// 大標下面那一行。沒資料的城市只有兩題，也不會幫忙排，不能照首爾那句寫
    private func note(_ now: Int) -> String {
        switch now {
        case 1:
            // 叫不到 AI 時，兩題還是三題要看選了哪裡
            if form.city == nil && !whole { return "先選去哪和日期。開好隨時能改。" }
            return (pack || whole) ? "回答三題，幫你把整趟排好。排完隨時能改。" : "回答兩題就開好。開好隨時能改。"
        case 2:
            return "不確定的先不用改，之後在「\(SETTINGS_NAME)」補。"
        default:
            if whole { return "兩樣都可以跳過。跳過就照「平常的我」排。" }
            if cardsOn { return cardNote(store.startDraft.cards) }
            return first ? "可以都不選，先照一般的排法，排完再改。" : "可以都不選，照「平常的我」排，排完再改。"
        }
    }

    /// 第一步沒有返回
    private func backAction(_ now: Int) -> (() -> Void)? {
        if now <= 1 { return nil }
        return { back() }
    }

    /// 選牌時先退回上一輪，那一輪留的收回來重選；沒有上一輪了才回第二步
    private func back() {
        Haptic.select()
        nagged = false
        if canBackRound {
            let rules: CardRules = cardRules
            editCards { (d: inout CardDeal) -> Void in
                _ = cardBack(&d, rules, cardRoll)
            }
            UIAccessibility.post(notification: .announcement, argument: cardTitle(store.startDraft.cards))
            return
        }
        store.startDraft.step = max(1, step - 1)
    }

    /// 現在按返回是退一輪，不是退一步
    private var canBackRound: Bool {
        return onCards(step) && store.startDraft.cards?.canBack == true
    }

    /// 下一步。這一步還有沒選的就不走，講缺什麼
    private func next() {
        holdFirst()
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
        // 牌在同一下就發好，不等畫面更新：不然下面那顆會先閃一下「幫我排」
        prepareCards(cardWatch)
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
        if f.hasPack && !f.baseDone {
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

    /* 第三步的偏好現在顯示的答案，按「幫我排」存的也是這一份。
       沒動過的：平常的我還沒設過就是一般的排法；填到一半跑去平常的我設了，就是那邊設的 */

    private func purposesOf(_ prefs: StartPrefs) -> [Purpose] {
        if let picked = prefs.purposes { return picked }
        return tuned ? store.s.settings.purposes : []
    }

    private func paceOf(_ prefs: StartPrefs) -> Pace {
        if let picked = prefs.pace { return picked }
        return tuned ? store.s.settings.pace : Pace.mid
    }

    /// 平常的我設的吃法跟四種都對不上就是 nil，不動它
    private func leanOf(_ prefs: StartPrefs) -> Lean? {
        if let picked = prefs.lean { return picked }
        if !tuned { return Lean.local }
        let food: [FoodKind: Int] = store.s.settings.food
        return LEANS.first { (k: Lean) -> Bool in LEAN[need: k].food == food }
    }

    private func likesOf(_ prefs: StartPrefs) -> [Cat] {
        if let picked = prefs.likes { return picked }
        if !tuned { return [] }
        let play: [Cat: Int] = store.s.settings.play
        return Cat.allCases.filter { (c: Cat) -> Bool in (play[c] ?? 0) > 0 }
    }

    private var shownPace: Pace {
        return paceOf(store.startDraft.prefs)
    }

    private var shownLean: Lean? {
        return leanOf(store.startDraft.prefs)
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

    /// 放在「下次再來」、這趟會先排的站名。跟 go() 排的時候算的是同一份（wantedIds）
    private var wantedNames: [String] {
        let want: Set<String> = wantedIds(store.s, sameTrip: store.startDraft.from != nil)
        if want.isEmpty { return [] }
        var out: [String] = []
        for seed in store.s.seeds {
            guard let id = seed.stop?.id, want.contains(id) else { continue }
            out.append(seed.n)
        }
        return out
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

    /* ---------- 第三步的選牌 ---------- */

    /// 有資料的城市才有第三步，也才有牌
    private var cardsOn: Bool {
        return pack && startCardsOn && !whole
    }

    /// 前兩步填的，影響牌落在哪一格的那幾樣。還沒填完是 nil
    private var cardTerms: CardTerms? {
        guard let start = form.start, !start.isEmpty, let days = form.days, days > 0,
            let arrive = form.arrive, let leave = form.leave
        else { return nil }
        return CardTerms(
            start: start, days: days, arrive: arrive, leave: leave, base: form.base ?? store.s.settings.base)
    }

    private var cardRules: CardRules {
        var st: Settings = store.s.settings
        if let k = form.kind, k != store.s.kind, let own = settingsOf(store.s, k) { st = own }
        return CardRules(
            settings: tripSettings(st, form.cleanTweaks),
            visited: Set<String>(visitedOf(store.s.baskets).keys),
            wanted: wantedIds(store.s, sameTrip: store.startDraft.from != nil))
    }

    /// 在選牌那一步才有
    private var cardWatch: CardWatch? {
        guard cardsOn, step == stepCount, let terms = cardTerms else { return nil }
        return CardWatch(terms: terms, rules: cardRules)
    }

    /// 走到選牌、或條件變了：還沒發過就發第一輪，發過的對一次手上的還排不排得進去
    private func prepareCards(_ watch: CardWatch?) {
        guard let watch else { return }
        if var deal = store.startDraft.cards {
            cardRefresh(&deal, watch.terms, watch.rules, cardRoll)
            store.startDraft.cards = deal
        } else {
            store.startDraft.cards = cardStart(watch.terms, watch.rules, cardRoll)
        }
        saveCards()
    }

    /// 改一下牌，存起來
    private func editCards(_ change: (inout CardDeal) -> Void) {
        guard var deal = store.startDraft.cards else { return }
        change(&deal)
        withAnimation(Motion.change) {
            store.startDraft.cards = deal
        }
        saveCards()
    }

    private func keepCard() {
        guard let deal = store.startDraft.cards, deal.picked != nil else { return }
        let rules: CardRules = cardRules
        editCards { (d: inout CardDeal) -> Void in
            cardKeep(&d, rules, cardRoll)
        }
        // 換了一輪，畫面整個換掉，用聽的也要知道
        UIAccessibility.post(notification: .announcement, argument: cardTitle(store.startDraft.cards))
    }

    private func redealCards() {
        let rules: CardRules = cardRules
        editCards { (d: inout CardDeal) -> Void in
            _ = cardRedeal(&d, rules, cardRoll)
        }
    }

    /// 選到哪了，連前兩步填的一起放進存檔。這不是行程，所以不留復原
    private func saveCards() {
        guard let deal = store.startDraft.cards, let city = form.city, let start = form.start, let days = form.days,
            let arrive = form.arrive, let leave = form.leave, let people = form.people
        else { return }
        var draft: TripDraft = TripDraft(
            tweaks: form.cleanTweaks, base: form.base, stayName: form.cleanStayName,
            start: start, days: days, arrive: arrive, leave: leave, people: people,
            kind: form.kind, staySpot: form.cleanStaySpot)
        draft.setCity(city)
        let saved: StartCards = StartCards(
            draft: draft, wish: form.wish, arriveGuess: form.arriveGuess, leaveGuess: form.leaveGuess,
            peopleGuess: form.peopleGuess, deal: deal)
        if store.s.startCards == saved { return }
        store.act(animated: false) { (d: inout AppState) -> String? in
            d.startCards = saved
            return nil
        }
    }

    /// app 被關掉再開：上次選到一半的接著選。這次已經開始填了就不蓋掉；出發日過了的不接，清掉
    private func resumeCards() {
        // 不能問 cardsOn：這時還沒選城市，永遠是 false。只有首爾有牌，存著的一定是首爾
        guard startCardsOn, !whole, let saved = store.s.startCards else { return }
        let now: StartDraft = store.startDraft
        if now.step != 1 || now.cards != nil || now.from != nil || now.expired != nil || now.form != blankForm() {
            return
        }
        store.refreshToday()
        if saved.draft.start < store.today {
            store.act(animated: false) { (d: inout AppState) -> String? in
                d.startCards = nil
                return nil
            }
            return
        }
        var f: TripFormValue = blankForm()
        f.city = SEOUL_CITY
        f.start = saved.draft.start
        f.days = saved.draft.days
        f.arrive = saved.draft.arrive
        f.leave = saved.draft.leave
        f.people = saved.draft.people
        f.base = saved.draft.base
        f.baseDone = true
        f.stayName = saved.draft.stayName ?? ""
        f.staySpot = saved.draft.staySpot
        f.tweaks = saved.draft.tweaks ?? []
        f.kind = saved.draft.kind
        f.wish = saved.wish
        f.arriveGuess = saved.arriveGuess
        f.leaveGuess = saved.leaveGuess
        f.peopleGuess = saved.peopleGuess
        store.startDraft.form = f
        store.startDraft.cards = saved.deal
        store.startDraft.step = stepCount
    }

    /// 排。skip 是膠囊版的「都不選，直接排」：這一步選的膠囊都不算，照一般的排法（或平常的我）；打的那句照樣留著。
    /// 選牌版不管從哪一輪按「不選了，直接排」，已經留的照樣排進去、放掉的不排；一張都沒動過就跟都不選一樣
    private func go(skip: Bool = false) {
        // 先定住：膠囊版下面會把 tuned 變成 true
        holdFirst()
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
            let picked = form.people, picked != 0
        else { return }
        if start < store.today {
            rejectPast(start)
            return
        }
        if whole {
            goWhole(city: city, start: start, days: days, arrive: arrive, leave: leave, people: picked)
            return
        }
        Haptic.notify(.success)
        // 沒資料的城市沒問偏好，不能當成答過了
        let hasPack: Bool = pack
        let isFirst: Bool = first && hasPack
        // 選牌版沒問步調和吃，不能把預設值當成他答的寫進平常的我
        let asked: Bool = startAsksStyle(first: first, hasPack: hasPack, cards: cardsOn)
        let wasTuned: Bool = tuned
        let prefs: StartPrefs = skip ? StartPrefs() : store.startDraft.prefs
        let purposes: [Purpose] = purposesOf(prefs)
        let pace: Pace = paceOf(prefs)
        let lean: Lean? = leanOf(prefs)
        let likes: [Cat] = likesOf(prefs)
        // 人數是跟著「跟誰去」先幫忙選的，而跟誰去不算了：退回原本先幫忙選的
        let people: Int = skip && form.peopleGuess && form.kind != nil ? START_PEOPLE_GUESS : picked
        var edited: TripFormValue = form
        if skip {
            edited.kind = nil
        }
        let filled: TripFormValue = edited
        let from: String? = store.startDraft.from
        let visits: [String: String] = store.startDraft.fromVisits
        let wish: String? = hasPack ? cleanWish(filled.wish) : nil
        // 落點用畫面上那張格子表同一個算法、同一份設定算
        let deal: CardDeal? = cardsOn ? store.startDraft.cards : nil
        var cards: CardPicks = CardPicks()
        if let deal, let terms = cardTerms {
            cards = cardPicks(deal, terms, cardRules.settings)
        }
        let kept: [String] = deal?.kept ?? []
        let picks: CardPicks = cards
        // 出發前第一眼就是「排好了，5 天 N 站」那張卡，提示條不用再講一次。今天就出發的沒有那張卡，照講
        let cardSays: Bool = start > store.today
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
            if asked {
                let was: Settings = d.settings
                var play: [Cat: Int] = [:]
                for k in likes {
                    play[k] = wasTuned ? (d.settings.play[k] ?? 1) : 1
                }
                d.settings.purposes = purposes
                d.settings.pace = pace
                if let lean { d.settings.food = LEAN[need: lean].food }
                d.settings.play = play
                d.settings.tuned = true
                // 只有他真的點過的算答過。沒動過的是先幫他選的，喜歡做什麼、想怎樣這裡根本沒問
                var said: Set<ToldKey> = []
                if prefs.pace != nil { said.insert(.pace) }
                if prefs.lean != nil { said.insert(.food) }
                tell(&d.settings, said, was: was)
            }
            var draft: TripDraft = TripDraft(
                tweaks: hasPack ? filled.cleanTweaks : nil, base: filled.base,
                stayName: filled.cleanStayName, name: filled.cleanName, cover: filled.cover,
                start: start, days: days, arrive: arrive, leave: leave, people: people,
                kind: filled.kind ?? d.kind, staySpot: filled.cleanStaySpot
            )
            draft.setCity(city)
            // 以前收起來的旅行裡去過的，這趟往後排；一個都沒有就是第一次來，熱門的先排
            // 放在「下次再來」的先排；選牌留下來的放在畫面上講的那一格
            let want: Set<String> = wantedIds(d, sameTrip: from != nil)
            var trip: Trip = generate(draft, d.settings, visited: visitedOf(d.baskets), want: want, cards: picks)
            var wantedSaid: String = settleWanted(&d, &trip, want)
            // 留了但沒排進去的，放進下次再來，照實講
            wantedSaid += settleCards(&d, trip, kept)
            d.startCards = nil
            trip.planTweaks = draft.tweaks ?? []
            trip.wish = wish
            // 沒選跟誰去：照現在那一套排，但不講成使用者選的（TripKind.swift 的 saidKind）
            // 旅行牌上答過平常跟誰去的，就是他說的
            trip.kindUnsaid = filled.kind == nil && !kindSaid(d) ? true : nil
            // 回去改條件再排的是同一趟，打的勾帶過來（要先訂的只帶去的日期沒變的）；開新的一趟是空的
            giveChecks(&d, to: trip, from: from, visits: visits)
            d.trip = trip
            d.chat = []
            d.settingsDirty = false
            d.debugDay = nil
            if !hasPack { return "開好了，從加一站開始。" }
            // 第一趟剛答完偏好、選的那一種還沒有自己的一套：只說排好了
            if let k = filled.kind, own, !isFirst {
                return "排好了，照「\(TRIP_KIND[need: k])」那一套平常的我排的。" + wantedSaid
            }
            if wantedSaid.isEmpty && cardSays { return nil }
            return "排好了。" + wantedSaid
        }
        store.startDraft = StartDraft()
        nagged = false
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

    /// 請 AI 排整趟：先開一趟空的（到離時間該在路上的時段已經關好），跟誰去、想要的都記在這趟上，再交給 AI。
    /// 排好是另一步可以復原的動作，按復原回到這趟空的樣子；沒網路、沒排成時這趟就是空的，自己加站照樣能用
    private func goWhole(
        city: CityInfo, start: String, days: Int, arrive: Part, leave: Part, people: Int
    ) {
        Haptic.select()
        let filled: TripFormValue = form
        let hasPack: Bool = pack
        let who: (who: [TripWho]?, kidAge: String?) = cleanWho(filled.who, kidAge: filled.kidAge)
        let wish: String? = cleanWish(String(filled.wish.prefix(TRIP_WISH_MAX)))
        let from: String? = store.startDraft.from
        let visits: [String: String] = store.startDraft.fromVisits
        store.act(animated: false) { (d: inout AppState) -> String? in
            var draft: TripDraft = TripDraft(
                tweaks: hasPack ? filled.cleanTweaks : nil, base: filled.base,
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
            // 這一版沒問照哪一套平常的我：旅行牌上答過的才算他說的。這趟另外選了跟誰去，就只講這趟的
            trip.kindUnsaid = who.who == nil && kindSaid(d) ? nil : true
            giveChecks(&d, to: trip, from: from, visits: visits)
            d.startCards = nil
            d.trip = trip
            d.chat = []
            d.settingsDirty = false
            d.debugDay = nil
            return nil
        }
        store.startDraft = StartDraft()
        nagged = false
        store.wholeStart()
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
        return "一起去的人不吃什麼也寫這裡，AI 會照著排。"
    }

    /// 第三步（請 AI 排整趟的那一版）：跟誰去可以選好幾個，選了帶小孩多一格幾歲；再一格這趟特別想要的。兩樣都可以跳過
    private var wholeStep: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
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
            WishField(
                text: wholeWishText, helper: wholeWishHelper, label: "這趟特別想要的（可以不填）",
                hint: "想去的、有人不吃的、要注意的，想到什麼打什麼")
        }
    }

    var body: some View {
        let now: Int = step
        StartStepShell(
            step: now, count: stepCount, title: title(now), note: note(now), aside: onCards(now) ? cardLeft(store.startDraft.cards) : nil,
            page: onCards(now) ? (store.startDraft.cards?.round ?? 0) : 0, onBack: backAction(now),
            backLabel: canBackRound ? "回上一輪" : "回上一步", scrollTo: scrollTarget
        ) {
            stepContent(now)
        } bar: {
            bar(now)
        }
        .onAppear {
            resumeCards()
        }
        .modifier(TravelCover(open: $travel, spot: travelSpot, onUsed: { store.startDraft.first = !tuned }))
        .onChange(of: asksTravel, initial: true) { (_: Bool, _: Bool) in
            askTravel()
        }
        .onChange(of: cardWatch, initial: true) { (_: CardWatch?, watch: CardWatch?) in
            prepareCards(watch)
        }
        // 清掉之後（開好了、匯入）也要重新定
        .onChange(of: store.startDraft.first == nil, initial: true) { (_: Bool, _: Bool) in
            holdFirst()
        }
        // 缺的補上了：那一行收掉，之後又少了什麼要再按一次下一步才講
        .onChange(of: missing(now).isEmpty) { (_: Bool, done: Bool) in
            if done {
                nagged = false
            }
        }
    }

    /// 這一步是不是選牌
    private func onCards(_ now: Int) -> Bool {
        return cardsOn && now == stepCount
    }

    /* ---------- 每一步的內容 ---------- */

    @ViewBuilder
    private func stepContent(_ now: Int) -> some View {
        switch now {
        case 1:
            datesStep
        case 2:
            formParts(TRIP_FORM_BASICS)
        default:
            if whole {
                wholeStep
            } else if cardsOn {
                cardsStep
            } else {
                styleStep
            }
        }
    }

    /// 表單的幾段（欄位在 TripForm.swift）
    private func formParts(_ parts: Set<TripFormPart>) -> some View {
        return TripForm(
            value: formBinding, minStart: store.today, fallbackBase: store.s.settings.base,
            starting: true, first: first, parts: parts)
    }

    /// 第一步：去哪、月曆。最下面是不常用的兩顆（拿回剛剛那一趟、回原本那一趟）
    private var datesStep: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            TravelRow(spot: travelSpot) { travel = TravelOpen(store) }
            formParts([.dates])
            extras
        }
    }

    /// 選牌版放不放「先去改平常的我」：真的第一趟不放。選牌不算設過平常的我，所以排過別趟的也要放，不能只看 first
    private var showsSettings: Bool {
        return !first || !store.s.shelf.isEmpty || !store.s.baskets.isEmpty
    }

    /// 第三步（選牌）：下次再來會先排的那一句、三張牌和格子表、還有想去的不想去的。
    /// 跟誰去、步調、吃不問，照平常的我（第一趟照一般的排法），排完在這趟的設定和平常的我改
    private var cardsStep: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            wantedNote
            if let deal = store.startDraft.cards {
                CardPickStep(deal: deal, settings: cardRules.settings) { (p: Place) -> Void in
                    if p.id == store.startDraft.cards?.picked { return }
                    Haptic.select()
                    editCards { (d: inout CardDeal) -> Void in
                        d.picked = p.id
                    }
                }
            }
            if showsSettings {
                DomyButton("先去改平常的我", variant: .secondary, size: .compact) {
                    goSettings()
                }
                .accessibilityIdentifier("start-settings")
            }
            WishField(text: wishText, helper: wishHelper)
        }
    }

    /// 第三步（膠囊版，startCardsOn 是 false 才用）：下次再來會先排的那一句、跟誰去、（第一趟）步調和吃、還有想去的不想去的
    private var styleStep: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            wantedNote
            formParts([.style])
            if first {
                paceGroup
                leanGroup
            } else {
                // 第二趟起照平常的我排，跟誰去下面那行已經講是哪一套；要改到那邊改
                DomyButton("先去改平常的我", variant: .secondary, size: .compact) {
                    goSettings()
                }
                // 接在跟誰去那行說明下面，算同一組，不用隔到 20
                .padding(.top, -T.Space.s2)
                .accessibilityIdentifier("start-settings")
            }
            WishField(text: wishText, helper: wishHelper)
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

    /// 三顆排一列，選中的那一顆下面一行寫一天會排多少
    private var paceGroup: some View {
        PrefGroup("步調") {
            ChipRow {
                ForEach(PACES, id: \.self) { (k: Pace) in
                    Chip(PACE_TEXT[need: k].name, selected: shownPace == k) {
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
        PrefGroup("吃") {
            ChipRow {
                ForEach(LEANS, id: \.self) { (k: Lean) in
                    Chip(LEAN[need: k].label, selected: shownLean == k) {
                        store.startDraft.prefs.lean = k
                    }
                    .accessibilityIdentifier("lean-\(k.rawValue)")
                }
            }
        }
    }

    /* ---------- 釘在下面那一條 ---------- */

    /// 出發日過期的那句、還沒選什麼（按過下一步才講，點了捲過去）、這一步的按鈕。外框和高度回報在 StartSteps.swift 的 StartBar
    @ViewBuilder
    private func bar(_ now: Int) -> some View {
        let lack: [String] = missing(now)
        // 這兩行字都靠左：兩行時置中會變成第一行滿版、第二行縮在中間，看起來像兩種對齊
        if now == 1, let past = store.startDraft.expired, form.start == nil {
            DomyText("你選的 \(fmtDay(past))已經過了，這趟還沒排。重選一次出發日。", .footnote, tone: .destructive)
                .fillLeading()
                .accessibilityIdentifier("start-expired")
        }
        if nagged && !lack.isEmpty {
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
        if onCards(now), let deal = store.startDraft.cards, !deal.done {
            cardBar(deal)
        } else if now >= stepCount {
            DomyButton((pack || whole) ? "幫我排" : "開一趟", fullWidth: true) {
                go()
            }
            .accessibilityIdentifier("start-go")
            // 沒資料的城市沒有想怎麼玩那一步，沒有東西可以不選；牌選完了也沒有；請 AI 排的那一版兩樣本來就都可以跳過
            if pack && !cardsOn && !whole {
                DomyButton("都不選，直接排", variant: .plain, fullWidth: true) {
                    go(skip: true)
                }
                .accessibilityIdentifier("start-skip")
            }
        } else {
            DomyButton("下一步", fullWidth: true) {
                next()
            }
            .accessibilityIdentifier("start-next")
        }
    }

    /// 選牌時的三顆。「不選了，直接排」跟膠囊版的「都不選，直接排」是同一顆，識別碼沿用
    @ViewBuilder
    private func cardBar(_ deal: CardDeal) -> some View {
        DomyButton("留這張", fullWidth: true) {
            keepCard()
        }
        .accessibilityIdentifier("card-keep")
        PairLayout(spacing: T.Space.s2) {
            if deal.canRedeal {
                DomyButton("都不要，換\(cardCount(min(deal.more, SWAP_HAND)))張", variant: .plain, fullWidth: true) {
                    redealCards()
                }
                .accessibilityIdentifier("card-redeal")
            }
            DomyButton("不選了，直接排", variant: .plain, fullWidth: true) {
                go()
            }
            .accessibilityIdentifier("start-skip")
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
