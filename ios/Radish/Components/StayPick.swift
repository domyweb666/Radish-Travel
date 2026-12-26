// 住宿接地圖：「查它在哪」那一列、點開的查詢半頁。行程設定和開一趟的「住哪一帶」共用（TripForm.swift 放進去）。
// 查到位置就照距離選最近的那一帶（只有首爾分哪一帶），每天的頭尾從那裡算（RadishCore 的 hotelPt）。查不到照舊只記名字。
// 查法跟自己加一站一樣：打字的候選是 AddPlaceLookup，貼連結是 LinkPaste。住宿沒查到位置時連結不會留，所以字也不講會留。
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
        name: String, baseName: String, city: CityInfo, onPick: @escaping (String, StaySpot?) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.startName = name
        self.baseName = baseName
        self.city = city
        self.onPick = onPick
        self.onClose = onClose
    }

    private var pack: Bool {
        return cityHasPack(city.key)  // city-ok: 只換說明的字，查住宿每個城市都有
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
