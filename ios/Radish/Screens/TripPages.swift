// 準備分頁（GuideScreen），和從它推進去的幾頁：行李箱那一頁、當地須知、回程和退稅、花費。原本是「行前」分頁的四段（.uiux/02-流程-暫定.md 5-4）。
// 2026-12-10 起它們是旅程須知分頁上面切換的四段。
// 2026-12-24 介面重新規劃片 1（.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 Prep）：分頁改叫「準備」，四段切換拿掉，
// 改成一頁：還有幾天出發、先辦這幾件、下面五列各推進一頁。別處（今日、這趟、一站頁）照舊可以直接推進單獨那一頁。
// 裡面的內容沿用 PrepBefore、PrepThere、PrepBack、PrepCost；這個檔只放外框和「按天」那一段。
// 2026-12-15（.uiux/07-實用與體驗 P7）：「按天」改成整趟一路列下去、旅途中今天排最前，不再有第三排天數分頁。
// 「代購」那一頁在 ErrandsScreen.swift。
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

/* ---------- 行李箱那一頁 ---------- */

/// 行李箱那一頁：打開的箱子、要先訂的、提醒、要辦的事、行李、不能帶進韓國的（S11）。準備的「行李箱」那一列進來。
/// 標題 2026-12-25 從「檢查這趟」改成「行李箱」，跟那一列同一個字（多米定）
struct CheckScreen: View {
    @Environment(AppStore.self) private var store
    /// 打開時捲到哪一條。nil 是停在頁頂
    private let focus: String?
    /// 外框（Screen）在這個值變了才捲，所以進來之後才放
    @State private var target: String? = nil

    init(focus: String? = nil) {
        self.focus = focus
    }

    var body: some View {
        Screen("行李箱", scrollTo: target) {
            // 還有幾天出發、要不要提醒，寫在 PrepBefore 最上面那張卡
            if store.s.trip != nil {
                PrepBefore(focus: focus)
                if store.phase != Phase.done, let trip = store.s.trip {
                    OwnCheckAdd()
                    if !entryOver(trip, store.phase) {
                        EntryLinks(trip: trip)
                    }
                }
            } else {
                NoTrip(message: "排好一趟之後，這裡會列出要先訂的、要辦的事和行李。")
            }
        }
        .task {
            await jump()
        }
    }

    /// 只捲一次：從官方頁、別頁回來時留在原本看的地方
    private func jump() async {
        guard let focus, target == nil else { return }
        try? await Task.sleep(for: .seconds(T.Motion.transition))
        if Task.isCancelled { return }
        target = prepCheckAnchor(focus)
    }
}

/* ---------- 當地須知 ---------- */

enum NotesPart: Hashable {
    case there, day
}

/// 當地須知：在當地、按天（整趟一路列下去）（S13）。沒有這趟時只有在當地。
/// 回程那一段 2026-12-24 搬出去自己一頁（BackScreen），準備有自己一列
struct NotesScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    /// nil 是還沒點過：照這趟走到哪決定先開哪一段
    @State private var picked: NotesPart?

    private var today: Int? {
        if case .trip(let d)? = store.phase { return d }
        return nil
    }

    /// 旅途中先看今天那幾站；還沒出發、回來之後看在當地
    private var auto: NotesPart {
        guard store.s.trip != nil, let phase = store.phase else { return .there }
        switch phase {
        case .plan:
            return .there
        case .trip:
            return .day
        case .done:
            return .there
        }
    }

    private var part: NotesPart {
        let p: NotesPart = picked ?? auto
        if p == .day && store.s.trip == nil { return .there }
        return p
    }

    private let options: [(NotesPart, String)] = [(NotesPart.there, "在當地"), (NotesPart.day, "按天")]

    var body: some View {
        Screen("當地須知") {
            if let trip = store.s.trip, !trip.hasPack {  // city-ok: 在當地、回程的內容是韓國的，別的城市列自己的須知
                ownNotes(trip)
            } else {
                packNotes
            }
        }
    }

    /// 首爾以外：緊急電話、插座、入境要填的照國家列（LocalNotes），沒整理的國家直說沒有。哪一站有須知才列那一天
    @ViewBuilder
    private func ownNotes(_ trip: Trip) -> some View {
        LocalNotes(trip: trip)
        let days: [Int] = dayOrder(trip).filter { (d: Int) -> Bool in dayHasTip(trip, d) }
        ForEach(days, id: \.self) { (d: Int) in
            daySection(trip, d)
        }
    }

    /// 沒有這趟就只有在當地一段，不放切換
    @ViewBuilder private var packNotes: some View {
        if let trip = store.s.trip {
            Segmented(value: part, options: options) { (next: NotesPart) in
                if next != part { Haptic.select() }
                picked = next
            }
            switch part {
            case .there:
                PrepThere()
            case .day:
                byDay(trip)
            }
        } else {
            startBanner
            PrepThere()
        }
    }

    /// 沒有這趟：在當地照樣看得到，上面一顆「開一趟」切到這趟分頁（那裡就是開一趟的表單）
    private var startBanner: some View {
        Banner("還沒有這趟。排好之後，這裡會多一段每天那幾站的須知。", actionTitle: "開一趟") {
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
        return tipUnchecked ? "\(tip)（未核對）" : tip
    }

    private var extraText: String? {
        guard let extra, !extra.isEmpty else { return nil }
        return "\(extra)（未核對）"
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
                    DomyText(nameGlued(name), .headline)
                    if let tipText {
                        DomyText(sentenceGlued(tipText), .subheadline, tone: .secondary)
                    }
                    if let extraText {
                        DomyText(sentenceGlued(extraText), .subheadline, tone: .secondary)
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

/* ---------- 回程和退稅 ---------- */

/// 回程和退稅：行李怎麼裝、退稅單怎麼分、伴手禮（PrepBack）。準備的那一列進來，最後一天的今日也從這裡進。
/// 內容是從韓國回來的，沒有整理好資料的城市不放，直說沒有
struct BackScreen: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        Screen("回程和退稅") {
            if let trip = store.s.trip, let line = departLine(trip) {
                Card(tone: .tint) {
                    sentenceText(line, .body)
                        .accessibilityIdentifier("back-depart")
                }
            }
            if let trip = store.s.trip, !trip.hasPack {  // city-ok: 退稅講的是韓國，別的城市直說沒有
                DomyText("\(NO_PACK_TEXT)。", .body, tone: .secondary)
                    .accessibilityIdentifier("back-no-pack")
            } else {
                PrepBack()
            }
        }
    }
}

/* ---------- 花費 ---------- */

/// 花費：每人大概花多少（估）、換算、記一筆（S14）。準備的「花費」那一列進來，旅途中也從一站頁記一筆的地方進來
struct CostScreen: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        Screen("花費") {
            if store.s.trip != nil {
                PrepCost()
            } else {
                NoTrip(message: "排好一趟之後，這裡會有每人大概要花多少，和換算。")
            }
        }
    }
}

/* ---------- 準備（分頁） ---------- */

/// 準備那幾列右邊的字：點進去沒有內容可以看
private let PREP_ROW_BLANK: String = "還沒有資料"

/// 準備最上層的一列：左邊圖示、標題、右邊一小段現在的值、箭頭。
/// 值在右邊一行放不下（字放大）就放到標題下面，不在右邊折成兩行（做法同 SettingsRow）
private struct PrepHomeRow: View {
    /// SF Symbol 的名字
    let symbol: String
    let title: String
    var value: String?
    let action: () -> Void
    /// 圖示那一格的寬，跟著圖示的字級一起放大，字放大後五列的標題還是對齊
    @ScaledMetric(relativeTo: .title3) private var iconWidth: CGFloat = T.Space.s8

    init(_ symbol: String, _ title: String, value: String? = nil, action: @escaping () -> Void) {
        self.symbol = symbol
        self.title = title
        self.value = value
        self.action = action
    }

    @ViewBuilder private var words: some View {
        if let value {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: T.Space.s3) {
                    DomyText(title, .body, lines: 1).fillLeading()
                    DomyText(value, .footnote, tone: .secondary, lines: 1, align: .trailing, numeric: true)
                        .fixedSize(horizontal: true, vertical: false)
                }
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(title, .body).fillLeading()
                    // 「NT$ 25,920（估）」黏成一段，不會斷在 NT$ 後面，「（估）」也不會自己掉到下一行。念的照原字
                    DomyText(prepGlued(value), .footnote, tone: .secondary, numeric: true).fillLeading()
                }
            }
        } else {
            DomyText(title, .body).fillLeading()
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                // 每個圖示寬度不一樣，給同一格寬，標題才對得齊
                Image(systemName: symbol)
                    .font(T.TypeScale.title3.font)
                    .foregroundStyle(C.textPrimary)
                    .frame(minWidth: iconWidth)
                    .accessibilityHidden(true)
                words
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row + T.Space.s2)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(value.map { "\(title)，\($0)" } ?? title)
        .accessibilityAddTraits(.isButton)
    }
}

/// 準備（分頁最上層）：還有幾天出發、先辦這幾件（出發前才有）、下面五列各推進一頁。
/// 2026-12-24 介面重新規劃片 1。原本是旅程須知，檢查這趟（現在的行李箱）、須知、代購、花費四段在上面切換。
/// 旅途中、回來之後同一個版面，沒有要辦的事就不出「先辦這幾件」那一塊（實作分工第 7 節）。
/// 不寫還有幾件沒辦、不寫做了幾成：行李箱只寫放進幾件，代購只寫一共幾樣
struct GuideScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav

    var body: some View {
        Screen("準備", actions: { TopActions() }) {
            if let trip = store.s.trip {
                if let line = headLine {
                    DomyText(line, .subheadline, tone: .secondary, numeric: true)
                        .padding(.top, -T.Space.s4)
                        .accessibilityIdentifier("prep-head")
                }
                // 過了公告期限要再查的最急，排在先辦這幾件前面（prepSteps 不列這幾條）。回來之後不用再查
                if store.phase != Phase.done {
                    PrepLateBanners(trip: trip)
                }
                PrepNextList(trip: trip)
                tripRows(trip)
            } else {
                // 還不知道要去哪：當地須知、回程和退稅的內容是韓國的，不先擺出來（2026-12-27）
                startBanner
            }
        }
    }

    /// 標題下面那一行：還有幾天出發。旅途中寫第幾天，回來之後照實寫回來了
    private var headLine: String? {
        switch store.phase {
        case .plan(let daysToGo)?:
            return daysLeftText(daysToGo)
        case .trip(let day)?:
            return "旅途中第 \(day) 天"
        case .done?:
            return "已經回來了"
        case nil:
            return nil
        }
    }

    /* ---------- 五列 ---------- */

    private func tripRows(_ trip: Trip) -> some View {
        DomySection {
            PrepHomeRow("suitcase", "行李箱", value: bagValue(trip)) {
                nav.push(.check)
            }
            .accessibilityIdentifier("prep-row-bag")
            PrepHomeRow("bag", "代購", value: errandsValue(trip)) {
                nav.push(.errands)
            }
            .accessibilityIdentifier("prep-row-errands")
            PrepHomeRow("info.circle", "當地須知", value: notesValue(trip)) {
                nav.push(.notes)
            }
            .accessibilityIdentifier("prep-row-notes")
            // 在台灣玩沒有回程退稅
            if trip.cityNow.cc != "TW" {
                PrepHomeRow("airplane.arrival", "回程和退稅", value: backValue(trip)) {
                    nav.push(.back)
                }
                .accessibilityIdentifier("prep-row-back")
            }
            PrepHomeRow("banknote", "花費", value: costValue(trip)) {
                nav.push(.cost)
            }
            .accessibilityIdentifier("prep-row-cost")
        }
    }

    private var startBanner: some View {
        Banner("還沒有這趟。排好之後，這裡會列出先辦哪幾件，還有行李箱、代購和花費。", actionTitle: "開一趟") {
            nav.show(.trip)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("prep-start")
    }

    /* ---------- 每一列右邊的字 ---------- */

    /// 「放進 12 件」：只數放進去的，不寫總數。還沒放東西就不寫。
    /// 出發後那一頁不畫箱子，這裡也不寫件數，免得點進去找不到
    private func bagValue(_ trip: Trip) -> String? {
        let phase: Phase = phaseOf(trip.start, trip.days, store.today, store.s.debugDay)
        guard case .plan = phase else { return nil }
        let count: Int = suitcaseOf(trip, store.s.checks).items.count
        return count > 0 ? "放進 \(count) 件" : nil
    }

    /// 「3 樣」：清單上一共幾樣，不寫還差幾樣。全買到了寫「都買到了」，跟代購那一頁最上面同一句。沒有東西就不寫
    private func errandsValue(_ trip: Trip) -> String? {
        let list: [Errand] = trip.errands ?? []
        if list.isEmpty { return nil }
        return errandsLeft(list) == 0 ? "都買到了" : "\(list.count) 樣"
    }

    /// 點進去只有「還沒有整理好的資料」那一句的，在外面就先講。查過那個國家、或哪一站有須知就不寫
    private func notesValue(_ trip: Trip) -> String? {
        if localFacts(trip.cityNow.cc) != nil { return nil }
        if trip.hasPack || tripHasTip(trip) { return nil }  // city-ok: 只多寫還沒有資料，點進去照舊
        return PREP_ROW_BLANK
    }

    private func backValue(_ trip: Trip) -> String? {
        return trip.hasPack ? nil : PREP_ROW_BLANK  // city-ok: 只多寫還沒有資料，點進去照舊
    }

    /// 「每人約 NT$ 32,000（估）」。沒有整理好資料的城市只算得出吃喝和機票，照實寫只算了什麼
    private func costValue(_ trip: Trip) -> String {
        let total: Double = cost(trip, store.s.settings).total
        if trip.hasPack {  // city-ok: 只換花費那句，寫清楚只算了什麼
            return "每人約 \(money(total))（估）"
        }
        return trip.flight != 0 ? "吃喝和機票每人約 \(money(total))（估）" : "吃喝每人約 \(money(total))（估）"
    }
}
