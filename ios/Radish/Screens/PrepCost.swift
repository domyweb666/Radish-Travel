// 「行前」的第四段，花費：每人粗估、機票自己填、韓元換算、一筆一筆記實際花的。
// 對應 mobile/src/screens/PrepScreen.tsx 的 Cost 和 Spent。
// QC-0013：一站頁「在這裡花的」也記在同一份 trip.spend，這裡的合計一起算；那邊可以記台幣，台幣那一筆不換算。
// 填匯率那一格（SpendRateField）兩邊共用。
// 2026-12-15（.uiux/07-實用與體驗 P7）：沒填匯率先用估的（Spend.swift 的 EST_RATE，寫明是估的和哪天抓的），第一次打金額就換得出台幣；
// 匯率收成最上面一列，按「改」才出現輸入框。出發後粗估收成一列。每筆右邊一顆「刪掉」，列本身點了不刪。
import SwiftUI

/// TS 的 String(number)：整數不帶小數點
private func plainNumber(_ n: Double) -> String {
    if n == n.rounded() && abs(n) < 1.0e15 {
        return String(Int(n))
    }
    return String(n)
}

/// TS 輸入框的 maxLength：超過就切掉。回 nil 是沒超過
private func overLimit(_ text: String, _ limit: Int) -> String? {
    return text.count > limit ? String(text.prefix(limit)) : nil
}

struct PrepCost: View {
    @Environment(AppStore.self) private var store
    /// 機票那一格正在打的字。打完才存一次，打的時候粗估先照打的算
    @State private var flight: String = ""
    /// 上次存的或放進框裡的字。跟框裡一樣就是沒改。nil 是還沒放進去
    @State private var flightBase: String? = nil
    /// 出發後把粗估展開了
    @State private var openEstimate: Bool = false

    // 出發之後常用的是記帳，放最上面；出發前先看粗估
    private var gone: Bool {
        guard let phase = store.phase else { return false }
        if case .plan = phase { return false }
        return true
    }

    var body: some View {
        if let saved = store.s.trip {
            let trip: Trip = shown(saved)
            VStack(alignment: .leading, spacing: T.Space.s6) {
                if gone {
                    PrepSpent()
                    estimateFold
                }
                if !gone || openEstimate {
                    estimateCard(trip)
                    rowsSection(trip)
                    flightField
                }
                if !gone {
                    PrepSpent()
                }
            }
        }
    }

    /// 出發後粗估收成一列，要看再展開
    private var estimateFold: some View {
        DomySection {
            PrepFoldRow("出發前估的花費", open: openEstimate, identifier: "cost-estimate-fold") {
                withAnimation(Motion.expand) {
                    openEstimate.toggle()
                }
            }
        }
    }

    /// 畫面上用的那一份：機票正在打、還沒存的，先照打的算
    private func shown(_ saved: Trip) -> Trip {
        guard let base = flightBase, flight != base else { return saved }
        var out: Trip = saved
        out.flight = parseFlight(flight)
        return out
    }

    private func estimateCard(_ trip: Trip) -> some View {
        // 沒資料的城市住宿、交通、門票都沒算，標題就要講只算了什麼
        let scope: String =
            trip.hasPack ? (trip.flight != 0 ? "" : "，不含機票") : (trip.flight != 0 ? "，只算吃喝和機票" : "，只算吃喝")  // city-ok: 只換標題，寫清楚只算了什麼
        let label: String = "每人花費（估" + scope + "）"
        return Card {
            DomyText(label, .footnote, tone: .secondary)
            DomyText(costRange(trip, store.s.settings), .title1, numeric: true)
        }
    }

    private func rowsSection(_ trip: Trip) -> some View {
        let c: (rows: [CostRow], total: Double, people: Int) = cost(trip, store.s.settings)
        let rows: [CostRow] = c.rows
        // 沒資料的城市只算得出吃喝和機票，少算了什麼要講
        let footer: String =
            costGap(trip).map { (gap: String) -> String in "\(gap)吃喝的預算在「平常的我」改。" }
            ?? "都是估的，不含購物。住宿和吃喝的預算在「平常的我」改。"
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            DomySection {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                    TextRow(r.name, note: prepNote(r.note)) {
                        // 機票沒填不等於 0 元：右邊不寫金額，只留下面那句「還沒填」
                        if r.name != "機票" || r.amount != 0 {
                            DomyText(money(r.amount), .headline, numeric: true)
                        }
                    }
                }
            }
            PrepFooter(text: footer)
        }
    }

    private var flightField: some View {
        DomyTextField(
            "機票（每人，NT$）", text: $flight, placeholder: "例如 12000",
            helper: "自己填，會加進上面估的花費。", keyboard: .numberPad
        )
        .accessibilityIdentifier("spend-flight")
        .onAppear { fillFlight() }
        .onChange(of: flight) { (_: String, text: String) in
            if let cut = overLimit(text, 6) {
                flight = cut
            }
        }
        // 按了復原，框裡的字跟著變回去
        .onChange(of: store.s.trip?.flight ?? 0) { (_: Double, now: Double) in
            if parseFlight(flight) != now { fillFlight() }
        }
        .onFieldDone { saveFlight() }
    }

    /// 把存著的機票放進框裡
    private func fillFlight() {
        let n: Double = store.s.trip?.flight ?? 0
        let text: String = n != 0 ? plainNumber(n) : ""
        flight = text
        flightBase = text
    }

    /// 打完了存一次，可以復原。沒有變就不留一步
    private func saveFlight() {
        guard let base = flightBase, flight != base else { return }
        guard let trip = store.s.trip else { return }
        let n: Double = parseFlight(flight)
        let text: String = n != 0 ? plainNumber(n) : ""
        flight = text
        flightBase = text
        if trip.flight == n { return }
        store.act(undoable: true) { (d: inout AppState) -> String? in
            d.trip?.flight = n
            return n != 0 ? "機票改成每人 \(money(n))。" : "機票清掉了。"
        }
    }
}

/// 機票那一格的字變成數字，最多 20 萬
private func parseFlight(_ text: String) -> Double {
    let digits: String = text.filter { (ch: Character) -> Bool in ch.isASCII && ch.isNumber }
    let typed: Double = Double(Int(digits) ?? 0)
    return min(200000, max(0, typed))
}

/// 對照表列的幾個金額（韓元），看一眼就知道大概多少台幣
private let QUICK_KRW: [Double] = [1000, 5000, 10000, 50000]  // domy-ignore: 是韓元金額，不是版面數值

/// 沒資料的城市只能記台幣，沒有匯率、換算、對照表。
/// 換算＋實際花的：一筆一筆記韓元，用自己填的匯率換台幣。跟上面的粗估分開，不混在一起算
struct PrepSpent: View {
    @Environment(AppStore.self) private var store
    // 記完一筆要把兩格清空
    @State private var krw: String = ""
    @State private var note: String = ""
    /// 匯率那一格正在打的字。打完才存一次，打的時候換算先照打的算
    @State private var rate: String = ""
    /// 上次存的或放進框裡的字。跟框裡一樣就是沒改。nil 是還沒放進去
    @State private var rateBase: String? = nil
    /// 按了「改」：匯率的輸入框出現。存好了就收回去
    @State private var editRate: Bool = false

    private var tripDay: Int? {
        guard let phase = store.phase else { return nil }
        if case .trip(let day) = phase { return day }
        return nil
    }

    /// 換算一律換得出來：沒填匯率用估的
    private func twdOf(_ n: Double, _ trip: Trip) -> String? {
        guard let t = toTwd(n, rateInUse(trip.rate).rate) else { return nil }
        return "約 \(money(t))"
    }

    var body: some View {
        if let saved = store.s.trip {
            let trip: Trip = shown(saved)
            // 最上面那一格同時是換算器：邊打邊換。真的花了再按「記一筆」
            let won: Bool = curOf(trip) == .krw
            VStack(alignment: .leading, spacing: T.Space.s6) {
                if won {
                    rateSection(trip)
                }
                if won {
                    amountField(won)
                } else {
                    // 沒有匯率那一段擋在中間，上面緊接著機票，所以要有標題
                    VStack(alignment: .leading, spacing: T.Space.s3) {
                        DomyText("記一筆", .headline)
                            .accessibilityAddTraits(.isHeader)
                        amountField(won)
                    }
                }
                if won {
                    convertedCard(trip)
                }
                noteField(won)
                addButton
                if won {
                    quickTable(trip)
                }
                records(trip)
            }
            // 匯率存好了（或復原了）：輸入框收回去。這時鍵盤已經收了
            .onChange(of: saved.rate) { (_: Double?, _: Double?) in
                if editRate {
                    withAnimation(Motion.expand) {
                        editRate = false
                    }
                }
            }
        }
    }

    /* ---------- 匯率：一列，按「改」才出現輸入框 ---------- */

    /// 「1,000 韓元 ≈ NT$ 23」，下面一行寫是你填的還是估的
    @ViewBuilder private func rateSection(_ trip: Trip) -> some View {
        let use: (rate: Double, own: Bool) = rateInUse(trip.rate)
        let line: String = "1,000 韓元 ≈ NT$ \(plainNumber(use.rate))"
        let from: String = use.own ? "你填的" : "估的，\(rateDayText()) 整理資料時的大概。換了錢再改成你的"
        DomySection {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(line, .body, numeric: true)
                    DomyText(from, .footnote, tone: .secondary)
                }
                .fillLeading()
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("spend-rate-line")
                if !editRate {
                    DomyButton("改", variant: .plain, size: .compact, label: "改匯率") {
                        withAnimation(Motion.expand) {
                            editRate = true
                        }
                    }
                    // 抵掉膠囊自己的內距，字才跟卡片裡別列的右緣切齊；點擊範圍不變
                    .padding(.trailing, -T.Space.s4)
                    .accessibilityIdentifier("spend-rate-edit")
                }
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
        }
        if editRate {
            SpendRateField(text: $rate, base: $rateBase, autoFocus: true)
        }
    }

    /// 畫面上用的那一份：匯率正在打、還沒存的，先照打的算
    private func shown(_ saved: Trip) -> Trip {
        guard let base = rateBase, rate != base else { return saved }
        var out: Trip = saved
        out.rate = parseRate(rate)
        return out
    }

    /// 這趟記哪一種錢：首爾是韓元，沒資料的城市只有台幣
    private func curOf(_ trip: Trip) -> SpendCur {
        return spendCurs(trip).first ?? .twd
    }

    private func amountField(_ won: Bool) -> some View {
        DomyTextField(
            won ? "多少韓元" : "多少台幣", text: $krw, placeholder: won ? "例如 12000" : "例如 300", keyboard: .numberPad, showDone: true
        )
        .accessibilityIdentifier("spend-krw")
        .onChange(of: krw) { _, text in
            if let cut = overLimit(text, 9) {
                krw = cut
            }
        }
    }

    @ViewBuilder private func convertedCard(_ trip: Trip) -> some View {
        let typed: Double = parseKrw(krw)
        if typed != 0, let twd = twdOf(typed, trip) {
            Card {
                DomyText(twd, .title1)
                DomyText("\(krwText(typed))，\(rateFromText(rateInUse(trip.rate).own))", .footnote, tone: .secondary)
            }
        }
    }

    private func noteField(_ won: Bool) -> some View {
        DomyTextField("花在哪（可以不填）", text: $note, placeholder: won ? "例如：廣藏市場綠豆煎餅" : "例如：門票、紀念品")
            .accessibilityIdentifier("spend-note")
            .onChange(of: note) { _, text in
                if let cut = overLimit(text, 30) {
                    note = cut
                }
            }
    }

    private var addButton: some View {
        DomyButton("記一筆", disabled: parseKrw(krw) == 0, fullWidth: true) {
            addOne()
        }
        .accessibilityIdentifier("spend-add")
    }

    private func addOne() {
        Haptic.notify(.success)
        let amount: Double = parseKrw(krw)
        let memo: String = note
        let day: Int? = tripDay
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            guard let x = addSpend(&trip, amount, memo, day, cur: spendCurs(trip).first ?? .twd) else { return nil }
            d.trip = trip
            return "記了 \(spendAmountText(x))。"
        }
        krw = ""
        note = ""
    }

    /// 照最上面那一列的匯率算
    private func quickTable(_ trip: Trip) -> some View {
        DomySection("對照表") {
            ForEach(QUICK_KRW, id: \.self) { (n: Double) in
                TextRow(krwText(n)) {
                    DomyText(twdOf(n, trip) ?? "", .headline, numeric: true)
                }
            }
        }
    }

    /// 有記才有合計那一句
    private func recordsFooter(_ trip: Trip, _ list: [Spend]) -> String? {
        if list.isEmpty { return nil }
        // 一站頁記的也在 trip.spend 裡，一起算；台幣那幾筆分開加，不當成韓元
        let use: (rate: Double, own: Bool) = rateInUse(trip.rate)
        return spendSumText(spendSum(list, use.rate), own: use.own) + "。"
    }

    private func records(_ trip: Trip) -> some View {
        let list: [Spend] = trip.spend ?? []
        let rate: Double = rateInUse(trip.rate).rate
        return DomySection("實際花的", footer: recordsFooter(trip, list)) {
            if list.isEmpty {
                TextRow("還沒有記")
            } else {
                ForEach(list, id: \.id) { (x: Spend) in
                    PrepSpendRow(x: x, twd: spendTwdText(x, rate), place: spendPlaceName(trip, x)) {
                        removeOne(x.id)
                    }
                }
            }
        }
    }

    private func removeOne(_ id: String) {
        Haptic.impact(.light)
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            guard let gone = removeSpend(&trip, id) else { return nil }
            d.trip = trip
            return "刪掉「\(gone.note ?? spendAmountText(gone))」這一筆了。"
        }
    }
}

/// 實際花的一筆：右邊金額下面一顆「刪掉」，列本身點了不會刪（可以復原）。place 是在一站頁記的那一站
private struct PrepSpendRow: View {
    let x: Spend
    let twd: String?
    let place: String?
    let onDelete: () -> Void

    private var title: String {
        if let note = x.note { return note }
        if let place { return "在「\(place)」" }
        return "沒寫花在哪"
    }

    private var dayNote: String? {
        var bits: [String] = []
        if let day = x.day, day != 0 { bits.append("第 \(day) 天") }
        if let place, x.note != nil { bits.append("在「\(place)」記的") }
        return bits.isEmpty ? nil : bits.joined(separator: "・")
    }

    private var spoken: String {
        var out: [String] = [title, spendAmountText(x)]
        if let twd { out.append(twd) }
        if let dayNote { out.append(dayNote) }
        return out.joined(separator: "，")
    }

    var body: some View {
        HStack(alignment: .top, spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(title, .body)
                if let dayNote {
                    DomyText(dayNote, .footnote, tone: .secondary)
                }
            }
            .fillLeading()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken)
            .accessibilityIdentifier("spend-row-\(x.id)")
            VStack(alignment: .trailing, spacing: 0) {
                DomyText(spendAmountText(x), .headline)
                    .accessibilityHidden(true)
                if let twd {
                    DomyText(twd, .footnote, tone: .secondary)
                        .accessibilityHidden(true)
                }
                DomyButton("刪掉", variant: .plain, size: .compact, label: "刪掉「\(title)」這一筆") {
                    onDelete()
                }
                .padding(.trailing, -T.Space.s4)
                .accessibilityIdentifier("spend-del-\(x.id)")
            }
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
    }
}

/// 「1,000 韓元換 NT$ 23」
func rateWords(_ r: Double) -> String {
    return "1,000 韓元換 NT$ \(plainNumber(r))"
}

/// 填匯率那一格：花費頁和一站頁「在這裡花的」共用。text、base 由外面拿著，外面才能邊打邊換算。
/// base 是上次存的或放進框裡的字，跟框裡一樣就是沒改；nil 是還沒放進去。打完才存一次，可以復原
struct SpendRateField: View {
    @Environment(AppStore.self) private var store
    @Binding var text: String
    @Binding var base: String?
    var testId: String = "spend-rate"
    /// 一出現就開鍵盤（花費頁按了「改」才長出來的那一格）
    var autoFocus: Bool = false

    var body: some View {
        DomyTextField(
            "1,000 韓元換多少台幣", text: $text, placeholder: "例如 23",
            helper: "照你實際換到的填。", keyboard: .decimalPad, autoFocus: autoFocus, showDone: true
        )
        .accessibilityIdentifier(testId)
        .onAppear { fill() }
        .onChange(of: text) { (_: String, now: String) in
            if let cut = overLimit(now, 6) {
                text = cut
            }
        }
        // 按了復原，框裡的字跟著變回去
        .onChange(of: store.s.trip?.rate ?? 0) { (_: Double, now: Double) in
            let shownNow: Double = parseRate(text) ?? 0
            if shownNow != now { fill() }
        }
        .onFieldDone { save() }
    }

    /// 把存著的匯率放進框裡
    private func fill() {
        let r: Double = store.s.trip?.rate ?? 0
        let next: String = r != 0 ? plainNumber(r) : ""
        text = next
        base = next
    }

    /// 打完了存一次，可以復原。沒有變就不留一步
    private func save() {
        guard let was = base, text != was else { return }
        guard let trip = store.s.trip else { return }
        let typed: String = text
        base = typed
        let r: Double? = parseRate(typed)
        if trip.rate == r { return }
        store.act(undoable: true) { (d: inout AppState) -> String? in
            d.trip?.rate = r
            if let r { return "匯率改成 \(rateWords(r))。" }
            return typed.isEmpty ? "匯率清掉了。" : "這個匯率看不懂，先當成沒填。"
        }
    }
}
