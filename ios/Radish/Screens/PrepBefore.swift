// 「行前」的第一段，出發前：要先訂的、要辦的事、行李要帶的、不能帶進韓國的。
// 對應 mobile/src/screens/PrepScreen.tsx 的 Before。
// 2026-12-09 改版（.uiux/06-改版研究 5-7、R02、R11、R31）：要先訂的一站一張卡，圓圈只管標訂好了、站名進那一站，
// 照急迫排（bookUrgent）；旅途中出發前的事收成一行。
import SwiftUI

/// 出發前：要先訂的、要辦的事、行李要帶的、不能帶進韓國的
struct PrepBefore: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    /// 剛標訂好、提示條還在的站（stop.id）：留在原位，提示條收掉才排到下面
    @State private var hold: Set<String> = []
    /// 旅途中把出發前的事展開了
    @State private var openBefore: Bool = false

    private var trip: Trip? {
        return store.s.trip
    }

    /// 這趟的第一則提醒。這趟沒有要提醒的就是 nil，不給按鈕
    private var firstReminder: Reminder? {
        guard let trip else { return nil }
        var only: AppState = AppState()
        only.trip = trip
        only.checks = store.s.checks
        return remindersOf(only, store.today, now: Date()).first
    }

    private var books: [BookRow] {
        guard let trip else { return [] }
        return bookPlan(trip, store.s.checks, store.today, now: Date())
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

    private var recheckLine: String? {
        guard let trip, let days = soonDays else { return nil }
        return recheckText(trip, days)
    }

    private var allFacts: [Fact] {
        let start: String? = trip?.start
        let list: [Fact] = CHECKLIST.map { (r: CheckItem) -> Fact in prepFact(r, start) }
        return list + NO_BRING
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

    /// 只是說明、不用辦的（K-ETA 在期限內）：不畫圓圈、不算件數
    private func infoOnly(_ r: CheckItem) -> Bool {
        return checkInfoOnly(r.id, trip?.start)
    }

    private func items(_ group: CheckGroup) -> [CheckItem] {
        return CHECKLIST.filter { (r: CheckItem) -> Bool in r.group == group }
    }

    /// 要辦的、要帶的，不算只是說明的
    private func actionable(_ group: CheckGroup) -> [CheckItem] {
        return items(group).filter { (r: CheckItem) -> Bool in !infoOnly(r) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s6) {
            recheckBanner
            booksSection
            remindSection
            beforeSection
            PrepFactList(title: "不能帶進韓國的", facts: NO_BRING, footer: "規定會改。出發前到韓國檢疫機關的官方頁再看一次。")
            PrepSourcesButton(title: "出發前這一段的來源", facts: allFacts)
        }
        .onChange(of: store.notice?.id) { (_: Int?, now: Int?) in
            // 提示條收掉了，剛標訂好的才排到下面
            if now == nil && !hold.isEmpty {
                withAnimation(Motion.change) {
                    hold = []
                }
            }
        }
    }

    @ViewBuilder private var recheckBanner: some View {
        if let line = recheckLine {
            Banner(line)
        }
    }

    /* ---------- 要先訂的 ---------- */

    @ViewBuilder private var booksSection: some View {
        let list: [BookRow] = bookUrgent(books, store.today, hold: hold)
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                DomyText("這趟要先訂的", .title3)
                    .padding(.horizontal, T.Space.s1)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: T.Space.s3) {
                    ForEach(list, id: \.id) { (r: BookRow) in
                        BookCard(
                            row: r, held: hold.contains(r.stop.id), today: store.today,
                            onMark: { mark(r) },
                            onOpen: { nav.push(.stop(id: r.stop.id)) }
                        )
                    }
                }
                DomyText(bookFooter(list), .footnote, tone: .secondary)
                    .padding(.horizontal, T.Space.s4)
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

    /* ---------- 提醒 ---------- */

    @ViewBuilder private var remindSection: some View {
        if let first = firstReminder {
            let when: String = remindWhen(first)
            VStack(alignment: .leading, spacing: T.Space.s2) {
                if store.s.remind {
                    remindOnRows(when)
                } else {
                    DomyButton("提醒我去訂", variant: .secondary, fullWidth: true) {
                        askRemind(when)
                    }
                    .accessibilityIdentifier("prep-remind")
                    DomyText("第一則是 \(when)。", .footnote, tone: .secondary)
                }
            }
        }
    }

    @ViewBuilder private func remindOnRows(_ when: String) -> some View {
        DomyText("會提醒你去訂，這趟的第一則是 \(when)。標訂好了的不提醒。", .footnote, tone: .secondary)
        DomyButton("不用提醒了", variant: .plain, fullWidth: true) {
            store.mutate { (d: inout AppState) -> Void in
                d.remind = false
            }
        }
        .accessibilityIdentifier("prep-remind-off")
    }

    /// 按了才問通知權限
    private func askRemind(_ when: String) {
        Task { @MainActor in
            let r: AskResult = await askReminders()
            if r == .granted {
                store.act { (d: inout AppState) -> String? in
                    d.remind = true
                    return "好，第一則是 \(when)。"
                }
            } else {
                store.say("通知沒有開。到 iPhone 的「設定」打開蘿蔔旅行的通知，再回來按一次。")
            }
        }
    }

    /* ---------- 出發前的事：要辦的、行李 ---------- */

    @ViewBuilder private var beforeSection: some View {
        if traveling && !openBefore {
            beforeFold
        } else {
            checklist("要辦的事", .todo)
            checklist("行李要帶的", .pack)
            if traveling {
                DomyButton("收起出發前的事", variant: .plain, fullWidth: true) {
                    withAnimation(Motion.change) {
                        openBefore = false
                    }
                }
                .accessibilityIdentifier("check-before-close")
            }
        }
    }

    /// 旅途中收成一行：要辦的 9 件、行李要帶的 4 件　展開。不寫做了幾件
    private var beforeFold: some View {
        let line: String = "要辦的 \(actionable(.todo).count) 件、行李要帶的 \(actionable(.pack).count) 件"
        return DomySection("出發前的事") {
            Button {
                withAnimation(Motion.change) {
                    openBefore = true
                }
            } label: {
                HStack(spacing: T.Space.s3) {
                    DomyText(line, .body).fillLeading()
                    DomyText("展開", .body, tone: .strong)
                }
                .padding(.vertical, T.Space.s3)
                .frame(minHeight: T.Size.row)
                .padding(.horizontal, T.Space.s4)
                .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle())
            .padding(.horizontal, -T.Space.s4)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(line)
            .accessibilityHint("展開出發前的事")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("check-before-fold")
        }
    }

    @ViewBuilder private func checklist(_ title: String, _ group: CheckGroup) -> some View {
        let rows: [CheckItem] = items(group)
        let todo: [CheckItem] = actionable(group)
        let done: Int = todo.filter { (r: CheckItem) -> Bool in isChecked(r.id) }.count
        // 出發之後不寫做了幾件，免得看起來像沒做完
        let head: String = traveling ? title : "\(title)　\(done)／\(todo.count)"
        DomySection(head) {
            ForEach(rows, id: \.id) { (r: CheckItem) in
                if infoOnly(r) {
                    infoItem(r)
                } else {
                    checkItem(r)
                }
            }
        }
    }

    /// 一條檢查表。過了公告期限、要再查一次的用警告色，看得出比別條急
    private func checkItem(_ r: CheckItem) -> some View {
        let start: String? = trip?.start
        let fact: Fact = prepFact(r, start)
        let late: Bool = datedLate(r.id, start)
        return CheckRow(
            checked: isChecked(r.id), title: fact.text, note: prepNote(prepFactShort(fact)), warn: late
        ) {
            toggle(r.id)
        }
        .accessibilityIdentifier("check-\(r.id)")
    }

    /// 只是說明、不用辦的一條：沒有圓圈
    private func infoItem(_ r: CheckItem) -> some View {
        let fact: Fact = prepFact(r, trip?.start)
        return TextRow(fact.text, note: prepNote(prepFactShort(fact)))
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
    let onMark: () -> Void
    let onOpen: () -> Void

    /// 圓圈那一格：寬 48、高 56（改版研究 5-7）
    private static let markHeight: CGFloat = T.Size.row + T.Space.s1
    /// 訂票那段往右縮到跟站名對齊：卡片左邊留白加圓圈那一格
    private static let indent: CGFloat = T.Space.s2 + T.Space.s12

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
            if open {
                detail
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.surface)
        .clipShape(shape)
    }

    /* ---------- 左邊：圓圈 ---------- */

    private var markButton: some View {
        Button(action: onMark) {
            VStack(spacing: T.Space.s1) {
                CheckCircle(checked: marked)
                DomyText("訂好了", .caption, tone: .secondary, lines: 1)
            }
            .frame(minWidth: T.Space.s12, minHeight: BookCard.markHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.leading, T.Space.s2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(row.stop.n)訂好了")
        .accessibilityValue(marked ? "已標訂好" : "還沒標訂好")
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
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    HStack(alignment: .center, spacing: T.Space.s2) {
                        DomyText(row.stop.n, .headline, tone: open ? .primary : .secondary)
                            .layoutPriority(1)
                        if let tag {
                            Tag(tag, tone: .accent)
                                .fixedSize()
                        }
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

    @ViewBuilder private var detail: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let link = row.url, let host = bookHost(link) {
                Hairline()
                linkRow(link, host)
            } else {
                if let phone = bookPhoneText(row) {
                    Hairline()
                    infoRow(phone, bookStatusWord(row.status))
                        .accessibilityIdentifier("book-phone-\(row.stop.id)")
                }
                if let text = prepNote(row.foreigner) {
                    Hairline()
                    infoRow("外國人訂不訂得到", text)
                }
            }
        }
        .padding(.leading, BookCard.indent)
        .padding(.trailing, T.Space.s4)
    }

    /// 打開訂票頁：會跳出 app，用外開記號，不用 ›
    private func linkRow(_ link: String, _ host: String) -> some View {
        let page: String = bookWords(row.stop.c).page
        return Button {
            openWeb(link)
        } label: {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText("打開\(page)", .body, tone: .strong)
                    DomyText(host, .footnote, tone: .secondary)
                    if let text = prepNote(row.foreigner) {
                        DomyText(text, .footnote, tone: .secondary)
                    }
                }
                .fillLeading()
                Image(systemName: "arrow.up.right")
                    .font(T.TypeScale.footnote.font.weight(.semibold))
                    .foregroundStyle(C.strong)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(linkSpoken(page, host))
        .accessibilityHint("會打開瀏覽器")
        .accessibilityAddTraits([.isButton, .isLink])
        .accessibilityIdentifier("book-open-\(row.stop.id)")
    }

    /// 開訂票頁那一列念的：先念站名，免得好幾列聽起來一樣
    private func linkSpoken(_ page: String, _ host: String) -> String {
        let head: String = "\(row.stop.n)，打開\(page)，\(host)"
        guard let text = prepNote(row.foreigner) else { return head }
        return head + "，外國人訂不訂得到：" + text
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
