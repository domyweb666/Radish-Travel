// 住宿接地圖：「查它在哪」那一列、點開的查詢半頁。行程設定和開一趟的「住哪一帶」共用（TripForm.swift 放進去）。
// 查到位置就照距離選最近的那一帶（只有首爾分哪一帶），每天的頭尾從那裡算（RadishCore 的 hotelPt）。查不到照舊只記名字。
// 查法跟自己加一站一樣：打字的候選是 AddPlaceLookup，貼連結是 LinkPaste。住宿沒查到位置時連結不會留，所以字也不講會留。
// 中途換住的地方（MoreStays，2026-12-29）也在這裡：第二間以後的，從第幾天晚上起、名字、在哪，查法一樣。
// LinkNote（在看連結、看完講的那句、會留著哪個連結）自己加一站也用。
import SwiftUI

/// 打字框下面講連結的那一塊。holds 是打字框裡現在就是連結；keeps 是連結會不會跟著存
struct LinkNote: View {
    let paste: LinkPaste
    let holds: Bool
    let keeps: Bool

    var body: some View {
        if paste.reading || holds {
            DomyText("在看這個連結是哪裡…", .footnote, tone: .secondary)
                .accessibilityIdentifier("link-line")
        } else {
            if let line = paste.line {
                DomyText(line, .footnote, tone: .secondary)
                    .accessibilityIdentifier("link-line")
            }
            if keeps, let link = paste.link {
                HStack(spacing: T.Space.s2) {
                    DomyText("會留著你貼的連結（\(bookHost(link) ?? link)）", .footnote, tone: .secondary)
                        .fillLeading()
                    DomyButton("不留", variant: .plain, size: .compact, label: "不留這個連結") {
                        paste.drop()
                    }
                    // 抵掉膠囊自己的內距，字才跟上面輸入框的右緣切齊；點擊範圍不變
                    .padding(.trailing, -T.Space.s4)
                    .accessibilityIdentifier("link-drop")
                }
            }
        }
    }
}

/// 表單裡「查它在哪」那一列。還沒查到、查到了都是這一列，點了開查詢半頁
struct StayPickRow: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    @Binding var value: TripFormValue
    /// 沒選住哪一帶時先當作住哪
    let fallbackBase: BaseKey
    /// 開一趟：表單上沒有住宿名稱那一格，拿掉的時候名字也一起拿掉
    let starting: Bool
    @State private var showing: Bool = false

    private var baseName: String {
        return HOTEL[need: value.base ?? fallbackBase].n
    }

    /// 這趟的城市有沒有整理好的資料。沒有的不分哪一帶
    private var pack: Bool {
        return value.hasPack  // city-ok: 首爾多幫忙選最近的那一帶，別的城市只記位置
    }

    private var title: String {
        if let spot = value.staySpot { return spot.name }
        if starting, let name = value.cleanStayName { return name }
        return "查它在哪"
    }

    private var meta: String {
        if value.staySpot != nil { return "會從這裡算每天的頭尾（估）" }
        if value.cleanStayName != nil { return stayNameNote(pack, baseName) }
        return "訂好住宿的話，打名稱或貼連結"
    }

    /// 有東西可以拿掉
    private var filled: Bool {
        return value.staySpot != nil || (starting && value.cleanStayName != nil)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomySection {
                DomyListRow(meta: meta, title: title) {
                    showing = true
                }
                .accessibilityIdentifier("stay-pick")
            }
            if filled {
                DomyButton(starting ? "拿掉住宿" : "拿掉位置", variant: .plain, size: .compact) {
                    remove()
                }
                .accessibilityIdentifier("stay-remove")
            }
        }
        .sheet(isPresented: $showing) {
            // 住宿在選好城市的下一步才問，一定有城市
            if let city = value.city {
                StayPickSheet(
                    name: value.cleanStayName ?? "", baseName: baseName, city: city,
                    onPick: { (name: String, spot: StaySpot?) in
                        picked(name, spot)
                        showing = false
                    },
                    onClose: { showing = false }
                )
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
            }
        }
    }

    /// 選好了。有位置就換成最近的那一帶，只有名字就不動那一帶
    private func picked(_ name: String, _ spot: StaySpot?) {
        var next: TripFormValue = value
        next.stayName = String(name.prefix(STAY_NAME_MAX))
        next.staySpot = spot
        if let spot, pack {
            next.base = nearestBase(spot.lat, spot.lng)
            next.baseDone = true
        }
        value = next
    }

    private func remove() {
        var next: TripFormValue = value
        next.staySpot = nil
        if starting { next.stayName = "" }
        value = next
    }
}

/// 中途換住的地方在改哪一個。index 是 nil 就是新加的
private struct StayEdit: Identifiable {
    let index: Int?

    var id: Int {
        return index ?? -1
    }
}

/// 中途換住的地方：第二間以後的，可以加好幾間、改從第幾天晚上起、拿掉。
/// 一趟不到三天的沒有中間那一晚可以換，整塊不放
struct MoreStays: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    @Binding var value: TripFormValue
    /// 開一趟。那時手上的「現在第幾天」是別趟的，不能拿來當今晚
    let starting: Bool
    @State private var editing: StayEdit?

    init(value: Binding<TripFormValue>, starting: Bool) {
        self._value = value
        self.starting = starting
    }

    /// 旅途中是第幾天。新加的先放今晚
    private var today: Int? {
        if starting { return nil }
        if case .trip(let day)? = store.phase { return day }
        return nil
    }

    private var days: Int {
        return value.days ?? 0
    }

    /// 照現在選的天數還算數的那幾間，照先後排好
    private var stays: [TripStay] {
        return value.cleanStays ?? []
    }

    /// 前面有一間了，「後面還沒決定」才看得懂是哪一段。一間都沒填的不放
    private func hasFirst(_ list: [TripStay]) -> Bool {
        return !list.isEmpty || value.staySpot != nil || value.base != nil
            || !value.stayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        if days >= 3 {
            let list: [TripStay] = stays
            VStack(alignment: .leading, spacing: T.Space.s3) {
                ForEach(list.indices, id: \.self) { (i: Int) in
                    stayCard(list, i)
                }
                if stayAddDay(list, days: days, today: today) != nil {
                    ChipRow {
                        DomyButton(addTitle(list), variant: .plain, size: .compact) {
                            editing = StayEdit(index: nil)
                        }
                        .accessibilityIdentifier("more-stay-add")
                        // 已經有還沒決定的那一段，就改它是哪天起，不用再加一段
                        if hasFirst(list) && !list.contains(where: { (x: TripStay) -> Bool in stayOpen(x) }) {
                            DomyButton("後面還沒決定", variant: .plain, size: .compact, label: "後面幾晚還沒決定住哪") {
                                addOpen()
                            }
                            .accessibilityIdentifier("more-stay-open")
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .sheet(item: $editing) { (edit: StayEdit) in
                picker(edit)
            }
        }
    }

    @ViewBuilder
    private func picker(_ edit: StayEdit) -> some View {
        if let city = value.city {
            StayPickSheet(
                name: startName(edit), baseName: "", city: city, extra: true,
                onPick: { (name: String, spot: StaySpot?) in
                    picked(edit, name, spot)
                    editing = nil
                },
                onClose: { editing = nil }
            )
            .environment(store)
            .environment(sheets)
            .environment(nav)
            .tint(C.accent)
        }
    }

    private func addTitle(_ list: [TripStay]) -> String {
        if today != nil { return "加換住的地方" }
        return list.isEmpty ? "中途會換地方住" : "再加一間"
    }

    /// 加一段「還沒決定」：名字和位置都空著，那幾晚的路程寫距離不明，不拿前一間頂
    private func addOpen() {
        var list: [TripStay] = stays
        guard let day = stayAddDay(list, days: days, today: today) else { return }
        Haptic.select()
        list.append(TripStay(from: day, name: nil, spot: nil))
        value.stays = staysClean(list, days: days) ?? []
    }

    private func startName(_ edit: StayEdit) -> String {
        let list: [TripStay] = stays
        guard let i = edit.index, list.indices.contains(i) else { return "" }
        return list[i].name ?? ""
    }

    @ViewBuilder
    private func stayCard(_ list: [TripStay], _ i: Int) -> some View {
        if list.indices.contains(i) {
            let stay: TripStay = list[i]
            let undecided: Bool = stayOpen(stay)
            let name: String = undecided ? "還沒決定住哪" : stay.name ?? "換住的地方"
            VStack(alignment: .leading, spacing: T.Space.s2) {
                DomySection {
                    DomyListRow(
                        meta: undecided
                            ? "訂好了點這裡填。還沒填的晚上，回去多遠先寫不知道"
                            : stay.spot == nil ? stayNameNote(false, "") : "換過來之後，每天的頭尾從這裡算（估）",
                        title: name
                    ) {
                        editing = StayEdit(index: i)
                    }
                    .accessibilityIdentifier("more-stay-\(i)")
                    // 哪一天都能選，插在別間中間也行；選完照先後重排
                    Picker("從哪天晚上起", selection: dayOf(i)) {
                        ForEach(stayFreeDays(list, i, days: days), id: \.self) { (day: Int) in
                            Text(nightText(day)).tag(day)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .tint(C.strong)
                    .frame(minHeight: T.Size.row)
                    // 系統的選單按鈕左邊自己留 12，縮回去才跟上面的名字對齊
                    .padding(.leading, -T.Space.s3)
                    .accessibilityLabel("從哪天晚上起")
                    .accessibilityValue(nightText(stay.from))
                    .accessibilityIdentifier("more-stay-day-\(i)")
                }
                DomyButton("拿掉這一\(undecided ? "段" : "間")", variant: .plain, size: .compact, label: "拿掉\(name)") {
                    remove(i)
                }
                .accessibilityIdentifier("more-stay-remove-\(i)")
            }
        }
    }

    /// 「第 3 天 1/10（六）晚上起」
    private func nightText(_ day: Int) -> String {
        guard let start = value.start, !start.isEmpty else { return "第 \(day) 天晚上起" }
        return "第 \(day) 天 \(fmtDay(addDays(start, day - 1)))晚上起"
    }

    private func dayOf(_ i: Int) -> Binding<Int> {
        return Binding<Int>(
            get: {
                let list: [TripStay] = stays
                return list.indices.contains(i) ? list[i].from : 2
            },
            set: { (day: Int) in
                var list: [TripStay] = stays
                guard list.indices.contains(i) else { return }
                list[i].from = day
                value.stays = staysClean(list, days: days) ?? []
            }
        )
    }

    private func remove(_ i: Int) {
        var list: [TripStay] = stays
        guard list.indices.contains(i) else { return }
        list.remove(at: i)
        value.stays = list
    }

    /// 選好了才算加一間；中途關掉就沒有加
    private func picked(_ edit: StayEdit, _ name: String, _ spot: StaySpot?) {
        var list: [TripStay] = stays
        let short: String = String(name.prefix(STAY_NAME_MAX))
        if let i = edit.index {
            guard list.indices.contains(i) else { return }
            list[i].name = short
            list[i].spot = spot
        } else {
            guard let day = stayAddDay(list, days: days, today: today) else { return }
            list.append(TripStay(from: day, name: short, spot: spot))
        }
        value.stays = staysClean(list, days: days) ?? []
    }
}

/// 只記名字時講的那句。別的城市不知道在哪就不算頭尾兩段
private func stayNameNote(_ pack: Bool, _ baseName: String) -> String {
    if !pack { return "先記著名字，還不知道它在哪" }
    return "先記著名字，路線照\(baseName)一帶估"
}

/// 查住宿在哪的半頁：打字或貼連結，點了候選就選好、關掉
struct StayPickSheet: View {
    /// 只記名字、查不到時先照哪一帶估
    let baseName: String
    /// 只查這個城市附近
    let city: CityInfo
    /// 中途換住的那一間：不分哪一帶，每個城市的字都一樣
    let extra: Bool
    let onPick: (String, StaySpot?) -> Void
    let onClose: () -> Void
    private let startName: String
    @State private var name: String = ""
    @State private var error: String?
    @State private var lookup: AddPlaceLookup = AddPlaceLookup()
    @State private var paste: LinkPaste = LinkPaste()
    /// 正在跟 Apple 地圖拿位置的那一筆候選（AddPlaceHit.id）
    @State private var resolving: String?

    init(
        name: String, baseName: String, city: CityInfo, extra: Bool = false,
        onPick: @escaping (String, StaySpot?) -> Void, onClose: @escaping () -> Void
    ) {
        self.startName = name
        self.baseName = baseName
        self.city = city
        self.extra = extra
        self.onPick = onPick
        self.onClose = onClose
    }

    private var pack: Bool {
        return !extra && cityHasPack(city.key)  // city-ok: 只換說明的字，查住宿每個城市都有
    }

    private var n: String {
        return name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        let holds: Bool = holdsLink(name)
        return SheetScaffold("查住的地方在哪", onClose: onClose) {
            DomyTextField(
                "住宿名稱", text: $name, placeholder: "名稱、當地地址，或貼連結",
                helper: n.isEmpty ? "地圖和訂房網站的連結都可以貼。" : nil, error: error,
                onSubmit: { submitted() }
            )
            .accessibilityIdentifier("stay-name")
            LinkNote(paste: paste, holds: holds, keeps: false)
            if !holds && !paste.reading && !n.isEmpty {
                rows
            }
        }
        .onChange(of: name) { (before: String, next: String) in
            typed(before, next)
        }
        // 查到了、查不到都要自己滑過去找：用聽的講一聲
        .onChange(of: spokenStatus) { (_: String?, now: String?) in
            if let now { AccessibilityNotification.Announcement(now).post() }
        }
        .onChange(of: error) { (_: String?, now: String?) in
            if let now { AccessibilityNotification.Announcement(now).post() }
        }
        .task {
            if name.isEmpty { name = startName }
        }
    }

    @ViewBuilder
    private var rows: some View {
        let found: AddFound? = paste.found(n)
        let spot: AddFound? = paste.spot(n)
        let hits: [AddPlaceHit] = lookup.hits
        let listed: Bool = found != nil || spot != nil || !hits.isEmpty
        let check: String = pack ? "位置沒有核對過，選好之後看一下那一帶對不對。" : "位置沒有核對過，選好之後看一下地圖對不對。"
        DomySection(listed ? "是這裡嗎？" : nil, footer: listed ? check : nil) {
            if let found {
                DomyListRow(meta: otherName(found.kr, than: found.name) ?? "Apple 地圖查到的", title: found.name) {
                    pick(found)
                }
                .accessibilityIdentifier("stay-link-found")
            }
            if let spot {
                DomyListRow(meta: "用你貼的連結給的位置", title: spot.name) {
                    pick(spot)
                }
                .accessibilityIdentifier("stay-link-spot")
            }
            ForEach(Array(hits.enumerated()), id: \.element.id) { index, hit in
                hitRow(index, hit)
            }
            DomyListRow(meta: stayNameNote(pack, baseName), title: "只記名字「\(n)」") {
                onPick(n, nil)
            }
            .accessibilityIdentifier("stay-name-only")
        }
        if found == nil && spot == nil, let line = statusLine {
            DomyText(line, .footnote, tone: .secondary)
                .accessibilityIdentifier("stay-status")
        }
    }

    private func hitRow(_ index: Int, _ hit: AddPlaceHit) -> some View {
        let note: String? = hit.note.isEmpty ? nil : hit.note
        return DomyListRow(meta: resolving == hit.id ? "查位置中…" : note, title: hit.title) {
            choose(hit)
        }
        .accessibilityIdentifier("stay-hit-\(index)")
    }

    /// 查好的那一刻念的。還在查、打字中不念
    private var spokenStatus: String? {
        switch lookup.stage {
        case .listed: return lookup.hits.isEmpty ? nil : "查到 \(lookup.hits.count) 個，在輸入框下面"
        case .empty, .failed: return statusLine
        case .idle, .searching: return nil
        }
    }

    private var statusLine: String? {
        switch lookup.stage {
        case .idle, .listed: return nil
        case .searching: return "查位置中…"
        case .empty: return "查不到它在哪。換個寫法再試，例如貼上當地名稱或當地地址。"
        case .failed: return "現在查不了位置，可能是沒有網路。先記名字，之後再查它在哪。"
        }
    }

    private func typed(_ before: String, _ next: String) {
        error = nil
        if holdsLink(next) {
            lookup.ask("")
            read(next, typing: next.count - before.count < LINK_PASTE_JUMP)
            return
        }
        paste.halt()
        if next.count > STAY_NAME_MAX {
            name = String(next.prefix(STAY_NAME_MAX))
            return
        }
        lookup.ask(next, city: city)
    }

    /// 按了鍵盤的完成：框裡還是連結就馬上看，不用等
    private func submitted() {
        if holdsLink(name) { read(name, typing: false) }
    }

    private func read(_ text: String, typing: Bool) {
        paste.take(text, typing: typing, max: STAY_NAME_MAX, stay: true, city: city) { (got: String) in
            name = got
        }
    }

    private func pick(_ place: AddFound) {
        let spot: StaySpot = StaySpot(
            name: place.name, kr: place.kr, lat: place.lat, lng: place.lng, link: paste.link)
        onPick(place.name, spot)
    }

    /// 點了一筆候選：拿到位置才算選好。拿不到就留在這裡講清楚，還是可以只記名字
    private func choose(_ hit: AddPlaceHit) {
        if resolving != nil { return }
        resolving = hit.id
        error = nil
        Task { @MainActor in
            let place: AddFound? = await resolveAddHit(hit, city: city)
            resolving = nil
            if let place {
                pick(place)
            } else {
                error = "查不到「\(hit.title)」在哪。換一筆，或先記名字。"
            }
        }
    }
}
