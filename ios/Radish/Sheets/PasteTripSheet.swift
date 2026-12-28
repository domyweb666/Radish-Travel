// 貼上別處排好的行程（這趟的設定 → 貼上別處排好的行程，SheetReq.pasteTrip(day:)）。day 是這趟分頁那時候看的那一天。
// 第一步一個大輸入框。第二步照天列出每一站會排到哪，看不懂的每一行由使用者選「這是一站」或「不用」，都選完才能排進去。
// 拆字、排哪一格都在 RadishCore/PasteTrip.swift，只在手機上看字，不連網。
// 第二步的清單是拿一份複本真的排一次（pasteRun）的結果，按下去再對這趟排一次，所以看到的就是會排成的樣子。
import SwiftUI

struct PasteTripSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let day: Int

    @State private var text: String = ""
    @State private var error: String?
    /// 拆好的。nil 是還在第一步
    @State private var read: PasteRead?
    /// 使用者選的：PasteRead.lines 的位置 → 要不要。看不懂的沒選就是還沒決定，讀懂的沒選就是要
    @State private var picks: [Int: Bool] = [:]
    @FocusState private var focused: Bool

    init(day: Int) {
        self.day = day
    }

    var body: some View {
        SheetScaffold("貼上別處排好的行程", onClose: { sheets.close() }) {
            if let trip = store.s.trip {
                if let read {
                    check(trip, read)
                } else {
                    input
                }
            } else {
                DomyText("現在沒有這趟，還不能加。", .body, tone: .secondary)
            }
        }
        // 半頁開著的時候復原、換了一趟：第幾天對不上了，回第一步重看，貼的字留著
        .onChange(of: tripMark) { (_: String, _: String) in
            if read == nil { return }
            read = nil
            picks = [:]
            error = "這趟剛剛改過了，再按一次「看看分得對不對」。"
        }
        .task {
            prefill()
        }
    }

    /// 哪一趟、哪天出發、幾天。這三樣變了，拆好的天數就不算數
    private var tripMark: String {
        guard let trip = store.s.trip else { return "" }
        return "\(trip.id ?? "")|\(trip.start)|\(trip.days)"
    }

    /// 旅途中的現在；出發前、回來後是 nil
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    /* ---------- 第一步：貼字 ---------- */

    private var blank: Bool {
        return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @ViewBuilder
    private var input: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            HStack(alignment: .center, spacing: T.Space.s2) {
                DomyText("行程的文字", .subheadline, weight: .semibold)
                    .fillLeading()
                // 照開一趟「想怎麼玩」那一格的做法：按鈕比字高，上下縮回去，不把標籤那排撐高
                if focused {
                    DomyButton("收鍵盤", variant: .plain, size: .compact) {
                        focused = false
                    }
                    .padding(.vertical, -T.Space.s3)
                    .padding(.trailing, -T.Space.s4)
                    .accessibilityIdentifier("paste-done")
                }
            }
            field
            if let error {
                DomyText(error, .footnote, tone: .destructive)
                    .accessibilityIdentifier("paste-error")
            }
            sentenceText("只在這支手機上看，不會傳出去。", .footnote, tone: .secondary)
        }
        .onChange(of: text) { (_: String, _: String) in
            error = nil
        }
        DomyButton("看看分得對不對", disabled: blank, fullWidth: true) {
            look()
        }
        .accessibilityIdentifier("paste-look")
    }

    private var field: some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
        let hint: Text = Text("把 LINE、備忘錄、試算表或 ChatGPT 給你的行程貼進來").foregroundStyle(C.textSecondary)
        return TextField("", text: $text, prompt: hint, axis: .vertical)
            .lineLimit(8...12)  // domy-ignore: 貼一整段字的大框，多的在框裡捲
            .font(T.TypeScale.body.font)
            .foregroundStyle(C.textPrimary)
            .tint(C.accent)
            .focused($focused)
            .padding(.horizontal, T.Space.s4)
            .padding(.vertical, T.Space.s3)
            .background {
                shape.fill(C.surface)
                    .onTapGesture { focused = true }
                    .accessibilityHidden(true)
            }
            .overlay(
                shape.strokeBorder(
                    focused ? C.accent : C.controlBorder,
                    lineWidth: focused ? T.Size.hairline * 1.5 : T.Size.hairline)
            )
            .accessibilityLabel("行程的文字")
            .accessibilityHint("把 LINE、備忘錄、試算表或 ChatGPT 給你的行程貼進來")
            .accessibilityIdentifier("paste-text")
    }

    private func prefill() {
        #if DEBUG
            // UI 測試：當成剛貼上這段字（UITestScenes+Link.swift 的 -uitest-paste）
            if text.isEmpty, let given = UITestScenes.pasted { text = given }
        #endif
    }

    /// 這趟在哪個城市。沒有這趟就是不知道在哪
    private var city: CityInfo {
        return store.s.trip?.cityNow ?? NO_CITY
    }

    private func look() {
        guard let trip = store.s.trip else { return }
        focused = false
        if pasteTooLong(text) {
            error = PASTE_LONG_TEXT
            return
        }
        let got: PasteRead = readPaste(
            text, start: trip.start, days: trip.days, from: max(1, min(day, trip.days)), city: trip.cityNow)
        if got.lines.isEmpty {
            error = "這段裡沒有看到字，再貼一次。"
            return
        }
        error = nil
        picks = [:]
        read = got
        // 整頁換掉了，焦點不會跟著走：用聽的講一聲換到哪、還有幾行要他選
        let open: Int = pasteOpen(got.lines, [:]).count
        let tail: String = open > 0 ? "有 \(open) 行看不懂，要你選是不是一站。" : "看過沒問題再排進去。"
        sayAloud("分好了，下面照天列出來。" + tail)
    }

    /* ---------- 第二步：看分得對不對 ---------- */

    /// 拿複本排一次，看每一站會到哪
    private func tryOut(_ read: PasteRead) -> [PasteDone] {
        var copy: AppState = store.s
        return pasteRun(&copy, pasteChosen(read.lines, picks, city: city), now)
    }

    @ViewBuilder
    private func check(_ trip: Trip, _ read: PasteRead) -> some View {
        let done: [PasteDone] = tryOut(read)
        let open: Int = pasteOpen(read.lines, picks).count
        ForEach(notes(trip, read), id: \.self) { (line: String) in
            DomyText(line, .subheadline, tone: .strong)
        }
        ForEach(dayList(trip, done), id: \.self) { (d: Int) in
            DomySection("第 \(d) 天 \(tripDayLabel(trip, d))") {
                ForEach(inDay(done, d), id: \.line) { (x: PasteDone) in
                    stopRow(x)
                }
            }
        }
        let later: [PasteDone] = pooled(done)
        if !later.isEmpty {
            DomySection("順路有空再去", footer: laterNote(later)) {
                ForEach(later, id: \.line) { (x: PasteDone) in
                    stopRow(x)
                }
            }
        }
        unsureSection(read)
        offSection(read)
        VStack(alignment: .leading, spacing: T.Space.s3) {
            sentenceText("會加進這趟，原本排的不動。站名、時刻、備註都會記下來，點進那一站可以改。", .footnote, tone: .secondary)
            DomyButton(goTitle(open, done), disabled: open > 0 || !pasteAdds(done), fullWidth: true) {
                put()
            }
            .accessibilityIdentifier("paste-go")
            DomyButton("回去改文字", variant: .secondary, fullWidth: true) {
                self.read = nil
                picks = [:]
            }
            .accessibilityIdentifier("paste-back")
        }
    }

    private func notes(_ trip: Trip, _ read: PasteRead) -> [String] {
        var out: [String] = read.notes
        if let line = pasteOverLine(read.lines, trip.days) { out.append(line) }
        return out
    }

    /// 這一站列在哪一天底下。放進順路清單的不在這裡
    private func inDay(_ done: [PasteDone], _ d: Int) -> [PasteDone] {
        return done.filter { (x: PasteDone) -> Bool in
            return x.spot != PasteSpot.pool && x.stop.day == d
        }
    }

    private func dayList(_ trip: Trip, _ done: [PasteDone]) -> [Int] {
        return (1...max(1, trip.days)).filter { (d: Int) -> Bool in !inDay(done, d).isEmpty }
    }

    /// 順路清單那一組：放進去的，加上天數超過、但本來就有的
    private func pooled(_ done: [PasteDone]) -> [PasteDone] {
        let days: Int = store.s.trip?.days ?? 1
        return done.filter { (x: PasteDone) -> Bool in
            return x.spot == PasteSpot.pool || x.stop.day < 1 || x.stop.day > days
        }
    }

    private func laterNote(_ list: [PasteDone]) -> String? {
        let lost: Bool = list.contains { (x: PasteDone) -> Bool in
            return x.spot == PasteSpot.pool && (x.stop.link != nil || x.stop.memo != nil)
        }
        return lost ? "這份清單只記名字，連結和備註不會留。" : nil
    }

    private func goTitle(_ open: Int, _ done: [PasteDone]) -> String {
        if open > 0 { return "還有 \(open) 行沒決定" }
        if done.isEmpty && picks.isEmpty { return "這段字裡沒讀到站" }
        return pasteAdds(done) ? "排進這趟" : "沒有新的站可以排"
    }

    /// 上面一行：哪個時段、有沒有資料；或已經有了
    private func meta(_ x: PasteDone) -> String {
        if case .dup(let place) = x.spot { return "已經在\(place)，不重複加" }
        var from: String = "只記名字，之後可以查它在哪"
        if x.stop.place != nil { from = "有資料" }
        if x.stop.place == nil && x.stop.lat != nil { from = "位置是連結給的" }
        if case .slot(_, let part) = x.spot {
            // 改排到別的時段的，寫的時刻不算數了（PasteTrip.swift 的 pasteAdd）
            let same: Bool = x.stop.part == nil || x.stop.part == part
            let clock: String = same ? (x.stop.clock.map { (c: String) -> String in " " + c } ?? "") : ""
            return "\(PART[need: part])\(clock)・\(from)"
        }
        return "只記名字，不排時間"
    }

    /// 會排進去的一站。讀錯了可以按「不要」，移到最下面那一組，還可以加回來
    private func stopRow(_ x: PasteDone) -> some View {
        // 順路清單只記一行字，時刻接在名字後面；排進某一天的寫在上面那一行
        let title: String = x.spot == PasteSpot.pool ? pasteTitle(x.stop) : x.stop.name
        let said: String? = pasteSaid(x.stop)
        let booked: String? = pasteBookLine(x)
        return HStack(spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(meta(x), .footnote, tone: .secondary)
                DomyText(nameGlued(title), .body)
                    .accessibilityLabel(title)
                if let memo = x.stop.memo {
                    DomyText("備註：\(memo)", .footnote, tone: .secondary, lines: 3)
                }
                if let said {
                    DomyText("原本寫：\(said)", .footnote, tone: .secondary, lines: 3)
                }
                if let booked {
                    DomyText(booked, .footnote, tone: .secondary)
                }
                if let note = x.note {
                    DomyText(note, .footnote, tone: .destructive)
                }
            }
            .fillLeading()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("paste-stop-\(x.line)")
            if !unsure(x.line) {
                DomyButton("不要", variant: .plain, size: .compact, label: "不要加\(title)") {
                    picks[x.line] = false
                }
                // 抵掉膠囊自己的內距，字才跟卡片裡別列的右緣切齊；點擊範圍不變
                .padding(.trailing, -T.Space.s4)
                .accessibilityIdentifier("paste-drop-\(x.line)")
            }
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
    }

    private func unsure(_ line: Int) -> Bool {
        guard let read, read.lines.indices.contains(line) else { return false }
        if case .unsure = read.lines[line] { return true }
        return false
    }

    /* ---------- 看不懂的、拿掉的 ---------- */

    @ViewBuilder
    private func unsureSection(_ read: PasteRead) -> some View {
        let list: [Int] = read.lines.indices.filter { (i: Int) -> Bool in unsure(i) }
        if !list.isEmpty {
            DomySection("這幾行看不懂") {
                ForEach(list, id: \.self) { (i: Int) in
                    unsureRow(i, read.lines[i])
                }
            }
            // ChatGPT 給的常有一長串交通、餐費，不用一行一行按
            let open: [Int] = pasteOpen(read.lines, picks)
            if open.count > 1 {
                VStack(alignment: .leading, spacing: T.Space.s2) {
                    DomyText("還有 \(open.count) 行沒選。按下面那顆，這 \(open.count) 行都不會進這趟。", .footnote, tone: .secondary)
                    DomyButton("剩下的 \(open.count) 行都不用", variant: .secondary, size: .compact) {
                        for i in pasteOpen(read.lines, picks) { picks[i] = false }
                    }
                    .accessibilityIdentifier("paste-skip-all")
                }
            }
        }
    }

    private func unsureRow(_ i: Int, _ line: PasteLine) -> some View {
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(pasteShow(pasteText(line)), .body)
                .fillLeading()
            ChipRow {
                Chip("這是一站", selected: picks[i] == true, onSurface: true) {
                    Haptic.select()
                    picks[i] = true
                }
                .accessibilityIdentifier("paste-keep-\(i)")
                Chip("不用", selected: picks[i] == false, onSurface: true) {
                    Haptic.select()
                    picks[i] = false
                }
                .accessibilityIdentifier("paste-skip-\(i)")
            }
        }
        .padding(.vertical, T.Space.s3)
    }

    /// 讀懂了、但使用者按「不要」的
    @ViewBuilder
    private func offSection(_ read: PasteRead) -> some View {
        let list: [Int] = read.lines.indices.filter { (i: Int) -> Bool in picks[i] == false && !unsure(i) }
        if !list.isEmpty {
            DomySection("不要的") {
                ForEach(list, id: \.self) { (i: Int) in
                    offRow(i, read.lines[i])
                }
            }
        }
    }

    private func offRow(_ i: Int, _ line: PasteLine) -> some View {
        var name: String = pasteShow(pasteText(line))
        if case .stop(let s) = line { name = pasteTitle(s) }
        return HStack(spacing: T.Space.s3) {
            DomyText(name, .body, tone: .secondary)
                .fillLeading()
            DomyButton("加回來", variant: .plain, size: .compact, label: "把\(name)加回來") {
                picks[i] = nil
            }
            // 抵掉膠囊自己的內距，字才跟卡片裡別列的右緣切齊；點擊範圍不變
            .padding(.trailing, -T.Space.s4)
            .accessibilityIdentifier("paste-again-\(i)")
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
    }

    /* ---------- 排進去 ---------- */

    private func put() {
        guard let read, pasteOpen(read.lines, picks).isEmpty else { return }
        let chosen: [PastePick] = pasteChosen(read.lines, picks, city: city)
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return applyPaste(&d, chosen, at)
        }
        sheets.close()
        // 是從這趟的設定那一頁打開的：排進去之後回這趟最上層，才看得到排成什麼樣，標題旁邊也有「復原」
        nav.show(.trip)
    }
}
