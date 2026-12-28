// 當地須知：常去的國家，緊急電話、插座、幣別、出發前要先在網路上填的（2026-12-29，客群模擬卡點第 10、16、18 條）。
// 每一筆都是 2026-12-29 查的，來源寫在旁邊。查不到的留 nil，畫面寫「還沒查到，出發前查」，不能憑記憶補。
// 緊急電話看英國政府的旅遊頁（不是當地政府的，所以也標二手）；插座是維基百科的各國插座表（它引用 IEC），所以標二手；幣別是 ISO 4217；
// 簽證和要不要先申請看外交部領事事務局 2026/12/17 那一版的表。能待幾天會變，不寫死，只給連結。
// 入境、簽證、駕照這幾樣是對台灣護照寫的（localForms、VISA_LINK、DRIVE_LINK），不是從台灣出發的不能照抄，看 HomeFrom。
// 檢查表（City.swift 的 checklistOf）和當地須知那一頁都從這裡拿。
import Foundation

/// 這份資料哪一天查的
let LOCAL_CHECKED: String = "2026-12-29"

/// 查不到的欄位畫面上寫的字
let LOCAL_UNKNOWN: String = "還沒查到，出發前查"

private let LOCAL_OFFICIAL: String = "看過官方頁"
private let LOCAL_SECOND: String = "二手核對"
private let PLUG_SOURCE: String =
    "維基百科的各國插座表（引用 IEC）https://en.wikipedia.org/wiki/Mains_electricity_by_country"
private let COIN_SOURCE: String = "ISO 4217 https://www.six-group.com/en/products-services/financial-information/data-standards.html"
/// 國人免簽、落地簽、電子簽的總表，2026/12/17 更新的那一版
private let BOCA_SOURCE: String =
    "外交部領事事務局 2026/12/17 的表 https://www.boca.gov.tw/dl-4250-bc7da479a4d2418ab92b51a6dae38019.html"

/// 免簽、簽證、能待幾天去哪裡查：外交部領事事務局
let VISA_LINK: String = "https://www.boca.gov.tw/cp-384-4485-149c7-1.html"
/// 旅外國人急難救助專線那一頁
let HELP_LINK: String = "https://www.boca.gov.tw/np-87-1.html"
/// 各國認不認台灣的駕照、國際駕照：公路局的表
let DRIVE_LINK: String = "https://www.thb.gov.tw/cp.aspx?n=302"

/* ---------- 從哪裡出發 ---------- */

/// 使用者從哪裡出發，國碼。picked 是他在「平常的我」選的（AppState.home），永遠優先；沒選照手機的地區猜（homeOfPhone，
/// app 開起來時放進 phone）。兩個都沒放就當台灣。只有主執行緒會改
enum HomeFrom {
    static var phone: String = "TW"
    static var picked: String? = nil

    static var now: String {
        let code: String = picked ?? homeOfPhone(phone)
        return code.isEmpty ? "TW" : code.uppercased()
    }

    static var taiwan: Bool {
        return now == "TW"
    }
}

/// 「平常的我」可以選的
let HOME_CHOICES: [String] = ["TW", "HK", "MO", "MY", "SG"]
/// 沒選過的時候，照手機的地區猜從哪裡出發：香港、澳門、馬來西亞、新加坡照用，其他的一律當台灣。
/// 手機設成日本、美國的多半還是台灣人，照地區算會把入境、護照那幾條藏掉
func homeOfPhone(_ region: String) -> String {
    let code: String = region.uppercased()
    return HOME_CHOICES.contains(code) ? code : "TW"
}

/// 上面沒有的那一顆
let HOME_OTHER: String = "XX"

/// 出發的地方叫什麼。沒整理的寫「其他地方」
func homeLand(_ cc: String) -> String {
    return localFacts(cc)?.country ?? "其他地方"
}

/// 送給 AI 的一句。台灣出發的不講，後端本來就這樣想
func homeAsk() -> String? {
    if HomeFrom.taiwan { return nil }
    return "他從\(homeLand(HomeFrom.now))出發，不是台灣，入境、簽證、駕照、插頭不要照台灣的規定講"
}

private let ENTRY_CHECK: CheckItem = CheckItem(
    id: "x_entry", group: .todo, text: "查入境規定：先查你那邊的外交單位和對方官網，看要不要簽證、要不要先在網路上填資料", status: "未核對",
    checked: LOCAL_CHECKED, source: "—")
private let PASSPORT_CHECK: String = "看一下護照到期日。要不要簽證、能待幾天，先查你那邊的外交單位和對方官網"

/// 首爾那份檢查表是對台灣人寫的，別的地方出發的換掉那幾條
func homeChecks(_ list: [CheckItem]) -> [CheckItem] {
    if HomeFrom.taiwan { return list }
    var out: [CheckItem] = []
    for r in list {
        var row: CheckItem = r
        switch r.id {
        case "c2":
            row = ENTRY_CHECK
        case "c3":
            row.text = PASSPORT_CHECK
        case "c14":
            row.text = "叫計程車用的 Kakao T 出發前先註冊，要先有 KakaoTalk。你的信用卡不一定綁得進去，留點現金付車資"
        default: break
        }
        out.append(row)
    }
    return out
}

/// 一個國家
struct LocalFacts: Sendable {
    var cc: String
    var country: String
    var police: String?
    var ambulance: String?
    var fire: String?
    /// 多一支：觀光警察、不知道打哪支時都可以打的那一支
    var more: SosCall?
    var sosSource: String
    /// 插座型式，「A、B」
    var plug: String?
    var volts: Int?
    var coin: String?
}

/// 出發前要先在網路上弄好的一件：入境卡、旅行許可、電子簽證
struct LocalForm: Hashable, Sendable {
    /// 存勾的鍵。改了使用者打的勾會不見
    var id: String
    /// 那個東西叫什麼，連結那一列用
    var name: String
    /// 檢查表那一句。第一個標點前面那段會拿去當短標題
    var text: String
    var url: String
    var status: String
    var source: String
    /// 選填的、到了再辦也行的：不打勾不算沒辦完
    var opt: Bool = false
}

private let LOCAL_FACTS: [LocalFacts] = [
    LocalFacts(
        cc: "TW", country: "台灣", police: "110", ambulance: "119", fire: "119",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/taiwan/getting-help",
        plug: "A、B", volts: 110, coin: "新台幣（TWD）"),
    LocalFacts(
        cc: "JP", country: "日本", police: "110", ambulance: "119", fire: "119",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/japan/getting-help",
        plug: "A、B", volts: 100, coin: "日圓（JPY）"),
    LocalFacts(
        cc: "KR", country: "韓國", police: "112", ambulance: "119", fire: "119",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/south-korea/getting-help",
        plug: "C、F", volts: 220, coin: "韓元（KRW）"),
    LocalFacts(
        cc: "TH", country: "泰國", police: "191", ambulance: "1669", fire: "199",
        more: SosCall(label: "觀光警察", number: "1155", note: nil),
        sosSource: "https://www.gov.uk/foreign-travel-advice/thailand/getting-help",
        plug: "A、B、C、O", volts: 230, coin: "泰銖（THB）"),
    LocalFacts(
        cc: "VN", country: "越南", police: "113", ambulance: "115", fire: "114",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/vietnam/getting-help",
        plug: "A、B、C、F", volts: 220, coin: "越南盾（VND）"),
    LocalFacts(
        cc: "HK", country: "香港", police: "999", ambulance: "999", fire: "999",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/hong-kong/getting-help",
        plug: "G、D、M", volts: 220, coin: "港幣（HKD）"),
    LocalFacts(
        cc: "MO", country: "澳門", police: "999", ambulance: "999", fire: "999",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/macao/getting-help",
        plug: "G、D、M", volts: 230, coin: "澳門幣（MOP）"),
    LocalFacts(
        cc: "SG", country: "新加坡", police: "999", ambulance: "995", fire: "995",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/singapore/getting-help",
        plug: "C、G、M", volts: 230, coin: "新加坡幣（SGD）"),
    LocalFacts(
        cc: "MY", country: "馬來西亞", police: "999", ambulance: "999", fire: "999",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/malaysia/getting-help、馬來西亞政府（994 併進 999）https://www.malaysia.gov.my/en/topics/mers-999-emergency-line",
        plug: "C、G、M", volts: 230, coin: "馬來西亞令吉（MYR）"),
    LocalFacts(
        cc: "ID", country: "印尼", police: "110", ambulance: "118", fire: "113",
        more: SosCall(label: "都可以打（有的地區不通）", number: "112", note: nil),
        sosSource: "https://www.gov.uk/foreign-travel-advice/indonesia/getting-help、火警 Tempo https://en.tempo.co/amp/1765392/important-emergency-numbers-for-you-to-save-in-indonesia",
        plug: "C、F", volts: 230, coin: "印尼盾（IDR）"),
    LocalFacts(
        cc: "PH", country: "菲律賓", police: "911", ambulance: "911", fire: "911",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/philippines/getting-help",
        plug: "A、B、C", volts: 230, coin: "菲律賓披索（PHP）"),
    LocalFacts(
        cc: "CN", country: "中國", police: "110", ambulance: "120", fire: "119",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/china/getting-help",
        plug: "A、I", volts: 220, coin: "人民幣（CNY）"),
    LocalFacts(
        cc: "US", country: "美國", police: "911", ambulance: "911", fire: "911",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/usa/getting-help",
        plug: "A、B", volts: 120, coin: "美元（USD）"),
    LocalFacts(
        cc: "CA", country: "加拿大", police: "911", ambulance: "911", fire: "911",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/canada/getting-help",
        plug: "A、B", volts: 120, coin: "加拿大幣（CAD）"),
    LocalFacts(
        cc: "GB", country: "英國", police: "999", ambulance: "999", fire: "999",
        more: nil,
        sosSource: "https://www.gov.uk/guidance/999-and-112-the-uks-national-emergency-numbers",
        plug: "G、D、M", volts: 230, coin: "英鎊（GBP）"),
    LocalFacts(
        cc: "FR", country: "法國", police: "17", ambulance: "15", fire: "18",
        more: SosCall(label: "都可以打", number: "112", note: nil),
        sosSource: "https://www.gov.uk/foreign-travel-advice/france/getting-help",
        plug: "C、E", volts: 230, coin: "歐元（EUR）"),
    LocalFacts(
        cc: "DE", country: "德國", police: "110", ambulance: "112", fire: "112",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/germany/getting-help",
        plug: "C、F", volts: 230, coin: "歐元（EUR）"),
    LocalFacts(
        cc: "IT", country: "義大利", police: "112", ambulance: "118", fire: "115",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/italy/getting-help",
        plug: "C、F、L", volts: 230, coin: "歐元（EUR）"),
    LocalFacts(
        cc: "ES", country: "西班牙", police: "112", ambulance: "112", fire: "112",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/spain/getting-help",
        plug: "C、F", volts: 230, coin: "歐元（EUR）"),
    LocalFacts(
        cc: "NL", country: "荷蘭", police: "112", ambulance: "112", fire: "112",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/netherlands/getting-help",
        plug: "C、F", volts: 230, coin: "歐元（EUR）"),
    LocalFacts(
        cc: "CH", country: "瑞士", police: "117", ambulance: "144", fire: "118",
        more: SosCall(label: "都可以打", number: "112", note: nil),
        sosSource: "https://www.gov.uk/foreign-travel-advice/switzerland/getting-help",
        plug: "C、J", volts: 230, coin: "瑞士法郎（CHF）"),
    LocalFacts(
        cc: "AT", country: "奧地利", police: "133", ambulance: "144", fire: "122",
        more: SosCall(label: "都可以打", number: "112", note: nil),
        sosSource: "https://www.gov.uk/foreign-travel-advice/austria/getting-help",
        plug: "C、F", volts: 230, coin: "歐元（EUR）"),
    LocalFacts(
        cc: "CZ", country: "捷克", police: "112", ambulance: "112", fire: "112",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/czechia/getting-help",
        plug: "C、E", volts: 230, coin: "捷克克朗（CZK）"),
    LocalFacts(
        cc: "PT", country: "葡萄牙", police: "112", ambulance: "112", fire: "112",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/portugal/getting-help",
        plug: "C、E、F", volts: 230, coin: "歐元（EUR）"),
    LocalFacts(
        cc: "TR", country: "土耳其", police: "112", ambulance: "112", fire: "112",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/turkey/getting-help",
        plug: "C、F", volts: 230, coin: "土耳其里拉（TRY）"),
    LocalFacts(
        cc: "AU", country: "澳洲", police: "000", ambulance: "000", fire: "000",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/australia/getting-help",
        plug: "I", volts: 230, coin: "澳幣（AUD）"),
    LocalFacts(
        cc: "NZ", country: "紐西蘭", police: "111", ambulance: "111", fire: "111",
        more: nil,
        sosSource: "https://www.gov.uk/foreign-travel-advice/new-zealand/getting-help",
        plug: "I", volts: 230, coin: "紐西蘭幣（NZD）"),
]

/// 這個國家的資料。沒整理的、不知道哪一國的是 nil
func localFacts(_ cc: String?) -> LocalFacts? {
    let code: String = (cc ?? "").uppercased()
    if code.isEmpty { return nil }
    return LOCAL_FACTS.first { (x: LocalFacts) -> Bool in x.cc == code }
}

/* ---------- 出發前要先填的 ---------- */

private func ukEntry(_ slug: String) -> String {
    return "英國政府的旅遊頁 https://www.gov.uk/foreign-travel-advice/\(slug)/entry-requirements"
}

private let TW_ENTRY: String = "內政部移民署 https://www.immigration.gov.tw/5385/7244/7250/7296/"
private let TW_CARD: String = "內政部移民署 https://www.immigration.gov.tw/5385/7229/7238/398036/"

/// 去台灣的人要先辦的。港澳跟外國護照不一樣
private func taiwanForms(_ home: String) -> [LocalForm] {
    let card: String = "https://www.immigration.gov.tw/5385/7229/7238/398036/"
    if home == "HK" || home == "MO" {
        return [
            LocalForm(
                id: "x_twhk", name: "港澳居民來台（移民署）",
                text: "辦入台許可：香港、澳門居民來台要先辦。符合資格的可以在網路上辦臨時入境停留（網簽），不符合的改申請入出境許可證。資格看移民署",
                url: "https://www.immigration.gov.tw/5385/7244/7250/7296/", status: LOCAL_OFFICIAL, source: TW_ENTRY),
            LocalForm(
                id: "x_twac", name: "TWAC 入國登記表（移民署）",
                text: "看要不要填 TWAC 入國登記表：拿多次入出境許可證的要填，拿網簽的要不要填沒查到，出發前看移民署", url: card,
                status: LOCAL_OFFICIAL, source: TW_CARD),
        ]
    }
    return [
        LocalForm(
            id: "x_twac", name: "TWAC 入國登記表（移民署）",
            text: "填台灣入國登記表 TWAC：免簽和拿停留簽證的外國人，抵達前 3 天內在網路上填，免費。你的護照要不要簽證另外查", url: card,
            status: LOCAL_OFFICIAL, source: TW_CARD)
    ]
}

/// 這趟在不在峇里島
private func inBali(_ c: CityInfo) -> Bool {
    return (c.cc ?? "").uppercased() == "ID" && c.lat > -8.95 && c.lat < -8.0 && c.lng > 114.4 && c.lng < 115.75
}

/// 峇里島多的那一件：觀光稅，每個外國人都要付，跟從哪裡出發沒關係
private func baliForms(_ c: CityInfo) -> [LocalForm] {
    if !inBali(c) || HomeFrom.now == "ID" { return [] }
    return [
        LocalForm(
            id: "x_balitax", name: "峇里島觀光稅（Love Bali）",
            text: "付峇里島觀光稅：外國人一人 15 萬印尼盾，一趟付一次，可以先在官網付。跟落地簽的錢是分開的",
            url: "https://lovebali.baliprov.go.id/", status: LOCAL_OFFICIAL,
            source: "峇里省政府 https://lovebali.baliprov.go.id/faq")
    ]
}

/// 查過的寧靜日。機場當天早上 6 點起照往年關 24 小時
private let NYEPI: [String] = ["2027-03-08"]

/// 峇里島那趟多的幾條：觀光稅，寧靜日前後一個星期去的多一條
func baliChecks(_ t: Trip) -> [CheckItem] {
    let c: CityInfo = t.cityNow
    var out: [CheckItem] = baliForms(c).map { (x: LocalForm) -> CheckItem in formCheck(x) }
    guard inBali(c), !t.start.isEmpty else { return out }
    let last: String = addDays(t.start, t.days - 1)
    for day in NYEPI where addDays(day, 7) >= t.start && addDays(day, -7) <= last {
        out.append(
            CheckItem(
                id: "x_nyepi", group: .todo,
                text: "查寧靜日的影響：查到是 \(fmtDay(day))，還沒看到機場正式公告。照往年機場從那天早上 6 點關 24 小時，店不開、不能上街，前一天傍晚有遊行會封路。先問航空公司和飯店",
                status: LOCAL_SECOND, checked: LOCAL_CHECKED,
                source:
                    "飯店說明 https://www.kempinski.com/en/the-apurva-kempinski-bali/overview/destination/insight/does-the-bali-airport-close-for-nyepi"
            ))
    }
    return out
}

private func formCheck(_ x: LocalForm) -> CheckItem {
    return CheckItem(
        id: x.id, group: .todo, text: x.text, status: x.status, checked: LOCAL_CHECKED, source: x.source,
        opt: x.opt ? true : nil)
}

/// 這趟要先弄好的，連峇里島那一件
func localForms(_ t: Trip) -> [LocalForm] {
    return localForms(t.cityNow.cc) + baliForms(t.cityNow)
}

/// 要先在網路上弄好的那幾件，照先辦的排。沒有的、沒查到的是空的（看 localFormsNote）。
/// 去台灣以外的都是對台灣護照寫的，不是從台灣出發的回空的
func localForms(_ cc: String?) -> [LocalForm] {
    let to: String = (cc ?? "").uppercased()
    if to == HomeFrom.now { return [] }
    if to == "TW" { return taiwanForms(HomeFrom.now) }
    if !HomeFrom.taiwan { return [] }
    switch (cc ?? "").uppercased() {
    case "JP":
        return [
            LocalForm(
                id: "x_vjw", name: "Visit Japan Web",
                text: "先填 Visit Japan Web（選填）：入境和海關的資料先在網路上填好，機場比較快。免費，不填也可以到機場填紙本",
                url: "https://services.digital.go.jp/en/visit-japan-web/", status: LOCAL_SECOND,
                source: ukEntry("japan"), opt: true)
        ]
    case "KR":
        return [
            LocalForm(
                id: "x_ekr", name: "e-Arrival Card",
                text: "填韓國電子入境卡：抵達前 3 天內可以先在網路上填，免費。官網打不開就到了再填紙本",
                url: "https://www.e-arrivalcard.go.kr/portal/main/index.do", status: LOCAL_SECOND,
                source: ukEntry("south-korea"))
        ]
    case "TH":
        return [
            LocalForm(
                id: "x_tdac", name: "TDAC 入境卡",
                text: "填泰國入境卡 TDAC：每個人都要填，抵達前 3 天內在網路上填",
                url: "https://tdac.immigration.go.th/", status: LOCAL_SECOND, source: ukEntry("thailand"))
        ]
    case "VN":
        return [
            LocalForm(
                id: "x_evn", name: "越南電子簽證",
                text: "辦越南簽證：可以在網路上申請電子簽證，要等幾個工作天，不要等到出發前一天",
                url: "https://evisa.gov.vn/", status: LOCAL_OFFICIAL, source: BOCA_SOURCE),
            LocalForm(
                id: "x_pvn", name: "越南入境資料",
                text: "看越南要不要先填入境資料：2026 年 4 月從胡志明市機場開始用，之後可能換成一定要填、別的機場也要。出發前上官網看",
                url: "https://prearrival.immigration.gov.vn/", status: LOCAL_SECOND, source: ukEntry("vietnam")),
        ]
    case "HK":
        return [
            LocalForm(
                id: "x_parhk", name: "預辦入境登記",
                text: "辦香港預辦入境登記：網路上辦，免費，辦好把通知書印出來帶著。要符合資格，不符合的看官網寫的其他辦法",
                url: "https://www.immd.gov.hk/hkt/services/visas/pre-arrival_registration_for_taiwan_residents.html",
                status: LOCAL_SECOND,
                source: "香港入境事務處 https://www.immd.gov.hk/hkt/services/visas/pre-arrival_registration_for_taiwan_residents.html")
        ]
    case "SG":
        return [
            LocalForm(
                id: "x_sgac", name: "SG Arrival Card",
                text: "填新加坡入境卡 SG Arrival Card：抵達前 3 天內在網路上填，免費，要收錢的不是官網",
                url: "https://eservices.ica.gov.sg/sgarrivalcard/", status: LOCAL_SECOND,
                source: "新加坡移民與關卡局 https://www.ica.gov.sg/enter-transit-depart/entering-singapore/sg-arrival-card")
        ]
    case "MY":
        return [
            LocalForm(
                id: "x_mdac", name: "MDAC 入境卡",
                text: "填馬來西亞入境卡 MDAC：抵達前 3 天內在網路上填",
                url: "https://imigresen-online.imi.gov.my/mdac/main", status: LOCAL_SECOND,
                source: ukEntry("malaysia"))
        ]
    case "ID":
        return [
            LocalForm(
                id: "x_allid", name: "All Indonesia 入境卡",
                text: "填印尼入境卡 All Indonesia：抵達前 3 天內在網路上填，免費。海關和健康申報都包在裡面，不用另外填",
                url: "https://allindonesia.imigrasi.go.id/", status: LOCAL_SECOND, source: ukEntry("indonesia")),
            LocalForm(
                id: "x_voaid", name: "印尼電子落地簽",
                text: "辦印尼落地簽：到了再辦也行，也可以先在網路上辦電子落地簽。50 萬印尼盾，護照要剩 6 個月以上",
                url: "https://evisa.imigrasi.go.id/", status: LOCAL_SECOND,
                source: BOCA_SOURCE + "、" + ukEntry("indonesia"), opt: true),
        ]
    case "PH":
        return [
            LocalForm(
                id: "x_etph", name: "eTravel",
                text: "填菲律賓 eTravel：抵達前 72 小時內在網路上登記，上飛機前可能要看 QR code",
                url: "https://etravel.gov.ph/", status: LOCAL_SECOND, source: ukEntry("philippines"))
        ]
    case "CN":
        return [
            LocalForm(
                id: "x_tbz", name: "陸委會",
                text: "看一下台胞證到期日：去中國用台胞證，沒有或過期的先辦",
                url: "https://www.mac.gov.tw", status: LOCAL_SECOND,
                source: "聯合新聞網 https://udn.com/news/story/7333/9071239")
        ]
    case "US":
        return [
            LocalForm(
                id: "x_esta", name: "ESTA",
                text: "辦美國 ESTA：免簽也要先在網路上拿到許可", url: "https://esta.cbp.dhs.gov/",
                status: LOCAL_OFFICIAL, source: BOCA_SOURCE)
        ]
    case "CA":
        return [
            LocalForm(
                id: "x_etaca", name: "加拿大 eTA",
                text: "辦加拿大 eTA：搭飛機去的，免簽也要先在網路上申請",
                url: "https://www.canada.ca/en/immigration-refugees-citizenship/services/visit-canada/eta/eligibility.html",
                status: LOCAL_OFFICIAL, source: BOCA_SOURCE)
        ]
    case "GB":
        return [
            LocalForm(
                id: "x_etagb", name: "英國 ETA",
                text: "辦英國 ETA：免簽也要先在網路上申請",
                url: "https://www.gov.uk/guidance/apply-for-an-electronic-travel-authorisation-eta",
                status: LOCAL_OFFICIAL, source: BOCA_SOURCE)
        ]
    case "TR":
        return [
            LocalForm(
                id: "x_evtr", name: "土耳其電子簽證",
                text: "辦土耳其電子簽證：先在網路上申請好", url: "https://www.evisa.gov.tr/en/",
                status: LOCAL_OFFICIAL, source: BOCA_SOURCE)
        ]
    case "AU":
        return [
            LocalForm(
                id: "x_etaau", name: "澳洲內政部",
                text: "辦澳洲 ETA：用手機的 AustraliaETA 這個 app 申請",
                url: "https://immi.homeaffairs.gov.au/entering-and-leaving-australia/entering-australia/crossing-the-border",
                status: LOCAL_OFFICIAL, source: BOCA_SOURCE)
        ]
    case "NZ":
        return [
            LocalForm(
                id: "x_etanz", name: "紐西蘭 NZeTA",
                text: "辦紐西蘭 NZeTA：免簽也要先申請，最久可能要 72 小時。除了申請費，還會一起收觀光稅紐幣 100 元",
                url: "https://www.immigration.govt.nz/new-zealand-visas/apply-for-a-visa/about-visa/nzeta",
                status: LOCAL_OFFICIAL,
                source: BOCA_SOURCE + "、紐西蘭移民局 https://immigration.govt.nz/about-us/media-centre/common-topics/fees-and-levies"),
            LocalForm(
                id: "x_nztd", name: "紐西蘭旅客申報",
                text: "填紐西蘭旅客申報 NZTD：每個人都要填，出發前 24 小時內在網路上填，免費",
                url: "https://www.travellerdeclaration.govt.nz/", status: LOCAL_SECOND, source: ukEntry("new-zealand")),
        ]
    default:
        return []
    }
}

private let LOCAL_SCHENGEN: Set<String> = ["FR", "DE", "IT", "ES", "NL", "CH", "AT", "CZ", "PT"]

/// 沒有要先填的那幾國講什麼。申根講 ETIAS 還沒開始；其他沒查到的照實說；有要填的是 nil
func localFormsNote(_ cc: String?) -> String? {
    let code: String = (cc ?? "").uppercased()
    if code == HomeFrom.now || !localForms(code).isEmpty { return nil }
    if !HomeFrom.taiwan { return "app 整理的入境資料是對台灣護照寫的，你的不一定一樣。先查你那邊的外交單位和對方官網。" }
    if LOCAL_SCHENGEN.contains(code) {
        return "歐盟的旅行許可 ETIAS，2026/12/29 查的時候還沒開始，也還沒說哪天。出發前再查一次"
    }
    return "要不要先在網路上填入境資料：\(LOCAL_UNKNOWN)"
}

/* ---------- 當地須知那一頁的字 ---------- */

/// 插座那一句。有 A 型的，台灣的兩孔插頭插得進去
func plugLine(_ f: LocalFacts) -> String {
    guard let plug = f.plug else { return "插座：\(LOCAL_UNKNOWN)" }
    var out: String = "插座是 \(plug) 型"
    if let v = f.volts { out += "，電壓 \(v) 伏特" }
    if f.cc == HomeFrom.now { return out }
    if !HomeFrom.taiwan { return out + "。看你的插頭合不合，不合就帶轉接頭" }
    if plug.contains("A") {
        out += "。台灣的兩孔插頭多半插得進去，三孔的要轉接頭"
    } else {
        out += "。台灣的插頭插不進去，要帶轉接頭"
    }
    return out
}

func coinLine(_ f: LocalFacts) -> String {
    guard let coin = f.coin else { return "用哪一種錢：\(LOCAL_UNKNOWN)" }
    return "用的錢是\(coin)"
}

/// 住宿時另外收的觀光稅。查得到的才有，其他國家沒查，不講成沒有
func stayTaxLine(_ cc: String?) -> (text: String, source: String)? {
    guard (cc ?? "").uppercased() == "MY", HomeFrom.now != "MY" else { return nil }
    return (
        text: "外國人住飯店另外收觀光稅，一間一晚 10 令吉，通常退房或入住時付。有的州還會再收",
        source: "The Edge Malaysia https://theedgemalaysia.com/article/malaysians-exempted-tourism-tax-foreigners-pay-rm10-flat-rate"
    )
}

/// 一列可以撥的電話。警察和救護車同一支的併成一列；沒查到的不在裡面（localSosMissing）
func localSos(_ f: LocalFacts) -> [SosCall] {
    var out: [SosCall] = []
    let list: [(name: String, number: String?)] = [
        (name: "警察", number: f.police), (name: "救護車", number: f.ambulance), (name: "火警", number: f.fire),
    ]
    for x in list {
        guard let number = x.number else { continue }
        if let i = out.firstIndex(where: { (c: SosCall) -> Bool in c.number == number }) {
            out[i].label += "、" + x.name
        } else {
            out.append(SosCall(label: x.name, number: number, note: nil))
        }
    }
    if let more = f.more { out.append(more) }
    return out
}

/// 沒查到的那幾支，一句話。都有是 nil
func localSosMissing(_ f: LocalFacts) -> String? {
    var names: [String] = []
    if f.police == nil { names.append("警察") }
    if f.ambulance == nil { names.append("救護車") }
    return names.isEmpty ? nil : "\(names.joined(separator: "、"))電話\(LOCAL_UNKNOWN)"
}

/// 「看每一條的來源」列的那幾條。t 有給就連峇里島觀光稅那一件，跟入境那一段列的一樣
func localSources(_ f: LocalFacts, _ t: Trip? = nil) -> [Fact] {
    var out: [Fact] = []
    let calls: [String] = localSos(f).map { (c: SosCall) -> String in "\(c.label) \(c.number)" }
    out.append(
        Fact(
            text: "緊急電話：\(calls.joined(separator: "、"))", status: LOCAL_SECOND, checked: LOCAL_CHECKED,
            source: "英國政府 \(f.sosSource)"))
    out.append(Fact(text: plugLine(f), status: LOCAL_SECOND, checked: LOCAL_CHECKED, source: PLUG_SOURCE))
    out.append(Fact(text: coinLine(f), status: LOCAL_SECOND, checked: LOCAL_CHECKED, source: COIN_SOURCE))
    if let tax = stayTaxLine(f.cc) {
        out.append(Fact(text: tax.text, status: LOCAL_SECOND, checked: LOCAL_CHECKED, source: tax.source))
    }
    let forms: [LocalForm] = t.map { (x: Trip) -> [LocalForm] in localForms(x) } ?? localForms(f.cc)
    for x in forms {
        out.append(Fact(text: x.text, status: x.status, checked: LOCAL_CHECKED, source: x.source))
    }
    return out
}

/* ---------- 檢查表 ---------- */

/// 沒有整理好資料的城市的檢查表：通用那幾條（CHECKLIST_ANY）照國家換過。
/// 在自己住的地方玩（台灣出發去台灣）的不出現護照、網卡、轉接頭；查得到插座的，轉接頭那條寫清楚；要先上網填的接在護照後面
func localChecklist(_ cc: String?) -> [CheckItem] {
    let code: String = (cc ?? "").uppercased()
    if code == HomeFrom.now {
        let abroad: Set<String> = ["c3", "c4", "c5", "c11"]
        var out: [CheckItem] = CHECKLIST_ANY.filter { (r: CheckItem) -> Bool in !abroad.contains(r.id) }
        out.insert(
            CheckItem(
                id: "x_mail", group: .todo, text: "把訂房和車票存在手機裡：沒網路也打得開", status: "未核對",
                checked: LOCAL_CHECKED, source: "—"), at: 0)
        return out
    }
    var forms: [CheckItem] = localForms(code).map { (x: LocalForm) -> CheckItem in formCheck(x) }
    if !HomeFrom.taiwan && forms.isEmpty { forms = [ENTRY_CHECK] }
    var out: [CheckItem] = []
    for any in CHECKLIST_ANY {
        var r: CheckItem = any
        if r.id == "c3" && !HomeFrom.taiwan { r.text = PASSPORT_CHECK }
        guard r.id == "c4", let f = localFacts(code), f.plug != nil else {
            out.append(r)
            if r.id == "c3" { out += forms }
            continue
        }
        var row: CheckItem = r
        row.text = "轉接頭：" + plugLine(f)
        row.status = LOCAL_SECOND
        row.checked = LOCAL_CHECKED
        row.source = PLUG_SOURCE
        out.append(row)
    }
    return out
}

/// 照這趟的條件多的幾條：自己開車、帶小孩、使用者自己加的。每個城市都一樣，首爾也接在後面
func tripExtraChecks(_ t: Trip) -> [CheckItem] {
    let code: String = (t.cityNow.cc ?? "").uppercased()
    let rides: Bool = t.drive == true
    // 包車有司機的不用自己開，駕照那條不放
    let drives: Bool = rides && t.hired != true
    let kids: Bool = (t.who ?? []).contains(TripWho.kids)
    var out: [CheckItem] = []
    if drives { out.append(driveCheck(code)) }
    if rides && kids {
        let seat: String = drives ? "兒童座椅：租車時先問有沒有、要不要加錢，自己的車就先裝好" : "兒童座椅：先問包車的有沒有、要不要加錢"
        out.append(
            CheckItem(
                id: "x_seat", group: .todo, text: seat, status: "未核對",
                checked: "", source: "—"))
    }
    if kids {
        out.append(
            CheckItem(
                id: "x_kidmed", group: .pack, text: "小孩的藥：平常吃的、退燒的，還有體溫計", status: "未核對", checked: "",
                source: "—"))
    }
    return out + (t.ownChecks ?? [])
}

private func driveCheck(_ code: String) -> CheckItem {
    if code != HomeFrom.now && !HomeFrom.taiwan {
        return CheckItem(
            id: "x_drive", group: .todo, text: "查你的駕照在那邊能不能用：每個國家不一樣，先查你那邊的監理單位和租車公司", status: "未核對",
            checked: "", source: "—")
    }
    switch code {
    case HomeFrom.now:
        return CheckItem(
            id: "x_drive", group: .pack, text: "駕照：自己的車連行照一起帶", status: "未核對", checked: "", source: "—")
    case "JP":
        return CheckItem(
            id: "x_drive", group: .todo,
            text: "辦駕照日文譯本：在日本開車要帶台灣駕照正本、日文譯本和護照，三樣都要。台灣的國際駕照在日本不能用",
            status: LOCAL_SECOND, checked: LOCAL_CHECKED,
            source: "駐日代表處 https://www.roc-taiwan.org/jpyok/post/7793.html、公路局 https://www.thb.gov.tw/en/cp.aspx?n=790")
    default:
        return CheckItem(
            id: "x_drive", group: .todo,
            text: "查國際駕照能不能用：每個國家不一樣，先查公路局的表。能用的話，台灣駕照正本也要一起帶",
            status: LOCAL_SECOND, checked: LOCAL_CHECKED, source: "公路局 \(DRIVE_LINK)")
    }
}

/// 出發前這一段有官方頁的：名字和網址。首爾的入境卡在檢查表那一條下面已經有了，不重複
func entryLinks(_ t: Trip) -> [(name: String, url: String)] {
    var out: [(name: String, url: String)] = []
    let code: String = (t.cityNow.cc ?? "").uppercased()
    if !t.hasPack {  // city-ok: 首爾的入境卡在自己那一條下面有連結
        for x in localForms(t) { out.append((name: x.name, url: x.url)) }
        if code != "TW" && HomeFrom.taiwan { out.append((name: "簽證和能待幾天（領事事務局）", url: VISA_LINK)) }
    }
    if t.drive == true && t.hired != true && code != "TW" && HomeFrom.taiwan { out.append((name: "各國認不認台灣駕照（公路局）", url: DRIVE_LINK)) }
    return out
}

/* ---------- 自己加一條 ---------- */

/// 自己加的一條最多幾個字
let OWN_CHECK_MAX: Int = 40
private let OWN_CHECK_HEAD: String = "x_own_"

/// 這一條是不是使用者自己加的
func isOwnCheck(_ id: String) -> Bool {
    return id.hasPrefix(OWN_CHECK_HEAD)
}

/// 自己加一條要辦的事或行李。空的、跟自己加過的一樣是 false
@discardableResult
func addOwnCheck(_ t: inout Trip, _ text: String, _ group: CheckGroup, id: String = UUID().uuidString) -> Bool {
    let line: String = String(oneLine(text).trimmingCharacters(in: .whitespacesAndNewlines).prefix(OWN_CHECK_MAX))
    if line.isEmpty { return false }
    var list: [CheckItem] = t.ownChecks ?? []
    if list.contains(where: { (r: CheckItem) -> Bool in r.text == line && r.group == group }) { return false }
    list.append(
        CheckItem(id: OWN_CHECK_HEAD + id, group: group, text: line, status: "自己加的", checked: "", source: "—"))
    t.ownChecks = list
    return true
}

/// 拿掉自己加的一條。回拿掉的那一條，沒有是 nil
@discardableResult
func dropOwnCheck(_ t: inout Trip, _ id: String) -> CheckItem? {
    guard var list = t.ownChecks, let i = list.firstIndex(where: { (r: CheckItem) -> Bool in r.id == id })
    else { return nil }
    let gone: CheckItem = list.remove(at: i)
    t.ownChecks = list.isEmpty ? nil : list
    return gone
}
