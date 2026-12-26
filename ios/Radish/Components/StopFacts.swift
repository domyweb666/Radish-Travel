// 核對資料（RadishCore/SeoulFacts.swift）給畫面用的部分：那天開不開、這趟還有幾站沒核對，
// 和一站頁上「開放」「怎麼訂」「來源」三塊。沒有資料的站這三塊不出現。
// 2026-12-24（介面重新規劃片 7）：還沒去的站第一屏只留「開放」一列（stopOpenBrief）和要先訂的重點卡（StopBookCard），
// 整年的開放、訂之前要知道的搬到第二層（StopYearSection、StopBookDetail，畫在 Screens/StopMoreScreen.swift）。
// 去過的站、不在這趟裡的地方照舊用 StopFactBlocks。
// SwiftUI 版才有，mobile/ 沒有對應的檔。
import SwiftUI

/* ---------- 不開和價錢怎麼講 ---------- */

/// 不開、價錢、最後時間這幾個字
struct KindWords: Hashable {
    /// 固定哪天休的小標
    let off: String
    /// 接在「這天」「今天」後面
    let shut: String
    let price: String
    let last: String
}

/// 照這一站是哪一種：看的地方才講休館，吃的和咖啡不講票價、入場。跟 RadishCore 的 closedWord 同一套
func kindWords(_ c: Cat) -> KindWords {
    let hall: Bool = closedWord(c) == "休館"
    let food: Bool = c == .eat || c == .cafe
    return KindWords(
        off: hall ? "休館" : "公休", shut: hall ? "休館" : "不開",
        price: food ? "價錢" : "票價", last: food ? "最後點餐" : "最後入場")
}

/* ---------- 那天開不開 ---------- */

/// 這一站那天去不了
struct StopShut: Hashable {
    /// true 是歇業、搬走、長期不開；false 是只有那天休館
    let gone: Bool
    /// 原因，例如「每週二休」
    let why: String
}

/// 那一天裡去不了的一站
struct DayShut: Hashable {
    let it: Stop
    let shut: StopShut
}

/// 那一天已經過了，不用再講開不開
private func dayPassed(_ phase: Phase?, _ day: Int) -> Bool {
    guard let phase else { return false }
    switch phase {
    case .plan: return false
    case .trip(let now): return day < now
    case .done: return true
    }
}

/// 這一站第 day 天去不去得了。去過的、已經過的天、沒有資料的都是 nil
func stopShut(_ trip: Trip, _ it: Stop, _ day: Int, _ phase: Phase?) -> StopShut? {
    if it.status == .pulled || dayPassed(phase, day) { return nil }
    guard let why = closedOnDay(trip, it.id, day) else { return nil }
    let gone: Bool = factOf(it.id)?.gone != nil
    return StopShut(gone: gone, why: why)
}

/// 這一站排的時段不開，短短一句：「上午：還沒開，16:00 才開」。那天整天不開的只講那天不開，這裡是 nil
func stopPartShut(_ trip: Trip, _ it: Stop, _ slot: Slot, _ phase: Phase?) -> String? {
    if it.status == .pulled || dayPassed(phase, slot.day) { return nil }
    return tripPartShut(trip, it.id, slot.day, slot.part)
}

/// 排在第 day 天的這個時段，開不開。移站的時候也用
func tripPartShut(_ trip: Trip, _ id: String, _ day: Int, _ part: Part) -> String? {
    if trip.start.isEmpty || closedOnDay(trip, id, day) != nil { return nil }
    guard let why = partClosedWhy(id, addDays(trip.start, day - 1), part) else { return nil }
    return "\(PART[need: part])：\(why)"
}

/// 那天有要注意的，但不算不開（例如展望台限制使用）。整天不開的就不用再講
func stopCaution(_ trip: Trip, _ it: Stop, _ day: Int, _ phase: Phase?) -> String? {
    if it.status == .pulled || dayPassed(phase, day) || trip.start.isEmpty { return nil }
    if closedOnDay(trip, it.id, day) != nil { return nil }
    return cautionWhy(it.id, addDays(trip.start, day - 1))
}

/// 不在這趟裡的地方沒有日期，只看得出是不是歇業了
func placeShut(_ id: String) -> StopShut? {
    guard let why = factOf(id)?.gone else { return nil }
    return StopShut(gone: true, why: why)
}

/// 這一天去不了的站，照清單的順序
func dayShuts(_ trip: Trip, _ day: Int, _ phase: Phase?) -> [DayShut] {
    var out: [DayShut] = []
    for x in dayStops(trip, day) {
        if let shut = stopShut(trip, x.it, day, phase) {
            out.append(DayShut(it: x.it, shut: shut))
        }
    }
    return out
}

/// 旅途中看今天，上面有下一站卡：那一站不開、要注意的都寫在卡上，下面的清單不再講一次。沒有是 nil
func toldOnNext(_ trip: Trip, _ day: Int, _ phase: Phase?) -> String? {
    guard case .trip(let now)? = phase, now == day else { return nil }
    let next: Found? = dayStops(trip, day).first { (x: Found) -> Bool in x.it.status == .kept }
    return next?.it.id
}

/// 一句話講完：「景福宮這天休館：每週二休。」好幾站就併成一句。more 是別的地方已經先講了一站
func dayShutText(_ list: [DayShut], more: Bool = false) -> String {
    if list.count == 1, let one = list.first {
        let words: KindWords = kindWords(one.it.c)
        let lead: String = one.shut.gone ? "「\(one.it.n)」現在去不了：" : "\(one.it.n)這天\(words.shut)："
        return lead + fullStop(one.shut.why)
    }
    let names: [String] = list.map { (x: DayShut) -> String in "\(x.it.n)（\(x.shut.why)）" }
    return "這天\(more ? "還有" : "有") \(list.count) 站不開：\(names.joined(separator: "、"))。"
}

/// 句尾補句號。已經有的不重複補
func fullStop(_ text: String) -> String {
    let ends: [String] = ["。", "！", "？"]
    for end in ends {
        if text.hasSuffix(end) { return text }
    }
    return text + "。"
}

/// 這趟那一天的清單上面那一條。一天最多一條，都開就不出現。下一站卡講過的那一站不再講。
/// 每一天連續排在同一頁（QC-0013），識別碼帶第幾天
struct DayShutBanner: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let trip: Trip
    let day: Int

    /// 按鈕對哪一站：先挑移到別天就好的，都是歇業的才看第一個
    private func target(_ list: [DayShut]) -> DayShut? {
        let movable: DayShut? = list.first { (x: DayShut) -> Bool in !x.shut.gone }
        return movable ?? list.first
    }

    private func actionTitle(_ x: DayShut, _ count: Int) -> String {
        if x.shut.gone { return count == 1 ? "看這一站" : "看\(x.it.n)" }
        return count == 1 ? "移到別的時段" : "先移\(x.it.n)"
    }

    private func act(_ x: DayShut) {
        if x.shut.gone {
            nav.push(.stop(id: x.it.id))
        } else {
            sheets.open(.move(id: x.it.id))
        }
    }

    var body: some View {
        let all: [DayShut] = dayShuts(trip, day, store.phase)
        let skip: String? = toldOnNext(trip, day, store.phase)
        let list: [DayShut] = all.filter { (x: DayShut) -> Bool in x.it.id != skip }
        if let x = target(list) {
            Banner(dayShutText(list, more: list.count < all.count), actionTitle: actionTitle(x, list.count)) {
                act(x)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("day-closed-\(day)")
        }
    }
}

/* ---------- 還有幾站沒核對 ---------- */

/// 這趟還沒去的站裡，沒核對的那幾站：沒有資料的、沒查到的。二手資料算核對過，自己加的不算
func uncheckedStops(_ trip: Trip) -> [Found] {
    var out: [Found] = []
    for x in allItems(trip) {
        if x.it.mine == true || x.it.status == .pulled { continue }
        let status: FactStatus = factOf(x.it.id)?.status ?? FactStatus.none
        if status == FactStatus.none { out.append(x) }
    }
    return out
}

/// 這趟最下面那行小字，講的是營業時間（須知另外算，在按天的須知下面）。只有一站就寫出第幾天的哪一站。都核對過就沒有
func uncheckedLine(_ trip: Trip) -> String? {
    let list: [Found] = uncheckedStops(trip)
    if list.isEmpty { return nil }
    if list.count == 1, let one = list.first { return "第 \(one.s.day) 天「\(one.it.n)」的營業時間還沒核對，要自己查。" }
    return "這趟有 \(list.count) 站的營業時間還沒核對，要自己查。"
}

/// 按天的須知下面那行：這幾站的須知核對到哪裡。on 是那一天。都沒有須知就沒有這行。
/// 沒核對的那幾句自己標了「（未核對）」（NoteRow），這裡只講看到標記要做什麼
func tipsFooter(_ stops: [Stop], on: String) -> String? {
    var total: Int = 0
    var unsure: Int = 0
    var second: Int = 0
    for it in stops {
        guard let tip = tipOf(it, on: on) else { continue }
        total += 1
        if tip.status == FactStatus.none || tip.extra != nil { unsure += 1 }
        if tip.status == FactStatus.second { second += 1 }
    }
    if total == 0 { return nil }
    if unsure > 0 { return "標未核對的，去之前再查一下。" }
    if second > 0 { return "有 \(second) 站的須知是二手資料，去之前再查一下。" }
    return "這幾站的須知都看過官方頁。"
}

/* ---------- 一站頁：開放、怎麼訂、來源 ---------- */

/// 卡片裡的一列：小標和內容
struct FactLine: Identifiable, Hashable {
    let label: String
    let text: String
    var muted: Bool = false

    var id: String { return label }
}

/// 有寫才加一列
private func addLine(_ out: inout [FactLine], _ label: String, _ text: String?) {
    guard let text, !text.isEmpty else { return }
    out.append(FactLine(label: label, text: text))
}

/// 「開放」那組有哪幾列，只放有的。那天不開、那天要注意的寫在標題下面，票價在花費，地址在給司機看，這裡都不再寫一次
func openLines(_ f: PlaceFact?, _ c: Cat, _ shut: StopShut?) -> [FactLine] {
    var out: [FactLine] = []
    // 歇業了，開放時間沒有意義
    if let shut, shut.gone { return out }
    guard let f else { return out }
    let words: KindWords = kindWords(c)
    addLine(&out, words.off, closedText(f))
    addLine(&out, "開放時間", f.hours)
    let last: String = f.last ?? ""
    addLine(&out, lastLabel(last, words), last)
    return out
}

/// 最後時間那一列的小標，照寫的內容：講的不是幾點前要進去、幾點前要點餐，就不掛「最後入場」「最後點餐」
private func lastLabel(_ text: String, _ words: KindWords) -> String {
    if text.contains("末班") { return "末班" }
    let marks: [String] = ["入場", "進場", "末場", "關門", "閉館", "閉園", "點餐", "點到"]
    for mark in marks {
        if text.contains(mark) { return words.last }
    }
    return text.contains("賣") || text.contains("售票") ? "售票" : "最後時間"
}

/// 上面那組底下不用再補一句「營業時間自己查」：有「開放」那組的、歇業了的
func opensKnown(_ f: PlaceFact?, _ c: Cat, _ shut: StopShut?) -> Bool {
    if let shut, shut.gone { return true }
    return !openLines(f, c, shut).isEmpty
}

/// 開賣時間那一句，換成台灣時間（Book.swift）。不在這趟裡、不知道哪天去的，講規則。吃的講訂位（bookWords）
private func openSaleText(_ b: BookInfo, _ c: Cat, _ visit: String?, _ today: String, _ now: Date) -> String? {
    guard let visit else { return saleRuleText(b) }
    if let until = bookOnlineUntil(b, visit), until < today {
        return bookOnlineText(b, visit, today)
    }
    // 去的當天還買不買得到，資料沒寫就不講
    if today >= visit { return nil }
    guard let sale = bookOpen(b, visit) else { return nil }
    if let at = sale.at, let minutes = bookMinutes(at), let taiwan = koreaToTaiwan(sale.on, at) {
        if koreaSeconds(sale.on, minutes) <= now.timeIntervalSince1970 { return bookWords(c).opened }
        return "\(fmtDayFar(taiwan.on, today: today))\(taiwan.at)（台灣時間）"
    }
    // 沒寫幾點：過了那天才算已經開賣
    if sale.on < today { return bookWords(c).opened }
    return "\(fmtDayFar(sale.on, today: today))，幾點還不知道"
}

/// 「，9:00（台灣時間）」。韓國時間換成台灣的，跨到前一天的就照韓國時間寫
private func saleClockText(_ at: String?) -> String {
    guard let at else { return "" }
    let ref: String = "2026-01-02"
    guard let taiwan = koreaToTaiwan(ref, at) else { return "" }
    if taiwan.on != ref { return "，\(at)（韓國時間）" }
    return "，\(taiwan.at)（台灣時間）"
}

private func saleRuleText(_ b: BookInfo) -> String? {
    let tail: String = saleClockText(b.opensAt)
    if let days = b.opensDays {
        return "去的那天往前 \(days) 天" + tail
    }
    if b.opensEvenMonth == true, let day = b.opensDay {
        return "雙數月的 \(day) 號，開後面兩個月" + tail
    }
    guard let months = b.opensMonths, let day = b.opensDay else { return nil }
    let when: String = months == 0 ? "去的那個月" : "去的那個月往前 \(months) 個月"
    return "\(when)的 \(day) 號" + tail
}

/// 最晚哪天決定那一句
private func decideText(_ b: BookInfo, _ visit: String?, _ today: String) -> String? {
    if let visit {
        guard let on = bookDecide(b, visit) else { return nil }
        let tail: String = on >= today ? "，到這天還能免費取消" : "，免費取消的期限過了"
        return fmtDayFar(on, today: today) + tail
    }
    guard let days = b.decideDays, days >= 0 else { return nil }
    return (days == 0 ? "去的當天" : "去的 \(days) 天前") + "，到那天還能免費取消"
}

/// 要先訂，但沒查到怎麼訂。「怎麼訂」那組不出現，在上面那組底下講一次就好
func bookUnknown(_ it: Stop, _ shut: StopShut?) -> Bool {
    if !needsBook(it) || it.status == .pulled { return false }
    if let shut, shut.gone { return false }
    return factOf(it.id)?.book == nil
}

/// 「怎麼訂」那組直接看得到的：怎麼訂、開賣時間（吃的寫開放訂位時間）
func bookLines(_ book: BookInfo?, _ c: Cat, _ visit: String?, _ today: String, _ now: Date) -> [FactLine] {
    var out: [FactLine] = []
    if let b = book {
        addLine(&out, "方法", b.how)
        addLine(&out, bookWords(c).time, openSaleText(b, c, visit, today, now))
    }
    if out.isEmpty && webURL(book?.url) == nil {
        out.append(FactLine(label: "方法", text: "還沒查到怎麼訂，要自己查。", muted: true))
    }
    return out
}

/// 收在「訂之前要知道的」裡的幾列。外國人訂不訂得到已經寫在卡上的（還沒去的站），foreigner 給 false
func bookMoreLines(_ book: BookInfo?, _ visit: String?, _ today: String, foreigner: Bool = true) -> [FactLine] {
    var out: [FactLine] = []
    guard let b = book else { return out }
    if foreigner {
        addLine(&out, "外國人訂不訂得到", b.foreigner)
    }
    addLine(&out, "最晚哪天決定", decideText(b, visit, today))
    addLine(&out, "取消規則", b.cancel)
    return out
}

/// 「怎麼訂」那一句裡寫的韓國電話（例「打 02-317-7061 訂」是「02-317-7061」），給撥號那一列用。沒寫電話是 nil。
/// 只認 0 開頭、中間有連字號、數字 9 到 11 碼的，免得把日期、價錢當成電話
private func stopBookPhone(_ how: String) -> String? {
    var runs: [String] = []
    var run: String = ""
    for ch in how {
        if ch.isASCII && (ch.isNumber || ch == "-") {
            run.append(ch)
        } else if !run.isEmpty {
            runs.append(run)
            run = ""
        }
    }
    if !run.isEmpty { runs.append(run) }
    for one in runs {
        let text: String = one.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        let digits: Int = text.filter { (ch: Character) -> Bool in ch != "-" }.count
        if text.hasPrefix("0") && text.contains("-") && digits >= 9 && digits <= 11 { return text }
    }
    return nil
}

/// 建議停留那一句，後面一律帶（估）：「約 2 到 3 小時（估）」。自己加的站不知道是什麼地方，是 nil，那一列不畫
func stopStayText(_ it: Stop) -> String? {
    guard let stay = suggestedStay(it) else { return nil }
    return stay + "（估）"
}

/// 這一站的資料核對到哪裡，一頁只講一次（一站頁的 StopCheckedLine）：放在最上面那一行下面；
/// 還沒去、有要先訂那張卡的站寫在卡上：
/// 「資料看過官方頁 2026/11/25」「二手資料 2026/11/25，去之前再查一下」「資料還沒核對，去之前自己查」。
/// 去過的站只留核對到哪裡，不再叫人去之前查。
/// 自己加的站沒有資料可以核對，AI 加的站已經有「AI 加的・未核對」小標籤，都是 nil
func stopCheckedText(_ it: Stop) -> String? {
    if it.mine == true || it.ai == true { return nil }
    let been: Bool = it.status == .pulled
    guard let f = factOf(it.id), f.status != FactStatus.none else {
        return been ? "資料還沒核對" : "資料還沒核對，去之前自己查"
    }
    if f.status == FactStatus.official { return "資料" + factLabel(f) }
    return been ? factLabel(f) : factLabel(f) + "，去之前再查一下"
}

/// 這一站完全沒有核對資料，頁面上已經有「資料還沒核對，去之前自己查」那一句（stopCheckedText），別的列不用再叫人自己查一次。
/// 自己加的、AI 加的站沒有那一句，是 false
private func stopUnchecked(_ it: Stop) -> Bool {
    if it.mine == true || it.ai == true { return false }
    return (factOf(it.id)?.status ?? FactStatus.none) == FactStatus.none
}

/// 瀏覽器開得了的網址。空的、不是網頁的都是 nil
func webURL(_ text: String?) -> URL? {
    guard let text, bookHost(text) != nil else { return nil }
    return URL(string: text)
}

/// 一站頁核對資料的三塊，這趟裡的站和不在這趟裡的地方共用。visit 是去的那天，不在這趟裡是 nil。
/// 一塊一塊直接放進外面那一欄，間距跟頁面上其他塊一樣；都沒有就不佔位置
struct StopFactBlocks: View {
    let it: Stop
    let shut: StopShut?
    let visit: String?

    private var fact: PlaceFact? {
        return factOf(it.id)
    }

    private var lines: [FactLine] {
        return openLines(fact, it.c, shut)
    }

    /// 去過了、歇業了就不用再講怎麼訂
    private var showBook: Bool {
        if it.status == .pulled { return false }
        if let shut, shut.gone { return false }
        return fact?.book != nil
    }

    var body: some View {
        if !lines.isEmpty {
            // 核對到哪裡在最上面講過一次了（StopCheckedLine），這裡不再寫「二手資料」
            DomySection("開放") {
                ForEach(lines) { (line: FactLine) in
                    StopInfoRow(label: line.label, text: line.text)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("stop-open")
        }
        if showBook {
            StopBookSection(book: fact?.book, c: it.c, visit: visit)
        }
        if let f = fact, !f.src.isEmpty {
            StopSourceEntry(fact: f)
        }
    }
}

/// 怎麼訂：直接看得到的只有方法和開賣時間，其餘收進「訂之前要知道的」，最下面打開訂票頁（吃的寫訂位頁；外開，沒有網址就沒有這列）。
/// 去過的站、不在這趟裡的地方用這個；還沒去的站用 StopBookCard
private struct StopBookSection: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let book: BookInfo?
    let c: Cat
    let visit: String?
    @State private var showing: Bool = false

    var body: some View {
        let lines: [FactLine] = bookLines(book, c, visit, store.tripToday, store.tripNowDate)
        let more: [FactLine] = bookMoreLines(book, visit, store.tripToday)
        let url: URL? = webURL(book?.url)
        let phone: String? = book.flatMap { (b: BookInfo) -> String? in stopBookPhone(b.how) }
        DomySection("怎麼訂") {
            ForEach(lines) { (line: FactLine) in
                StopInfoRow(label: line.label, text: line.text, muted: line.muted)
            }
            if let phone {
                CallRow(label: "打電話訂", number: phone, identifier: "stop-book-call")
            }
            if !more.isEmpty {
                SettingsRow("訂之前要知道的") {
                    showing = true
                }
                .accessibilityIdentifier("stop-book-more")
            }
            if let url {
                StopBookLink(title: "打開\(bookWords(c).page)", url: url)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stop-book")
        .sheet(isPresented: $showing) {
            StopBookPane(lines: more, onClose: { showing = false })
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
        }
    }
}

/// 訂之前要知道的（半頁）：外國人訂不訂得到、最晚哪天決定、取消規則，只放查到的
private struct StopBookPane: View {
    let lines: [FactLine]
    let onClose: () -> Void

    var body: some View {
        SheetScaffold("訂之前要知道的", onClose: onClose) {
            DomySection {
                ForEach(lines) { (line: FactLine) in
                    StopInfoRow(label: line.label, text: line.text)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// 跳出 app 的那一列（打開訂票頁）：上面一行能按的字，下面網站名，右邊外開記號，不用 ›
struct StopBookLink: View {
    @Environment(\.openURL) private var openURL
    let title: String
    let url: URL

    private var host: String {
        return bookHost(url.absoluteString) ?? url.absoluteString
    }

    var body: some View {
        Button {
            openURL(url)
        } label: {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(title, .body, tone: .strong)
                    DomyText(host, .footnote, tone: .secondary, lines: 1)
                }
                .fillLeading()
                Image(systemName: "arrow.up.right")
                    .font(T.TypeScale.footnote.font.weight(.semibold))
                    .foregroundStyle(C.strong)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title)，\(host)")
        .accessibilityHint("會打開瀏覽器")
        .accessibilityAddTraits([.isButton, .isLink])
        .accessibilityIdentifier("stop-book-open")
    }
}

/* ---------- 還沒去的站（介面重新規劃片 7）：第一屏的開放那一列、要先訂的卡；第二層的全年開放、訂之前要知道的 ---------- */

/// 還沒去的站第一屏「開放」那一列要寫的字
struct StopOpenBrief: Hashable {
    /// 算得出那天的是「1/10（日）開放」，其他是「開放」
    let label: String
    let text: String
    /// 沒查到，只講要自己查
    var muted: Bool = false
}

/// 還沒去的站第一屏「開放」那一列：算得出這站排的那天就寫那天開到幾點、最後入場；
/// 算不出來的（只有整年那一句、那天休館）照整年的寫；沒查到就講沒查到，同一頁別處沒叫人自己查才加那一句。歇業了是 nil，原因寫在標題下面。
/// 整年的規則另外放在第二層（StopYearSection）
func stopOpenBrief(_ it: Stop, _ shut: StopShut?, _ visit: String) -> StopOpenBrief? {
    if let shut, shut.gone { return nil }
    let fact: PlaceFact? = factOf(it.id)
    if shut == nil, let f = fact, let d = dayOpen(f, visit) {
        return StopOpenBrief(label: d.head, text: ([d.hours] + d.last).joined(separator: "\n"))
    }
    let lines: [FactLine] = openLines(fact, it.c, shut)
    if lines.isEmpty {
        // 核對到哪裡那一句、或要先訂卡上的「怎麼訂還沒查到」已經叫人自己查了
        let told: Bool = stopUnchecked(it) || (stopHasBookCard(it, shut) && fact?.book == nil)
        return StopOpenBrief(
            label: "開放", text: told ? "營業時間還沒查到。" : "營業時間還沒查到，去之前自己查。", muted: true)
    }
    let texts: [String] = lines.map { (x: FactLine) -> String in
        return x.label == "開放時間" ? x.text : "\(x.label)：\(x.text)"
    }
    return StopOpenBrief(label: "開放", text: texts.joined(separator: "\n"))
}

/// 還沒去的站有沒有「要先訂」那張卡：要先訂的站、或有怎麼訂的資料的站。去過了、歇業了沒有。
/// 一站頁的標題那一塊也看這個：有這張卡，「要先訂」和核對到哪裡就寫在卡上，標題下面不再講一次
func stopHasBookCard(_ it: Stop, _ shut: StopShut?) -> Bool {
    if it.status == .pulled { return false }
    if let shut, shut.gone { return false }
    return needsBook(it) || factOf(it.id)?.book != nil
}

/// 第一屏那張重點卡：「要先訂」（標訂好了寫「訂好了 18:30」）、哪天開賣、打開訂票頁或打電話、訂好了填時間，
/// 其他要知道的幾句和核對到哪裡接在按鈕下面（2026-12-25 新手走查：原本五行字排在前面，按鈕被擠下去）。
/// 沒有訂票頁也沒有電話的，沒有按鈕可以先放，那幾句照舊全部在上面。
/// 方法、取消規則那些細的收在第二層的「訂之前要知道的」（StopBookDetail）。
/// 訂的時間是使用者自己打的，只顯示，不寫成 app 確認過（Book.swift 的 bookedAt）
struct StopBookCard: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(\.openURL) private var openURL
    let it: Stop
    let shut: StopShut?
    /// 這站排的那天，YYYY-MM-DD
    let visit: String
    /// 打開訂票頁那顆可以用實心主鈕。上面已經有主鈕（今天這站的拔起來、出狀況的修法）就給 false，一頁只留一顆
    var primary: Bool = true

    var body: some View {
        if stopHasBookCard(it, shut) {
            card
        }
    }

    private var booked: Bool {
        return stopBooked(it, store.s.checks)
    }

    private var title: String {
        if booked {
            guard let at = bookedAt(it, store.s.checks) else { return "訂好了" }
            return "訂好了 \(at)"
        }
        return needsBook(it) ? "要先訂" : "怎麼訂"
    }

    /// 下面那顆純文字按鈕的字。還沒標訂好的，按了那張半頁會先給「標成訂好了」
    private var timeTitle: String {
        if !booked { return "訂好了，填時間" }
        return bookedAt(it, store.s.checks) == nil ? "填時間" : "改時間"
    }

    /// 還沒開賣的那一句（「12/2（三）9:00（台灣時間）」）。網路已經停賣、去的那天到了都是 nil
    private func saleLine(_ b: BookInfo) -> String? {
        if store.tripToday >= visit { return nil }
        if let until = bookOnlineUntil(b, visit), until < store.tripToday { return nil }
        guard let text = openSaleText(b, it.c, visit, store.tripToday, store.tripNowDate) else { return nil }
        return text == bookWords(it.c).opened ? nil : text
    }

    /// 卡上那幾句：開賣了沒（還沒開賣寫哪天開賣）、網路票賣到哪天、外國人訂不訂得到；沒有訂票頁可以開的再寫方法。
    /// 沒查到怎麼訂的只講一句要自己查；整站都沒核對的，下面核對到哪裡那一句就是，這裡不寫。標訂好了就不用再講怎麼訂
    private func lines(_ b: BookInfo?) -> [String] {
        if booked { return [] }
        guard let b else { return stopUnchecked(it) ? [] : ["怎麼訂還沒查到，去之前自己查一下。"] }
        let words: BookWords = bookWords(it.c)
        var out: [String] = []
        if bookOnSale(b, visit, store.tripToday, store.tripNowDate) {
            out.append(fullStop(words.opened))
        } else if let sale = saleLine(b) {
            out.append(fullStop("\(words.time)：\(sale)"))
        }
        // 去的就是今天：過了現場起賣的時間，那句要換
        let minute: Int? = store.phase.map { (p: Phase) -> Int in clockAt(chatClock(p)) }
        let online: String? = bookOnlineSay(
            b, visit, store.tripToday, at: minute, last: dayOpen(it.id, visit)?.last ?? [])
        if let online {
            out.append(fullStop(online))
        }
        if let foreigner = b.foreigner, !foreigner.isEmpty {
            out.append(fullStop(foreigner))
        }
        if webURL(b.url) == nil {
            // 網路賣到哪天、現場幾點賣上面講過了，方法不再講一次
            out.append(fullStop(online == nil ? b.how : (b.howOnline ?? b.how)))
        }
        return out
    }

    private var card: some View {
        let b: BookInfo? = factOf(it.id)?.book
        let url: URL? = webURL(b?.url)
        let phone: String? = b.flatMap { (x: BookInfo) -> String? in stopBookPhone(x.how) }
        let texts: [String] = lines(b)
        let solid: Bool = primary && !booked
        // 有得按的：上面只留第一句（開賣了沒），其他的排到按鈕下面
        let canAct: Bool = url != nil || phone != nil
        let lead: [String] = canAct ? Array(texts.prefix(1)) : texts
        let rest: [String] = canAct ? Array(texts.dropFirst()) : []
        return Card(tone: .tint) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(title, .headline)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("stop-book-title")
                ForEach(Array(lead.enumerated()), id: \.offset) { (_: Int, line: String) in
                    DomyText(line, .subheadline)
                }
                if !canAct {
                    StopCheckedLine(it: it)
                }
            }
            if let url {
                DomyButton("打開\(bookWords(it.c).page)", variant: solid ? .primary : .secondary, fullWidth: true) {
                    openURL(url)
                }
                .accessibilityHint("會打開瀏覽器")
                .accessibilityIdentifier("stop-book-open")
            }
            // 打電話訂的（例：無窮花）：號碼點了就撥，從台灣撥會自己換成 +82
            if let phone {
                CallRow(label: "打電話訂", number: phone, identifier: "stop-book-call")
            }
            if needsBook(it) {
                DomyButton(timeTitle, variant: .plain, size: .compact, fullWidth: true) {
                    sheets.open(.bookTime(id: it.id))
                }
                .accessibilityIdentifier("stop-book-time")
            }
            if canAct {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    ForEach(Array(rest.enumerated()), id: \.offset) { (_: Int, line: String) in
                        DomyText(line, .subheadline)
                    }
                    StopCheckedLine(it: it)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stop-book")
    }
}

/// 第二層的「全年的開放時間」：固定休、開放時間、最後入場，照整年的規則寫（詞彙表的「看全年」）。
/// 第一屏只寫這站排的那天。沒有開放資料、歇業了就沒有這塊
struct StopYearSection: View {
    let it: Stop
    let shut: StopShut?

    var body: some View {
        let lines: [FactLine] = openLines(factOf(it.id), it.c, shut)
        if !lines.isEmpty {
            DomySection("全年的開放時間") {
                ForEach(lines) { (line: FactLine) in
                    StopInfoRow(label: line.label, text: line.text)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("stop-open-all")
        }
    }
}

/// 第二層的「訂之前要知道的」：方法、網路票、外國人訂不訂得到、最晚哪天決定、取消規則、打電話訂，只放查到的。
/// 打開訂票頁在第一屏那張卡上，這裡不再放一顆。沒有怎麼訂的資料、去過了、歇業了就沒有這塊
struct StopBookDetail: View {
    @Environment(AppStore.self) private var store
    let it: Stop
    let shut: StopShut?
    /// 這站排的那天，YYYY-MM-DD
    let visit: String

    private var book: BookInfo? {
        if it.status == .pulled { return nil }
        if let shut, shut.gone { return nil }
        return factOf(it.id)?.book
    }

    var body: some View {
        if let b = book {
            section(b)
        }
    }

    private func section(_ b: BookInfo) -> some View {
        let minute: Int? = store.phase.map { (p: Phase) -> Int in clockAt(chatClock(p)) }
        let online: String? = bookOnlineSay(
            b, visit, store.tripToday, at: minute, last: dayOpen(it.id, visit)?.last ?? [])
        // 網路賣到哪天、現場幾點賣那一列講過了，方法不再講一次
        let how: String = online == nil ? b.how : (b.howOnline ?? b.how)
        let more: [FactLine] = bookMoreLines(b, visit, store.tripToday)
        let phone: String? = stopBookPhone(b.how)
        return DomySection("訂之前要知道的") {
            StopInfoRow(label: "方法", text: how)
            if let online {
                StopInfoRow(label: "網路票", text: online)
            }
            ForEach(more) { (line: FactLine) in
                StopInfoRow(label: line.label, text: line.text)
            }
            if let phone {
                CallRow(label: "打電話訂", number: phone, identifier: "stop-book-call")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stop-book-detail")
    }
}

/// 一行「來源」：右邊寫看過官方頁還是二手資料，點了看網站名和網址。
/// dated 是要不要連哪天看的一起寫：一站頁最上面講過了就不寫；「記一筆、照片、來源」那一頁沒有別的地方講，要寫（2026-12-25 多米定）
struct StopSourceEntry: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let fact: PlaceFact
    var dated: Bool = false
    @State private var showing: Bool = false

    var body: some View {
        DomySection {
            SettingsRow("來源", value: dated ? factLabel(fact) : bookStatusWord(fact.status)) {
                showing = true
            }
            .accessibilityIdentifier("stop-source")
        }
        .sheet(isPresented: $showing) {
            StopSourcePane(fact: fact, onClose: { showing = false })
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
        }
    }
}

/// 來源（半頁）：看了哪些網站，點了外開
private struct StopSourcePane: View {
    let fact: PlaceFact
    let onClose: () -> Void

    private var note: String {
        let label: String = factLabel(fact)
        switch fact.status {
        case FactStatus.official:
            return "\(label)。時間和票價會變，去之前再看一次。"
        case FactStatus.second:
            return "\(label)，不是官方頁寫的，去之前再查一下。"
        case FactStatus.none:
            return "還沒核對，去之前自己查一下。"
        }
    }

    var body: some View {
        SheetScaffold("來源", onClose: onClose) {
            DomyText(note, .subheadline, tone: .secondary)
            DomySection {
                ForEach(Array(fact.src.enumerated()), id: \.offset) { (_: Int, s: FactSource) in
                    StopSourceRow(source: s)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// 一個來源：網站名、網址。打不開的網址就只顯示
private struct StopSourceRow: View {
    @Environment(\.openURL) private var openURL
    let source: FactSource

    var body: some View {
        if let url = webURL(source.url) {
            Button {
                openURL(url)
            } label: {
                row
            }
            .buttonStyle(RowPressStyle())
            .padding(.horizontal, -T.Space.s4)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(source.name)，打開網頁")
            .accessibilityAddTraits([.isButton, .isLink])
        } else {
            TextRow(source.name, note: source.url)
        }
    }

    private var row: some View {
        HStack(spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(source.name, .body)
                DomyText(source.url, .footnote, tone: .secondary, lines: 2)
            }
            .fillLeading()
            Image(systemName: "arrow.up.right")
                .font(T.TypeScale.footnote.font.weight(.semibold))
                .foregroundStyle(C.chevron)
                .accessibilityHidden(true)
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
        .padding(.horizontal, T.Space.s4)
        .contentShape(Rectangle())
    }
}
