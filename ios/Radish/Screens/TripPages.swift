// 檢查這趟、須知、花費三頁，和放它們的旅程須知分頁（GuideScreen）。原本是「行前」分頁的四段（.uiux/02-流程-暫定.md 5-4）。
// 2026-12-10 起它們是旅程須知分頁的四段；別處（今日、一站頁）要直接打開一段時還是可以推進單獨那一頁。
// 裡面的內容沿用 PrepBefore、PrepThere、PrepBack、PrepCost；這個檔只放外框和「按天」那一段。
// 2026-12-15（.uiux/07-實用與體驗 P7）：「按天」改成整趟一路列下去、旅途中今天排最前，不再有第三排天數分頁；
// 沒有這趟時旅程須知先開「須知」，上面一顆「開一趟」。
// 同一層的第四頁「代購」在 ErrandsScreen.swift。
// 線框：.uiux/03-線框/線框/Check.dc.html、Notes.dc.html、A18-Cost.dc.html
import SwiftUI

/// 沒有這趟時的空白頁（從開一趟那頁進來、或這趟剛收起來）。代購（ErrandsScreen.swift）也用這個
struct NoTrip: View {
    @Environment(Nav.self) private var nav
    let message: String

    var body: some View {
        DomyEmptyState(
            icon: IconPaths.tabTrip,
            title: "還沒有這趟",
            message: message,
            actionTitle: "開一趟",
            action: { nav.show(.trip) }
        )
    }
}

/* ---------- 檢查這趟 ---------- */

/// 檢查這趟：要先訂的、提醒、要辦的事、行李、不能帶進韓國的（S11）
struct CheckScreen: View {
    @Environment(AppStore.self) private var store
    /// true 是放在旅程須知分頁裡（上面是切換，不畫大標題）
    private let embedded: Bool

    init(embedded: Bool = false) {
        self.embedded = embedded
    }

    var body: some View {
        if embedded {
            inner
        } else {
            Screen("檢查這趟") {
                inner
            }
        }
    }

    @ViewBuilder private var inner: some View {
        // 還有幾天出發、還剩什麼，寫在 PrepBefore 最上面那張卡
        if store.s.trip != nil {
            PrepBefore()
        } else {
            NoTrip(message: "排好一趟之後，這裡會列出要先訂的、要辦的事和行李。")
        }
    }
}

/* ---------- 須知 ---------- */

enum NotesPart: Hashable {
    case there, day, back
}

/// 須知：在當地、按天（整趟一路列下去）、回程（S13）。沒有這趟時只有在當地、回程
struct NotesScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    /// nil 是還沒點過：照這趟走到哪決定先開哪一段
    @State private var picked: NotesPart?
    /// true 是放在旅程須知分頁裡（不畫大標題）
    private let embedded: Bool

    init(embedded: Bool = false) {
        self.embedded = embedded
    }

    private var today: Int? {
        if case .trip(let d)? = store.phase { return d }
        return nil
    }

    /// 還沒出發先看在當地；旅途中看今天那幾站；最後一天和回來之後看回程
    private var auto: NotesPart {
        guard store.s.trip != nil, let phase = store.phase else { return .there }
        switch phase {
        case .plan:
            return .there
        case .trip(let d):
            return d >= (store.s.trip?.days ?? 0) ? .back : .day
        case .done:
            return .back
        }
    }

    private var part: NotesPart {
        let p: NotesPart = picked ?? auto
        if p == .day && store.s.trip == nil { return .there }
        return p
    }

    private var options: [(NotesPart, String)] {
        if store.s.trip == nil {
            return [(NotesPart.there, "在當地"), (NotesPart.back, "回程")]
        }
        return [(NotesPart.there, "在當地"), (NotesPart.day, "每天"), (NotesPart.back, "回程")]
    }

    var body: some View {
        if embedded {
            inner
        } else {
            Screen("須知") {
                inner
            }
        }
    }

    @ViewBuilder private var inner: some View {
        if let trip = store.s.trip, !trip.hasPack {
            ownNotes(trip)
        } else {
            packNotes
        }
    }

    /// 沒有整理好資料的城市：在當地、回程都是韓國的，不放，直說沒有。哪一站有須知才列那一天
    @ViewBuilder
    private func ownNotes(_ trip: Trip) -> some View {
        DomyText("\(NO_PACK_TEXT)。", .body, tone: .secondary)
            .accessibilityIdentifier("notes-no-pack")
        let days: [Int] = dayOrder(trip).filter { (d: Int) -> Bool in
            let date: String = addDays(trip.start, d - 1)
            return dayStops(trip, d).contains { (x: Found) -> Bool in tipOf(x.it, on: date) != nil }
        }
        ForEach(days, id: \.self) { (d: Int) in
            daySection(trip, d)
        }
    }

    @ViewBuilder private var packNotes: some View {
        if store.s.trip == nil {
            startBanner
        }
        Segmented(value: part, options: options) { (next: NotesPart) in
            if next != part { Haptic.select() }
            picked = next
        }
        switch part {
        case .there:
            PrepThere()
        case .day:
            if let trip = store.s.trip {
                byDay(trip)
            }
        case .back:
            PrepBack()
        }
    }

    /// 沒有這趟：須知照樣看得到，上面一顆「開一趟」切到這趟分頁（那裡就是開一趟的表單）
    private var startBanner: some View {
        Banner("還沒有這趟。排好之後，這裡會多出每天那幾站要注意的事。", actionTitle: "開一趟") {
            nav.show(.trip)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("notes-start")
    }

    /// 天的順序：旅途中從今天排到最後一天，前面過了的幾天接在後面；不在旅途中就從第 1 天
    private func dayOrder(_ trip: Trip) -> [Int] {
        let all: [Int] = Array(1...max(1, trip.days))
        guard let now = today, now > 1, now <= trip.days else { return all }
        return Array(all[(now - 1)...]) + Array(all[..<(now - 1)])
    }

    private func dayTitle(_ trip: Trip, _ day: Int) -> String {
        let head: String = "第 \(day) 天・\(fmtDay(addDays(trip.start, day - 1)))"
        return day == today ? head + "・今天" : head
    }

    /// 整趟一路列下去，一天一段。沒排站的日子（在路上、留白）不列
    @ViewBuilder
    private func byDay(_ trip: Trip) -> some View {
        let days: [Int] = dayOrder(trip).filter { (d: Int) -> Bool in !dayStops(trip, d).isEmpty }
        if days.isEmpty {
            DomyEmptyState(title: "這趟還沒有排站", message: "排了站之後，每一站要注意的事會列在這裡。")
        } else {
            ForEach(days, id: \.self) { (d: Int) in
                daySection(trip, d)
            }
        }
    }

    private func daySection(_ trip: Trip, _ day: Int) -> some View {
        let stops: [Found] = dayStops(trip, day)
        let date: String = addDays(trip.start, day - 1)
        let footer: String? = tipsFooter(stops.map { (x: Found) -> Stop in x.it }, on: date)
        return DomySection(dayTitle(trip, day), footer: footer) {
            ForEach(stops, id: \.it.id) { (x: Found) in
                let tip: (text: String, status: FactStatus, extra: String?)? = tipOf(x.it, on: date)
                NoteRow(
                    meta: PART[need: x.s.part], name: x.it.n, tip: tip?.text,
                    tipUnchecked: tip?.status == FactStatus.none, extra: tip?.extra
                ) {
                    nav.push(.stop(id: x.it.id))
                }
                .accessibilityIdentifier("note-row-\(x.it.id)")
            }
        }
    }
}

/// 按天的一列：時段、站名、那一站的須知（沒有須知就只有站名）。點了打開那一站
private struct NoteRow: View {
    let meta: String
    let name: String
    let tip: String?
    /// 須知那句還沒核對（資料包原本那句）：句尾標出來，才知道下面那行講的是哪一站
    let tipUnchecked: Bool
    /// 還沒核對的另一句。沒有是 nil
    let extra: String?
    let action: () -> Void

    private var tipText: String? {
        guard let tip, !tip.isEmpty else { return nil }
        return tipUnchecked ? "\(tip)（還沒查過）" : tip
    }

    private var extraText: String? {
        guard let extra, !extra.isEmpty else { return nil }
        return "\(extra)（還沒查過）"
    }

    private var spoken: String {
        var out: [String] = [meta, name]
        if let tipText { out.append(tipText) }
        if let extraText { out.append(extraText) }
        return out.joined(separator: "，")
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(meta, .footnote, tone: .secondary)
                    DomyText(name, .headline)
                    if let tipText {
                        DomyText(tipText, .subheadline, tone: .secondary)
                    }
                    if let extraText {
                        DomyText(extraText, .subheadline, tone: .secondary)
                    }
                }
                .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isButton)
    }
}

/* ---------- 花費 ---------- */

/// 花費：每人大概花多少（估）、換算、記一筆（S14）。從更多進來，旅途中也從下一站卡下面進來
struct CostScreen: View {
    @Environment(AppStore.self) private var store
    /// true 是放在旅程須知分頁裡（不畫大標題）
    private let embedded: Bool

    init(embedded: Bool = false) {
        self.embedded = embedded
    }

    var body: some View {
        if embedded {
            inner
        } else {
            Screen("花費") {
                inner
            }
        }
    }

    @ViewBuilder private var inner: some View {
        if store.s.trip != nil {
            PrepCost()
        } else {
            NoTrip(message: "排好一趟之後，這裡會有每人大概要花多少，和換算。")
        }
    }
}

/* ---------- 旅程須知（分頁） ---------- */

/// 旅程須知分頁上面那一排切換
enum GuidePart: String, Hashable {
    case check, notes, errands, cost
}

/// 旅程須知（分頁最上層）：檢查這趟、須知、代購、花費放在同一欄，上面切換。
/// 2026-12-10 多米改版清單第 3 項：「檢查這趟，須知，代購，要自己一個選單」。原本是這趟標題下面的三顆入口
struct GuideScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav

    /// 沒點過時照這趟走到哪決定：還沒出發先看檢查這趟，旅途中看須知，回來之後看花費。
    /// 沒有這趟先開須知（在當地、回程不用有這趟也看得到），其他三段是空的
    private var auto: GuidePart {
        if store.s.trip == nil { return .notes }
        switch store.phase {
        case .trip?: return .notes
        case .done?: return .cost
        default: return .check
        }
    }

    private var part: GuidePart {
        return nav.guidePart ?? auto
    }

    private let options: [(GuidePart, String)] = [
        (GuidePart.check, "檢查這趟"), (GuidePart.notes, "須知"), (GuidePart.errands, "幫買"), (GuidePart.cost, "花費"),
    ]

    var body: some View {
        Screen("旅程須知", actions: { TopActions() }) {
            Segmented(value: part, options: options) { (next: GuidePart) in
                if next != part { Haptic.select() }
                nav.guidePart = next
            }
            .accessibilityIdentifier("guide-parts")
            switch part {
            case .check:
                CheckScreen(embedded: true)
            case .notes:
                NotesScreen(embedded: true)
            case .errands:
                ErrandsScreen(embedded: true)
            case .cost:
                CostScreen(embedded: true)
            }
        }
    }
}
