// 請 AI 排整趟的幾塊畫面（.vibe/排整趟規格.md 第 2、7、8 節）。狀態和動作在 App/AppStore+WholePlan.swift。
//   WholeCover       蓋滿整頁的那一張：等同意、等待（已經等了幾秒、先不排）、沒排成（再試一次）
//   WholeStartCard   這趟還是空的時候，最上面那張「幫我排」；沒網路的那一句寫在按鈕下面
//   WholeNotesBlock  排好之後行程最上面：離住處很遠的那幾晚要不要加住的地方、地圖查到哪的那一行、「這趟要先知道的事」「排不進去的」「手機幫你調過的」
//                    「為什麼排這幾站」四列（只寫標題和幾條，點了才展開，2026-12-26 多米定），再一顆請 AI 重排
//   WholeRedoSheet   按「請 AI 重排」先開的半頁：這次想改什麼，可以不填
// 等待畫面不放假的進度步驟：只有轉圈和真的秒數。
import SwiftUI
import UIKit

/// 同意頁上講會送出什麼。跟 RadishCore 的 wholePlanPrompt 實際組的東西要對得上
private let WHOLE_CONSENT_WHAT: String =
    "要請 AI 排，會送出這趟的城市、日期、從哪裡出發、幾個人、跟誰去（有寫的話連小孩幾歲）、住的大概位置、自己開車還是包車、最後一天幾點的飛機或車和從哪裡走、哪幾段沒空或要留白、這趟的調整、你寫的想要的、「下次再來」裡這趟要先排的站名、現在排了和去過哪些站、你填的時間；旅途中還有現在幾點。也會送「平常的我」裡的習慣，包含過敏、不吃的、預算，還有身體狀況（坐輪椅、有人懷孕）。住的地方叫什麼、地址不會送。"

/// 等待頁那一句：走後端的才寫，離開再回來真的會接著問（Server.swift 的 waitServerPlan）
private let WHOLE_WAIT_LEAVE: String = "可以先去用別的 app，回來會接著等。"

/// 沒網路、沒排成時多的那一顆。只有手機裡有資料的城市、這趟還是空的才有（AppStore 的 wholeCanPhone）
private let WHOLE_BY_PHONE: String = "先用手機排一版"

/// 沒排成那一頁的大標。VoiceOver 也念這一句（AppStore+WholePlan.swift 的 wholeFinish）
func wholeFailTitle(_ why: WholeFailWhy) -> String {
    switch why {
    case .still: return "還在排，等一下再試"
    case .lost: return "連不上，沒收到結果"
    case .failed, .offline: return WHOLE_FAIL_TEXT
    }
}

/// still、lost 再試會用同一個代號接著問，後端不會多算次數（Server.swift 的 serverPlanKeep）
func wholeFailNote(_ why: WholeFailWhy) -> String {
    switch why {
    case .still, .lost: return "這趟沒有動。行程沒改的話，再試會接著剛剛那一次，不會多算次數。"
    case .failed, .offline: return "這趟沒有動。"
    }
}

/* ---------- 蓋滿整頁的那一張 ---------- */

/// 掛在外殼最上面，半頁開著的時候半頁裡也掛一份（RadishApp.swift）。沒有事的時候什麼都不畫
struct WholeCover: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        if store.wholeCovering {
            ZStack {
                C.canvas.ignoresSafeArea()
                // 一頁放得下就置中；字放到很大放不下的時候改成可以捲。
                // 同意頁的字最長，放不下時兩顆按鈕釘在下面，第一眼就看得到
                ViewThatFits(in: .vertical) {
                    page
                    scrolling
                }
                .padding(.horizontal, T.Size.screenMargin)
                .frame(maxWidth: .infinity)
            }
            .transition(.opacity)
            // 自己是一個容器：識別碼掛在這一層，裡面每一塊的識別碼照舊
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityIdentifier("whole-cover")
        }
    }

    @ViewBuilder
    private var scrolling: some View {
        if case .consent(let dest, _) = store.wholeStage {
            scroller { consentWords(dest) }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    VStack(spacing: 0) {
                        Hairline()
                        consentButtons(dest)
                            .padding(.vertical, T.Space.s3)
                    }
                    .background(C.canvas, ignoresSafeAreaEdges: .bottom)
                }
        } else {
            scroller { page }
        }
    }

    private func scroller<Inner: View>(@ViewBuilder _ inner: () -> Inner) -> some View {
        ScrollView {
            inner()
                .frame(maxWidth: .infinity)
                .padding(.vertical, T.Space.s5)
        }
        .safeAreaInset(edge: .top, spacing: 0) { statusCover }
    }

    /// 往下捲的時候，字不要跑到狀態列底下跟時間、電池疊在一起。跟 Kit/Scaffold.swift 的 statusCover 同一個做法：
    /// 自己不佔高度，只把底色往上鋪滿安全區，下緣接一段淡出（頁頂本來就空了 s5，淡出蓋不到字）
    private var statusCover: some View {
        Color.clear
            .frame(height: 0)
            .frame(maxWidth: .infinity)
            .background(C.canvas, ignoresSafeAreaEdges: .top)
            .fadeBelow()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var page: some View {
        switch store.wholeStage {
        case .idle:
            EmptyView()
        case .consent(let dest, _):
            consent(dest)
        case .waiting(let since, _, let onTrip):
            waiting(since, onTrip)
        case .failed(let why, note: _):
            failed(why)
        }
    }

    /// 等待：一句「正在排，通常不到一分鐘」（超過 60 秒換成「比平常久，還在排」），下面是真的等了幾秒，再一顆「先不排」
    private func waiting(_ since: Date, _ onTrip: Bool) -> some View {
        VStack(spacing: T.Space.s5) {
            ProgressView()
                .controlSize(.large)
                .tint(C.accent)
                .accessibilityHidden(true)
            VStack(spacing: T.Space.s2) {
                TimelineView(.periodic(from: since, by: 1)) { context in
                    DomyText(
                        wholeWaitTitle(Int(context.date.timeIntervalSince(since))), .title2, align: .center
                    )
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("whole-wait-title")
                }
                if onTrip {
                    DomyText(WHOLE_WAIT_ON_TRIP, .subheadline, tone: .secondary, align: .center)
                        .accessibilityIdentifier("whole-wait-on-trip")
                }
                TimelineView(.periodic(from: since, by: 1)) { context in
                    DomyText(
                        wholeWaitedText(Int(context.date.timeIntervalSince(since))), .subheadline, tone: .secondary,
                        align: .center, numeric: true
                    )
                    .accessibilityIdentifier("whole-wait-seconds")
                }
                if store.passOn {
                    DomyText(WHOLE_WAIT_LEAVE, .subheadline, tone: .secondary, align: .center)
                        .accessibilityIdentifier("whole-wait-leave")
                }
            }
            DomyButton(WHOLE_WAIT_STOP, variant: .secondary) {
                store.wholeStop()
            }
            .accessibilityIdentifier("whole-wait-stop")
        }
    }

    /// 第一次要送到這個地方：講清楚送什麼、送去哪，按了才送
    private func consent(_ dest: AIDest) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            consentWords(dest)
            consentButtons(dest)
        }
    }

    private func consentWords(_ dest: AIDest) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s5) {
            DomyText("排之前，先跟你說會送出什麼", .title2)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("whole-consent-title")
            Card {
                DomyText(WHOLE_CONSENT_WHAT, .body)
                DomyText(aiWhereText(dest), .subheadline, tone: .secondary)
            }
        }
    }

    private func consentButtons(_ dest: AIDest) -> some View {
        VStack(spacing: T.Space.s2) {
            DomyButton("同意並送出", fullWidth: true) {
                store.wholeAgree(dest)
            }
            .accessibilityIdentifier("whole-consent-yes")
            DomyButton("先不要", variant: .plain, fullWidth: true) {
                store.wholeStop()
            }
            .accessibilityIdentifier("whole-consent-no")
        }
    }

    /// 沒排成：行程沒動，不自動重試
    private func failed(_ why: WholeFailWhy) -> some View {
        VStack(spacing: T.Space.s5) {
            VStack(spacing: T.Space.s2) {
                DomyText(wholeFailTitle(why), .title2, align: .center)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("whole-fail-title")
                DomyText(wholeFailNote(why), .subheadline, tone: .secondary, align: .center)
            }
            VStack(spacing: T.Space.s2) {
                DomyButton("再試一次", fullWidth: true) {
                    store.wholeRetry()
                }
                .accessibilityIdentifier("whole-fail-retry")
                if store.wholeCanPhone {
                    DomyButton(WHOLE_BY_PHONE, variant: .secondary, fullWidth: true) {
                        store.wholeByPhone()
                    }
                    .accessibilityIdentifier("whole-fail-phone")
                }
                DomyButton(WHOLE_WAIT_STOP, variant: .plain, fullWidth: true) {
                    store.wholeStop()
                }
                .accessibilityIdentifier("whole-fail-stop")
            }
        }
    }
}

/* ---------- 這趟還是空的：幫我排 ---------- */

/// 這趟還沒有站、叫得到 AI 的時候放在行程最上面。沒網路時按了不送，按鈕下面寫那一句；下面自己加站照樣能用
struct WholeStartCard: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        Card(tone: .tint) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText("這趟還是空的", .headline)
                DomyText("按一下，請 AI 把每一天排好。排好之後都可以改。", .subheadline, tone: .secondary)
            }
            DomyButton("幫我排", fullWidth: true) {
                store.wholeStart()
            }
            .accessibilityIdentifier("whole-go")
            if store.wholeOffline {
                DomyText(WHOLE_OFFLINE_TEXT, .footnote, tone: .destructive)
                    .accessibilityIdentifier("whole-offline")
                if store.wholeCanPhone {
                    DomyButton(WHOLE_BY_PHONE, variant: .secondary, fullWidth: true) {
                        store.wholeByPhone()
                    }
                    .accessibilityIdentifier("whole-phone")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("whole-start-card")
        // 沒網路那一句是按了才冒出來的字，用聽的也要知道
        .onChange(of: store.wholeOffline) { (_: Bool, now: Bool) in
            if now {
                UIAccessibility.post(notification: .announcement, argument: WHOLE_OFFLINE_TEXT)
            }
        }
    }
}

/* ---------- 排好之後行程最上面那幾塊 ---------- */

/// 可以展開的一列：標題、幾條和箭頭，平常收著。放在 DomySection 裡。
/// open 裝的是現在打開著的那幾列的 key
private struct WholeFold<Content: View>: View {
    let title: String
    let count: Int
    let key: String
    @Binding var open: Set<String>
    @ViewBuilder var content: Content

    init(
        _ title: String, count: Int, key: String, open: Binding<Set<String>>, @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.count = count
        self.key = key
        self._open = open
        self.content = content()
    }

    private var isOpen: Bool {
        return open.contains(key)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                // 展開收合會推動下面整片行程：用不彈的那一個，也不震（Kit/Motion.swift 那張表）
                withAnimation(Motion.expand) {
                    // 有就拿掉、沒有就放進去
                    open.formSymmetricDifference([key])
                }
            } label: {
                HStack(spacing: T.Space.s3) {
                    DomyText(title, .headline)
                        .fillLeading()
                    DomyText("\(count) 條", .footnote, tone: .secondary)
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                        .font(T.TypeScale.footnote.font)
                        .foregroundStyle(C.textSecondary)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, T.Space.s2)
                .frame(minHeight: T.Size.touch)
                .padding(.horizontal, T.Space.s4)
                .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle())
            .padding(.horizontal, -T.Space.s4)
            // 名字和狀態直接掛在按鈕上：另外包一層的話，讀屏點兩下靠的是替它點中間，不是按鈕自己的動作
            .accessibilityLabel("\(title)，\(count) 條")
            .accessibilityValue(isOpen ? "打開著" : "收起來了")
            .accessibilityIdentifier("\(key)-head")
            if isOpen {
                VStack(alignment: .leading, spacing: T.Space.s2) {
                    content
                }
                .padding(.bottom, T.Space.s4)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("\(key)-body")
            }
        }
    }
}

/// 按「請 AI 重排」先開的半頁：這次想改什麼，可以不填直接送。
/// 沒網路的時候按了不送，按鈕下面寫那一句，打的字還在
private struct WholeRedoSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    @Binding var note: String
    let onSend: () -> Void
    let onClose: () -> Void

    /// 上限跟聊天說「重排，…」附的那一句同一個（WHOLE_NOTE_MAX）
    private var limited: Binding<String> {
        return Binding<String>(
            get: { note },
            set: { (text: String) in note = String(text.prefix(WHOLE_NOTE_MAX)) }
        )
    }

    private var helper: String? {
        return note.count >= WHOLE_NOTE_MAX ? "最多 \(WHOLE_NOTE_MAX) 個字，後面打的不會留。" : nil
    }

    /// 哪些站不會動。2026-12-30 起每個城市自己加的站都留在原位（tripHeldAI），所以都用同一句
    private var keeps: String {
        return WHOLE_REDO_KEEPS
    }

    /// 走後端、手機知道還剩幾次才寫。自己填金鑰、連電腦的不算次數；還有不算次數的那一次也不寫
    private var times: String? {
        guard (store.wholePlanLeft ?? 0) <= 0, let left = store.wholeRedoLeft, left > 0 else { return nil }
        return "這趟還可以請 AI 重排 \(left) 次，AI 有回答就算一次。"
    }

    var body: some View {
        SheetScaffold("請 AI 重排", onClose: onClose) {
            DomyTextField(
                "這次想改什麼（可以不填）", text: limited, placeholder: "例如：不要那麼趕", helper: helper,
                multiline: true, showDone: true
            )
            .accessibilityIdentifier("whole-redo-note")
            VStack(alignment: .leading, spacing: T.Space.s1) {
                sentenceText(keeps, .footnote, tone: .secondary)
                if let times {
                    DomyText(times, .footnote, tone: .secondary)
                        .accessibilityIdentifier("whole-redo-times")
                }
            }
            DomyButton("請 AI 重排", fullWidth: true, action: onSend)
                .accessibilityIdentifier("whole-redo-send")
            if store.wholeOffline {
                DomyText(WHOLE_OFFLINE_TEXT, .footnote, tone: .destructive)
                    .accessibilityIdentifier("whole-redo-offline")
            }
        }
        .sheetHeights(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        // 沒網路那一句是按了才冒出來的字，用聽的也要知道
        .onChange(of: store.wholeOffline) { (_: Bool, now: Bool) in
            if now {
                UIAccessibility.post(notification: .announcement, argument: WHOLE_OFFLINE_TEXT)
            }
        }
    }
}

/// 排得離住的地方很遠的那幾晚：一列問要不要加那幾晚住的地方，點了查住宿；下面兩顆是還沒決定、不用加。
/// 加了、說過不用，就不再問
private struct FarStayBlock: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let trip: Trip
    let far: FarNights
    let onSkip: () -> Void

    @State private var picking: Bool = false

    init(trip: Trip, far: FarNights, onSkip: @escaping () -> Void) {
        self.trip = trip
        self.far = far
        self.onSkip = onSkip
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomySection {
                StopMenuRow(
                    title: "\(farNightWord(far))離住的地方約 \(far.km) 公里（估）",
                    note: "排到「\(far.near)」那邊了。要加\(nights)住的地方嗎？", side: "加"
                ) {
                    picking = true
                }
                .accessibilityIdentifier("far-stay")
            }
            ChipRow {
                DomyButton("還沒決定住哪", variant: .plain, size: .compact, label: "\(farNightWord(far))還沒決定住哪") {
                    add(nil, nil)
                }
                .accessibilityIdentifier("far-stay-open")
                DomyButton("不用，會回來住", variant: .plain, size: .compact) {
                    onSkip()
                }
                .accessibilityIdentifier("far-stay-skip")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(isPresented: $picking) {
            StayPickSheet(
                name: "", baseName: "", city: trip.cityNow, extra: true,
                onPick: { (name: String, spot: StaySpot?) in
                    picking = false
                    add(name, spot)
                },
                onClose: { picking = false }
            )
            .environment(store)
            .environment(sheets)
            .environment(nav)
            .tint(C.accent)
        }
    }

    private var nights: String {
        return far.from == far.to ? "這一晚" : "這幾晚"
    }

    /// 能復原。查的時候換了一趟就不加。名字和位置都沒有就是還沒決定
    private func add(_ name: String?, _ spot: StaySpot?) {
        guard store.s.trip?.id == trip.id else { return }
        let which: FarNights = far
        let short: String? = name.map { (n: String) -> String in String(n.prefix(STAY_NAME_MAX)) }
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var next = d.trip else { return nil }
            addFarStay(&next, which, name: short, spot: spot)
            d.trip = next
            guard let called = short else { return "\(farNightWord(which))先記成還沒決定住哪。" }
            return "\(farNightWord(which))住「\(called)」。"
        }
    }
}

/// 行程最上面：排得離住處很遠的那幾晚先問一句；再來地圖查到哪的一行；一張卡三列「這趟要先知道的事」「排不進去的」「手機幫你調過的」，
/// 平常只寫標題和幾條，點了才展開，第一屏才看得到第 1 天的第一站；再一顆請 AI 重排。
/// 不是 AI 排的這趟（手機排的、自己加站的）只有請 AI 重排那一顆；叫不到 AI 又沒有在查地圖的，什麼都不畫
struct WholeNotesBlock: View {
    @Environment(AppStore.self) private var store
    let trip: Trip
    /// 打開著的那幾列
    @State private var open: Set<String> = []
    /// 「這次想改什麼」那張半頁
    @State private var asking: Bool = false
    @State private var note: String = ""
    /// 在半頁裡按了送：等半頁收完才送，等待、同意、付費頁才不會跟它搶著升
    @State private var sending: Bool = false
    /// 說過「不用，會回來住」的那幾晚（farKey），一行一筆
    @AppStorage("farStaySkipped") private var farSkipped: String = ""

    init(trip: Trip) {
        self.trip = trip
    }

    var body: some View {
        let notes: WholeNotes? = trip.planNotes
        let warn: [String] = warnLines(notes)
        let left: [String] = notes.map { (n: WholeNotes) -> [String] in wholeLeftLines(n) } ?? []
        let fixed: [String] = (notes?.fixed ?? []).filter { (x: String) -> Bool in !x.isEmpty }
        let why: [String] = whyLines(notes)
        let vet: String? = vetRunLine(store.vetRun)
        let far: FarNights? = farAsked
        let noted: Bool = notes != nil || vet != nil || store.wholeCanRedo
        if far != nil || noted {
            VStack(alignment: .leading, spacing: T.Space.s5) {
                if let far {
                    FarStayBlock(trip: trip, far: far) { skipFar(far) }
                }
                if noted {
                    notesBlock(notes, vet, warn, left, fixed, why)
                }
            }
        }
    }

    /* ---------- 排得離住處很遠的那幾晚 ---------- */

    /// 旅途中從今天晚上看起，之前的晚上已經過了
    private var today: Int {
        if case .trip(let day)? = store.phase { return day }
        return 1
    }

    /// 要問的那幾晚。說過「不用」的跳過，往後找下一段
    private var farAsked: FarNights? {
        let done: [String] = farSkipped.components(separatedBy: "\n")
        var from: Int = today
        while let x = farNights(trip, store.s.settings, today: from) {
            if !done.contains(farKey(x)) { return x }
            from = x.to + 1
        }
        return nil
    }

    private func farKey(_ x: FarNights) -> String {
        return "\(trip.id ?? "")-\(x.to)"
    }

    /// 只記最近幾筆：舊的那幾趟早就回來了
    private func skipFar(_ x: FarNights) {
        let old: [String] = farSkipped.components(separatedBy: "\n").filter { (k: String) -> Bool in !k.isEmpty }
        farSkipped = (old + [farKey(x)]).suffix(20).joined(separator: "\n")
    }

    private func notesBlock(
        _ notes: WholeNotes?, _ vet: String?, _ warn: [String], _ left: [String], _ fixed: [String], _ why: [String]
    ) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s3) {
            if let vet {
                DomyText(vet, .footnote, tone: .secondary)
                    .accessibilityIdentifier("whole-vet-line")
            }
            // AI 講為什麼這樣排的那一句固定露在外面（2026-12-30）：不點開也知道哪幾天不能亂對調。其他提醒照舊收著
            if let said = saidLine(notes) {
                DomyText(sentenceGlued(said), .subheadline)
                    .accessibilityLabel(said)
                    .accessibilityIdentifier("whole-said")
            }
            if !warn.isEmpty || !left.isEmpty || !fixed.isEmpty || !why.isEmpty {
                folds(warn, left, fixed, why)
            }
            if store.wholeCanRedo {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyButton("請 AI 重排", variant: .secondary, size: .compact) {
                        askRedo()
                    }
                    .accessibilityIdentifier("whole-redo")
                    // 按之前就看得到：會被擋的寫要通行證，有次數的寫還剩幾次（2026-12-30）
                    if let line = redoLine {
                        DomyText(line, .footnote, tone: .secondary)
                            .accessibilityIdentifier("whole-redo-line")
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("whole-notes")
        // 重排、復原換了一版：新的這一版也從收起來開始
        .onChange(of: notes) { (_: WholeNotes?, _: WholeNotes?) in
            open = []
        }
        .sheet(isPresented: $asking, onDismiss: afterAsk) {
            WholeRedoSheet(note: $note, onSend: { send() }, onClose: { asking = false })
                .environment(store)
                .tint(C.accent)
        }
    }

    /// 「這趟要先知道的事」那一列：AI 的提醒。AI 回的那段話（為什麼這樣排）2026-12-30 起固定露在外面（saidLine），這裡不重複
    private func warnLines(_ notes: WholeNotes?) -> [String] {
        guard let notes else { return [] }
        return notes.warn
    }

    /// 「AI 說：…」那一句，露在外面。AI 沒寫是 nil
    private func saidLine(_ notes: WholeNotes?) -> String? {
        guard let notes else { return nil }
        let reply: String = oneLine(notes.reply)
        return reply.isEmpty ? nil : "AI 說：\(reply)"
    }

    /// 「請 AI 重排」下面那一行小字。按了會直接開付費頁的先講要通行證；手機知道還剩幾次的寫幾次。
    /// 自己填金鑰、連電腦的不算次數，還有不算次數的那一次也不寫（跟重排半頁的 times 同一個條件）
    private var redoLine: String? {
        if store.wholeRedoBlocked { return "重排要有這趟的通行證" }
        guard (store.wholePlanLeft ?? 0) <= 0, let left = store.wholeRedoLeft, left > 0 else { return nil }
        return "這趟還能重排 \(left) 次"
    }

    /// 「為什麼排這幾站」那一列：一站一行 AI 說的原因。看得出是照他的需求排的
    private func whyLines(_ notes: WholeNotes?) -> [String] {
        return notes == nil ? [] : wholeWhyLines(trip)
    }

    private func folds(_ warn: [String], _ left: [String], _ fixed: [String], _ why: [String]) -> some View {
        return DomySection {
            if !warn.isEmpty {
                WholeFold("這趟要先知道的事", count: warn.count, key: "whole-warn", open: $open) {
                    lines(warn)
                    sentenceText("這些是 AI 寫的，沒有核對過，出發前自己再查一次。", .footnote, tone: .secondary)
                }
            }
            if !left.isEmpty {
                WholeFold("排不進去的", count: left.count, key: "whole-left", open: $open) {
                    lines(left)
                }
            }
            if !fixed.isEmpty {
                WholeFold("手機幫你調過的", count: fixed.count, key: "whole-fixed", open: $open) {
                    lines(fixed)
                }
            }
            if !why.isEmpty {
                WholeFold("為什麼排這幾站", count: why.count, key: "whole-why", open: $open) {
                    lines(why)
                    DomyText("原因是 AI 自己寫的。它看的是你的旅行牌、平常的我，和這趟寫的。", .footnote, tone: .secondary)
                }
            }
        }
    }

    /// 一條一行
    private func lines(_ items: [String]) -> some View {
        ForEach(items.indices, id: \.self) { (i: Int) in
            DomyText(items[i], .subheadline)
        }
    }

    /// 已經知道沒有次數了就直接開付費頁，不讓人打完字才被擋
    private func askRedo() {
        if store.wholeRedoBlocked {
            store.openPass()
            return
        }
        // 別的地方按重排留下來的沒網路那一句，不帶進這張半頁
        if store.wholeOffline { store.wholeStop() }
        asking = true
    }

    private func send() {
        if !NetWatch.shared.online {
            // 沒送：半頁留著，按鈕下面寫那一句
            store.wholeStart(note: note)
            return
        }
        sending = true
        asking = false
    }

    private func afterAsk() {
        // 沒網路那一句只在半頁裡講，收掉就清掉
        if store.wholeOffline { store.wholeStop() }
        guard sending else { return }
        sending = false
        store.wholeStart(note: note)
        if store.wholeOffline {
            // 半頁收起來的那一下斷線了：提示條講，打的字留到下次打開
            store.wholeStop()
            store.say(WHOLE_OFFLINE_TEXT)
        } else {
            note = ""
        }
    }
}
