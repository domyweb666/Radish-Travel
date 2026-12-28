// 去過的那一趟（S20，線框 .uiux/03-線框/線框/A16-Visited.dc.html）：推進頁。
// 最上面是做成地圖網頁、傳給朋友；下面一次看一天，每站有寫的那一句和照片。
// 現在這趟的站點一下推進到那一站（StopScreen）；已經收起來的旅行，StopScreen 找不到那一站
// （它只看現在這趟），所以點一下在這一頁升起半頁直接補一句、加照片。
// 原本是彈出卡 AlbumSheet（對應 mobile/src/sheets/AlbumSheet.tsx），五天一路往下捲；線框改成一次看一天。
// 收起來的那一趟多一顆「看這趟的回顧」（Components/HarvestSheet.swift）；現在這趟還會再加，不放。
// AlbumSource 定義在 App/Sheets.swift。
import SwiftUI

/* ---------- 一趟去過的：現在這趟和收起來的共用 ---------- */

/// 一趟去過的站和它的標題、日期。收起來的那一趟有 basketId。標題只寫趟名，日期另外放（dates）
struct VisitedTrip: Sendable {
    let title: String
    let start: String?
    let days: Int?
    let items: [BasketItem]
    let basketId: String?
    /// 收起來時一起留的整趟：花費、匯率、沒去的站、順路清單。現在這趟、舊檔沒有
    var kept: Trip?
    var left: [String] = []

    /// 12/16（三）到 12/20（日）。沒有出發日就是空字串
    var dates: String {
        guard let start, !start.isEmpty, let days, days != 0 else { return "" }
        return "\(fmtDay(start))到 \(fmtDay(addDays(start, days - 1)))"
    }

    /// 第幾天的日期，已經排好版的字。沒有出發日或不知道第幾天就沒有
    func dateOf(_ day: Int?) -> String? {
        guard let start, !start.isEmpty, let day, day != 0 else { return nil }
        return fmtDay(addDays(start, day - 1))
    }
}

/// 照來源找那一趟。現在這趟已經收起來、或那一趟找不到就是 nil
func visitedTrip(_ s: AppState, _ source: AlbumSource) -> VisitedTrip? {
    switch source {
    case .current:
        guard let trip = s.trip else { return nil }
        return VisitedTrip(
            title: tripTitle(trip), start: trip.start, days: trip.days, items: visitedOf(trip), basketId: nil)
    case .basket(let id):
        guard let b = s.baskets.first(where: { (x: Basket) -> Bool in x.id == id }) else { return nil }
        let left: [String] = basketLeft(b).map { (x: Found) -> String in "第 \(x.s.day) 天・\(x.it.n)" }
        return VisitedTrip(
            title: basketName(b), start: b.start, days: b.days, items: b.items, basketId: b.id, kept: b.trip, left: left)
    }
}

/// 做網頁檔：照片讀成資料網址包進去，存成暫存檔。做不成回 nil。會讀檔，不要在主執行緒叫
private func albumFile(_ v: VisitedTrip, _ withMemo: Bool) -> URL? {
    var stops: [AlbumStop] = []
    for it in v.items {
        var photos: [String] = []
        for ref in it.photos ?? [] {
            if let uri = PhotoStore.dataUri(ref) { photos.append(uri) }
        }
        stops.append(
            AlbumStop(
                n: it.n, kr: it.kr, day: it.day, date: v.dateOf(it.day), say: it.say,
                lat: it.lat, lng: it.lng, photos: photos, when: visitedWhen(it),
                memo: withMemo ? visitedMemo(it) : nil))
    }
    let html: String = albumHtml(Album(title: v.title, dates: v.dates, stops: stops))
    return PhotoStore.writeTemp("radish-trip.html", html)
}

/// 在背景做網頁檔，做好回來。這一頁和回來後那張卡（DoneCard.swift）共用。
/// withMemo 是「放上我的備註」，沒打開就不放
func makeAlbumFile(_ v: VisitedTrip, withMemo: Bool = false) async -> URL? {
    let work: Task<URL?, Never> = Task.detached(priority: .userInitiated) { () -> URL? in
        return albumFile(v, withMemo)
    }
    return await work.value
}

/* ---------- 一站的列 ---------- */

/// 清單裡的一站：圖（配不到是種類圖示）、名字、那一句、自己寫過的時間和備註、照片。onTap 是 nil 就不給點
private struct VisitedRow: View {
    let it: BasketItem
    /// 場景圖的代號。配不到是 nil
    let scene: String?
    let onTap: (() -> Void)?

    private var line: String {
        let say: String = it.say ?? ""
        if !say.isEmpty { return "「\(say)」" }
        return onTap == nil ? "沒有寫那一句" : "點一下可以寫一句、加照片"
    }

    private var head: some View {
        let picture: StopPicture? = StopPicture(photos: it.photos, scene: scene, edge: StopPicture.row)
        return HStack(spacing: T.Space.s3) {
            if let picture {
                picture
            } else {
                CatIcon(it)
            }
            VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                // 種類圖示自己會念種類；換成圖之後圖不念，種類改接在站名前面
                DomyText(nameGlued(it.n), .headline)
                    .accessibilityLabel(picture == nil ? it.n : "\(kindName(it))，\(it.n)")
                DomyText(line, .subheadline, tone: .secondary)
                if let when = visitedWhen(it) {
                    DomyText(when, .footnote, tone: .secondary)
                }
                if let memo = visitedMemo(it) {
                    // 整段在點進去的那一頁
                    DomyText("備註：\(memo)", .footnote, tone: .secondary, lines: 3)
                }
            }
            .fillLeading()
        }
        .padding(.vertical, T.Space.s3)
        .padding(.horizontal, T.Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    var body: some View {
        let photos: [String] = it.photos ?? []
        // 上半（圖示與字）是一顆按鈕，按下整列變灰；照片條放在按鈕外面，才能左右滑
        VStack(alignment: .leading, spacing: 0) {
            if let onTap {
                Button(action: onTap) { head }
                    .buttonStyle(RowPressStyle())
                    .padding(.horizontal, -T.Space.s4)
                    .accessibilityHint("寫一句、加照片")
            } else {
                head
                    .padding(.horizontal, -T.Space.s4)
                    .accessibilityElement(children: .combine)
            }
            if !photos.isEmpty {
                PhotoStrip(refs: photos)
                    .padding(.bottom, T.Space.s3)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 去過的這一站用哪張場景圖。那一趟還留著就照那一趟的站配，跟這趟的清單同一張；
/// 舊檔沒有留整趟，只看站名（kr 可能是地址，不能拿來配）
func visitedScene(_ it: BasketItem, _ trip: Trip?) -> String? {
    if let trip, let id = it.id, let x = findItem(trip, id) {
        return stopScene(x.it, trip)
    }
    return scenePick(id: it.id, names: [it.n], cat: it.c, city: trip?.cityNow)
}

/* ---------- 收起來的那一趟：補一句、加照片 ---------- */

/// 收起來的那一趟正在補哪一站（在那一趟清單裡是第幾個）。這趟的回顧點一張牌也用這一份
struct BasketEdit: Identifiable {
    let index: Int
    var id: Int { index }
}

/// 半頁：補一句、加照片。從 store 現讀那一站，改了直接寫回去。這一頁和這趟的回顧共用
struct BasketEditSheet: View {
    @Environment(AppStore.self) private var store
    let basketId: String
    let index: Int
    let onClose: () -> Void

    // 有 private 的環境值，自動產生的 init 會變成 private，所以自己寫一個
    init(basketId: String, index: Int, onClose: @escaping () -> Void) {
        self.basketId = basketId
        self.index = index
        self.onClose = onClose
    }

    private var found: (v: VisitedTrip, item: BasketItem)? {
        guard let v = visitedTrip(store.s, .basket(id: basketId)) else { return nil }
        guard index >= 0 && index < v.items.count else { return nil }
        return (v: v, item: v.items[index])
    }

    private func head(_ v: VisitedTrip, _ item: BasketItem) -> String {
        var out: String = v.title
        if let day = item.day, day != 0 {
            out += "・第 \(day) 天"
            if let date = v.dateOf(day) { out += " " + date }
        }
        return out
    }

    /// 改這一站，留一步可以復原
    private func patch(_ msg: String, _ change: (inout BasketItem) -> Void) {
        let id: String = basketId
        let at: Int = index
        store.act(undoable: true) { (d: inout AppState) -> String? in
            let done: BasketItem? = updateBasketItem(&d, id, at, change)
            return done == nil ? nil : msg
        }
    }

    private func saveSay(_ say: String) {
        guard let x = found else { return }
        // 沒有變就不留一步
        if (x.item.say ?? "") == say { return }
        patch(say.isEmpty ? "那一句清掉了。" : "那一句記下來了。") { (it: inout BasketItem) -> Void in
            it.say = say
        }
    }

    /// 照片處理完才叫，中間清單可能變過，所以照現在的清單加
    private func addPhoto(_ ref: String) {
        guard let x = found else {
            PhotoStore.removeLater(ref)
            store.say("找不到這一站，照片沒有加上去。")
            return
        }
        if (x.item.photos ?? []).count >= PhotoStore.max {
            PhotoStore.removeLater(ref)
            store.say("這一站已經有 \(PhotoStore.max) 張了，這張沒有加上去。")
            return
        }
        patch("加了一張照片。") { (it: inout BasketItem) -> Void in
            var list: [String] = it.photos ?? []
            list.append(ref)
            it.photos = list
        }
    }

    /// 只拿掉引用，檔案留到下次開 app 才刪，中間都能復原
    private func removePhoto(_ ref: String) {
        guard let x = found else { return }
        let old: [String] = x.item.photos ?? []
        if !old.contains(ref) { return }
        patch("照片拿掉了。") { (it: inout BasketItem) -> Void in
            let list: [String] = it.photos ?? []
            it.photos = list.filter { (p: String) -> Bool in p != ref }
        }
        PhotoStore.removeLater(ref)
    }

    var body: some View {
        if let x = found {
            SheetScaffold(x.item.n, onClose: onClose) {
                DomyText(head(x.v, x.item), .subheadline, tone: .secondary)
                if let when = visitedWhen(x.item) {
                    DomyText(when, .subheadline)
                }
                if let memo = visitedMemo(x.item) {
                    DomyText("備註：\(memo)", .subheadline)
                }
                VisitNote(
                    say: x.item.say,
                    photos: x.item.photos ?? [],
                    onSay: { (text: String) -> Void in saveSay(text) },
                    onAdd: { (ref: String) -> Void in addPhoto(ref) },
                    onRemove: { (ref: String) -> Void in removePhoto(ref) })
                DomyButton("好了", fullWidth: true, action: onClose)
                    .accessibilityIdentifier("album-edit-done")
            }
        } else {
            SheetScaffold("找不到這一站", onClose: onClose) {
                DomyText("這一站可能已經不在這一趟裡了。", .subheadline, tone: .secondary)
            }
        }
    }
}

/* ---------- 這一頁 ---------- */

struct VisitedScreen: View {
    let source: AlbumSource
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets
    /// 點了哪一天。還沒點就是旅途中的今天，或第一個有去過的那天
    @State private var picked: Int? = nil
    @State private var busy: Bool = false
    /// 網頁檔放上我的備註。備註裡常寫誰過敏、付了多少，所以每次都要自己打開
    @State private var withMemo: Bool = false
    @State private var share: ShareItem? = nil
    @State private var edit: BasketEdit? = nil

    init(source: AlbumSource) {
        self.source = source
    }

    var body: some View {
        Group {
            if let v = visitedTrip(store.s, source) {
                page(v)
            } else {
                Screen("去過的") {
                    DomyEmptyState(
                        icon: IconPaths.tabTrips, title: "找不到這一趟",
                        message: "這一趟可能已經收起來了，到「我」的去過的地方找找看。")
                }
            }
        }
        .sheet(item: $share) { (item: ShareItem) in
            ShareSheet(items: item.items)
        }
    }

    private func page(_ v: VisitedTrip) -> some View {
        Screen(v.title) {
            DomyText(subtitle(v), .subheadline, tone: .secondary)
                .padding(.top, -T.Space.s4)
            if v.items.isEmpty {
                DomyEmptyState(
                    icon: IconPaths.tabTrips, title: "這趟還沒有去過的地方",
                    message: "旅途中每去過一站，按「去過了，收起來」，它就會出現在這裡。")
            } else {
                shareBlock(v)
                harvestButton(v)
                dayBlock(v)
                keptBlock(v)
            }
        }
        .sheet(item: $edit) { (e: BasketEdit) in
            BasketEditSheet(basketId: v.basketId ?? "", index: e.index, onClose: { edit = nil })
                .environment(store)
                .environment(nav)
                .tint(C.accent)
        }
    }

    /* ---------- 收起來時一起留的：花費、沒去的站、順路清單 ---------- */

    /// 一站頁記的台幣那幾筆分開加，不當成韓元（Spend.swift 的 spendSum）
    private func spendFooter(_ trip: Trip) -> String {
        return spendSumText(spendSum(trip.spend ?? [], trip.rate)) + "。"
    }

    /// 沒有記花費、站都去了、沒加過順路的就不顯示
    @ViewBuilder
    private func keptBlock(_ v: VisitedTrip) -> some View {
        if let trip = v.kept {
            let list: [Spend] = trip.spend ?? []
            if !list.isEmpty {
                DomySection("實際花的", footer: spendFooter(trip)) {
                    ForEach(list, id: \.id) { (x: Spend) in
                        TextRow(spendAmountText(x), note: spendNote(x, trip))
                    }
                }
            }
            if trip.flight > 0 {
                DomySection("機票") {
                    TextRow("每人 \(money(trip.flight))")
                }
            }
        }
        if !v.left.isEmpty {
            DomySection("排了、沒去的") {
                ForEach(Array(v.left.enumerated()), id: \.offset) { pair in
                    TextRow(pair.element)
                }
            }
        }
        let pool: [String] = v.kept?.pool ?? []
        if !pool.isEmpty {
            DomySection("順路清單", footer: "你自己加的，有空再去。有沒有去過，這裡沒有記。") {
                ForEach(Array(pool.enumerated()), id: \.offset) { pair in
                    TextRow(pair.element)
                }
            }
        }
        askBlock(v)
    }

    /// 這趟跟 AI 講過的：現在這趟是 store 裡的，收起來的是那一趟一起留的
    private func chatOf(_ v: VisitedTrip) -> [ChatMsg] {
        guard let id = v.basketId else { return store.s.chat }
        return store.s.baskets.first { (b: Basket) -> Bool in b.id == id }?.chat ?? []
    }

    /// 問 AI 最多的（2026-12-10 多米：「我得總結下我這趟旅程用 AI 最多的是什麼」）。問不到幾句就不顯示
    @ViewBuilder
    private func askBlock(_ v: VisitedTrip) -> some View {
        let chat: [ChatMsg] = chatOf(v)
        if askSummaryLine(chat) != nil {
            DomySection("問 AI 最多的", footer: "照你問的字猜的分類，一句只算一類。") {
                ForEach(askTopics(chat), id: \.topic) { (x: AskTopicCount) in
                    TextRow(ASK_TOPIC[need: x.topic], note: "\(x.count) 句")
                }
            }
            .accessibilityIdentifier("visited-ask-top")
        }
    }

    private func spendNote(_ x: Spend, _ trip: Trip) -> String {
        var bits: [String] = []
        if let day = x.day { bits.append("第 \(day) 天") }
        if let place = spendPlaceName(trip, x) { bits.append("在「\(place)」") }
        if let note = x.note, !note.isEmpty { bits.append(note) }
        if let twd = spendTwdText(x, trip.rate) { bits.append(twd) }
        return bits.joined(separator: "・")
    }

    private func subtitle(_ v: VisitedTrip) -> String {
        let when: String = v.dates
        let head: String = when.isEmpty ? "" : when + "・"
        return head + "去了 \(v.items.count) 站"
    }

    private func shareNote(_ v: VisitedTrip) -> String {
        let note: String = "會做成一個網頁檔：上面是這趟的地圖，下面是每一站的那一句、你寫的時間和照片。朋友用瀏覽器就能開。"
            + "有網路時看得到可以放大的地圖，沒網路就是簡單的路線圖。"
        let photos: Int = v.items.reduce(0) { (n: Int, it: BasketItem) -> Int in n + (it.photos?.count ?? 0) }
        // 備註有沒有放，看上面那個開關；沒寫過備註就不提
        let memo: String = hasMemo(v) ? (withMemo ? "你的備註也會放。" : "你的備註不會放。") : ""
        return photos > 0 ? note + memo + "照片都包在檔案裡，照片多的話檔案會比較大。" : note + memo
    }

    private func hasMemo(_ v: VisitedTrip) -> Bool {
        return v.items.contains { (it: BasketItem) -> Bool in visitedMemo(it) != nil }
    }

    private func shareBlock(_ v: VisitedTrip) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyButton(busy ? "正在做網頁檔…" : "做成地圖網頁，傳給朋友", disabled: busy, fullWidth: true) {
                makeShare(v)
            }
            .accessibilityIdentifier("album-share")
            if hasMemo(v) {
                DomySection {
                    ToggleRow("放上我的備註", isOn: $withMemo, disabled: busy)
                        .accessibilityIdentifier("album-memo")
                }
            }
            DomyText(sentenceGlued(shareNote(v)), .footnote, tone: .secondary)
                .accessibilityLabel(shareNote(v))
        }
    }

    /// 收起來的那一趟才有回顧
    @ViewBuilder
    private func harvestButton(_ v: VisitedTrip) -> some View {
        if let id = v.basketId {
            DomyButton("看這趟的回顧", variant: .secondary, fullWidth: true) {
                sheets.open(.harvest(id: id, fresh: false))
            }
            .accessibilityIdentifier("visited-harvest")
        }
    }

    /* ---------- 一次看一天 ---------- */

    /// 有哪幾天：出發到回來每一天都列（跟這趟的分頁一樣），沒記第幾天的放最後一格
    private func groupsOf(_ v: VisitedTrip) -> [Int] {
        let itemDays: [Int] = v.items.map { (it: BasketItem) -> Int in it.day ?? 0 }
        let last: Int = max(v.days ?? 0, itemDays.max() ?? 0)
        var out: [Int] = last >= 1 ? Array(1...last) : []
        if itemDays.contains(0) { out.append(0) }
        return out
    }

    /// 現在看的那一天
    private func shownOf(_ v: VisitedTrip, _ groups: [Int]) -> Int {
        if let p = picked, groups.contains(p) { return p }
        if v.basketId == nil, case .trip(let today)? = store.phase, groups.contains(today) {
            let has: Bool = v.items.contains { (it: BasketItem) -> Bool in it.day == today }
            if has { return today }
        }
        for g in groups {
            let has: Bool = v.items.contains { (it: BasketItem) -> Bool in (it.day ?? 0) == g }
            if has { return g }
        }
        return groups.first ?? 1
    }

    /// 這一天的站，連同它在整份清單裡是第幾個（收起來的那一趟改的時候要用）
    private func rowsOf(_ v: VisitedTrip, _ g: Int) -> [(i: Int, it: BasketItem)] {
        var out: [(i: Int, it: BasketItem)] = []
        for (i, it) in v.items.enumerated() where (it.day ?? 0) == g {
            out.append((i: i, it: it))
        }
        return out
    }

    /// 「第 1 天・11/14（六）」，不知道日期的只有「第 1 天」；0 是沒記第幾天的。gap 是天數和日期中間放什麼
    private func dayName(_ v: VisitedTrip, _ g: Int, _ gap: String) -> String {
        if g == 0 { return "沒記哪天" }
        guard let date = v.dateOf(g) else { return "第 \(g) 天" }
        return "第 \(g) 天\(gap)\(date)"
    }

    private func dayTabs(_ v: VisitedTrip, _ groups: [Int]) -> [DayTabItem] {
        return groups.map { (g: Int) -> DayTabItem in
            DayTabItem(
                key: g, text: g == 0 ? "沒記哪天" : "\(g)", label: dayName(v, g, "，"),
                id: "visited-day-\(g)", fixed: g == 0)
        }
    }

    private func dayBlock(_ v: VisitedTrip) -> some View {
        let groups: [Int] = groupsOf(v)
        let shown: Int = shownOf(v, groups)
        let rows: [(i: Int, it: BasketItem)] = rowsOf(v, shown)
        return VStack(alignment: .leading, spacing: T.Space.s3) {
            if !groups.isEmpty {
                // 跟這趟的天數切換同一個元件
                DayTabStrip(items: dayTabs(v, groups), marked: shown) { (g: Int) in
                    picked = g
                }
                // 天數那一排只寫第幾天，日期寫在這裡
                DomyText(dayName(v, shown, "・"), .headline)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("visited-day-head-\(shown)")
            }
            if rows.isEmpty {
                Card {
                    DomyText(emptyDay(v), .subheadline, tone: .secondary)
                }
            } else {
                DomySection {
                    ForEach(rows, id: \.i) { (row: (i: Int, it: BasketItem)) in
                        VisitedRow(it: row.it, scene: visitedScene(row.it, v.basketId == nil ? store.s.trip : v.kept), onTap: tapOf(v, row.i, row.it))
                            .accessibilityIdentifier("album-item-\(row.i)")
                    }
                }
            }
        }
    }

    private func emptyDay(_ v: VisitedTrip) -> String {
        if v.basketId == nil {
            return "這一天還沒有按過「去過了」的站。有去過但沒按到的，在「這趟」點那一站可以補。"
        }
        return "這一天沒有記到去過的站。"
    }

    /// 點了做什麼：現在這趟推進到那一站；收起來的那一趟在這一頁補；都不行就不給點
    private func tapOf(_ v: VisitedTrip, _ index: Int, _ it: BasketItem) -> (() -> Void)? {
        if v.basketId != nil {
            return { edit = BasketEdit(index: index) }
        }
        guard let id = it.id, !id.isEmpty else { return nil }
        guard let trip = store.s.trip, findItem(trip, id) != nil else { return nil }
        return { nav.push(.stop(id: id)) }
    }

    /* ---------- 做成網頁檔分享 ---------- */

    private func makeShare(_ v: VisitedTrip) {
        if busy { return }
        busy = true
        let memo: Bool = withMemo
        Task { @MainActor in
            let url: URL? = await makeAlbumFile(v, withMemo: memo)
            busy = false
            if let url {
                share = ShareItem(items: [url])
            } else {
                store.say("網頁檔沒做成功，等一下再試一次。")
            }
        }
    }
}
