// 「行前」的第一段，出發前：要先訂的、要辦的事、行李要帶的、不能帶進韓國的。
// 對應 mobile/src/screens/PrepScreen.tsx 的 Before。
// 2026-12-09 改版（.uiux/06-改版研究 5-7、R02、R11、R31）：要先訂的一站一張卡，圓圈只管標訂好了、站名進那一站，
// 照急迫排（bookUrgent）；旅途中出發前的事收成一行。
// 2026-12-15（.uiux/07-實用與體驗 P7）：最上面一張白卡寫還剩什麼，「到時候提醒我」是卡裡的開關；
// 過了公告期限要再查的事頂在最上面，帶「打開官方頁」；旅途中過了那天的要先訂收成一行。
// 2026-12-20（手感修正第 2 項）：出發前最上面多一個行李箱（Components/SuitcaseCard.swift），要再查的急事還是排在它前面。
// 2026-12-21（.uiux/09-出發前任務線）：出發前那張白卡不數還剩幾件，改寫先辦哪三件、哪天前（prepSteps，RadishCore/JourneyPrep.swift）。
import SwiftUI

/// 出發前：還剩什麼、要先訂的、要辦的事、行李要帶的、不能帶進韓國的
struct PrepBefore: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    /// 剛標訂好、提示條還在的站（stop.id）：留在原位，提示條收掉才排到下面
    @State private var hold: Set<String> = []
    /// 旅途中把出發前的事展開了
    @State private var openBefore: Bool = false
    /// 旅途中把過了那天、沒標訂好的站展開了
    @State private var openPast: Bool = false
    /// 「到時候提醒我」開關畫面上的樣子。通知沒開時要彈回去，所以不直接綁存檔的那個值
    @State private var remindShown: Bool = false

    private var trip: Trip? {
        return store.s.trip
    }

    /// 這趟的城市有沒有整理好的資料。沒有的不講入境卡、K-ETA、不能帶進韓國的
    private var pack: Bool {
        return trip?.hasPack ?? true
    }

    /// 檢查表的字跟著哪一天走。跟日期走的那幾條是韓國的，別的城市照原句
    private var datedStart: String? {
        return pack ? trip?.start : nil
    }

    private var list: [CheckItem] {
        return trip.map { (t: Trip) -> [CheckItem] in checklistOf(t) } ?? CHECKLIST
    }

    /// 這趟下一則還沒到的提醒。照這趟的今天算（假裝第幾天時也是），已經過了的不算；都過了或沒有要提醒的就是 nil，不給開關
    private var firstReminder: Reminder? {
        guard let trip else { return nil }
        var only: AppState = AppState()
        only.trip = trip
        only.checks = store.s.checks
        return remindersOf(only, tripToday, now: tripNowDate).first
    }

    /// 現在這一刻，跟 tripToday 同一天。假裝第幾天時，是那一天的現在幾點（手機當地）
    private var tripNowDate: Date {
        return store.tripNowDate
    }

    /// 還沒出發寫「第一則」；出發了，前面的可能已經過了，寫「下一則」
    private var remindWord: String {
        return traveling ? "下一則" : "第一則"
    }

    private var books: [BookRow] {
        guard let trip else { return [] }
        return bookPlan(trip, store.s.checks, tripToday, now: tripNowDate)
    }

    /// 七天內要出發才有值：還有幾天
    private var soonDays: Int? {
        guard let phase = store.phase else { return nil }
        if case .plan(let daysToGo) = phase, daysToGo <= 7 {
            return daysToGo
        }
        return nil
    }

    /// 已經出發了（旅途中、回來之後）：出發前的事收成一行
    private var traveling: Bool {
        guard let phase = store.phase else { return false }
        if case .plan = phase { return false }
        return true
    }

    /// 這趟的今天。「假裝現在是第幾天」時 store.today 還是真的日期，旅途中照第幾天算
    private var tripToday: String {
        return store.tripToday
    }

    /// 開頭那句「還有 N 天出發」上面那張卡已經寫了，這裡不重複
    private var recheckLine: String? {
        guard let trip, let days = soonDays else { return nil }
        return recheckText(trip, days, head: false)
    }

    private var allFacts: [Fact] {
        let start: String? = datedStart
        let facts: [Fact] = list.map { (r: CheckItem) -> Fact in prepFact(r, start) }
        return pack ? facts + NO_BRING : facts
    }

    private func isChecked(_ k: String) -> Bool {
        return store.s.checks[k] == true
    }

    private func toggle(_ k: String) {
        store.mutate { (d: inout AppState) -> Void in
            let now: Bool = d.checks[k] ?? false
            d.checks[k] = !now
        }
    }

    /// 只是說明、不用辦的（K-ETA 在期限內、入境卡要填紙本的那段時間）：不畫圓圈、不算件數
    private func infoOnly(_ r: CheckItem) -> Bool {
        return pack && checkInfoOnly(r.id, trip?.start)
    }

    private func items(_ group: CheckGroup) -> [CheckItem] {
        return list.filter { (r: CheckItem) -> Bool in r.group == group }
    }

    /// 要辦的、要帶的，不算只是說明的
    private func actionable(_ group: CheckGroup) -> [CheckItem] {
        return items(group).filter { (r: CheckItem) -> Bool in !infoOnly(r) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s6) {
            lateBanners
            recheckBanner
            suitcase
            summaryCard
            booksSection
            beforeSection
        }
        .onChange(of: store.notice?.id) { (_: Int?, now: Int?) in
            // 提示條收掉了，剛標訂好的才排到下面
            if now == nil && !hold.isEmpty {
                withAnimation(Motion.change) {
                    hold = []
                }
            }
        }
        // 存檔的值變了（按了開關、復原、還原備份），開關跟著
        .onChange(of: store.s.remind, initial: true) { (_: Bool, now: Bool) in
            if remindShown != now {
                remindShown = now
            }
        }
    }

    /* ---------- 過了公告期限、要再查的事 ---------- */

    @ViewBuilder private var lateBanners: some View {
        ForEach(pack ? lateChecks(trip?.start, store.s.checks) : [], id: \.id) { (x: LateCheck) in
            lateBanner(x)
        }
    }

    /// 用資料的原句。有官方頁才給按鈕
    private func lateBanner(_ x: LateCheck) -> some View {
        var action: (() -> Void)? = nil
        if let link = x.url, bookHost(link) != nil {
            action = { openWeb(link) }
        }
        return Banner(x.text, actionTitle: action == nil ? nil : "打開官網", action: action)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("check-late-\(x.id)")
    }

    @ViewBuilder private var recheckBanner: some View {
        if let line = recheckLine {
            Banner(line)
        }
    }

    /* ---------- 行李箱：標訂好的、打勾的放進去 ---------- */

    /// 出發前才有。旅途中、回來之後不畫
    @ViewBuilder private var suitcase: some View {
        if let trip, !traveling {
            SuitcaseCard(suitcaseOf(trip, store.s.checks), recheck: recheckLine != nil)
        }
    }

    /* ---------- 最上面那張：還剩什麼、要不要提醒 ---------- */

    @ViewBuilder private var summaryCard: some View {
        if let trip {
            Card {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(summaryHead(trip), .headline, numeric: true)
                    if let line = summaryLeft(trip) {
                        DomyText(line, .subheadline, tone: .secondary, numeric: true)
                    }
                }
                .fillLeading()
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("check-summary")
                stepList(trip)
                if let first = firstReminder {
                    Hairline()
                    remindRow(remindWhen(first))
                }
            }
        }
    }

    /// 「還有 11 天出發・12/22（二）」。旅途中寫第幾天
    private func summaryHead(_ trip: Trip) -> String {
        switch store.phase {
        case .plan(let daysToGo)?:
            return "還有 \(daysToGo) 天出發・\(fmtDayFar(trip.start, today: tripToday))"
        case .trip(let day)?:
            return "旅途中第 \(day) 天"
        case .done?:
            return "已經回來了"
        case nil:
            return fmtDay(trip.start)
        }
    }

    /// 旅途中只寫「還沒標成訂好 6 站」；出發前還有要辦的就不寫，下面列先辦哪幾件（stepList）；回來之後不寫
    private func summaryLeft(_ trip: Trip) -> String? {
        guard let phase = store.phase, phase != Phase.done else { return nil }
        let left: CheckLeft = checkLeft(trip, store.s.checks, today: tripToday)
        if traveling {
            return left.stops > 0 ? "還沒標成訂好 \(left.stops) 站" : "要訂的都好了"
        }
        let clear: Bool = left.stops == 0 && left.todo == 0 && left.pack == 0
        return clear ? "要訂的、要辦的都好了" : nil
    }

    /// 先辦這幾件：最多三件，每件寫哪天開賣、哪天前。只是看的，打勾、標訂好在下面。出發之後、都辦好了不畫。
    /// 三件後面還有的話多一句「其他的在下面。」，不寫還有幾件
    @ViewBuilder private func stepList(_ trip: Trip) -> some View {
        let all: [PrepStep] = traveling ? [] : prepSteps(trip, store.s.checks, tripToday, now: tripNowDate)
        let steps: [PrepStep] = Array(all.prefix(PREP_STEPS_SHOWN))
        if !steps.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                DomyText("先辦這幾件", .footnote, tone: .secondary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(steps, id: \.id) { (x: PrepStep) in
                    VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                        DomyText(x.title, .subheadline, weight: .semibold)
                        DomyText(x.when, .subheadline, tone: .secondary)
                    }
                    .fillLeading()
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("check-next-\(x.id)")
                }
                if all.count > steps.count {
                    DomyText("其他的在下面。", .footnote, tone: .secondary)
                        .accessibilityIdentifier("check-next-more")
                }
            }
            .fillLeading()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("check-next")
        }
    }

    /// 系統的開關，下面一行寫第一則（出發後寫下一則）什麼時候
    private func remindRow(_ when: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ToggleRow("到時候提醒我", isOn: $remindShown)
                .accessibilityIdentifier("prep-remind")
                .onChange(of: remindShown) { (_: Bool, now: Bool) in
                    setRemind(now, when)
                }
            DomyText("\(remindWord) \(when)", .footnote, tone: .secondary)
        }
    }

    /// 開關動了。打開時才問通知權限；通知沒開就彈回去，跳提示條講去哪裡開
    private func setRemind(_ wanted: Bool, _ when: String) {
        if wanted == store.s.remind { return }
        if !wanted {
            store.mutate { (d: inout AppState) -> Void in
                d.remind = false
            }
            return
        }
        Task { @MainActor in
            let r: AskResult = await askReminders()
            // 問的時候又關掉了：照關的
            guard remindShown else { return }
            if r == .granted {
                store.act { (d: inout AppState) -> String? in
                    d.remind = true
                    return "好，\(remindWord)是 \(when)。"
                }
            } else {
                remindShown = false
                store.say("通知沒有開。到 iPhone 的「設定」打開蘿蔔旅行的通知，再回來開一次。")
            }
        }
    }

    /* ---------- 要先訂的 ---------- */

    /// 旅途中，去的那天已經過了、還沒標訂好的站：收成一行
    private func isPast(_ r: BookRow) -> Bool {
        let marked: Bool = r.checked && !hold.contains(r.stop.id)
        return r.visit < tripToday && !marked && r.stop.status == StopStatus.kept
    }

    @ViewBuilder private var booksSection: some View {
        let all: [BookRow] = bookUrgent(books, tripToday, hold: hold)
        let past: [BookRow] = traveling ? all.filter { (r: BookRow) -> Bool in isPast(r) } : []
        let list: [BookRow] = traveling ? all.filter { (r: BookRow) -> Bool in !isPast(r) } : all
        if !all.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                DomyText("這趟要先訂的", .title3)
                    .padding(.horizontal, T.Space.s1)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: T.Space.s3) {
                    ForEach(list, id: \.id) { (r: BookRow) in
                        bookCard(r, plain: false)
                    }
                    if !past.isEmpty {
                        pastFold(past)
                    }
                }
                if let foot = bookFooter(list) {
                    DomyText(foot, .footnote, tone: .secondary)
                        .padding(.horizontal, T.Space.s4)
                }
            }
        }
    }

    private func bookCard(_ r: BookRow, plain: Bool) -> some View {
        BookCard(
            row: r, held: hold.contains(r.stop.id), today: tripToday, plain: plain,
            onMark: { mark(r) },
            onOpen: { nav.push(.stop(id: r.stop.id)) }
        )
    }

    /// 過了那天的收成一行，展開才看得到那幾站。日子過了，不畫訂票頁那一段
    @ViewBuilder private func pastFold(_ past: [BookRow]) -> some View {
        DomySection {
            PrepFoldRow("過了那天、沒標成訂好的 \(past.count) 站", open: openPast, identifier: "book-past-fold") {
                withAnimation(Motion.expand) {
                    openPast.toggle()
                }
            }
        }
        if openPast {
            ForEach(past, id: \.id) { (r: BookRow) in
                bookCard(r, plain: true)
            }
        }
    }

    /// 點圓圈：標訂好了跳可以復原的提示條。剛標的在提示條收掉前留在原位
    private func mark(_ r: BookRow) {
        if !r.checked {
            hold.insert(r.stop.id)
        }
        store.markBooked(r.stop.id, r.stop.n)
    }

    /* ---------- 出發前的事：要辦的、行李、不能帶的 ---------- */

    @ViewBuilder private var beforeSection: some View {
        if traveling {
            beforeFold
        }
        if !traveling || openBefore {
            checklist("要辦的事", .todo)
            checklist("行李要帶的", .pack)
            if pack {
                PrepFactList(title: "不能帶進韓國的", facts: NO_BRING, footer: "規定會改。出發前，到韓國檢疫機關的官網再看一次。")
            }
            PrepSourcesButton(title: "出發前這一段的來源", facts: allFacts)
        }
    }

    /// 旅途中收成一行：要辦的 9 件、行李要帶的 4 件、不能帶進韓國的 2 條　展開。不寫做了幾件
    private var beforeFold: some View {
        let line: String =
            "要辦的 \(actionable(.todo).count) 件、行李要帶的 \(actionable(.pack).count) 件"
            + (pack ? "、不能帶進韓國的 \(NO_BRING.count) 條" : "")
        return DomySection("出發前的事") {
            PrepFoldRow(line, open: openBefore, identifier: "check-before-fold") {
                withAnimation(Motion.expand) {
                    openBefore.toggle()
                }
            }
        }
    }

    /// 標題不寫做了幾件（2026-12-21 起，出發前也不寫）：只數做好的，在行李箱上
    @ViewBuilder private func checklist(_ title: String, _ group: CheckGroup) -> some View {
        let rows: [CheckItem] = items(group)
        let facts: [Fact] = rows.map { (r: CheckItem) -> Fact in prepFact(r, datedStart) }
        PrepSection(title, hint: prepMixedHint(facts)) {
            ForEach(rows, id: \.id) { (r: CheckItem) in
                if infoOnly(r) {
                    infoItem(r)
                    if r.id == CARD_ID {
                        linkItem(r)
                    }
                } else {
                    checkItem(r)
                    linkItem(r)
                }
            }
        }
    }

    /// 一條檢查表。過了公告期限、要再查一次的用警告色，看得出比別條急。
    /// 還沒核對的不在列上寫，這一段標題下面統一講
    private func checkItem(_ r: CheckItem) -> some View {
        let start: String? = datedStart
        let fact: Fact = prepFact(r, start)
        let late: Bool = datedLate(r.id, start)
        return CheckRow(
            checked: isChecked(r.id), title: fact.text, note: prepRowNote(fact), warn: late
        ) {
            toggle(r.id)
        }
        .accessibilityIdentifier("check-\(r.id)")
    }

    /// 這一條有官方頁（電子入境卡、過期要再查的 K-ETA）：下面接一列，點了就是官網。
    /// 入境卡要填紙本的那段時間，換成官網的維護公告
    @ViewBuilder private func linkItem(_ r: CheckItem) -> some View {
        if pack, let link = datedURL(r.id, trip?.start), let host = bookHost(link) {
            OutLinkRow(infoOnly(r) ? "看維修公告" : "打開官網", link: link, host: host, identifier: "check-link-\(r.id)")
        }
    }

    /// 只是說明、不用辦的一條：沒有圓圈
    private func infoItem(_ r: CheckItem) -> some View {
        let fact: Fact = prepFact(r, datedStart)
        return TextRow(fact.text, note: prepRowNote(fact))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("check-\(r.id)")
    }
}

/* ---------- 要先訂的一站一張卡 ---------- */

/// 要先訂的一站一張白卡。左邊圓圈只管標訂好了，右邊站名帶 › 進那一站；訂票那段縮排包在卡裡，分隔線只在這張卡裡
private struct BookCard: View {
    /// 真的資料
    let row: BookRow
    /// 剛標訂好、提示條還在：訂票那段先留著，只換圓圈
    let held: Bool
    let today: String
    /// true 是不畫訂票那一段（旅途中過了那天的）
    let plain: Bool
    let onMark: () -> Void
    let onOpen: () -> Void

    /// 圓圈那一格：寬 48、高 56（改版研究 5-7）
    private static let markHeight: CGFloat = T.Size.row + T.Space.s1

    private var marked: Bool {
        return row.checked
    }

    /// 畫卡片用的：剛標的照還沒標的畫
    private var shown: BookRow {
        var r: BookRow = row
        if held { r.checked = false }
        return r
    }

    /// 還要訂：訂票那段、開賣標籤要畫
    private var open: Bool {
        return !shown.checked && row.stop.status == StopStatus.kept
    }

    private var tag: String? {
        guard open else { return nil }
        return bookTag(shown, today)
    }

    private var note: String {
        return bookCardNote(shown, today)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                markButton
                stopButton
            }
            if open && !plain {
                detail
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.surface)
        .clipShape(shape)
    }

    /* ---------- 左邊：圓圈 ---------- */

    /// 圓圈和下面的字。上面留白讓圓圈跟右邊站名第一行對齊，字放大也不會貼到卡片上緣。
    /// 左邊照卡片內距 16；右邊 4 加站名那一格的 8 是 12，字放大把這格撐寬時也不會貼到日期
    private var markFace: some View {
        VStack(spacing: T.Space.s1) {
            CheckCircle(checked: marked)
            DomyText(marked ? "訂好了" : "標訂好", .caption, tone: .secondary, lines: 1)
        }
        .padding(.vertical, T.Space.s2)
        .padding(.leading, T.Space.s4)
        .padding(.trailing, T.Space.s1)
        .frame(minWidth: T.Space.s12 + T.Space.s2, minHeight: BookCard.markHeight, alignment: .top)
    }

    private var markButton: some View {
        Button(action: onMark) {
            markFace
                .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(row.stop.n)訂好了")
        .accessibilityValue(marked ? "已標成訂好" : "還沒標成訂好")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("book-mark-\(row.stop.id)")
    }

    /* ---------- 右邊：站名，進那一站 ---------- */

    private var spoken: String {
        var out: [String] = [row.stop.n]
        if let tag { out.append(tag) }
        out.append(note.replacingOccurrences(of: "\n", with: "，"))
        return out.joined(separator: "，")
    }

    private var stopButton: some View {
        Button(action: onOpen) {
            HStack(spacing: T.Space.s3) {
                // 站名和「已經可以訂位」上下兩行：長站名加標籤擠在同一行會把站名切掉
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(row.stop.n, .headline, tone: open ? .primary : .secondary)
                    if let tag {
                        Tag(tag, tone: .accent)
                    }
                    DomyText(note, .footnote, tone: .secondary)
                }
                .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: BookCard.markHeight)
            .padding(.leading, T.Space.s2)
            .padding(.trailing, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityHint("打開這一站")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("book-stop-\(row.stop.id)")
    }

    /* ---------- 縮排的訂票那段 ---------- */

    /// 左邊放一個看不見的圓圈那一格，只佔寬度：字放大、那一格變寬，這段還是跟站名對齊
    private var detail: some View {
        HStack(alignment: .top, spacing: 0) {
            markFace
                .frame(height: 0)
                .hidden()
                .accessibilityHidden(true)
            detailRows
                .padding(.leading, T.Space.s2)
        }
        .padding(.trailing, T.Space.s4)
    }

    private var detailRows: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let link = row.url, let host = bookHost(link) {
                Hairline()
                linkRow(link, host)
            } else {
                // 要打電話的：整列點了就撥（CallRow 會把 02 開頭轉成 +82）
                if let call = bookPhoneCall(row) {
                    Hairline()
                    CallRow(
                        label: call.label, number: call.number, note: phoneNote(call.note),
                        identifier: "book-phone-\(row.stop.id)")
                }
                if let text = prepNote(row.foreigner) {
                    Hairline()
                    infoRow("外國人能不能訂", text)
                }
            }
        }
        .fillLeading()
    }

    /// 電話那一列的小字：資料寫的其他話，加核對狀態
    private func phoneNote(_ text: String?) -> String {
        let status: String = bookStatusWord(row.status)
        guard let text, !text.isEmpty else { return status }
        return "\(text)・\(status)"
    }

    /// 打開訂票頁：會跳出 app，用外開記號，不用 ›
    private func linkRow(_ link: String, _ host: String) -> some View {
        let page: String = bookWords(row.stop.c).page
        return OutLinkRow(
            "打開\(page)", link: link, host: host, note: prepNote(row.foreigner),
            spoken: linkSpoken(page, host), identifier: "book-open-\(row.stop.id)", inRow: false)
    }

    /// 開訂票頁那一列念的：先念站名，免得好幾列聽起來一樣
    private func linkSpoken(_ page: String, _ host: String) -> String {
        let head: String = "\(row.stop.n)，打開\(page)，\(host)"
        guard let text = prepNote(row.foreigner) else { return head }
        return head + "，外國人能不能訂：" + text
    }

    /// 只是資訊：沒有記號
    private func infoRow(_ title: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            DomyText(title, .subheadline)
            DomyText(sub, .footnote, tone: .secondary)
        }
        .padding(.vertical, T.Space.s3)
        .fillLeading()
        .accessibilityElement(children: .combine)
    }
}
