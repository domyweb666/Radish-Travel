// 開一趟：拆成三步，一步一屏（介面重新規劃片 6，2026-12-24），每個城市都一樣（2026-12-26，.vibe/每個城市拉齊-施工規格.md 第四步）。
//   1. 去哪、哪幾天　2. 幾點到、住哪、幾個人　3. 這趟的事（跟誰去可複選、這趟特別想要的、自己開車、哪幾段沒空）
// 第一步上面有「我已經有行程，貼上來」（2026-12-29）：選好去哪和日期就開一趟空的、直接貼，不經過幫我排。
// 外框（圓點、返回、釘在下面的按鈕）在 StartSteps.swift，三步的欄位都在 Components/TripForm.swift（TripFormPart）。
// 第二步的四題先給一個答案（到離先選下午、住哪先當還沒決定、兩個人），不確定的可以直接按下一步；幫忙選的旁邊會寫。
// 按「幫我排」：叫得到 AI（store.wholeOn）先開一趟空的，再請 AI 排整趟（AppStore+WholePlan.swift）。
// 叫不到的，首爾用手機的規則排（RadishCore 的 phonePlan），卡上寫明是手機排的；別的城市開空白的並講原因。
// 首爾排完再把「特別想要的」那句當第一句問（AppStore.talkWish）；沒接 AI、手機也聽不懂就不跳半頁，那句先存著。
// 放在「下次再來」的站這趟會先排（RadishCore 的 WantedStops.swift），第三步最上面講一聲。
// 填到一半的（含走到第幾步）放在 AppStore.startDraft，切分頁、按返回再回來都還在。
// 第三步的選牌、步調和吃的膠囊 2026-12-26 退場。舊存檔選牌選到一半的，前兩步和那句帶進表單，留下的牌進下次再來（bringBack）。
// 2026-12-26：第一趟之前先蓋滿整頁做一張旅行牌（Components/TravelDoor.swift、TravelCard/），跳過就直接開一趟、不再自動問；
// 第一步最上面一直放那張小牌，點了改。答案寫進平常的我，叫不叫得到 AI、哪個城市都一樣。
// 2026-12-30：第一步多一列「今天就出發」，按了換成單頁只問四件事（欄位在 StartQuick.swift，換算和預設在 RadishCore 的 QuickStart.swift），
// 左上角返回是回三步。按「幫我排」跟三步走同一條路（openTrip）。
// 2026-12-30（客群模擬第三輪 D 包）：第一步必填的去哪和月曆在最上面，旅行牌、貼上來、今天就出發移到月曆下面；
// 到的那天是今天，第二步先幫忙選「一早就到」；第三步的跟誰去照旅行牌或「我一個人」先選好；
// 第三步多一顆次要的「先開空的，我自己放」；這支手機免費排整趟那一次用過了（store.wholeFreeGone），字和主按鈕先講要通行證。
// 對應 mobile/src/screens/StartTrip.tsx。
import SwiftUI
import UIKit

/// 第二步「幾個人」先幫忙選的數字（兩個人）
private let START_PEOPLE_GUESS: Int = 2

/// 排好之後改這些條件的地方，畫面上叫什麼（詞彙表 2026-12-24）
private let SETTINGS_NAME: String = "這趟的設定"

/// 第三步次要的那一顆：不排，開一趟空的自己放站。填好的人數、跟誰去、想要的、住哪都帶著
private let BLANK_GO_TITLE: String = "先開空的，我自己放"

/// 免費排整趟那一次用過了、這趟還沒有通行證時，主按鈕寫的字。按了開好這趟，接著是付費頁
private let PASS_GO_TITLE: String = "用通行證請 AI 排"

/// 同上，大標下面那一行接的那一句
private let PASS_GO_NOTE: String = "免費排整趟那一次用過了，這趟要請 AI 排，要有這趟的通行證。也可以先開空的，自己放站。"

/// 第三步「跟誰去」先幫忙選哪幾個：第二步自己選了「我一個人」就是自己；不然照旅行牌答的那一種（kind，沒答過是 nil）。
/// 旅行牌答個人遊、人數卻不是一個人（含先幫忙選的兩個人）的，兩邊對不起來，不先選
private func startWhoGuess(people: Int?, peopleGuess: Bool, kind: TripKind?) -> [TripWho] {
    if people == 1 && !peopleGuess { return [TripWho.me] }
    guard let kind else { return [] }
    switch kind {
    case .solo: return []
    case .couple: return [TripWho.partner]
    case .friends: return [TripWho.friends]
    case .family: return [TripWho.kids]
    }
}

/// 開一趟填到一半的，放在 AppStore
struct StartDraft {
    var form: TripFormValue = blankForm()
    /// 選好的到的那天放到過期了：哪一天。畫面上要講
    var expired: String?
    /// 剛排好那張卡按「回去改條件」帶回來的：原本那一趟的代號（Trip.id）。
    /// 那一趟復原回來了，這份草稿就清掉（RadishApp.swift 的 DayWatch），下次開一趟不會看到上一趟的條件。
    /// 再排的時候靠它把那一趟打的勾帶過來（TripActions.swift 的 giveChecks）
    var from: String?
    /// 原本那一趟要先訂的每一站哪天去（bookVisits）。再排的時候，去的日期沒變的站才帶著「訂好了」
    var fromVisits: [String: String] = [:]
    /// 走到第幾步（從 1 算）。跟著草稿留著，切分頁再回來還在同一步
    var step: Int = 1
    /// 按了「我已經有行程，貼上來」，去哪和日期還沒選好：選好之後下面那顆是貼上行程
    var paste: Bool = false
    /// 舊存檔選牌選到一半的，剛剛把留下的牌放進下次再來：講的那一句
    var rescued: String?
    /// 按了「今天就出發」：換成只問四件事的單頁。按返回才回三步
    var quick: Bool = false
    /// 單頁的「幾點到」選了哪一顆。跟三步的「第一天幾點到」分開放，回三步時那邊選的還在
    var quickArrive: QuickArrive?
}

/// 照表單開一趟空的放進去（到離時間該在路上的時段已經關好），跟誰去、想要的、下次再來要先排哪幾站都記在這趟上。
/// 必填的沒填齊就不動，回 false
private func putBlankTrip(
    _ d: inout AppState, _ f: TripFormValue, from: String?, visits: [String: String]
) -> Bool {
    guard let city = f.city,
        let start = f.start, !start.isEmpty,
        let days = f.days, days != 0,
        let arrive = f.arrive,
        let leave = f.leave,
        let people = f.people, people != 0
    else { return false }
    let who: (who: [TripWho]?, kidAge: String?) = cleanWho(f.who, kidAge: f.kidAge)
    var draft: TripDraft = TripDraft(
        tweaks: f.cleanTweaks, base: f.base,
        stayName: f.cleanStayName, name: f.cleanName, cover: f.cover,
        start: start, days: days, arrive: arrive, leave: leave, people: people,
        kind: d.kind, staySpot: f.cleanStaySpot
    )
    draft.setCity(city)
    draft.who = who.who
    draft.kidAge = who.kidAge
    draft.wish = cleanWish(String(f.wish.prefix(TRIP_WISH_MAX)))
    draft.stays = f.cleanStays
    draft.early = f.cleanEarly
    draft.drive = f.cleanDrive
    draft.hired = f.cleanHired
    draft.busy = f.cleanBusy
    draft.depart = f.cleanDepart
    draft.departWay = f.departWay
    var trip: Trip = blankTrip(draft)
    trip.planTweaks = draft.tweaks ?? []
    takeNextTweaks(&d, &trip)
    // 沒問照哪一套平常的我：旅行牌上答過的才算他說的。這趟另外選了跟誰去，就只講這趟的
    trip.kindUnsaid = who.who == nil && kindSaid(d) ? nil : true
    let wants: [String] = wantedSeeds(d, trip, sameTrip: from != nil).map { (x: Seed) -> String in x.id }
    trip.wants = wants.isEmpty ? nil : wants
    giveChecks(&d, to: trip, from: from, visits: visits)
    d.trip = trip
    d.chat = []
    d.settingsDirty = false
    d.debugDay = nil
    return true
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

    /// 走後端、這支手機免費排整趟那一次用過了：新開的這趟還沒有通行證，按了只會開付費頁，字和主按鈕要先講清楚
    private var needsPass: Bool {
        return whole && store.wholeFreeGone
    }

    /// 每個城市都是三步
    private let stepCount: Int = 3

    /// 現在在第幾步
    private var step: Int {
        return max(1, min(store.startDraft.step, stepCount))
    }

    /// 現在是今天就出發的單頁
    private var quick: Bool {
        return store.startDraft.quick
    }

    /// 這一步還沒選的必選項目
    private func missing(_ now: Int) -> [String] {
        if quick {
            return quickMissing(city: form.city != nil, arrive: store.startDraft.quickArrive, days: form.days)
        }
        switch now {
        case 1: return missingDates(form)
        case 2: return missingBasics(form)
        default: return []
        }
    }

    private func title(_ now: Int) -> String {
        if quick { return QUICK_TITLE }
        switch now {
        case 1: return "要去哪、哪幾天？"
        case 2: return pack ? "幾點到、住哪一帶？" : "幾點到、住哪裡？"
        default: return "跟誰去、特別想要什麼？"
        }
    }

    /// 大標下面那一行。叫不到 AI 的先講清楚按了會怎樣
    private func note(_ now: Int) -> String {
        if quick { return quickNote }
        switch now {
        case 1:
            if store.startDraft.paste { return "選好去哪和哪幾天，就能把行程貼上來。" }
            // 叫不到 AI 時，手機排不排得了要看選了哪裡
            if form.city == nil && !whole { return "先選去哪和日期。開好隨時能改。" }
            if needsPass { return PASS_GO_NOTE }
            return (pack || whole) ? "回答三題，幫你把整趟排好。排完隨時能改。" : "回答三題就開好。開好隨時能改。"
        case 2:
            return "不確定的先不用改，之後在「\(SETTINGS_NAME)」補。"
        default:
            if needsPass { return "這一頁都可以跳過。" + PASS_GO_NOTE }
            if whole { return "這一頁都可以跳過。跳過就照「平常的我」排。" }
            if pack { return "現在沒接 AI，會用手機裡的資料照「平常的我」排。這一頁寫的先記在這趟。" }
            return "現在沒接 AI，會先開一趟空的，站由你自己加。這一頁寫的先記在這趟，接上 AI 再按「幫我排」。"
        }
    }

    /// 單頁大標下面那一行：沒問的先怎麼排、之後去哪裡改。叫不到 AI 的照三步的講法先講清楚按了會怎樣
    private var quickNote: String {
        let base: String = "只問四件事。其他先這樣排：\(quickDefaultsLine(form))，之後到「\(SETTINGS_NAME)」可以改。"
        if needsPass { return base + PASS_GO_NOTE }
        if whole || form.city == nil { return base }
        if pack { return base + "現在沒接 AI，會用手機裡的資料排。" }
        return base + "現在沒接 AI，會先開一趟空的，站由你自己加。"
    }

    /// 第一步沒有返回。今天就出發的單頁是回三步
    private func backAction(_ now: Int) -> (() -> Void)? {
        if quick { return { quickBack() } }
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
        if now == 2 {
            guessWho()
        }
        Haptic.select()
        nagged = false
        store.startDraft.step = now + 1
    }

    /// 第二步的四題先給一個答案，不確定的可以直接按下一步。已經選過的不動。
    /// 到離時間、人數旁邊會寫是先幫忙選的；住哪先當「還沒決定」，下面那行自己會講先當作住哪。
    /// 第一天幾點到：到的那天是今天就先選「一早就到」（已經過了的時段開一趟時本來就會照現在幾點關掉），不然先選下午。
    /// 還是先幫忙選的（沒自己點過）就跟著日期重選：回第一步把今天改成別天，不會留著一早就到
    private func guessBasics() {
        var f: TripFormValue = store.startDraft.form
        if f.arrive == nil || f.arriveGuess {
            let onToday: Bool = f.start == store.today
            f.arrive = onToday ? Part.am : Part.pm
            f.early = onToday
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

    /// 進第三步之前：「跟誰去」照旅行牌答的、或第二步選的「我一個人」先選好，旁邊會寫是先幫忙選的。
    /// 自己點過那一格（whoPicked）就不動；還沒點過的每次進來照現在的重算（回第二步把一個人改成兩個人，就不留著「自己」）
    private func guessWho() {
        var f: TripFormValue = store.startDraft.form
        // 別處帶進來、已經有選的（不是這裡幫忙選的）也不蓋掉
        if f.whoPicked || (!f.who.isEmpty && !f.whoGuess) { return }
        let kind: TripKind? = kindSaid(store.s) ? store.s.kind : nil
        let guess: [TripWho] = startWhoGuess(people: f.people, peopleGuess: f.peopleGuess, kind: kind)
        f.who = guess
        f.whoGuess = !guess.isEmpty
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

    /// 選好的到的那天已經過了（選了今天，放過午夜才按）：不排，回第一步請他重選
    private func rejectPast(_ start: String) {
        Haptic.notify(.error)
        store.startDraft.form.start = nil
        store.startDraft.expired = start
        store.startDraft.step = 1
        store.say("你選的 \(fmtDay(start))已經過了，這趟還沒排。重選一次到的那天。")
        jump()
    }

    /// 捲到第一個還沒選的必選欄位
    private func jump() {
        let found: String? = quick ? quickMissingSpot(form, store.startDraft.quickArrive) : missingSpot(form)
        guard let spot = found else { return }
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
        guard let start = form.start, !start.isEmpty else { return }
        if start < store.today {
            rejectPast(start)
            return
        }
        openTrip(form)
    }

    /// 表單都填齊了、到的那天也看過了：開一趟空的，再照叫不叫得到 AI 排。三步的「幫我排」和今天就出發共用這一條
    private func openTrip(_ filled: TripFormValue) {
        guard let start = filled.start, !start.isEmpty else { return }
        let byAI: Bool = whole
        let byPhone: Bool = !byAI && pack
        if byAI {
            Haptic.select()
        } else {
            Haptic.notify(.success)
        }
        let wish: String? = cleanWish(filled.wish)
        let from: String? = store.startDraft.from
        let visits: [String: String] = store.startDraft.fromVisits
        // 出發前第一眼就是「排好了，5 天 N 站」那張卡，上面寫了是手機排的，提示條不用再講一次。今天就出發的沒有那張卡，照講
        let cardSays: Bool = start > store.today
        // 後面可能還要蓋上等待那一頁、升起半頁，兩個動畫不要撞在一起
        store.act(animated: !byAI && !(byPhone && wish != nil)) { (d: inout AppState) -> String? in
            guard putBlankTrip(&d, filled, from: from, visits: visits) else { return nil }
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

    /* ---------- 先開空的，我自己放 ---------- */

    /// 第三步次要的那一顆（單頁在要通行證時也有）：照填的開一趟空的，不請 AI、手機也不排，站自己放。
    /// 人數、跟誰去、想要的、住哪、下次再來要先排哪幾站都照樣記在這趟上（putBlankTrip），之後想排，這趟最上面還有「幫我排」。
    /// 該擋的跟「幫我排」一樣：必填沒填齊回那一步，到的那天過了請他重選
    private func goBlank() {
        store.refreshToday()
        var filled: TripFormValue = form
        if quick {
            if !missing(step).isEmpty {
                nag()
                return
            }
            guard let pick = store.startDraft.quickArrive else { return }
            filled = quickFilled(form, pick, today: store.today, hour: nowHour())
        } else {
            if !missingDates(form).isEmpty {
                backTo(1)
                return
            }
            if !missingBasics(form).isEmpty {
                backTo(2)
                return
            }
            guard let start = form.start, !start.isEmpty else { return }
            if start < store.today {
                rejectPast(start)
                return
            }
        }
        let ready: TripFormValue = filled
        // 要通行證的不提「幫我排」：那一顆按了是付費頁，上一頁已經講過
        let said: String =
            whole && !needsPass ? "開好了，從加一站開始。想請 AI 排，這趟最上面有「幫我排」。" : "開好了，從加一站開始。"
        let from: String? = store.startDraft.from
        let visits: [String: String] = store.startDraft.fromVisits
        Haptic.notify(.success)
        store.act { (d: inout AppState) -> String? in
            return putBlankTrip(&d, ready, from: from, visits: visits) ? said : nil
        }
        store.startDraft = StartDraft()
        nagged = false
    }

    /* ---------- 今天就出發 ---------- */

    /// 第一步那一列：換成只問四件事的單頁。填到一半的都留著；本來要貼行程的先不貼
    private func quickTapped() {
        Haptic.select()
        nagged = false
        store.startDraft.paste = false
        store.startDraft.quick = true
    }

    /// 單頁左上角的返回：回三步，兩邊填的都還在
    private func quickBack() {
        Haptic.select()
        nagged = false
        store.startDraft.quick = false
    }

    /// 單頁按「幫我排」：到的那天是今天，幾點到照選的那一顆和現在幾點換算，沒問的用預設（quickFilled），再走跟三步同一條路。
    /// 已經到了的人凌晨四點前，到的那天是昨天（還算前一晚），所以這裡不擋「到的那天已經過了」
    private func goQuick() {
        store.refreshToday()
        if !missing(step).isEmpty {
            nag()
            return
        }
        guard let pick = store.startDraft.quickArrive else { return }
        openTrip(quickFilled(form, pick, today: store.today, hour: nowHour()))
    }

    /* ---------- 我已經有行程，貼上來 ---------- */

    /// 第一步上面那一列：去哪和日期都選好了就直接開，還沒選好的先記著要貼，選好按下面那顆。再按一次是不貼了
    private func pasteTapped() {
        if store.startDraft.paste {
            Haptic.select()
            nagged = false
            store.startDraft.paste = false
            return
        }
        if missingDates(form).isEmpty {
            goPaste()
            return
        }
        Haptic.select()
        nagged = false
        store.startDraft.paste = true
    }

    /// 照現在填的開一趟空的，直接打開貼行程的半頁，不請 AI 也不用手機排。
    /// 幾點到、幾點走還沒自己選過的先當整天都在，不然貼進來的第一天上午會被擠到下午；提示條會講
    private func goPaste() {
        if !missingDates(form).isEmpty {
            nag()
            return
        }
        store.refreshToday()
        guard let start = form.start, !start.isEmpty else { return }
        if start < store.today {
            rejectPast(start)
            return
        }
        var filled: TripFormValue = form
        var guessed: Bool = false
        if filled.arrive == nil || filled.arriveGuess {
            filled.arrive = Part.am
            filled.early = true
            guessed = true
        }
        if filled.leave == nil || filled.leaveGuess {
            filled.leave = Part.eve
            guessed = true
        }
        if filled.people == nil {
            filled.people = START_PEOPLE_GUESS
        }
        let ready: TripFormValue = filled
        let said: String = guessed ? "開好了。先當第一天一早到、最後一天晚上走，不對的到「\(SETTINGS_NAME)」改。" : "開好了。"
        let from: String? = store.startDraft.from
        let visits: [String: String] = store.startDraft.fromVisits
        Haptic.notify(.success)
        // 馬上要升半頁，兩個動畫不要撞在一起
        store.act(animated: false) { (d: inout AppState) -> String? in
            return putBlankTrip(&d, ready, from: from, visits: visits) ? said : nil
        }
        store.startDraft = StartDraft()
        nagged = false
        sheets.open(.pasteTrip(day: 1))
    }

    /// 第三步：下次再來會先排的那一句，再來是跟誰去、這趟特別想要的、自己開車、哪幾段沒空。都可以跳過
    private var wholeStep: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            wantedNote
            formParts(TRIP_FORM_EXTRAS)
        }
    }

    var body: some View {
        let now: Int = step
        // 單頁當成第 0 步、只有一步：外框不畫圓點，從第一步換過來時照換步捲回最上面
        StartStepShell(
            step: quick ? 0 : now, count: quick ? 1 : stepCount, title: title(now), note: note(now),
            onBack: backAction(now), scrollTo: scrollTarget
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
            if quick {
                StartQuickFields(value: formBinding)
            } else {
                switch now {
                case 1: datesStep
                case 2: formParts(TRIP_FORM_BASICS)
                default: wholeStep
                }
            }
        }
    }

    /// 表單的幾段（欄位在 TripForm.swift）
    private func formParts(_ parts: Set<TripFormPart>) -> some View {
        return TripForm(
            value: formBinding, minStart: store.today, fallbackBase: store.s.settings.base,
            starting: true, parts: parts)
    }

    /// 第一步：必填的去哪、月曆在最上面（2026-12-30，客群模擬第三輪 D3），再來是可以不碰的：旅行牌那張小牌、
    /// 貼上來和今天就出發那兩列。最下面是不常用的兩顆（拿回剛剛那一趟、回原本那一趟）
    private var datesStep: some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            formParts([.dates])
            TravelRow(spot: travelSpot) { travel = TravelOpen(store) }
            pasteEntry
            extras
        }
    }

    /// 已經有行程的人、今天就要出發的人不用走三步
    private var pasteEntry: some View {
        DomySection {
            SettingsRow(store.startDraft.paste ? "不貼了，一步一步填" : "我已經有行程，貼上來") {
                pasteTapped()
            }
            .accessibilityIdentifier("start-paste")
            SettingsRow(QUICK_TITLE, value: "只問四件事") {
                quickTapped()
            }
            .accessibilityIdentifier("start-quick")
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

    /// 日子過期的那句、還沒選什麼（按過下一步才講，點了捲過去）、這一步的按鈕。外框和高度回報在 StartSteps.swift 的 StartBar
    @ViewBuilder
    private func bar(_ now: Int) -> some View {
        let lack: [String] = missing(now)
        let showLack: Bool = nagged && !lack.isEmpty
        // 這兩行字都靠左：兩行時置中會變成第一行滿版、第二行縮在中間，看起來像兩種對齊
        if !quick, now == 1, let past = store.startDraft.expired, form.start == nil {
            DomyText("你選的 \(fmtDay(past))已經過了，這趟還沒排。重選一次到的那天。", .footnote, tone: .destructive)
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
        if quick {
            // 還沒選城市不知道手機排不排得了，先寫幫我排；選了沒資料的城市又叫不到 AI 才照實寫開空的。
            // 免費那次用過了：按了是開好這趟、接著付費頁，不能寫成會幫你排
            DomyButton(
                needsPass ? PASS_GO_TITLE : (whole || pack || form.city == nil ? "幫我排" : "先開一趟空的"), fullWidth: true
            ) {
                goQuick()
            }
            .accessibilityIdentifier("start-go")
            // 單頁平常只有一顆；要通行證的時候才多這一顆，不想買的人有路走
            if needsPass {
                blankButton
            }
        } else if now >= stepCount {
            // 叫不到 AI、手機也沒有那裡的資料：按了是開空的，按鈕就照實寫
            DomyButton(needsPass ? PASS_GO_TITLE : (whole || pack ? "幫我排" : "先開一趟空的"), fullWidth: true) {
                go()
            }
            .accessibilityIdentifier("start-go")
            // 主按鈕已經是開空的就不放第二顆
            if whole || pack {
                blankButton
            }
        } else if now == 1 && store.startDraft.paste {
            DomyButton("貼上行程", fullWidth: true) {
                goPaste()
            }
            .accessibilityIdentifier("start-paste-go")
        } else {
            DomyButton("下一步", fullWidth: true) {
                next()
            }
            .accessibilityIdentifier("start-next")
        }
    }

    /// 次要的「先開空的，我自己放」。StartBar 裡每一塊隔 s1，跟上面的主按鈕補到 s2
    private var blankButton: some View {
        DomyButton(BLANK_GO_TITLE, variant: .secondary, fullWidth: true) {
            goBlank()
        }
        .padding(.top, T.Space.s1)
        .accessibilityIdentifier("start-blank")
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

    /// 按鈕上講是哪一趟，只寫到的那天（例：12/23）：名字加星期一行放不下會被切。名字和星期給 VoiceOver 念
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
                label: "復原，拿回「\(tripTitle(trip))・\(fmtDay(trip.start))開始」"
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
                label: "回到「\(tripTitle(back.trip))・\(fmtDay(back.trip.start))開始」"
            ) {
                store.act(undoable: true) { (d: inout AppState) -> String? in
                    return openShelved(&d, backId)
                }
            }
            .accessibilityIdentifier("start-return")
        }
    }
}
