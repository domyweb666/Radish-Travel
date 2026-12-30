// 移到別天或別的時段（S07，線框 .uiux/03-線框/線框/A6-Move）：半頁。2026-12-25 叫過「移到別天、換順序」，
// 2026-12-26 改回來：同一個時段裡的先後在「調整這天」的「排順序」（OrderDaySheet.swift）排，這裡排不了。
// 從改這一站（StopMenuSheet）、一站頁、這天有站不開那一塊打開。
// 每一天一列、上午下午晚上三格，
// 在路上的時段不能選；旅途中已經過了的時段也不能選（格子寫「已經過了」，規則在 moveItem 也擋），這一站現在在的那一格寫「現在在這」。
// 排了站的格子寫站名，放不下就截短；不只一站的下面加「等 N 站」（2026-12-25 新手走查：只寫「2 站」看不出是哪幾站）。
// 這一站那天不開、那個時段不開，格子裡都寫「不開」，選了下面寫為什麼，不擋。
// 「不開」寫在別站的名字下面，會看成別站不開：有這種格子時，最上面一行講明說的是要移的這一站。
// 這一站現在排的時候不開、手機算得出修法（stopFix）：打開就先選好那一格，格子寫「建議」，下面寫為什麼（手機算的）。
// 選好一格，下面寫那格現在排了誰、從前一站或住的地方過去多遠（估）；移過去那天會太滿就先講。
// 選的那格剛好一站，多一顆「跟某站對調」（RadishCore/PlanEdits.swift 的 swapStops）。
// 移過去、對調之後關掉，提示條帶復原。右上角有關閉，下面不另外放取消。
// 開法：sheets.open(.move(id:))。原本是 mobile/src/sheets/StopSheet.tsx 的 move 那一面（Sheets/StopSheetParts.swift 的 StopSheetMove）。
import SwiftUI

/// 選到的那一格
struct MoveTarget: Equatable {
    var day: Int
    var part: Part
}

/// 這一站那天不開的原因
private func moveClosed(_ trip: Trip, _ id: String, _ day: Int) -> String? {
    return closedOnTripDay(trip.start, day, id, closedByFacts)
}

struct MoveSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    /// 還沒選是 nil：「移過去」不能按
    @State private var to: MoveTarget?
    @Environment(\.dynamicTypeSize) private var typeSize
    private let id: String

    init(id: String) {
        self.id = id
    }

    /// 旅途中的現在；出發前、回來後是 nil。它之前的時段不能選
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    var body: some View {
        Group {
            if let trip = store.s.trip, let found = findItem(trip, id) {
                page(trip, found)
            } else {
                gone
            }
        }
        .onAppear {
            preselect()
        }
        .onChange(of: store.s.trip?.id) { (_: String?, _: String?) in
            // 半頁開著的時候換了一趟：選的那一格是上一趟的，重選
            to = nil
        }
        .sheetHeights(detents)
    }

    /// 輔助使用的大字：一開就是整張高，格子才看得到幾列
    private var detents: Set<PresentationDetent> {
        if typeSize.isAccessibilitySize { return [.large] }
        return [.fraction(0.82), .large]  // domy-ignore: A6 是 0.7，五天的格子放不下，加高
    }

    /// 這一站剛被拿掉或換掉了（例：用講的改掉了）
    private var gone: some View {
        SheetScaffold("移到別天或別的時段", onClose: { sheets.close() }) {
            DomyText("這一站不在這趟裡了，可能剛被拿掉或換掉。", .body, tone: .secondary)
        }
    }

    /// 手機算好的修法那一格。這一站沒出狀況、算不出來是 nil
    private func suggested(_ trip: Trip) -> MoveTarget? {
        guard let fix = stopFix(trip, id, now) else { return nil }
        return MoveTarget(day: fix.day, part: fix.part)
    }

    /// 打開時還沒選：算得出修法就先選好那一格
    private func preselect() {
        guard to == nil, let trip = store.s.trip else { return }
        to = suggested(trip)
    }

    private func page(_ trip: Trip, _ found: Found) -> some View {
        // 輔助使用的大字標題放不下站名，會被切：標題寫短的，站名寫在下面那塊
        let big: Bool = typeSize.isAccessibilitySize
        let fix: StopFix? = stopFix(trip, id, now)
        let hint: MoveTarget? = fix.map { (f: StopFix) -> MoveTarget in MoveTarget(day: f.day, part: f.part) }
        return SheetScaffold(big ? "移到別天或別的時段" : "把「\(found.it.n)」移到", scroll: false, onClose: { sheets.close() }) {
            ScrollView {
                MoveGrid(trip: trip, from: found, to: to, hint: hint, now: now) { (next: MoveTarget) -> Void in
                    Haptic.select()
                    to = next
                }
                .padding(.vertical, T.Space.s1)
            }
            // 天數多、字放大的時候放不下：打開時捲軸閃一下，看得出可以捲
            .scrollIndicators(.visible)
            .scrollIndicatorsFlash(onAppear: true)
            MoveSummary(
                trip: trip, base: store.s.settings, it: found.it, from: found.s, to: to, fix: fix, named: big)
            actions(trip, found)
        }
    }

    /// 選的那一格剛好一站、兩邊都還能動：可以直接跟它對調
    private func swapMate(_ trip: Trip, _ found: Found) -> Stop? {
        guard let to, let si = slotAt(trip, to.day, to.part) else { return nil }
        let items: [Stop] = trip.slots[si].items
        guard items.count == 1, let other = items.first else { return nil }
        return canSwapStops(trip, found.it.id, other.id, now) ? other : nil
    }

    private func actions(_ trip: Trip, _ found: Found) -> some View {
        let mate: Stop? = swapMate(trip, found)
        // 字級放大時兩顆放不下，改成一顆一列
        return PairLayout(spacing: T.Space.s2) {
            DomyButton(to == nil ? "先選一個時段" : "移過去", disabled: to == nil, fullWidth: true) {
                move(found.it)
            }
            .accessibilityIdentifier("move-go")
            if let mate {
                DomyButton("跟\(mate.n)對調", variant: .secondary, fullWidth: true) {
                    swap(found.it, mate)
                }
                .accessibilityIdentifier("move-swap")
            }
        }
    }

    private func move(_ it: Stop) {
        guard let to else { return }
        let stopId: String = id
        let name: String = it.n
        let words: KindWords = kindWords(it.c)
        let day: Int = to.day
        let part: Part = to.part
        // 按下那一刻的現在：半頁開著的時候那個時段過了，就不移
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let err: String? = moveItem(&trip, stopId, day, part, at)
            d.trip = trip
            if let err { return err }
            // 只講移去的那一天：別天本來就太滿的，跟這一步沒關係
            var done: String = "「\(name)」移到第 \(day) 天\(PART[need: part])了。"
            if let why = moveClosed(trip, stopId, day) {
                done += "那天它\(words.shut)：" + fullStop(why)
            } else if let why = tripPartShut(trip, stopId, day, part) {
                done += fullStop(why)
            }
            if bigCount(trip, day) > 2 { return done + "那天現在排太滿，會很累。" }
            return done
        }
        sheets.close()
    }

    /// 跟選的那一格裡的那一站對調：一步做完，可以復原
    private func swap(_ it: Stop, _ mate: Stop) {
        let stopId: String = id
        let mateId: String = mate.id
        let name: String = it.n
        let mateName: String = mate.n
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let before: Trip = trip
            if let err = swapStops(&trip, stopId, mateId, at) { return err }
            d.trip = trip
            var done: String = "「\(name)」跟「\(mateName)」對調了。"
            if let a = findItem(trip, stopId), let b = findItem(trip, mateId) {
                done = "「\(name)」跟「\(mateName)」對調了：「\(name)」到第 \(a.s.day) 天\(PART[need: a.s.part])，"
                done += "「\(mateName)」到第 \(b.s.day) 天\(PART[need: b.s.part])。"
            }
            // 換了天或時段，可能排到不開的時候
            return done + closedTail(before, trip)
        }
        sheets.close()
    }
}

/// 天數 × 三個時段的格子
private struct MoveGrid: View {
    let trip: Trip
    let from: Found
    let to: MoveTarget?
    /// 手機建議的那一格（stopFix）。沒有是 nil
    let hint: MoveTarget?
    /// 旅途中的現在。它之前的時段不能選
    let now: TripNow?
    let onPick: (MoveTarget) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private var days: [Int] {
        Array(stride(from: 1, through: trip.days, by: 1))
    }

    /// 輔助使用的大字：天數自己一行在上面，三格分整張的寬，時段寫進格子裡
    private var big: Bool {
        return typeSize.isAccessibilitySize
    }

    var body: some View {
        VStack(alignment: .leading, spacing: big ? T.Space.s5 : T.Space.s2) {
            if anyShut {
                placeText("紅字說的是「\(from.it.n)」那時候不開。", .footnote, tone: .secondary)
                    .accessibilityIdentifier("move-shut-note")
            }
            if !big {
                header
            }
            ForEach(days, id: \.self) { (d: Int) in
                dayRow(d)
            }
        }
    }

    /// 有沒有哪一格寫著「不開」。在路上、已經過了的格子不寫，不算
    private var anyShut: Bool {
        return days.contains { (d: Int) -> Bool in
            PARTS.contains { (p: Part) -> Bool in
                let cell: MoveCellState = state(d, p)
                if cell == .off || cell == .past { return false }
                return shutText(d) != nil || tripPartShut(trip, from.it.id, d, p) != nil
            }
        }
    }

    private var header: some View {
        HStack(spacing: T.Space.s2) {
            labelColumn {
                Color.clear
                    .frame(width: 0, height: 0)
            }
            ForEach(PARTS, id: \.self) { (p: Part) in
                DomyText(PART[need: p], .footnote, tone: .secondary, align: .center)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private func dayRow(_ d: Int) -> some View {
        if big {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                dayLabel(d)
                // 字會換行，三格照最高的那格一樣高
                HStack(spacing: T.Space.s2) {
                    cells(d)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            // 站名有一行有兩行，三格照最高的那格一樣高
            HStack(spacing: T.Space.s2) {
                labelColumn {
                    dayLabel(d)
                }
                cells(d)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func cells(_ d: Int) -> some View {
        return ForEach(PARTS, id: \.self) { (p: Part) in
            MoveCell(
                state: state(d, p), day: d, part: p, name: from.it.n, shut: shutText(d),
                partShut: tripPartShut(trip, from.it.id, d, p),
                suggested: hint == MoveTarget(day: d, part: p)
            ) {
                onPick(MoveTarget(day: d, part: p))
            }
        }
    }

    /// 最前面那一欄。每一列都疊著全部的天數（看不見的），寬度照最長的那個，日期不會被切、三格一樣寬
    private func labelColumn<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        return ZStack(alignment: .leading) {
            ZStack(alignment: .leading) {
                ForEach(days, id: \.self) { (d: Int) in
                    dayLabel(d)
                }
            }
            .frame(height: 0)
            .hidden()
            content()
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    /// 這一天整天都過了（晚上也過了）：不用再講那天開不開
    private func dayGone(_ d: Int) -> Bool {
        return slotPast(now, d, .eve)
    }

    /// 那天整天不開，給旁白念的。有開、整天都過了是 nil
    private func shutText(_ d: Int) -> String? {
        if dayGone(d) { return nil }
        guard let why = moveClosed(trip, from.it.id, d) else { return nil }
        return "這天\(kindWords(from.it.c).shut)：\(why)"
    }

    private func dayLabel(_ d: Int) -> some View {
        return VStack(alignment: .leading, spacing: 0) {
            // 不開寫在「第幾天」旁邊，列才不會變高。字放大時排不下，改成三行；輔助使用的大字整張寬，排成一行
            if big {
                TagRow {
                    dayText(d)
                    dateText(d)
                    offText(d)
                }
            } else if typeSize > DynamicTypeSize.xLarge {
                dayText(d)
                dateText(d)
                offText(d)
            } else {
                HStack(spacing: T.Space.s1) {
                    dayText(d)
                    offText(d)
                }
                dateText(d)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func dayText(_ d: Int) -> some View {
        return DomyText("第 \(d) 天", .subheadline, weight: .semibold, lines: 1)
    }

    private func dateText(_ d: Int) -> some View {
        return DomyText(fmtDay(addDays(trip.start, d - 1)), .caption, tone: .secondary, lines: 1)
    }

    @ViewBuilder
    private func offText(_ d: Int) -> some View {
        if !dayGone(d), moveClosed(trip, from.it.id, d) != nil {
            DomyText(kindWords(from.it.c).off, .caption, tone: .destructive, lines: 1)
        }
    }

    private func state(_ d: Int, _ p: Part) -> MoveCellState {
        guard let si = slotAt(trip, d, p) else { return .off }
        if si == from.si { return .here }
        if slotPast(now, d, p) { return .past }
        let names: [String] = trip.slots[si].items.map { (x: Stop) -> String in x.n }
        let picked: Bool = to == MoveTarget(day: d, part: p)
        return .open(names: names, picked: picked)
    }
}

private enum MoveCellState: Equatable {
    /// 在路上，不能選
    case off
    /// 這一站現在在的那一格
    case here
    /// 旅途中已經過了的時段，不能選
    case past
    /// names 是那一格現在排的站，照順序。空的是空著
    case open(names: [String], picked: Bool)
}

/// 一格。選到的用粗框加勾（A6 畫的時候定的），實心底留給「移過去」
private struct MoveCell: View {
    let state: MoveCellState
    let day: Int
    let part: Part
    /// 要移的那一站的站名。念「不開」的時候要講是它
    let name: String
    /// 這一站那天整天不開。那一列前面寫了，格子裡也多一行「不開」；格子照樣能選
    let shut: String?
    /// 只有這個時段不開。格子裡多一行「不開」，選了下面寫為什麼
    let partShut: String?
    /// 手機建議移到這一格。格子裡多一行「建議」
    let suggested: Bool
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    /// 輔助使用的大字沒有上面那排時段，時段寫進格子裡
    private var showsPart: Bool {
        return typeSize.isAccessibilitySize
    }

    /// 那一格現在排的站。不能選的格子不寫
    private var names: [String] {
        if case .open(let list, _) = state { return list }
        return []
    }

    /// 站名最多兩行，字放大時三行，再長就截短。其他的字放大時一行放不下「現在在這」，准換行
    private var titleLines: Int? {
        if !names.isEmpty { return typeSize > DynamicTypeSize.xLarge ? 3 : 2 }
        return typeSize > DynamicTypeSize.xLarge ? nil : 1
    }

    private var title: String {
        switch state {
        case .off: return "在路上"
        case .here: return "現在在這"
        case .past: return "已經過了"
        case .open(let list, _): return list.first ?? "空著"
        }
    }

    /// 念給 VoiceOver 的：站名全部念，不截短
    private var spokenNames: String {
        if names.isEmpty { return "空著" }
        let all: String = names.joined(separator: "、")
        return names.count == 1 ? all : "\(all)，共 \(names.count) 站"
    }

    private var picked: Bool {
        if case .open(_, let p) = state { return p }
        return false
    }

    /// 那天整天不開、或這個時段不開：格子裡都寫「不開」
    private var showsShut: Bool {
        return (partShut != nil || shut != nil) && state != .off && state != .past
    }

    private var showsHint: Bool {
        return suggested && enabled && !showsShut
    }

    /// 在路上、已經過了：灰掉不能選
    private var dimmed: Bool {
        return state == .off || state == .past
    }

    private var enabled: Bool {
        if case .open = state { return true }
        return false
    }

    private var a11y: String {
        let at: String = "第 \(day) 天\(PART[need: part])"
        let why: String = (shut ?? partShut).map { (x: String) -> String in "，「\(name)」\(x)" } ?? ""
        switch state {
        case .off: return "\(at)，在路上，不能選"
        case .here: return "\(at)，這一站現在在這" + why
        case .past: return "\(at)，已經過了，不能選"
        case .open:
            let hintWord: String = showsHint ? "，手機建議這一格" : ""
            return "\(at)，\(spokenNames)" + why + hintWord + (picked ? "，選了" : "")
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous)
        Button(action: steady(action)) {
            VStack(spacing: 0) {
                if showsPart {
                    DomyText(PART[need: part], .caption, tone: dimmed ? .disabled : .secondary, lines: 1)
                }
                HStack(spacing: T.Space.s1) {
                    if picked {
                        Image(systemName: "checkmark")
                            .font(T.TypeScale.footnote.font.weight(.bold))
                            .foregroundStyle(C.strong)
                            .accessibilityHidden(true)
                    }
                    DomyText(
                        cardNameGlued(title), enabled && names.isEmpty ? .subheadline : .footnote, tone: tone,
                        weight: picked ? .bold : nil, lines: titleLines, align: .center)
                }
                if names.count > 1 {
                    DomyText("等 \(names.count) 站", .caption, tone: .secondary, lines: 1)
                }
                if showsShut {
                    DomyText("不開", .caption, tone: .destructive, lines: 1)
                } else if showsHint {
                    DomyText("建議", .caption, tone: .strong, lines: 1)
                }
            }
            .padding(.vertical, showsPart ? T.Space.s2 : T.Space.s1)
            .padding(.horizontal, T.Space.s1)
            .frame(maxWidth: .infinity, minHeight: T.Size.button, maxHeight: .infinity)
            .background(fill, in: shape)
            .overlay(shape.strokeBorder(border, lineWidth: picked ? T.Size.hairline * 2 : T.Size.hairline))
            .contentShape(shape)
        }
        .buttonStyle(PressStyle())
        .disabled(!enabled)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(a11y)
        .accessibilityAddTraits(picked ? [.isButton, .isSelected] : [.isButton])
        .accessibilityIdentifier("move-\(day)-\(part.rawValue)")
    }

    private var tone: TextTone {
        switch state {
        case .off, .past: return .disabled
        case .here: return .primary
        case .open: return picked ? .strong : .primary
        }
    }

    private var fill: Color {
        switch state {
        case .off, .past: return C.surfaceMuted
        case .here: return C.soft
        case .open: return C.surface
        }
    }

    private var border: Color {
        if picked { return C.strong }
        return dimmed ? Color.clear : C.controlBorder
    }
}

/// 格子下面那一塊，一直都在。還沒選：這一站現在在哪。選了：那格現在排了誰、從哪裡過去多遠（估）、
/// 是不是手機建議的、那天或那個時段開不開、移過去會不會太滿
private struct MoveSummary: View {
    let trip: Trip
    /// 平常的我。走路上限、住哪一帶照這趟實際拿來排的算
    let base: Settings
    let it: Stop
    let from: Slot
    let to: MoveTarget?
    /// 手機算好的修法。選的就是那一格時寫為什麼
    let fix: StopFix?
    /// 標題沒寫站名（輔助使用的大字）：這裡補上
    let named: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            if let to {
                // 輔助使用的大字標題沒寫站名：打開就先選好建議那一格的時候，這裡也要看得到是哪一站
                if named {
                    placeText(hereLine, .footnote, tone: .secondary)
                }
                placeText(whoLine(to), .subheadline)
                placeText(moveFromText(moveFrom(trip, base, it.id, to.day, to.part)), .footnote, tone: .secondary)
                if let fix, fix.day == to.day, fix.part == to.part {
                    placeText("建議這一格：\(fix.why)（手機算的）", .footnote, tone: .secondary)
                }
                if let why = moveClosed(trip, it.id, to.day) {
                    placeText("這天\(kindWords(it.c).shut)：\(why)", .subheadline, tone: .destructive)
                } else if let why = tripPartShut(trip, it.id, to.day, to.part) {
                    placeText(why, .subheadline, tone: .destructive)
                } else if let said = tipShutLine(trip, it, to.day) {
                    // 資料包查不到公休的站：須知（AI 估的）寫那天星期幾休，提醒一句，不擋（RadishCore/TipShut.swift）
                    placeText(said, .subheadline, tone: .destructive)
                }
                if let warn = tooMany(to) {
                    placeText(warn, .subheadline, tone: .destructive)
                }
            } else {
                placeText(hereLine, .subheadline, tone: .secondary)
            }
        }
        .padding(.vertical, T.Space.s2 + T.Space.s1 / 2)
        .padding(.horizontal, T.Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.surfaceMuted, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(mark)
    }

    /// 還沒選的時候：「現在在第 2 天上午。」
    private var hereLine: String {
        let name: String = named ? "「\(it.n)」" : ""
        return "\(name)現在在第 \(from.day) 天\(PART[need: from.part])。"
    }

    /// 「第 3 天上午：北村韓屋村」，空的寫「空著」
    private func whoLine(_ to: MoveTarget) -> String {
        let head: String = "第 \(to.day) 天\(PART[need: to.part])："
        guard let si = slotAt(trip, to.day, to.part) else { return head + "在路上" }
        let names: [String] = trip.slots[si].items.map { (x: Stop) -> String in x.n }
        return head + (names.isEmpty ? "空著" : names.joined(separator: "、"))
    }

    /// 整塊併成一個念，識別碼要掛在整塊上：選了那天不開、那個時段不開的，各自一個
    private var mark: String {
        guard let to else { return "move-summary" }
        if moveClosed(trip, it.id, to.day) != nil { return "move-closed" }
        if tripPartShut(trip, it.id, to.day, to.part) != nil { return "move-part-closed" }
        return "move-summary"
    }

    /// 這一站是主要景點（自己加的不算）、移到別天，那天主要景點會超過 2 個
    private func tooMany(_ to: MoveTarget) -> String? {
        if !isBig(it) || to.day == from.day { return nil }
        let after: Int = bigCount(trip, to.day) + 1
        if after <= 2 { return nil }
        return "移過去之後第 \(to.day) 天會排太滿，會很累。還是可以移。"
    }
}
