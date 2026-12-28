// 城市：這趟在哪個城市、這個城市有沒有整理好的資料（2026-12-23，docs/通用城市-2026-12-23/01-實作分工.md）。
// 任何城市都能開一趟。有整理好資料的列在 CITY（現在只有首爾），其他城市的名字、座標跟著行程存在 cityInfo。
// 「有沒有資料」全 app 只問 cityHasPack（Trip、TripDraft 有 hasPack 可以直接問），不要自己比對 "seoul"。
import Foundation

struct CityInfo: Codable, Hashable, Sendable {
    let key: String
    let name: String
    let country: String
    /// 市中心。兩個都是 0 是不知道在哪（isLocated）
    let lat: Double
    let lng: Double
    /// 國碼，大寫兩個字母：KR、JP
    var cc: String? = nil
    /// 時區代號，例 Asia/Tokyo。這一段只存著，第二段才用
    var zone: String? = nil
    /// 離市中心多遠（公里）以內算這一趟，選城市時照那一區的大小算（cityReachFrom）。沒有就 150，舊檔沒有
    var reach: Double? = nil

    var isLocated: Bool {
        return lat != 0 || lng != 0
    }
}

let SEOUL_CITY: CityInfo = CityInfo(
    key: "seoul", name: "首爾", country: "韓國", lat: 37.5665, lng: 126.9780, cc: "KR", zone: "Asia/Seoul")

/// 還沒有這趟、不知道在哪個城市時用的。不能拿首爾頂替。
/// 沒有座標，查地點不限範圍；代號不是空的，cityHasPack 才會回沒有資料
let NO_CITY: CityInfo = CityInfo(key: "none", name: "", country: "", lat: 0, lng: 0)

/// 有整理好資料的城市。座標是市中心，地圖上那個城市的行李箱放這裡
let CITY: [String: CityInfo] = ["seoul": SEOUL_CITY]

/// 沒有資料的城市要直說的那一句
let NO_PACK_TEXT: String = "這裡還沒有整理好的資料"

/* ---------- 這趟在哪、有沒有資料 ---------- */

/// 這個城市有沒有整理好的資料。沒寫城市是舊檔，當首爾；寫了表上沒有的，就是沒有資料
func cityHasPack(_ key: String?) -> Bool {
    guard let key, !key.isEmpty else { return true }
    return CITY[key] != nil
}

/// 城市代號（和跟著行程存的那一份）→ 城市。沒寫是首爾；不認得、又沒有存名字的，照實說不知道，不會變成首爾
func cityOf(_ key: String?, _ info: CityInfo? = nil) -> CityInfo {
    guard let key, !key.isEmpty else { return SEOUL_CITY }
    if let known = CITY[key] { return known }
    if let info { return info }
    return CityInfo(key: key, name: "沒有記名字的城市", country: "其他", lat: 0, lng: 0)
}

extension Trip {
    var hasPack: Bool {
        return cityHasPack(city)
    }

    var cityNow: CityInfo {
        return cityOf(city, cityInfo)
    }
}

extension TripDraft {
    var hasPack: Bool {
        return cityHasPack(city)
    }

    var cityNow: CityInfo {
        return cityOf(city, cityInfo)
    }

    /// 選好城市。代號和名字座標一起寫，不要分開設：只寫一半會變成首爾或沒有名字的城市。
    /// 住明洞那一帶只有首爾有，換到別的城市一起拿掉
    mutating func setCity(_ c: CityInfo) {
        city = c.key
        cityInfo = cityHasPack(c.key) ? nil : c
        if !cityHasPack(c.key) { base = nil }
    }
}

/* ---------- 選城市 ---------- */

/// 選到的地方離首爾市中心這麼近（公里），就是首爾
private let CITY_SAME_KM: Double = 12
private let SEOUL_NAMES: Set<String> = ["首爾", "首爾市", "首爾特別市", "서울", "서울시", "서울특별시", "seoul"]

/// 地圖上查到的城市變成 CityInfo。選到首爾就回 SEOUL_CITY，資料才接得上。
/// 名字空的、座標不對的是 nil。country 是給人看的國名，沒有就用國碼。reach 是 cityReachFrom 算的
func newCity(
    _ name: String, cc: String?, country: String? = nil, lat: Double, lng: Double, zone: String? = nil,
    reach: Double? = nil
) -> CityInfo? {
    let title: String = name.trimmingCharacters(in: .whitespacesAndNewlines)
    if title.isEmpty || !lat.isFinite || !lng.isFinite { return nil }
    if abs(lat) > 90 || abs(lng) > 180 || (lat == 0 && lng == 0) { return nil }
    let code: String = (cc ?? "").trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    if code == "KR" {
        if SEOUL_NAMES.contains(title.lowercased()) { return SEOUL_CITY }
        if cityFar(SEOUL_CITY, lat, lng) <= CITY_SAME_KM { return SEOUL_CITY }
    }
    var land: String = (country ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    // 跟首爾那一列同一個國名，去過的地方才會分在同一組
    if code == "KR" { land = SEOUL_CITY.country }
    if land.isEmpty { land = code.isEmpty ? "其他" : code }
    // 同名的城市不只一個，代號帶上大概的經緯度
    let plain: String = title.lowercased().filter { (ch: Character) -> Bool in ch.isLetter || ch.isNumber }
    let spot: String = "\(Int(lat.rounded()))_\(Int(lng.rounded()))"
    let head: String = code.isEmpty ? "xx" : code.lowercased()
    return CityInfo(
        key: "\(head)-\(plain)-\(spot)", name: title, country: land, lat: lat, lng: lng,
        cc: code.isEmpty ? nil : code, zone: zone, reach: reach)
}

/* ---------- 離這個城市多遠 ---------- */

/// 沒有資料的城市，離市中心直線這麼遠（公里）以內都收：住東京、去日光也算這一趟
private let CITY_REACH_KM: Double = 150
/// 選的是一大區（沖繩、北海道）時，最遠收到這裡
private let CITY_REACH_MAX_KM: Double = 700
/// 選到的是一個行政區，地圖給的半徑比這還小就不採信
private let CITY_AREA_MIN_KM: Double = 30
/// 州、省很大的國家。選到整個州、地圖又沒給半徑時，收這麼遠
private let CITY_BIG_CC: Set<String> = ["US", "CA", "AU", "CN", "RU", "BR", "IN"]
private let CITY_BIG_KM: Double = 300
/// 台灣人會直接選、境內又特別遠的兩個。地圖的半徑常常只算到本島，所以寫死至少多遠：
/// 那霸到石垣約 410、到與那國約 510；札幌到知床約 340
private let CITY_WIDE_JP: [(names: Set<String>, km: Double)] = [
    (names: ["沖繩", "沖繩縣", "沖縄", "沖縄県", "沖繩本島", "okinawa", "okinawa prefecture"], km: 550),
    (names: ["北海道", "hokkaido"], km: 400),
]
/// 東京都的範圍算到小笠原（一千公里外），照它算會連大阪都收
private let CITY_TOKYO: Set<String> = ["東京", "東京都", "tokyo"]

/// 選到的地方要收多遠（公里），150 到 700。area 是選到整個行政區（縣、州），不是一個市。
/// regionKm 是地圖上那一區的半徑（從市中心量到最遠），拿不到是 nil。
/// 半徑拿不到或太小：沖繩、北海道照上面那張表，州很大的國家 300，其他 nil（就是 150）
func cityReachFrom(_ name: String, cc: String?, area: Bool, regionKm: Double?) -> Double? {
    let code: String = (cc ?? "").uppercased()
    let title: String = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    if code == "JP" && CITY_TOKYO.contains(title) { return nil }
    var out: Double = 0
    if let km = regionKm, km.isFinite, !area || km >= CITY_AREA_MIN_KM {
        out = km
    } else if area && CITY_BIG_CC.contains(code) {
        out = CITY_BIG_KM
    }
    if code == "JP" {
        for row in CITY_WIDE_JP where row.names.contains(title) { out = max(out, row.km) }
    }
    if out <= CITY_REACH_KM { return nil }
    return min(out, CITY_REACH_MAX_KM)
}

/// 離市中心直線幾公里
private func cityFar(_ c: CityInfo, _ lat: Double, _ lng: Double) -> Double {
    return linkKm((lat: c.lat, lng: c.lng), (lat: lat, lng: lng))
}

/// 查地點、貼連結時，離市中心多遠（公里）以內才收
func cityReachKm(_ c: CityInfo) -> Double {
    if c.key == SEOUL_CITY.key { return LINK_SEOUL_KM }
    guard let km = c.reach, km.isFinite else { return CITY_REACH_KM }
    return min(max(km, CITY_REACH_KM), CITY_REACH_MAX_KM)
}

/// 這個位置算不算在這個城市附近。不知道城市在哪就不擋
func inCityReach(_ c: CityInfo, _ lat: Double, _ lng: Double) -> Bool {
    return !c.isLocated || cityFar(c, lat, lng) <= cityReachKm(c)
}

/// 太遠不收時講的那句
func cityFarText(_ c: CityInfo) -> String {
    if c.key == SEOUL_CITY.key { return LINK_FAR_TEXT }
    return "這個地方離\(c.name)超過 \(Int(cityReachKm(c))) 公里，不在這趟附近。"
}

/* ---------- 這趟用得到的資料 ---------- */

/// 這個城市的內建地點。沒有資料的城市是空的。挑地點一律從這裡拿，不要直接用 PLACES
func placesOf(_ city: String?) -> [Place] {
    return cityHasPack(city) ? PLACES : []
}

func placesOf(_ t: Trip) -> [Place] {
    return placesOf(t.city)
}

/// 照代號找這趟的內建地點。東京那趟問 p1，回 nil，不會拿到首爾的
func placeOf(_ id: String, _ t: Trip) -> Place? {
    return placesOf(t).first { (p: Place) -> Bool in p.id == id }
}

/// 把首爾的地點排進別的城市時講的那句。可以排是 nil
func placeBlock(_ t: Trip, _ p: Place) -> String? {
    if t.hasPack { return nil }
    return "「\(p.n)」是首爾的地點，這趟在\(t.cityNow.name)，沒有排進去"
}

/// 沒有資料的城市，檢查表只放到哪裡都一樣的幾條。代號跟首爾那份同一條，標題、圖示才配得到
let CHECKLIST_ANY: [CheckItem] = [
    CheckItem(
        id: "c3", group: .todo, text: "看一下護照到期日。要不要簽證、能待幾天，先查外交部領事事務局", status: "未核對",
        checked: "2026-12-23", source: "—"),
    CheckItem(id: "c5", group: .todo, text: "買好 eSIM 或網卡", status: "未核對", checked: "2026-12-23", source: "—"),
    CheckItem(id: "c6", group: .todo, text: "保好旅遊險", status: "未核對", checked: "2026-12-23", source: "—"),
    CheckItem(
        id: "c11", group: .todo, text: "訂房和機票的確認信存一份在手機裡，沒網路也打得開", status: "未核對",
        checked: "2026-12-23", source: "—"),
    CheckItem(
        id: "c4", group: .pack, text: "轉接頭：先查當地用哪一種插座", status: "未核對", checked: "2026-12-23", source: "—"),
    CheckItem(
        id: "c12", group: .pack, text: "常用藥：感冒藥、腸胃藥、自己固定吃的藥。處方藥留著原包裝", status: "未核對",
        checked: "2026-12-23", source: "—"),
]

/// 這趟的檢查表。首爾用資料包那份，其他城市照國家換過（LocalFacts.swift）；
/// 自己開車、帶小孩、自己加的幾條接在後面，每個城市都一樣
func checklistOf(_ t: Trip) -> [CheckItem] {
    let base: [CheckItem] = t.hasPack ? homeChecks(CHECKLIST) : localChecklist(t.cityNow.cc)
    return base + baliChecks(t) + tripExtraChecks(t)
}

/// 這趟記花費能選哪幾種錢。別的城市還沒有當地的幣別，只能記台幣，不能標成韓元
func spendCurs(_ t: Trip) -> [SpendCur] {
    return t.hasPack ? [SpendCur.krw, SpendCur.twd] : [SpendCur.twd]
}

/// 花費預估少算了哪些，接在總數下面。沒有少算是 nil
func costGap(_ t: Trip) -> String? {
    if t.hasPack { return nil }
    return "\(NO_PACK_TEXT)，住宿、交通、門票沒有算進去。"
}

/* ---------- 下次再來 ---------- */

/// 首爾那趟：離這麼遠（公里）才算別的城市。以前 AI 可以加釜山、濟州的站，照樣排得回來
private let SEED_SEOUL_KM: Double = 500

/// 下次再來是每一趟共用的：這一個排不排得進這趟。記了城市的只排回同一個城市；
/// 舊檔沒記的照距離看，只有名字、不知道在哪的不擋。首爾自己收的照原本的距離看
func seedFits(_ s: Seed, _ t: Trip) -> Bool {
    if let from = s.city {
        if !t.hasPack { return from == t.cityNow.key }
        if !cityHasPack(from) { return false }
    }
    guard let it = s.stop else { return true }
    if !t.hasPack && PLACES.contains(where: { (p: Place) -> Bool in p.id == it.id }) { return false }
    guard let lat = it.lat, let lng = it.lng else { return true }
    let here: CityInfo = t.cityNow
    if t.hasPack { return cityFar(here, lat, lng) <= SEED_SEOUL_KM }
    return inCityReach(here, lat, lng)
}

/* ---------- 住的地方 ---------- */

/// 住的地方在哪。首爾一定有（沒查到就照那一帶）；別的城市查到位置才有，不拿市中心充數
func homeSpot(_ st: Settings, _ t: Trip) -> HotelPt? {
    if t.hasPack { return hotelPt(st, t) }
    guard let spot = t.staySpot else { return nil }
    return HotelPt(lat: spot.lat, lng: spot.lng, n: t.cityNow.name, kr: spot.kr)
}

/// 每天頭尾那一點。不知道住哪就沒有座標，那一段寫距離不明
func homePt(_ st: Settings, _ t: Trip) -> GeoPt {
    guard let h = homeSpot(st, t) else { return GeoPt(lat: nil, lng: nil) }
    return GeoPt(h)
}

/// 給人看的：「住的地方（明洞）」。別的城市沒有分哪一帶，只寫「住的地方」
func homeName(_ st: Settings, _ t: Trip) -> String {
    return t.hasPack ? "住的地方（\(hotelPt(st, t).n)）" : "住的地方"
}

/* ---------- 當地文字 ---------- */

/// 國碼 → 跟 Apple 地圖要地址時指定的語言。只放一種語言走遍全國的；
/// 瑞士、比利時、加拿大、新加坡、香港這種好幾種語言的不猜，不在表上就照手機的語言
private let CITY_LOCALE: [String: String] = [
    "KR": "ko_KR", "JP": "ja_JP", "TW": "zh_TW", "CN": "zh_CN", "TH": "th_TH", "VN": "vi_VN", "ID": "id_ID",
    "FR": "fr_FR", "DE": "de_DE", "AT": "de_AT", "IT": "it_IT", "ES": "es_ES", "PT": "pt_PT", "NL": "nl_NL",
    "GR": "el_GR", "TR": "tr_TR", "GB": "en_GB", "US": "en_US", "AU": "en_AU", "NZ": "en_NZ",
]

/// 用羅馬字母的語言，沒有重音符號時靠這幾個字認。認不出來就不說是當地文字
private let LOCAL_WORDS: [String: Set<String>] = [
    "fr": ["rue", "avenue", "boulevard", "quai", "du", "des", "les", "le", "musée", "gare"],
    "de": ["strasse", "platz", "der", "die", "das", "am", "bahnhof", "allee"],
    "it": ["via", "piazza", "corso", "viale", "di", "della", "del"],
    "es": ["calle", "plaza", "avenida", "paseo", "del", "los", "las", "el"],
    "pt": ["rua", "avenida", "largo", "do", "da", "dos"],
    "nl": ["straat", "plein", "gracht", "het", "van"],
    "id": ["jalan", "jl", "kota", "kabupaten", "pantai"],
    "tr": ["caddesi", "sokak", "mahallesi", "cad", "sok"],
    "vi": ["quan", "phuong"],
]

/// 日文才這樣寫、繁體中文不這樣寫的漢字
private let LOCAL_KANJI: Set<Character> = ["県", "駅", "沢", "渋", "桜", "図", "広", "浜", "区", "浅", "郷", "斎"]

/// 反查地址要指定哪一種語言。nil 是照手機的
func cityLocale(_ c: CityInfo) -> String? {
    guard let cc = c.cc else { return nil }
    return CITY_LOCALE[cc.uppercased()]
}

/// 這段字看得出是當地文字嗎。使用者打的中文、地圖回的英文都不算；看不出來就回 false，寧可不標
func localText(_ text: String, _ c: CityInfo) -> Bool {
    guard let locale = cityLocale(c) else { return false }
    let flat: String = text.precomposedStringWithCanonicalMapping
    let codes: [UInt32] = flat.unicodeScalars.filter { (u: Unicode.Scalar) -> Bool in
        return u.properties.isAlphabetic
    }.map { (u: Unicode.Scalar) -> UInt32 in u.value }
    if codes.isEmpty { return false }
    func holds(_ range: ClosedRange<UInt32>) -> Bool {
        return codes.contains { (v: UInt32) -> Bool in range.contains(v) }
    }
    let lang: String = String(locale.prefix(2))
    switch lang {
    case "ko":
        return holds(0xAC00...0xD7A3)
    case "ja":
        if holds(0x3041...0x3096) || holds(0x30A1...0x30FA) || flat.contains("丁目") { return true }
        return flat.contains { (ch: Character) -> Bool in LOCAL_KANJI.contains(ch) }
    case "zh":
        if !holds(0x4E00...0x9FFF) { return false }
        if locale == "zh_TW" { return true }
        // 中國用簡體：換成簡體還是一樣才算
        return flat.applyingTransform(StringTransform(rawValue: "Hant-Hans"), reverse: false) == flat
    case "th":
        return holds(0x0E01...0x0E4E)
    case "el":
        return holds(0x0370...0x03FF)
    default:
        let latin: Bool = codes.allSatisfy { (v: UInt32) -> Bool in v <= 0x024F || (0x1E00...0x1EFF).contains(v) }
        if !latin { return false }
        if lang == "en" { return true }
        if codes.contains(where: { (v: UInt32) -> Bool in v > 0x7F }) { return true }
        let words: [String] = flat.lowercased().components(separatedBy: CharacterSet.letters.inverted)
        let known: Set<String> = LOCAL_WORDS[lang] ?? []
        return words.contains { (w: String) -> Bool in known.contains(w) }
    }
}

/// 給司機看的那個名稱前面怎麼標。看不出是當地文字就只寫「名稱」
func localNameWord(_ text: String, _ c: CityInfo) -> String {
    return localText(text, c) ? "當地名稱" : "名稱"
}

/// 地址前面怎麼標
func localAddrWord(_ text: String, _ c: CityInfo) -> String {
    return localText(text, c) ? "當地地址" : "地址"
}

/// 「給司機看」請司機去的那一句，照國碼換當地話，中文由畫面寫在下面。
/// 台灣、香港、澳門、中國看得懂中文，回 nil 就只寫中文；沒有準備的國家、不知道哪一國的用英文。
/// 韓、日以外的幾句是 app 翻的，沒有當地人核對過，畫面會一起寫英文（DriverView）
func driverAsk(_ c: CityInfo) -> String? {
    switch (c.cc ?? "").uppercased() {
    case "KR": return "여기로 가 주세요"
    case "JP": return "ここまでお願いします"
    case "TH": return "กรุณาไปส่งที่นี่"
    case "VN": return "Làm ơn đưa tôi đến đây"
    case "FR": return "Emmenez-moi ici, s'il vous plaît"
    case "DE", "AT": return "Bitte bringen Sie mich hierher"
    case "ES": return "Lléveme aquí, por favor"
    case "IT": return "Mi porti qui, per favore"
    case "PT": return "Leve-me aqui, por favor"
    case "NL": return "Breng me hierheen, alstublieft"
    case "CZ": return "Odvezte mě sem, prosím"
    case "TR": return "Lütfen beni buraya götürün"
    case "ID": return "Tolong antar saya ke sini"
    case "MY": return "Tolong hantar saya ke sini"
    case "TW", "HK", "MO", "CN": return nil
    default: return DRIVER_ASK_EN
    }
}

let DRIVER_ASK_EN: String = "Please take me here"

/// 坐輪椅的多一句：我坐輪椅，車子放得下嗎。語言跟 driverAsk 同一張表，app 翻的，沒有當地人核對過
func driverWheelchair(_ c: CityInfo) -> String {
    switch (c.cc ?? "").uppercased() {
    case "KR": return "휠체어를 사용합니다. 차에 실을 수 있나요?"
    case "JP": return "車いすを使っています。車に載せられますか？"
    case "TH": return "ฉันใช้รถเข็นวีลแชร์ ใส่ในรถได้ไหม"
    case "VN": return "Tôi đi xe lăn. Xe có chở được xe lăn không?"
    case "FR": return "Je suis en fauteuil roulant. Le fauteuil rentre-t-il dans la voiture ?"
    case "DE", "AT": return "Ich sitze im Rollstuhl. Passt der Rollstuhl ins Auto?"
    case "ES": return "Uso silla de ruedas. ¿Cabe la silla en el coche?"
    case "IT": return "Sono in sedia a rotelle. La sedia entra in macchina?"
    case "PT": return "Uso cadeira de rodas. A cadeira cabe no carro?"
    case "NL": return "Ik zit in een rolstoel. Past de rolstoel in de auto?"
    case "CZ": return "Jsem na vozíku. Vejde se vozík do auta?"
    case "TR": return "Tekerlekli sandalye kullanıyorum. Arabaya sığar mı?"
    case "ID": return "Saya memakai kursi roda. Apakah muat di mobil?"
    case "MY": return "Saya menggunakan kerusi roda. Boleh muat dalam kereta?"
    case "TW", "HK", "MO": return "我坐輪椅，請問車子放得下輪椅嗎？"
    case "CN": return "我坐轮椅，请问车子放得下轮椅吗？"
    default: return DRIVER_WHEELCHAIR_EN
    }
}

let DRIVER_WHEELCHAIR_EN: String = "I use a wheelchair. Can it fit in the car?"
