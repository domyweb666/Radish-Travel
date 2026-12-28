// 一站頁（StopScreen.swift）裡使用者自己的東西：照片（去沒去過都能加，QC-0013 #96、#100）、
// 在這裡花的（好幾筆、韓元或台幣，QC-0013 #106）。mobile/ 沒有對應的 TS。
// 照片沿用 Stop.photos 和 IO/Photos.swift 的 PhotoStore；花的記在整趟的 trip.spend（多記這一站的代號），
// 花費頁的合計一起算。加、刪都留一步可以復原。
import SwiftUI

// MARK: - 改這一站

/// 改這一站自己的東西。畫面畫出來之後可能換了一趟、這一站被拿掉，每次都照現在的行程找
@MainActor
struct StopPatch {
    let store: AppStore
    let id: String
    /// 這一塊畫的是哪一趟
    let tripId: String?

    /// 這一塊畫出來之後換了一趟（例：按了提示條的復原）
    var moved: Bool {
        return store.s.trip?.id != tripId
    }

    /// 這一站現在的樣子。被拿掉、換掉了就是 nil
    var now: Stop? {
        guard let trip = store.s.trip else { return nil }
        return findItem(trip, id)?.it
    }

    /// 改這一站，留一步可以復原
    func change(_ msg: String, _ edit: (inout Stop) -> Void) {
        let stopId: String = id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            guard let x = findItem(trip, stopId) else { return nil }
            edit(&trip.slots[x.si].items[x.ii])
            d.trip = trip
            return msg
        }
    }
}

// MARK: - 我的時間和備註

/// 自己寫的幾點到和備註（Stop.clock、Stop.memo），一列，點了開半頁改。去沒去過都能寫。
/// 自己加的、貼進來的站，同一張半頁也能改站名；站名黏著時間的（「一蘭 17:00」）下面多一列「把時間拆出來」。
/// 去過之後那一句（Stop.say）是另一格，跟這個分開
struct StopMineRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let id: String
    let it: Stop
    /// 這一塊畫的是哪一趟
    let tripId: String?

    @State private var open: Bool = false

    private var note: String? {
        let bits: [String] = [it.clock ?? "", it.memo ?? ""].filter { (x: String) -> Bool in !x.isEmpty }
        return bits.isEmpty ? nil : bits.joined(separator: "\n")
    }

    var body: some View {
        DomySection {
            StopMenuRow(title: mineTitle(it), note: note, side: note == nil && it.mine != true ? "寫" : "改") {
                open = true
            }
            .accessibilityIdentifier("stop-mine")
            if let cut = splitNameClock(it) {
                StopMenuRow(title: "把時間拆出來", note: "站名改成「\(cut.name)」，我的時間寫 \(cut.clock)", side: "拆") {
                    split()
                }
                .accessibilityIdentifier("stop-split-clock")
            }
        }
        .sheet(isPresented: $open) {
            StopMineSheet(it: it, patch: StopPatch(store: store, id: id, tripId: tripId)) {
                open = false
            }
            .environment(store)
            .environment(sheets)
            .environment(nav)
            .tint(C.accent)
        }
    }

    /// 能復原。畫面畫出來之後換了一趟、這一站被拿掉就不動
    private func split() {
        if StopPatch(store: store, id: id, tripId: tripId).moved { return }
        let stopId: String = id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return splitStopClock(&d, stopId)
        }
    }
}

/// 那一列和半頁的標題。站名只有自己加的、貼進來的能改
private func mineTitle(_ it: Stop) -> String {
    return it.mine == true ? "站名、時間和備註" : "我的時間和備註"
}

/// 寫幾點到、備註，自己加的站還能改站名。時間不一定要寫：按了「寫幾點到」滾輪才出來
private struct StopMineSheet: View {
    let it: Stop
    let patch: StopPatch
    let onClose: () -> Void

    /// 站名。只有自己加的站能改
    @State private var name: String
    @State private var memo: String
    /// 滾輪停在哪。只看幾點幾分
    @State private var picked: Date
    /// 有沒有寫幾點到
    @State private var timed: Bool
    /// 轉過滾輪、或剛打開滾輪。沒動過就照原本寫的字存（「10:00–11:30」不會變成「10:00」）
    @State private var turned: Bool = false

    private static let noonMinutes: Int = 12 * 60

    init(it: Stop, patch: StopPatch, onClose: @escaping () -> Void) {
        self.it = it
        self.patch = patch
        self.onClose = onClose
        let minutes: Int? = it.clock.flatMap { (c: String) -> Int? in stopClockMinutes(c) }
        self._name = State(initialValue: it.n)
        self._memo = State(initialValue: it.memo ?? "")
        self._picked = State(initialValue: StopMineSheet.wheelDate(minutes ?? StopMineSheet.noonMinutes))
        self._timed = State(initialValue: it.clock != nil)
    }

    /// 那天第幾分鐘 → 滾輪用的時間。日期固定在沒有日光節約的一天，做法同訂的時間（BookTimeSheet）
    private static func wheelDate(_ minutes: Int) -> Date {
        var bits: DateComponents = DateComponents()
        bits.year = 2001
        bits.month = 1
        bits.day = 1
        bits.hour = minutes / 60
        bits.minute = minutes % 60
        return Calendar.current.date(from: bits) ?? Date()
    }

    /// 要存的幾點到
    private var clock: String? {
        if !timed { return nil }
        if !turned, let old = it.clock { return old }
        let bits: DateComponents = Calendar.current.dateComponents([.hour, .minute], from: picked)
        guard let hour = bits.hour, let minute = bits.minute else { return it.clock }
        return bookClock(hour * 60 + minute)
    }

    /// 自己加的站，站名清空了：不能存
    private var nameless: Bool {
        return it.mine == true && name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var nameField: some View {
        DomyTextField(
            "站名", text: $name, placeholder: "例如：巷口的麵店", error: nameless ? "站名不能空著。" : nil, showDone: true
        )
        .accessibilityIdentifier("stop-mine-name")
        .onChange(of: name) { (_: String, now: String) in
            // 貼進來的本來就比較長的，沒改就不截
            if now != it.n && now.count > STOP_NAME_MAX { name = String(now.prefix(STOP_NAME_MAX)) }
        }
    }

    var body: some View {
        SheetScaffold(mineTitle(it), onClose: onClose) {
            if it.mine == true {
                nameField
            } else {
                DomyText(nameGlued(it.n), .subheadline, tone: .secondary)
                    .accessibilityLabel(it.n)
            }
            DomyTextField(
                "備註", text: $memo, placeholder: "例如：梅花季到 3/8、只收現金", multiline: true, showDone: true
            )
            .accessibilityIdentifier("stop-mine-memo")
            .onChange(of: memo) { (_: String, now: String) in
                // 貼進來的本來就比較長的，不截掉
                let most: Int = max(STOP_MEMO_MAX, (it.memo ?? "").count)
                if now.count > most { memo = String(now.prefix(most)) }
            }
            clockPart
                .padding(.top, T.Space.s2)
            DomyButton("存起來", disabled: nameless, fullWidth: true) {
                save()
            }
            .accessibilityIdentifier("stop-mine-save")
        }
        // 有輸入框和滾輪，開整頁才不會把存起來擠到鍵盤後面
        .presentationDetents([.large])
    }

    @ViewBuilder
    private var clockPart: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            FieldLabel("幾點到")
            sentenceText("不會改動順序。標了訂好、又填了訂的時間，就寫訂的時間。傳給旅伴時，幾點到會放，備註要你打開才放。移到別的時段或別天，時間會清掉。", .footnote, tone: .secondary)
            if timed {
                if !turned, let old = it.clock {
                    DomyText("現在寫的是 \(old)", .body)
                }
                // en_GB 只是要 24 小時制的兩個輪，輪上只有數字
                DatePicker("幾點", selection: $picked, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "en_GB"))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .accessibilityIdentifier("stop-mine-wheel")
                    .onChange(of: picked) { (_: Date, _: Date) in
                        turned = true
                    }
                DomyButton("不寫時間", variant: .plain, fullWidth: true) {
                    timed = false
                    turned = true
                }
                .accessibilityIdentifier("stop-mine-untime")
            } else {
                DomyButton("寫幾點到", variant: .secondary, fullWidth: true) {
                    timed = true
                    turned = true
                }
                .accessibilityIdentifier("stop-mine-time")
            }
        }
    }

    private func save() {
        let text: String = memo.trimmingCharacters(in: .whitespacesAndNewlines)
        let at: String? = clock
        let store: AppStore = patch.store
        // 開著的時候換了一趟、這一站被拿掉：講出來，不存到別的地方
        if patch.moved || patch.now == nil {
            store.say("這一站不在這趟裡了，沒有存。")
            onClose()
            return
        }
        let called: String = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let renamed: Bool = it.mine == true && !called.isEmpty && called != it.n
        let noted: Bool = at != it.clock || text != (it.memo ?? "")
        // 沒有變就不留一步；站名和時間、備註一起改的算同一步
        if renamed || noted {
            let stopId: String = patch.id
            store.act(undoable: true) { (d: inout AppState) -> String? in
                let said: String? = renamed ? renameStop(&d, stopId, called) : nil
                if !noted { return said }
                let kept: String? = setStopNote(&d, stopId, clock: at, memo: text)
                return kept ?? said
            }
        }
        onClose()
    }
}

// MARK: - 照片

/// 點了哪一張要看大圖
struct StopPhotoPick: Identifiable {
    let ref: String
    let index: Int

    var id: String { ref }
}

/// 一個虛線的「加照片」方塊，右邊橫排已經加的縮圖。點縮圖看大圖，大圖下面可以刪
struct StopPhotoBlock: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let id: String
    let it: Stop
    let tripId: String?

    @State private var viewing: StopPhotoPick?

    private var patch: StopPatch {
        StopPatch(store: store, id: id, tripId: tripId)
    }

    var body: some View {
        let photos: [String] = it.photos ?? []
        Card {
            FieldLabel(photos.isEmpty ? "照片" : "照片（\(photos.count) 張）")
            strip(photos)
            sentenceText("照片只存在這支手機裡，不會上傳。", .footnote, tone: .secondary)
        }
        .sheet(item: $viewing) { (v: StopPhotoPick) in
            viewer(v)
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
        }
    }

    private func strip(_ photos: [String]) -> some View {
        let edge: CGFloat = T.Size.heroButton / 2
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: T.Space.s2) {
                addTile(edge, full: photos.count >= PhotoStore.max)
                ForEach(Array(photos.enumerated()), id: \.element) { index, ref in
                    thumb(ref, index, edge)
                }
            }
        }
    }

    private func addTile(_ edge: CGFloat, full: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
        let dash: StrokeStyle = StrokeStyle(lineWidth: T.Size.hairline * 1.5, dash: [T.Space.s1, T.Space.s1])
        return PhotoPicker(
            disabled: full,
            onPicked: { (name: String) -> Void in addPhoto(name) },
            onFailed: { store.say("這張照片加不進來，換一張試試。") }
        ) { (busy: Bool) in
            VStack(spacing: T.Space.s1) {
                LineIcon(IconPaths.plus, color: full ? C.textDisabled : C.strong)
                DomyText(
                    busy ? "處理中…" : (full ? "最多 \(PhotoStore.max) 張" : "加照片"), .footnote,
                    tone: full ? .disabled : .strong, lines: 2, align: .center)
            }
            .padding(T.Space.s2)
            // 字放大時方塊跟著長，字才不會頂到虛線
            .frame(minWidth: edge, minHeight: edge)
            .overlay(shape.strokeBorder(full ? C.fieldBorder : C.strong, style: dash))
            .contentShape(shape)
        }
        .accessibilityLabel(full ? "照片最多 \(PhotoStore.max) 張" : "從相簿加一張照片")
        .accessibilityIdentifier("stop-add-photo")
    }

    private func thumb(_ ref: String, _ index: Int, _ edge: CGFloat) -> some View {
        Button {
            viewing = StopPhotoPick(ref: ref, index: index)
        } label: {
            PhotoThumb(ref: ref, edge: edge)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("第 \(index + 1) 張照片，點一下看大圖")
        .accessibilityIdentifier("stop-photo-\(index)")
    }

    /// 看大圖。下面可以刪，刪了提示條上有復原
    private func viewer(_ v: StopPhotoPick) -> some View {
        SheetScaffold("第 \(v.index + 1) 張照片", onClose: { viewing = nil }) {
            PhotoImage(ref: v.ref, fit: true)
                .frame(maxWidth: .infinity, minHeight: T.Size.heroButton)
                .clipShape(RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
                .accessibilityLabel("第 \(v.index + 1) 張照片")
            DomyButton("刪掉這張", variant: .destructive, fullWidth: true) {
                let ref: String = v.ref
                viewing = nil
                removePhoto(ref)
            }
            .accessibilityIdentifier("stop-photo-remove")
        }
        .presentationDetents([.large])
    }

    /// 照片處理完才叫，中間清單可能變過，所以照現在的清單加
    private func addPhoto(_ ref: String) {
        if patch.moved {
            PhotoStore.removeLater(ref)
            store.say("剛剛換到別趟了，照片沒有加上去。")
            return
        }
        guard let stop = patch.now else {
            PhotoStore.removeLater(ref)
            store.say("這一站不在這趟裡了，照片沒有加上去。")
            return
        }
        if (stop.photos ?? []).count >= PhotoStore.max {
            PhotoStore.removeLater(ref)
            store.say("這一站已經有 \(PhotoStore.max) 張了，這張沒有加上去。")
            return
        }
        Haptic.notify(.success)
        patch.change("加了一張照片。") { (x: inout Stop) -> Void in
            var list: [String] = x.photos ?? []
            list.append(ref)
            x.photos = list
        }
    }

    /// 只拿掉引用，檔案留到下次開 app 才刪，中間都能復原
    private func removePhoto(_ ref: String) {
        guard !patch.moved, let stop = patch.now else { return }
        let old: [String] = stop.photos ?? []
        if !old.contains(ref) { return }
        Haptic.impact(.light)
        patch.change("照片刪掉了。") { (x: inout Stop) -> Void in
            let list: [String] = x.photos ?? []
            x.photos = list.filter { (p: String) -> Bool in p != ref }
        }
        PhotoStore.removeLater(ref)
    }
}

// MARK: - 在這裡花的

/// 還沒去、不是今天的站：收成一列「在這裡花的　＋記一筆」（記了下面寫合計，沒記不寫「還沒記」），點了開半頁記（改版研究 5-3、R13）
struct StopSpendLine: View {
    let id: String
    let it: Stop
    let trip: Trip
    /// 這一站排在第幾天
    let day: Int

    @State private var open: Bool = false

    var body: some View {
        let list: [Spend] = stopSpends(trip, id)
        let value: String? = list.isEmpty ? nil : spendSumText(spendSum(list, trip.rate))
        DomySection {
            Button {
                open = true
            } label: {
                HStack(spacing: T.Space.s3) {
                    VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                        DomyText("在這裡花的", .body)
                        if let value {
                            DomyText(value, .footnote, tone: .secondary)
                        }
                    }
                    .fillLeading()
                    DomyText("＋記一筆", .body, tone: .strong, lines: 1)
                }
                .padding(.vertical, T.Space.s3)
                .frame(minHeight: T.Size.row)
                .padding(.horizontal, T.Space.s4)
                .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle())
            .padding(.horizontal, -T.Space.s4)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(value.map { (v: String) -> String in "在這裡花的，\(v)，記一筆" } ?? "在這裡花的，記一筆")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("stop-spend-open")
        }
        .modifier(StopSpendSheet(open: $open, id: id, it: it, trip: trip, day: day))
    }
}

/// 記這一站花的那一張。第二層「在這裡花的」那一列、今天的站「今天這站」那張卡上的記一筆，開的都是這一張
struct StopSpendSheet: ViewModifier {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    @Binding var open: Bool
    let id: String
    let it: Stop
    let trip: Trip
    /// 這一站排在第幾天
    let day: Int

    /// 在半頁裡按了「換算和整趟花費」：半頁收起來之後才推進花費頁
    @State private var toCost: Bool = false

    func body(content: Content) -> some View {
        content.sheet(isPresented: $open, onDismiss: afterSheet) {
            SheetScaffold("在「\(it.n)」花的", onClose: { open = false }) {
                StopSpendBlock(
                    id: id, it: it, trip: store.s.trip ?? trip, day: day, heading: nil,
                    onCost: {
                        toCost = true
                        open = false
                    })
            }
            // 有輸入框和數字鍵盤，開整頁才不會把記一筆擠到鍵盤後面
            .presentationDetents([.large])
            .environment(store)
            .environment(sheets)
            .environment(nav)
            .tint(C.accent)
        }
    }

    /// 花費頁推進現在這個分頁，返回就回到這一站（原本是跳去旅程須知分頁，回不來）
    private func afterSheet() {
        if toCost {
            toCost = false
            nav.push(.cost)
        }
    }
}

/// 這一站記的每一筆（韓元或台幣、可以寫花在哪），和記一筆的那一格。
/// 換算（匯率、邊打邊換台幣）不放這裡了，在旅程須知分頁的花費（2026-12-10 多米：「換算應該要在其它地方」）。
/// 這裡只記原本的幣別；已經填過匯率的，那一筆旁邊還是照寫約多少台幣
/// 還沒去的站放在半頁裡（StopSpendLine），記一筆的那一格在上面；去過的站照原本攤在頁面上
struct StopSpendBlock: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    let id: String
    let it: Stop
    let trip: Trip
    /// 這一站排在第幾天
    let day: Int
    /// 那幾筆上面的標題。半頁自己有標題，給 nil
    var heading: String? = "在這裡花的"
    /// 按了「換算和整趟花費」。nil 是直接推進花費頁；在半頁裡要先收半頁
    var onCost: (() -> Void)? = nil

    @State private var amount: String = ""
    @State private var note: String = ""
    @State private var cur: SpendCur = SpendCur.krw

    /// 沒資料的城市只能記台幣，不給選
    private var curNow: SpendCur {
        return spendCurs(trip).contains(cur) ? cur : .twd
    }

    /// 在花費頁填的匯率。沒填是 nil，那一筆只寫原本的幣別
    private var shownRate: Double? {
        return trip.rate
    }

    /// 出發之後記的才算那一天；出發前記的（先買的票）不寫第幾天
    private var spendDay: Int? {
        guard let phase = store.phase else { return nil }
        if case .plan = phase { return nil }
        return day
    }

    var body: some View {
        let list: [Spend] = stopSpends(trip, id)
        VStack(alignment: .leading, spacing: T.Space.s3) {
            // 半頁裡是為了記一筆才打開的，那一格放上面
            if heading == nil {
                form(list)
                records(list)
            } else {
                records(list)
                form(list)
            }
        }
    }

    /// 那幾筆下面只寫合計
    private func footer(_ list: [Spend]) -> String {
        let sum: SpendSum = spendSum(list, shownRate)
        return spendSumText(sum) + "。"
    }

    /// 記了才有這一塊；還沒記就不畫（不寫「還沒有記」）
    @ViewBuilder
    private func records(_ list: [Spend]) -> some View {
        if !list.isEmpty {
            DomySection(heading, footer: footer(list)) {
                ForEach(list, id: \.id) { (x: Spend) in
                    StopSpendRow(x: x, twd: spendTwdText(x, shownRate)) {
                        removeOne(x)
                    }
                }
            }
        }
    }

    /// 記一筆的那一格。還沒記的時候上面沒有那幾筆的標題，這一格的小標就寫「在這裡花的」
    private func form(_ list: [Spend]) -> some View {
        let typed: Bool = parseKrw(amount) != 0
        return Card {
            FieldLabel(list.isEmpty ? (heading ?? "記一筆") : "記一筆")
            if spendCurs(trip).count > 1 {
                Segmented(value: cur, options: [(SpendCur.krw, "韓元"), (SpendCur.twd, "台幣")]) { (k: SpendCur) in
                    cur = k
                }
                .accessibilityIdentifier("stop-spend-cur")
            }
            amountField
            noteField
            // 打了金額才是這一格的主要動作：用主鈕樣子
            DomyButton("記一筆", variant: typed ? .primary : .secondary, disabled: !typed, fullWidth: true) {
                addOne()
            }
            .accessibilityIdentifier("stop-spend-add")
            // DomyButton 的字左右自帶 s4 內距、整顆有 touch 高：左邊縮回去對齊上面的框，下面縮掉多出來的留白（按得到的範圍不變）
            DomyButton(trip.hasPack ? "換算和整趟花費" : "整趟花費", variant: .plain, size: .compact) {  // city-ok: 換算只有韓元，花費每個城市都能記
                if let onCost {
                    onCost()
                } else {
                    nav.push(.cost)
                }
            }
            .padding(.leading, -T.Space.s4)
            .padding(.bottom, -T.Space.s3)
            .accessibilityIdentifier("stop-spend-cost")
        }
    }

    /// 半頁是為了記一筆才打開的，金額那一格一出現就開鍵盤；去過的站攤在頁面上，不自己跳鍵盤。
    /// 數字鍵盤沒有完成鍵，正在打的時候標籤右邊有「收鍵盤」
    private var amountField: some View {
        let krw: Bool = curNow == SpendCur.krw
        return DomyTextField(
            krw ? "多少韓元" : "多少台幣", text: $amount, placeholder: krw ? "例如 12000" : "例如 300",
            keyboard: .numberPad, autoFocus: heading == nil, showDone: true
        )
        .accessibilityIdentifier("stop-spend-amount")
        .onChange(of: amount) { (_: String, text: String) in
            if text.count > 9 {
                amount = String(text.prefix(9))
            }
        }
    }

    private var noteField: some View {
        DomyTextField("花在哪（可以不填）", text: $note, placeholder: "例如：門票、紀念品")
            .accessibilityIdentifier("stop-spend-note")
            .onChange(of: note) { (_: String, text: String) in
                if text.count > 30 {
                    note = String(text.prefix(30))
                }
            }
    }

    private func addOne() {
        let typed: Double = parseKrw(amount)
        if typed == 0 { return }
        let stopId: String = id
        // 這一站剛被拿掉、換掉了就不記，免得記到不在的站。打的字留著，還來得及到花費頁記
        let here: Bool = store.s.trip.flatMap { (t: Trip) -> Found? in findItem(t, stopId) } != nil
        if !here {
            store.say("這一站不在這趟裡了，這一筆沒有記。")
            return
        }
        Haptic.notify(.success)
        let memo: String = note
        let kind: SpendCur = curNow
        let name: String = it.n
        let when: Int? = spendDay
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            guard let x = addSpend(&trip, typed, memo, when, cur: kind, stopId: stopId, stopName: name) else {
                return nil
            }
            d.trip = trip
            return "在「\(name)」記了 \(spendAmountText(x))。"
        }
        amount = ""
        note = ""
    }

    private func removeOne(_ x: Spend) {
        Haptic.impact(.light)
        let spendId: String = x.id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            guard let gone = removeSpend(&trip, spendId) else { return nil }
            d.trip = trip
            return "刪掉「\(gone.note ?? spendAmountText(gone))」這一筆了。"
        }
    }
}

/// 在這裡花的一筆：右邊一顆「刪掉」小字鈕，列本身點了不做事（原本整列點了就刪，容易誤刪）。刪錯了提示條上有復原
private struct StopSpendRow: View {
    let x: Spend
    let twd: String?
    let onDelete: () -> Void

    private var title: String {
        return x.note ?? "沒寫花在哪"
    }

    private var sub: String? {
        var bits: [String] = []
        if let day = x.day, day != 0 { bits.append("第 \(day) 天") }
        if x.cur == SpendCur.twd { bits.append("台幣") }
        return bits.isEmpty ? nil : bits.joined(separator: "・")
    }

    var body: some View {
        TextRow(title, note: sub) {
            HStack(alignment: .center, spacing: T.Space.s2) {
                VStack(alignment: .trailing, spacing: 0) {
                    DomyText(spendAmountText(x), .headline)
                    if let twd {
                        DomyText(twd, .footnote, tone: .secondary)
                    }
                }
                Button(action: onDelete) {
                    DomyText("刪掉", .subheadline, tone: .strong, lines: 1)
                        .padding(.leading, T.Space.s2)
                        .frame(minWidth: T.Size.touch, minHeight: T.Size.touch)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("刪掉「\(title)」\(spendAmountText(x))這一筆")
                .accessibilityIdentifier("stop-spend-del-\(x.id)")
            }
        }
        // 整列是一個容器（識別碼掛在容器上，UI 測試照它數有幾筆），裡面的字和「刪掉」各自讀得到
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stop-spend-row-\(x.id)")
    }
}
