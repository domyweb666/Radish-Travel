// 哪一站其實就是住的地方。有人會把飯店也排成一站，名字和位置跟著行程出去就等於講了住哪。
// 傳給旅伴的檔（ShareTrip.swift）、問 AI（Chat.swift）、請 AI 看路線（RouteSuggest.swift）都用這裡的判斷。
// 判斷寧可多藏：看起來像旅館的就算，不管跟填的住宿對不對得上。純函式，不連網。
import Foundation

/// 住宿名稱最多幾個字。表單（TripForm.swift）、查它在哪（StayPick.swift）也用
let STAY_NAME_MAX: Int = 40

/// 住處那一站對外寫的字
let STAY_WORD: String = "住的地方"

/// 離查到的住宿直線這麼近（公里）就當成同一個地方。吃的、咖啡廳不看距離，飯店樓下多半就有
let STAY_NEAR_KM: Double = 0.1

/// 名字裡有這些就當成住宿（Stop 沒有住宿這一類，Apple 地圖的旅館進來是「逛街」）。都是 stayKey 整理過的樣子
private let STAY_KINDS: [String] = [
    "飯店", "酒店", "旅館", "旅店", "旅社", "旅舍", "旅宿", "民宿", "青旅", "客棧", "賓館", "度假村", "公寓",
    "住宿", "住處", "住的地方", "入住", "退房",
    "호텔", "모텔", "호스텔", "여관", "민박", "게스트하우스", "레지던스", "리조트", "펜션", "에어비앤비", "숙소",
    "hotel", "motel", "hostel", "guesthouse", "residence", "resort", "airbnb", "checkin", "checkout",
]

/// 地名。「明洞某某飯店」裡有「明洞」，不代表明洞那一站就是飯店
private let STAY_AREAS: [String] = [
    "首爾", "明洞", "弘大", "江南", "東大門", "南大門", "聖水", "梨泰院", "鍾路", "鐘路", "乙支路", "蠶室", "仁寺洞", "北村",
    "서울", "명동", "홍대", "강남", "동대문", "남대문", "성수", "이태원", "종로", "을지로", "잠실", "인사동", "북촌",
    "seoul", "myeongdong", "hongdae", "gangnam", "dongdaemun", "itaewon", "jongno", "euljiro", "jamsil", "insadong",
]

/// 只有地名、種類、資料包景點名的字：短的那個是這些，就不能用「互相包含」認
private let STAY_LOOSE: Set<String> = stayLooseSet()

private func stayLooseSet() -> Set<String> {
    var out: Set<String> = Set<String>(STAY_KINDS + STAY_AREAS)
    for p in PLACES {
        out.insert(stayKey(p.n))
        out.insert(stayKey(p.kr))
    }
    for h in HOTEL.values {
        out.insert(stayKey(h.n))
        out.insert(stayKey(h.kr))
    }
    return out
}

/// 資料包裡的地點都是景點和店，沒有住宿
private let STAY_PACK: Set<String> = Set<String>(PLACES.map { (p: Place) -> String in p.id })

/// 比對用：全形半形、大小寫、空白、標點都不算
private func stayKey(_ s: String) -> String {
    return vetKey(s.precomposedStringWithCompatibilityMapping)
}

/// 住宿名稱有沒有改過用的：只有空白、大小寫、全形半形不一樣的當成沒改
func stayNameKey(_ s: String) -> String {
    let flat: String = s.precomposedStringWithCompatibilityMapping.lowercased()
    return flat.filter { (ch: Character) -> Bool in !ch.isWhitespace }
}

/// 這趟填的住宿叫什麼：使用者打的、地圖查到的
private func stayNames(_ t: Trip) -> [String] {
    var out: [String] = [t.stayName ?? "", t.staySpot?.name ?? ""]
    // 中途換住的也要藏
    for x in t.stays ?? [] {
        out.append(x.name ?? "")
        out.append(x.spot?.name ?? "")
    }
    return out
}

/// 這趟每一間查到位置的住處
private func staySpots(_ t: Trip) -> [StaySpot] {
    let later: [StaySpot] = (t.stays ?? []).compactMap { (x: TripStay) -> StaySpot? in x.spot }
    if let first = t.staySpot { return [first] + later }
    return later
}

/// 名字裡有這些的是吃喝的地方，前面有飯店名字也不是住處（淺草豪景飯店 武藏自助餐廳）。都是 stayKey 整理過的樣子
private let STAY_FOOD: [String] = [
    "餐廳", "餐館", "咖啡", "自助", "吃到飽", "酒吧", "食堂", "料理", "酒廊", "茶館", "麵包", "甜點",
    "レストラン", "ビュッフェ", "バイキング", "カフェ", "ラウンジ", "레스토랑", "뷔페", "카페", "식당", "라운지",
    "restaurant", "buffet", "cafe", "café", "lounge", "dining", "brasserie", "bistro",
]

/// 這一站是吃喝的：種類是吃的、咖啡廳、夜生活，或名字看得出來。這種只有跟他填的住處同名才算住處
private func stayServes(_ it: Stop) -> Bool {
    if it.c == .eat || it.c == .cafe || it.c == .night { return true }
    let keys: [String] = [stayKey(it.n), stayKey(it.kr)]
    return STAY_FOOD.contains { (w: String) -> Bool in
        return keys.contains { (k: String) -> Bool in k.contains(w) }
    }
}

private func stayLooks(_ name: String) -> Bool {
    let key: String = stayKey(name)
    if STAY_KINDS.contains(where: { (w: String) -> Bool in key.contains(w) }) { return true }
    // 「신라스테이」是旅館，「스테이크」是牛排
    if key.replacingOccurrences(of: "스테이크", with: "").contains("스테이") { return true }
    // 英文的 stay、inn 要整個字才算，不然 dinner 也中
    let words: [Substring] = name.lowercased().split { (ch: Character) -> Bool in !(ch.isLetter || ch.isNumber) }
    return words.contains { (w: Substring) -> Bool in w == "stay" || w == "inn" }
}

/// 拿掉地名和「飯店」這種字，剩下牌子：「明洞樂天」和「樂天飯店」都剩「樂天」
private func stayCore(_ key: String) -> String {
    var out: String = key
    for w in STAY_KINDS + STAY_AREAS { out = out.replacingOccurrences(of: w, with: "") }
    return out
}

/// 兩個整理過的名字是不是同一家：一樣、互相包含，或拿掉地名和種類之後一樣
private func staySame(_ a: String, _ b: String) -> Bool {
    if a.isEmpty || b.isEmpty { return false }
    if a == b { return true }
    let short: String = a.count <= b.count ? a : b
    let long: String = a.count <= b.count ? b : a
    if short.count >= 2 && !STAY_LOOSE.contains(short) && long.contains(short) { return true }
    let core: String = stayCore(a)
    return core.count >= 2 && core == stayCore(b)
}

/// 自己加的站，kr 放的是韓文地址，不是名字
private func stayIsAddress(_ key: String) -> Bool {
    return ["서울특별시", "서울시", "경기도", "인천광역시"].contains { (w: String) -> Bool in key.hasPrefix(w) }
}

/// 這一站是不是住的地方。名字對得上、看起來就是旅館、地址或連結一樣、離查到的住宿很近，有一個就算
func stopIsStay(_ t: Trip, _ it: Stop) -> Bool {
    let own: [String] = stayNames(t).map { (s: String) -> String in stayKey(s) }
        .filter { (s: String) -> Bool in !s.isEmpty }
    let name: String = stayKey(it.n)
    let kr: String = stayKey(it.kr)
    // 資料包的地點名字一模一樣才算
    if STAY_PACK.contains(it.id) { return own.contains(name) }
    if stayServes(it) {
        if own.contains(name) || (!kr.isEmpty && own.contains(kr)) { return true }
        guard let link = it.link, !link.isEmpty else { return false }
        return staySpots(t).contains { (s: StaySpot) -> Bool in s.link == link }
    }
    if stayLooks(it.n) || stayLooks(it.kr) { return true }
    let names: [String] = stayIsAddress(kr) ? [name] : [name, kr]
    for a in names {
        if own.contains(where: { (b: String) -> Bool in staySame(a, b) }) { return true }
    }
    // 地址要有門牌才比，只寫到哪一洞的很多家都一樣
    let spots: [StaySpot] = staySpots(t)
    let homes: [String] = own + spots.map { (s: StaySpot) -> String in stayKey(s.kr) }
    if kr.contains(where: { (ch: Character) -> Bool in ch.isNumber }) && homes.contains(kr) { return true }
    if let link = it.link, !link.isEmpty, spots.contains(where: { (s: StaySpot) -> Bool in s.link == link }) {
        return true
    }
    guard let lat = it.lat, let lng = it.lng else { return false }
    return spots.contains { (s: StaySpot) -> Bool in
        return linkKm((lat: lat, lng: lng), (lat: s.lat, lng: s.lng)) <= STAY_NEAR_KM
    }
}

/// 這一站放地圖連結會不會等於講了住哪（ShareTrip.swift 沒打開「放上住的地方」時用）。比 stopIsStay 寬：
/// 吃喝的、資料包的站名字照寫，但離任何一間住處很近、地址一樣，或名字裡有住處的名字，就不給連結
func stopTellsStay(_ t: Trip, _ it: Stop) -> Bool {
    if stopIsStay(t, it) { return true }
    let spots: [StaySpot] = staySpots(t)
    if let lat = it.lat, let lng = it.lng {
        let near: Bool = spots.contains { (s: StaySpot) -> Bool in
            return linkKm((lat: lat, lng: lng), (lat: s.lat, lng: s.lng)) <= STAY_NEAR_KM
        }
        if near { return true }
    }
    // 資料包的都是景點和店，名字裡有飯店的字也不是住處
    if STAY_PACK.contains(it.id) { return false }
    if stayLooks(it.n) || stayLooks(it.kr) { return true }
    let own: [String] = stayNames(t).map { (s: String) -> String in stayKey(s) }
    let name: String = stayKey(it.n)
    let kr: String = stayKey(it.kr)
    for a in stayIsAddress(kr) ? [name] : [name, kr] {
        if own.contains(where: { (b: String) -> Bool in staySame(a, b) }) { return true }
    }
    // 其中一邊後面多寫了幾樓也是同一棟。短的那邊要有門牌才比
    func numbered(_ s: String) -> Bool {
        return s.contains(where: { (ch: Character) -> Bool in ch.isNumber })
    }
    return spots.contains { (s: StaySpot) -> Bool in
        let home: String = stayKey(s.kr)
        return (numbered(home) && kr.contains(home)) || (numbered(kr) && home.contains(kr))
    }
}

/// 這趟有沒有哪一站是住的地方
func tripHasStayStop(_ t: Trip) -> Bool {
    return allItems(t).contains { (x: Found) -> Bool in stopIsStay(t, x.it) }
}

/// 送給 AI 之前的那一份：住宿名稱和查到的位置拿掉，住處那一站只寫「住的地方」，座標換成住的那一帶（沒有資料的城市沒有分哪一帶，座標拿掉）。
/// 代號不變，AI 照樣能移它。本來就沒有位置的還是沒有
func tripHidingStay(_ trip: Trip, _ base: Settings) -> Trip {
    var t: Trip = trip
    t.stayName = nil
    t.staySpot = nil
    // 中途換住的也拿掉名字和確切位置（HomeEnds.swift），不會拿第一間去算
    t.stays = staysHidden(trip)
    let area: GeoPt = homePt(tripSettings(base, t.tweaks), t)
    for si in t.slots.indices {
        for ii in t.slots[si].items.indices {
            var it: Stop = t.slots[si].items[ii]
            if !stopIsStay(trip, it) {
                // 住處樓下的餐廳照樣送，名字裡的飯店名要換掉
                if stayServes(it) {
                    t.slots[si].items[ii].n = textHidingNames(it.n, stayNames(trip))
                    t.slots[si].items[ii].kr = textHidingNames(it.kr, stayNames(trip))
                }
                continue
            }
            // 換過住處之後的那幾天不能放第一間那一帶的座標
            let first: Bool = stayOnNight(trip, t.slots[si].day) == nil
            let placed: Bool = first && it.lat != nil && it.lng != nil
            it.n = STAY_WORD
            it.kr = ""
            it.a = nil
            it.lat = placed ? area.lat : nil
            it.lng = placed ? area.lng : nil
            it.tip = nil
            it.say = nil
            it.link = nil
            t.slots[si].items[ii] = it
        }
    }
    return t
}

/// 這一站的位置能不能照實送：不是自己加的都可以；自己加的只有確定是店家、景點的才行。
/// 地圖也查得到一般地址（朋友家），那種跟對不到種類的一樣記成購物（AppleMap.swift 的 addCat），分不出來就當成地址
private func ownSpotPublic(_ it: Stop) -> Bool {
    if it.mine != true || it.why == OWN_PACK_WHY { return true }
    return it.why == OWN_PLACED_WHY && it.c != .shop
}

/// 請 AI 看路線時送的那一份：住處照 tripHidingStay；自己加的站可能是朋友家，座標只留小數兩位
/// （跟 wholeHomeArea 同一條規則，差大約一公里），名字照舊。每一段的距離也要從這一份算，不然推得回去
func tripForRoute(_ trip: Trip, _ base: Settings) -> Trip {
    var t: Trip = tripHidingStay(trip, base)
    // 查到的住處不在它選的那一帶：送大概的位置（小數兩位），不能從別的帶算起
    if trip.hasPack, let s = trip.staySpot, !homeInArea(hotelPt(tripSettings(base, trip.tweaks), trip)) {
        t.staySpot = StaySpot(
            name: "", kr: "", lat: (s.lat * 100).rounded() / 100, lng: (s.lng * 100).rounded() / 100)
    }
    let stays: Set<String> = Set(
        allItems(trip).filter { (x: Found) -> Bool in stopIsStay(trip, x.it) }.map { (x: Found) -> String in x.it.id })
    for si in t.slots.indices {
        for ii in t.slots[si].items.indices {
            let it: Stop = t.slots[si].items[ii]
            if ownSpotPublic(it) || stays.contains(it.id) { continue }
            t.slots[si].items[ii].lat = it.lat.map { (x: Double) -> Double in (x * 100).rounded() / 100 }
            t.slots[si].items[ii].lng = it.lng.map { (x: Double) -> Double in (x * 100).rounded() / 100 }
        }
    }
    return t
}

/// 平常的我裡自己打的字（旅行牌最後那一句、其他想做的）也可能寫到住哪一家。送給 AI 之前換掉
func habitHidingStay(_ st: Settings, _ trip: Trip) -> Settings {
    var out: Settings = st
    out.wish = textHidingStay(st.wish, trip)
    out.tags = st.tags.map { (x: String) -> String in textHidingStay(x, trip) }
    return out
}

/// 一段要送給 AI 的字（對話、使用者講的那句）裡的住宿名稱和地址換成「住的地方」。
/// 只有地名或「飯店」這種字的不換，不然「推薦飯店」會變樣
func textHidingStay(_ text: String, _ trip: Trip) -> String {
    var names: [String] = stayNames(trip) + staySpots(trip).map { (s: StaySpot) -> String in s.kr }
    for x in allItems(trip) where stopIsStay(trip, x.it) {
        names.append(x.it.n)
        names.append(x.it.kr)
    }
    return textHidingNames(text, names)
}

/// text 裡的這幾個住處名字換成「住的地方」
private func textHidingNames(_ text: String, _ names: [String]) -> String {
    // 對話裡的站名有時候不帶括號裡的補充
    let bare: [String] = names.map { (s: String) -> String in
        String(s.prefix(while: { (ch: Character) -> Bool in ch != "（" && ch != "(" }))
    }
    var words: [String] = []
    for s in names + bare {
        let word: String = s.trimmingCharacters(in: .whitespacesAndNewlines)
        let key: String = stayKey(word)
        if key.count >= 2 && !STAY_LOOSE.contains(key) { words.append(word) }
    }
    // 長的先換，免得只換掉一半
    words.sort { (a: String, b: String) -> Bool in a.count > b.count }
    var out: String = text
    for w in words { out = out.replacingOccurrences(of: w, with: STAY_WORD, options: .caseInsensitive) }
    return out
}
