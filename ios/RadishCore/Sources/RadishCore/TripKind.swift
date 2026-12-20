// 旅行類型：個人遊、親子遊、情侶、朋友多人，每一種各存一套平常的我。
// 2026-12-10 多米：「平常的我應該要設成類別，就是可以選個人遊，或是親子遊或是情侶多人朋友一起玩。有不同類型可以設定」
// 現在這一種的那一套放在 AppState.settings（排行程、問 AI 都照它），其他種放在 kindSettings。
// 第一次切到某一種時，從現在這一套複製一份當起點，不用從頭填。
// 「從行程學到的」（以後不排）是人學到的，不分哪一種旅行，切換時跟著走。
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
    var next: Settings = d.kindSettings[to] ?? d.settings
    next.learned = d.settings.learned
    d.kindSettings[to] = nil
    d.settings = next
    d.kind = to
    if let t = d.trip, (t.kind ?? TripKind.solo) != to {
        d.settingsDirty = true
    }
    return true
}

/// 某一種旅行的那一套平常的我。現在這一種回 settings；還沒設過的回 nil
func settingsOf(_ s: AppState, _ kind: TripKind) -> Settings? {
    if kind == s.kind { return s.settings }
    return s.kindSettings[kind]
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
