// 客群模擬第二輪的卡點（2026-12-29，Q3）用到的規則：半夜還在外面、中途換住的地方排在哪一天、排得離住處很遠的那一晚、
// 一站的時間怎麼寫、改站名、同一個時段裡往前往後。純函式，不碰畫面。
import Foundation

/* ---------- 半夜還在外面 ---------- */

/// 凌晨幾點以前還算前一晚。過了照新的一天
let LAST_NIGHT_UNTIL: Int = 4

/// 手機日期是 today、現在 hour 點，算哪一天：4 點前還是前一天
func nightDay(_ today: String, hour: Int) -> String {
    return hour < LAST_NIGHT_UNTIL ? addDays(today, -1) : today
}

/// 這趟現在在哪個階段、第幾天。全 app 的「現在第幾天」都從這裡來，不要自己拿日期去叫 phaseOf。
/// 旅途中 4 點前還算前一天：第 2 天凌晨是第 1 天晚上，走完隔天的凌晨還是最後一天晚上，出發日凌晨還沒出發。
/// 還有幾天出發照真的日期數，所以出發日凌晨是 0 天。假裝第幾天（debugDay）時就是那一天，不往前推
func phaseNow(_ start: String, _ days: Int, _ today: String, _ debugDay: Int?, hour: Int) -> Phase {
    let real: Phase = phaseOf(start, days, today, debugDay)
    if debugDay != nil { return real }
    if case .plan = real { return real }
    let now: Phase = phaseOf(start, days, nightDay(today, hour: hour), nil)
    if case .plan = now { return Phase.plan(daysToGo: 0) }
    return now
}

/// 今日頁要不要把「回住的地方」放到最上面：旅途中過了半夜到 4 點前（chatClock 的小時是 24 到 27）。
/// 最後一天過了半夜已經退房，不放
func homeOnTop(_ t: Trip, _ c: ChatClock) -> Bool {
    guard case .trip(let day) = c.phase else { return false }
    return c.hour >= 24 && day < t.days
}

/// 還有幾天。存的是抵達當地那天：晚上飛、隔天才到的，前一天寫「明天出發」會看成還沒要走，所以寫明天到。
/// 0 是出發日的凌晨
func daysLeftText(_ days: Int) -> String {
    if days <= 0 { return "今天到" }
    return days == 1 ? "明天到" : "還有 \(days) 天出發"
}

/* ---------- 中途換住的地方 ---------- */

/// 第 index 間可以改成從哪幾天晚上起：別間沒用到的每一天都行，插在中間、跳到別間前後都可以。
/// index 是 nil 就是要新加一間
func stayFreeDays(_ stays: [TripStay], _ index: Int?, days: Int) -> [Int] {
    if days < 3 { return [] }
    var used: Set<Int> = []
    for (i, x) in stays.enumerated() where i != index { used.insert(x.from) }
    return (2..<days).filter { (d: Int) -> Bool in !used.contains(d) }
}

/// 新加一間先放在哪一天：旅途中先放今晚，今晚有了就放後面最近的空的；出發前照 stayNextDay
func stayAddDay(_ stays: [TripStay], days: Int, today: Int?) -> Int? {
    let free: [Int] = stayFreeDays(stays, nil, days: days)
    guard let today else { return stayNextDay(stays, days: days) }
    return free.first { (d: Int) -> Bool in d >= today } ?? free.last
}

/// 還沒決定住哪：名字和位置都沒有
func stayOpen(_ x: TripStay) -> Bool {
    let named: Bool = !(x.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    return !named && x.spot == nil
}

/// 那天最後一站離當晚住的地方超過幾公里就問要不要換地方住
let STAY_FAR_KM: Double = 40

/// 排得離住處很遠的那幾晚。from 到 to 連著都在同一帶；near 是那一帶的最後一站，拿來講給他聽
struct FarNights: Hashable, Sendable {
    var from: Int
    var to: Int
    var near: String
    var km: Int
}

/// 那天最後一個有位置的站
private func lastPlaced(_ t: Trip, _ day: Int) -> Stop? {
    let last: Found? = dayStops(t, day).last { (x: Found) -> Bool in x.it.lat != nil && x.it.lng != nil }
    return last?.it
}

/// 第一段最後一站離當晚住處超過 STAY_FAR_KM 的晚上。從 today 晚上看起。
/// 不知道住哪、最後一站沒有位置、已經說過還沒決定的那幾晚不算
func farNights(_ t: Trip, _ st: Settings, today: Int = 1) -> FarNights? {
    if t.days < 3 { return nil }
    var out: FarNights? = nil
    var spot: GeoPt? = nil
    for day in max(2, today)..<max(t.days, max(2, today) + 1) where day < t.days {
        guard let it = lastPlaced(t, day), let home = homeSpotAt(st, t, day, .end) else {
            if out != nil { break }
            continue
        }
        let here: GeoPt = GeoPt(lat: it.lat, lng: it.lng)
        guard let far = km(GeoPt(home), here), far > STAY_FAR_KM else {
            if out != nil { break }
            continue
        }
        if let first = out, let was = spot {
            // 又換到另一帶了：那是下一段，先問這一段
            guard let gap = km(was, here), gap <= STAY_FAR_KM else { break }
            out = FarNights(from: first.from, to: day, near: first.near, km: first.km)
        } else {
            out = FarNights(from: day, to: day, near: it.n, km: Int(far.rounded()))
            spot = here
        }
    }
    return out
}

/// 「第 9 天晚上」「第 9 到 11 天晚上」
func farNightWord(_ x: FarNights) -> String {
    return x.from == x.to ? "第 \(x.from) 天晚上" : "第 \(x.from) 到 \(x.to) 天晚上"
}

/// 加那幾晚住的地方。之後那一晚本來沒有換，就接回原本住的那一間，不會變成後面都住這裡
func addFarStay(_ t: inout Trip, _ x: FarNights, name: String?, spot: StaySpot?) {
    let before: Trip = t
    var list: [TripStay] = staysClean(t.stays, days: t.days) ?? []
    let back: Int = x.to + 1
    let had: Bool = list.contains { (s: TripStay) -> Bool in s.from == back }
    if back < t.days && !had {
        let was: Trip = tripAt(t, back, .end)
        list.append(TripStay(from: back, name: was.stayName, spot: was.staySpot))
    }
    list.removeAll { (s: TripStay) -> Bool in s.from >= x.from && s.from <= x.to }
    list.append(TripStay(from: x.from, name: name, spot: spot))
    t.stays = staysClean(list, days: t.days)
    clearHomeGo(&t, from: before)
}

/* ---------- 一站的時間 ---------- */

/// 自己寫的幾點到，拆得出時刻的寫成「17:30」。拆不出來是 nil
func clockShown(_ it: Stop) -> String? {
    guard let clock = it.clock, let minutes = stopClockMinutes(clock) else { return nil }
    return bookClock(minutes)
}

/// 站名黏著的時刻（「一蘭 17:00」「10:00 羅浮宮」）拆開來。名字裡沒有、已經寫了自己的時間、拆完沒有名字的是 nil。
/// 只給自己加的、貼進來的站用
func splitNameClock(_ it: Stop) -> (name: String, clock: String)? {
    if it.mine != true || it.clock != nil { return nil }
    let time: String = "([01]?[0-9]|2[0-4]):[0-5][0-9](\\s*[-–~～]\\s*([01]?[0-9]|2[0-4]):[0-5][0-9])?"
    let name: String = it.n.trimmingCharacters(in: .whitespacesAndNewlines)
    let tail: Range<String.Index>? = name.range(of: "\\s+" + time + "$", options: .regularExpression)
    let head: Range<String.Index>? = name.range(of: "^" + time + "\\s+", options: .regularExpression)
    guard let cut = tail ?? head else { return nil }
    let clock: String = String(name[cut]).trimmingCharacters(in: .whitespacesAndNewlines)
    var rest: String = name
    rest.removeSubrange(cut)
    rest = rest.trimmingCharacters(in: .whitespacesAndNewlines)
    return rest.isEmpty || clock.isEmpty ? nil : (name: rest, clock: clock)
}

/// 站名最多幾個字
let STOP_NAME_MAX: Int = 40

/// 改自己加的那一站的名字。回提示條那一句；找不到、不是自己加的、沒有名字是 nil。位置不動
func renameStop(_ d: inout AppState, _ id: String, _ name: String) -> String? {
    let text: String = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(STOP_NAME_MAX))
    guard var trip = d.trip, let x = findItem(trip, id), x.it.mine == true, !text.isEmpty else { return nil }
    if text == x.it.n { return nil }
    trip.slots[x.si].items[x.ii].n = text
    d.trip = trip
    return "「\(x.it.n)」改叫「\(text)」。"
}

/// 把站名裡的時刻搬到「我的時間」。回提示條那一句；沒有可以拆的是 nil
func splitStopClock(_ d: inout AppState, _ id: String) -> String? {
    guard var trip = d.trip, let x = findItem(trip, id), let cut = splitNameClock(x.it) else { return nil }
    trip.slots[x.si].items[x.ii].n = cut.name
    trip.slots[x.si].items[x.ii].clock = cut.clock
    d.trip = trip
    return "「\(cut.name)」的時間拆出來了：\(cut.clock)。"
}

/* ---------- 電話和官網 ---------- */

/// Apple 地圖上一個地方的位置。同一筆查到的，座標一個字都不差
struct ContactSpot: Hashable, Sendable {
    var lat: Double
    var lng: Double
}

/// Apple 地圖給的電話和官網。拿不到的是 nil
struct PlaceContact: Hashable, Sendable {
    var phone: String?
    var web: String?
}

/// 電話、官網最多留幾個字，再長的不是正常的，不收
private let CONTACT_PHONE_MAX: Int = 40
private let CONTACT_WEB_MAX: Int = 500

/// 整理地圖給的電話和官網：撥不出去的電話、不是 http／https 的網址不收。兩個都沒有是 nil
func placeContact(phone: String?, web: String?) -> PlaceContact? {
    let number: String = (phone ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let link: String = (web ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let call: Bool = number.count <= CONTACT_PHONE_MAX && telLink(number) != nil
    let open: Bool = link.count <= CONTACT_WEB_MAX && bookHost(link) != nil
    if !call && !open { return nil }
    return PlaceContact(phone: call ? number : nil, web: open ? link : nil)
}

/// 撥號的網址：「+81 3-1234-5678」變「tel:+81312345678」。分機不撥；沒有國碼的照原樣撥，不猜是哪一國。撥不出去是 nil
func telLink(_ phone: String?) -> String? {
    var text: String = (phone ?? "").replacingOccurrences(of: "(0)", with: "")
    if let cut = text.range(of: "[,;#]|ext|x", options: [.regularExpression, .caseInsensitive]) {
        text = String(text[..<cut.lowerBound])
    }
    let kept: String = text.filter { (ch: Character) -> Bool in "+0123456789".contains(ch) }
    let digits: String = kept.filter { (ch: Character) -> Bool in ch != "+" }
    if digits.count < 3 { return nil }
    return "tel:" + (kept.hasPrefix("+") ? "+" : "") + digits
}

/// 地圖查到的電話、官網補進同一個位置的站（這趟的、下次再來的）。已經有的不動，查不到的不寫
func fillContacts(_ d: inout AppState, _ known: [ContactSpot: PlaceContact]) {
    if known.isEmpty { return }
    if let trip = d.trip {
        for si in trip.slots.indices {
            for ii in trip.slots[si].items.indices {
                if let got = contactFor(trip.slots[si].items[ii], known) {
                    d.trip?.slots[si].items[ii].phone = got.phone
                    d.trip?.slots[si].items[ii].web = got.web
                }
            }
        }
    }
    for i in d.seeds.indices {
        guard let stop = d.seeds[i].stop, let got = contactFor(stop, known) else { continue }
        d.seeds[i].stop?.phone = got.phone
        d.seeds[i].stop?.web = got.web
    }
}

private func contactFor(_ it: Stop, _ known: [ContactSpot: PlaceContact]) -> PlaceContact? {
    if it.phone != nil || it.web != nil { return nil }
    guard let lat = it.lat, let lng = it.lng else { return nil }
    return known[ContactSpot(lat: lat, lng: lng)]
}

/* ---------- 去過的那一站寫過的時間 ---------- */

/// 去過的地方和相簿上寫的時間。填過訂的時間就寫那個，沒有才寫「我的時間」；拆不出幾點的照原本的字
func visitedWhen(_ it: BasketItem) -> String? {
    if let at = it.bookAt, let minutes = bookMinutes(at) { return "訂的時間 " + bookClock(minutes) }
    let clock: String = (it.clock ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    return clock.isEmpty ? nil : "我的時間 " + clock
}

/// 去過的地方看得到的備註。沒寫、只有空白是 nil
func visitedMemo(_ it: BasketItem) -> String? {
    let memo: String = (it.memo ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    return memo.isEmpty ? nil : memo
}
