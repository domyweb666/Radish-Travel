// 旅行類型：個人遊、親子遊、情侶、朋友多人，每一種各存一套平常的我。
// 2026-12-10 多米：「平常的我應該要設成類別，就是可以選個人遊，或是親子遊或是情侶多人朋友一起玩。有不同類型可以設定」
// 現在這一種的那一套放在 AppState.settings（排行程、問 AI 都照它），其他種放在 kindSettings。
// 第一次切到某一種時，從現在這一套複製一份當起點，不用從頭填。
// 「從行程學到的」（以後不排）是人學到的，不分哪一種旅行，切換時跟著走。
// 過敏和絕對不吃的四種共用一份（多米 2026-12-26 定）：以現在這一套（AppState.settings）的為準，讀別套一律走 settingsOf。
import Foundation

let TRIP_KIND: [TripKind: String] = [
    .solo: "個人遊",
    .family: "親子遊",
    .couple: "情侶",
    .friends: "朋友多人",
]

/// 這種旅行通常幾個人。開一趟時還沒選人數，選了類型就先幫忙選，人數那一格旁邊寫「先幫你選的」。
/// 數字要是表單上有的那幾顆（1、2、4；4 是「三四個人」）。親子遊、朋友多人是猜的，所以畫面上要講是幫忙選的
let TRIP_KIND_PEOPLE: [TripKind: Int] = [.solo: 1, .couple: 2, .family: 4, .friends: 4]

/// 切到另一種旅行的平常的我。有現在這趟、而這趟不是那一種的話，標成設定改過（回這趟可以照新的重排）。
/// 回 false 是本來就是那一種，什麼都沒動
@discardableResult
func switchKind(_ d: inout AppState, _ to: TripKind) -> Bool {
    if d.kind == to { return false }
    let from: TripKind = d.kind
    d.kindSettings[from] = d.settings
    var next: Settings = settingsOf(d, to) ?? copiedSettings(d)
    next.learned = d.settings.learned
    d.kindSettings[to] = nil
    d.settings = next
    d.kind = to
    if let t = d.trip, (t.kind ?? TripKind.solo) != to {
        d.settingsDirty = true
    }
    return true
}

/// 還沒設過的那一種，拿現在這一套抄一份當起點。牌的名字是這一套自己的，不跟著抄
func copiedSettings(_ s: AppState) -> Settings {
    return withoutCardName(s.settings)
}

func withoutCardName(_ st: Settings) -> Settings {
    var out: Settings = st
    out.cardName = nil
    return out
}

/// 「旅遊類型」那一排每一顆的字。那一套的旅行牌做完、又取了名字的，名字寫在後面，才認得出是哪一套
func kindChipText(_ s: AppState, _ kind: TripKind) -> String {
    let base: String = TRIP_KIND[need: kind]
    guard let st = settingsOf(s, kind), let name = st.cardName, travelPicks(from: st, kind: kind).done else { return base }
    return base + "・" + name
}

/// 某一種旅行的那一套平常的我。現在這一種回 settings；還沒設過的回 nil。過敏和絕對不吃的一律是共用的那一份
func settingsOf(_ s: AppState, _ kind: TripKind) -> Settings? {
    if kind == s.kind { return s.settings }
    guard let own = s.kindSettings[kind] else { return nil }
    return sharingEats(own, s.settings)
}

/* ---------- 過敏和絕對不吃的，四種共用一份 ---------- */

private let EAT_KEYS: Set<ToldKey> = [.allergy, .avoid]

/// 這兩項他答過沒有。清單有東西就一定是他說過的
private func eatsTold(_ st: Settings) -> Set<ToldKey> {
    var out: Set<ToldKey> = toldOf(st).intersection(EAT_KEYS)
    if !st.allergy.isEmpty { out.insert(.allergy) }
    if !st.avoid.isEmpty { out.insert(.avoid) }
    return out
}

private func putEats(_ st: inout Settings, _ allergy: [String], _ avoid: [String], _ said: Set<ToldKey>) {
    st.allergy = allergy
    st.avoid = avoid
    let now: Set<ToldKey> = toldOf(st)
    let next: Set<ToldKey> = now.subtracting(EAT_KEYS).union(said)
    if next == now { return }
    st.told = next.map { (k: ToldKey) -> String in k.rawValue }.sorted()
}

/// st 這一套，過敏和絕對不吃的（含答過沒有）換成 from 的。其他一項都不動
func sharingEats(_ st: Settings, _ from: Settings) -> Settings {
    var out: Settings = st
    putEats(&out, from.allergy, from.avoid, eatsTold(from))
    out.vegEggs = from.vegEggs
    return out
}

/// 存著的另外幾套跟現在這一套對齊。每次改完狀態叫一次（AppStore 的 act、undo），檔案裡就不會留著刪掉的舊過敏
func syncEats(_ d: inout AppState) {
    for k in TripKind.allCases {
        guard let own = d.kindSettings[k] else { continue }
        d.kindSettings[k] = sharingEats(own, d.settings)
    }
}

/// 舊檔四套各記各的：全部取聯集，一項都不丟，現在這一套的排前面。只做一次，做過記在 eatShared 跟著存檔走，
/// 之後他刪掉的不會再被哪一套帶回來。讀存檔、還原備份、貼文字備份都走 AppState 的 init(from:)，在那裡叫
func mergeEats(_ d: inout AppState) {
    if d.eatShared { return }
    d.eatShared = true
    var allergy: [String] = []
    var avoid: [String] = []
    var said: Set<ToldKey> = []
    let others: [Settings] = TripKind.allCases.compactMap { (k: TripKind) -> Settings? in d.kindSettings[k] }
    for st in [d.settings] + others {
        for x in st.allergy where !allergy.contains(x) { allergy.append(x) }
        for x in st.avoid where !avoid.contains(x) { avoid.append(x) }
        said.formUnion(eatsTold(st))
    }
    putEats(&d.settings, allergy, avoid, said)
    syncEats(&d)
}

/// 不愛吃的還是各套分開。別套加了「絕對不吃」、這一套本來寫不愛的那一樣，算絕對不吃；存著不刪，拿掉絕對不吃就回到不愛
func mehShown(_ st: Settings) -> [String] {
    return st.meh.filter { (x: String) -> Bool in !st.avoid.contains(x) }
}

/// 使用者自己選過的「跟誰去」。開一趟時沒選（kindUnsaid）、舊檔沒記的是 nil，畫面和 AI 都不講這趟是哪一種。
/// 照哪一套排、切趟時換哪一套還是看 kind
func saidKind(_ t: Trip) -> TripKind? {
    return t.kindUnsaid == true ? nil : t.kind
}

/// 「我」換了旅遊類型之後提示條的那一句。t 是現在這趟，沒有是 nil
func kindSwitchedText(_ to: TripKind, _ t: Trip?) -> String {
    let done: String = "換成\(TRIP_KIND[need: to])那一套。"
    guard let t, (t.kind ?? TripKind.solo) != to else { return done }
    guard let own = saidKind(t) else { return done + "這趟排好的站沒動。" }
    return done + "這趟還是\(TRIP_KIND[need: own])，排好的站沒動。"
}

/// 「我」的旅遊類型下面那行灰字：這趟是哪一種。沒選過的，跟現在這一套一樣就不用講（nil）
func tripKindNote(_ now: TripKind, _ t: Trip) -> String? {
    let same: Bool = (t.kind ?? TripKind.solo) == now
    guard let own = saidKind(t) else { return same ? nil : "這趟排好的站沒有跟著換。" }
    return same ? "這趟是\(TRIP_KIND[need: own])。" : "這趟是\(TRIP_KIND[need: own])，排好的站沒有跟著換。"
}

/// 送給 AI 的一句：這趟是什麼樣的旅行。舊檔、沒選的不講
func kindLine(_ t: Trip) -> String {
    guard let k = saidKind(t) else { return "" }
    return "這趟是\(TRIP_KIND[need: k])。"
}

/* ---------- 開一趟多問的兩樣：跟誰去、這趟特別想要的（.vibe/排整趟規格.md 第 3 節） ---------- */

/// 「跟誰去」每一顆的字。可以選好幾個；跟上面那四套平常的我是兩回事，選了不會換哪一套
let TRIP_WHO: [TripWho: String] = [
    .me: "自己",
    .partner: "另一半",
    .friends: "朋友",
    .kids: "帶小孩",
    .elders: "帶長輩",
]

/// 畫面上排的順序
let TRIP_WHOS: [TripWho] = [.me, .partner, .friends, .kids, .elders]

/// 小孩幾歲那一格最多幾個字（「5 歲和 8 歲」）
let KID_AGE_MAX: Int = 20

/// 「這趟特別想要的」最多幾個字。原本 80，同行的人不吃什麼也寫這裡，放寬到 200
let TRIP_WISH_MAX: Int = 200

/// 小孩幾歲那一格存之前整理：去頭尾空白、截到上限。空的是 nil
func cleanKidAge(_ raw: String) -> String? {
    let text: String = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return text.isEmpty ? nil : String(text.prefix(KID_AGE_MAX))
}

/// 選好的「跟誰去」存之前整理：照畫面的順序、不重複；沒選帶小孩就不留年紀。都沒選是 nil
func cleanWho(_ picked: [TripWho], kidAge: String) -> (who: [TripWho]?, kidAge: String?) {
    let who: [TripWho] = TRIP_WHOS.filter { (k: TripWho) -> Bool in picked.contains(k) }
    if who.isEmpty { return (who: nil, kidAge: nil) }
    return (who: who, kidAge: who.contains(TripWho.kids) ? cleanKidAge(kidAge) : nil)
}

/// 送給 AI 的「跟誰去」：「另一半、帶小孩（小孩 5 歲）、帶長輩」。沒選是空字串，不講
func whoText(_ who: [TripWho]?, _ kidAge: String?) -> String {
    let list: [TripWho] = TRIP_WHOS.filter { (k: TripWho) -> Bool in (who ?? []).contains(k) }
    let age: String = (kidAge ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let bits: [String] = list.map { (k: TripWho) -> String in
        if k == TripWho.kids && !age.isEmpty { return "\(TRIP_WHO[need: k])（小孩 \(age)）" }
        return TRIP_WHO[need: k]
    }
    return bits.joined(separator: "、")
}
