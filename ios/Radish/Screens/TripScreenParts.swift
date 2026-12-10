// 「這趟」分頁裡的幾塊：每天的分頁、這一天的地圖、每一天前面那一行、一站的列、一天的行程卡、旅途中的「下一站」。
// 原本記每一天捲到哪裡的 DayScroll，跟著「一路滑」一起拿掉了（2026-12-10）。
// 對應 mobile/src/screens/TripScreen.tsx 裡的 DayTabs、StopRow、DayCard、NextStop（地圖、每天那一行是 QC-0013 加的）。
import SwiftUI

/// 每一天一個分頁，橫向排，天數多可以左右滑。標到的那一天捲到看得到的地方
struct TripDayTabs: View {
    let trip: Trip
    let value: Int
    let today: Int?
    let onChange: (Int) -> Void
    /// 分頁那一排橫向捲到哪一格。只管這一排，不會動到外面整頁
    @State private var at: Int? = nil

    var body: some View {
        let days: [Int] = Array(1...max(1, trip.days))
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: T.Space.s2) {
                ForEach(days, id: \.self) { (d: Int) in
                    tab(d)
                }
            }
            .scrollTargetLayout()
            .padding(.horizontal, T.Size.screenMargin)
        }
        .scrollPosition(id: $at, anchor: .center)
        .padding(.horizontal, -T.Size.screenMargin)
        .onChange(of: value, initial: true) { (old: Int, now: Int) in
            if at == nil || old == now {
                at = now
            } else {
                withAnimation(Motion.transition) {
                    at = now
                }
            }
        }
    }

    private func tab(_ d: Int) -> some View {
        let on: Bool = d == value
        let isToday: Bool = d == today
        let date: String = fmtDay(addDays(trip.start, d - 1))
        let label: String = "第 \(d) 天，\(date)" + (isToday ? "，今天" : "")
        return Button {
            onChange(d)
        } label: {
            VStack(spacing: 0) {
                DomyText(isToday ? "今天" : "第 \(d) 天", .callout, tone: on ? .onAccent : .primary)
                DomyText(date, .caption, tone: on ? .onAccent : .secondary)
            }
            .padding(.horizontal, T.Space.s4)
            .padding(.vertical, T.Space.s2)
            .frame(minHeight: T.Size.row)
            .background(
                on ? C.accent : C.surface,
                in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : [.isButton])
        .accessibilityIdentifier("day-tab-\(d)")
    }
}

/// 去過的站，名稱劃掉、變淡。列上不放蘿蔔。
/// 種類圖示左下疊號碼小圓（跟地圖同號），右邊有 ›，整列一顆按鈕（改版研究 R24、R32）
struct TripStopRow: View {
    let it: Stop
    let slot: Slot
    /// 這天第幾站，跟地圖上的號碼一樣
    var num: Int? = nil
    /// 那天去不了（休館、歇業）。去得了是 nil。核對過的不用加標籤
    var shut: StopShut? = nil
    /// 排的那個時段不開。開、或那天整天不開是 nil
    var partShut: String? = nil
    /// 那天要注意、但不算不開的。沒有是 nil。下一站卡講過也照樣寫，卡捲走了這一列自己看得懂
    var caution: String? = nil
    let action: () -> Void

    var body: some View {
        let part: String = PART[need: slot.part]
        return Button(action: action) {
            HStack(spacing: T.Space.s3) {
                CatIcon(it)
                    .overlay(alignment: .bottomLeading) {
                        if let num {
                            NumDot(String(num))
                                .offset(x: -T.Space.s1, y: T.Space.s1)
                        }
                    }
                texts(part)
                StopThumb(stop: it)
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(part))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("stop-row-\(it.id)")
    }

    /// 念給 VoiceOver 的：劃掉和小標籤看得到的，也要念得到
    private func spoken(_ part: String) -> String {
        var out: [String] = [part, it.n]
        if it.status == .pulled {
            out.append("去過了")
        }
        if let shut {
            out.append(shut.gone ? shut.why : closedLabel)
        }
        if let partShut {
            out.append(partShut)
        }
        if let caution {
            out.append("這天要注意：\(caution)")
        }
        if needsBook(it) {
            out.append("要先訂")
        }
        if it.ai == true {
            out.append("AI 加的・未核對")
        }
        if !it.why.isEmpty {
            out.append(it.why)
        }
        return out.joined(separator: "，")
    }

    /// 那天不開的小標籤
    private var closedLabel: String {
        return "這天\(kindWords(it.c).shut)"
    }

    private func texts(_ part: String) -> some View {
        let pulled: Bool = it.status == .pulled
        let booking: Bool = needsBook(it)
        let fromAI: Bool = it.ai == true
        let closed: Bool = shut?.gone == false
        return VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
            DomyText("\(part)・\(areaOf(it))", .footnote, tone: .secondary)
            DomyText(it.n, .headline, tone: pulled ? .secondary : .primary)
                .strikethrough(pulled)
            // 理由行拿掉（2026-12-10 多米：「文字敘述太多」）。理由還在一站頁，VoiceOver 也照念
            warns
            if closed || booking || fromAI {
                TagRow {
                    if closed {
                        Tag(closedLabel, tone: .warn)
                    }
                    if booking {
                        Tag("要先訂", tone: .accent)
                    }
                    if fromAI {
                        Tag("AI 加的・未核對", tone: .warn)
                    }
                }
            }
        }
        .fillLeading()
    }

    /// 去不了的原因，或這個時段不開、那天要注意的
    @ViewBuilder
    private var warns: some View {
        if let shut, shut.gone {
            WarnTag(shut.why)
        } else if partShut != nil || caution != nil {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                if let partShut {
                    WarnTag(partShut)
                }
                if let caution {
                    WarnTag("這天要注意：\(caution)")
                }
            }
        }
    }
}

/// 行程卡裡的一列
enum TripDayRow: Identifiable {
    case off(title: String)
    /// mode 是怎麼去（走路、地鐵…），text 是畫在路線膠囊裡的字
    case leg(at: Int, mode: String?, text: String)
    /// num 是這天第幾站，跟地圖上的號碼一樣
    case stop(it: Stop, slot: Slot, num: Int?)
    case blank(part: Part)

    var id: String {
        switch self {
        case .off: return "off"
        case .leg(let at, _, _): return "leg\(at)"
        case .stop(let it, _, _): return it.id
        case .blank(let part): return part.rawValue
        }
    }
}

/// 一天的行程要排成哪幾列。stops 是這天有幾站，total 是路上大約幾分鐘
func tripDayRows(_ trip: Trip, _ settings: Settings, _ day: Int) -> (rows: [TripDayRow], stops: Int, total: Int) {
    let slots: [Slot] = trip.slots.filter { (x: Slot) -> Bool in x.day == day }
    let stops: [Found] = dayStops(trip, day)
    let legs: [Leg?] = dayLegs(trip, settings, day)
    var total: Int = 0
    for l in legs {
        if let l { total += l.min }
    }
    // 站與站之間那一段：怎麼去、大概多久。第一站前面那段是從住的地方出發
    func legRow(_ i: Int, _ lead: String) -> TripDayRow {
        let l: Leg? = i < legs.count ? legs[i] : nil
        var text: String = "距離不明，到時查地圖"
        if let l {
            text = "\(l.mode) \(l.min) 分鐘（估）"
        }
        return TripDayRow.leg(at: i, mode: l?.mode, text: lead + text)
    }
    var rows: [TripDayRow] = []
    var off: [String] = []
    for sl in slots where sl.off == true {
        off.append(PART[need: sl.part])
    }
    if !off.isEmpty {
        rows.append(TripDayRow.off(title: "\(off.joined(separator: "、"))在路上"))
    }
    for sl in slots {
        if sl.off == true { continue }
        for it in sl.items {
            let at: Int? = stops.firstIndex { (x: Found) -> Bool in x.it.id == it.id }
            if let at {
                rows.append(legRow(at, at == 0 ? "從住處出發・" : ""))
            }
            rows.append(TripDayRow.stop(it: it, slot: sl, num: at.map { (i: Int) -> Int in i + 1 }))
        }
        if sl.items.isEmpty {
            rows.append(TripDayRow.blank(part: sl.part))
        }
    }
    if !stops.isEmpty {
        rows.append(legRow(stops.count, "回住處・"))
    }
    return (rows: rows, stops: stops.count, total: total)
}

/// 黏在最上面的這一天地圖（QC-0013 #107，參照去趣：地圖在最上面、下面是天數分頁、再下面是這天的站）。
/// 只給看、手指拖不動，往下滑是捲整頁；點了開這一天的路線（MapSheet）。跟著現在看的那一天換點
struct TripDayMap: View {
    let trip: Trip
    let day: Int

    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets

    var body: some View {
        let h: HotelPt = hotelPt(store.s.settings, trip)
        let stops: [Stop] = dayStops(trip, day).map { (x: Found) -> Stop in x.it }
        let points: [MapPoint] = dayMapPoints(h, stops)
        return Button {
            sheets.open(.map(day: day))
        } label: {
            // 換天、站變了，DayMap 自己把鏡頭移過去框住這天的點
            DayMap(points: points, compact: true, height: T.Size.tripMap, controls: false)
                .allowsHitTesting(false)
                .overlay(alignment: .topTrailing) {
                    badge
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(stops.count))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("open-map")
    }

    /// 地圖右上角寫這是哪一天的路線，點得出去
    private var badge: some View {
        HStack(spacing: T.Space.s1) {
            DomyText("第 \(day) 天的路線", .footnote, weight: .semibold, lines: 1)
            Chevron()
        }
        .padding(.horizontal, T.Space.s3)
        .padding(.vertical, T.Space.s1 + T.Space.s1 / 2)
        .background(C.surface, in: Capsule())
        .domyElevation(T.Elevation.level1)
        .padding(T.Space.s2)
    }

    private func spoken(_ count: Int) -> String {
        if count == 0 {
            return "第 \(day) 天的地圖，這天沒有排站。點了看這天的路線"
        }
        return "第 \(day) 天的地圖，\(count) 站。點了看這天的路線"
    }
}

/// 每一天前面那一行：第 N 天・日期，旅途中的今天後面多寫今天
struct TripDayHead: View {
    let trip: Trip
    let day: Int
    let today: Int?

    var body: some View {
        let date: String = tripDayLabel(trip, day)
        let text: String = "第 \(day) 天・\(date)" + (day == today ? "・今天" : "")
        return DomyText(text, .headline)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("day-head-\(day)")
    }
}

/// frames：這天每一站的位置都記在裡面，操作說明要照亮第一站
struct TripDayCard: View {
    let trip: Trip
    let day: Int
    let frames: SpotFrames

    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav

    /// 這天的地圖在最上面那張（TripDayMap），點了開路線，這裡不再放「看這天的地圖」。
    /// 站與站之間是一條虛線加一顆路線膠囊（TripLegRow），跟站長得不一樣，一眼看出是路上（2026-12-10 多米改版）；
    /// 最後一行只留站數和路上幾分鐘，不再用說明字教怎麼點（多米 2026-12-09 決定 12）
    var body: some View {
        let plan: (rows: [TripDayRow], stops: Int, total: Int) = tripDayRows(trip, store.s.settings, day)
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(plan.rows) { (row: TripDayRow) in
                    rowView(row)
                }
            }
            .padding(.horizontal, T.Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(C.surface)
            .clipShape(RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
            if plan.stops > 0 {
                DomyText("\(plan.stops) 站・路上大約 \(plan.total) 分鐘（估）", .footnote, tone: .secondary)
                    .padding(.horizontal, T.Space.s4)
                    .accessibilityIdentifier("day-total-\(day)")
            }
        }
    }

    @ViewBuilder
    private func rowView(_ row: TripDayRow) -> some View {
        switch row {
        case .off(let title):
            TextRow(title, note: "這段時間不排東西")
        case .leg(let at, let mode, let text):
            TripLegRow(mode: mode, text: text)
                .accessibilityIdentifier("leg-\(day)-\(at)")
        case .stop(let it, let slot, let num):
            stopRow(it, slot, num)
        case .blank(let part):
            TextRow("\(PART[need: part])・留白", note: "這段故意不排")
        }
    }

    /// 下一站卡上的那一站，時段不開和要注意的這一列也照寫：卡捲走之後，清單自己看得出這站有狀況（改版研究 5-2）
    private func stopRow(_ it: Stop, _ slot: Slot, _ num: Int?) -> some View {
        return TripStopRow(
            it: it, slot: slot, num: num, shut: stopShut(trip, it, slot.day, store.phase),
            partShut: stopPartShut(trip, it, slot, store.phase),
            caution: stopCaution(trip, it, slot.day, store.phase)
        ) {
            nav.push(.stop(id: it.id))
        }
        .spotTarget("stop-row-\(it.id)", in: frames)
    }
}

/// 站與站之間那一段路：左邊一條直的虛線（對齊種類圖示的中線，接起上下兩站），
/// 右邊一顆淡色膠囊寫怎麼去、大概多久。跟站的列（白底、粗字站名）長得不一樣，看得出這是路上不是景點
struct TripLegRow: View {
    let mode: String?
    let text: String

    var body: some View {
        HStack(spacing: T.Space.s3) {
            LegLine()
                .stroke(C.soft, style: StrokeStyle(lineWidth: T.Size.hairline * 2, lineCap: .round, dash: [T.Space.s1, T.Space.s1]))
                .frame(width: T.Size.iconButton, height: T.Space.s8)
                .accessibilityHidden(true)
            HStack(spacing: T.Space.s1) {
                Image(systemName: legSymbol(mode))
                    .font(T.TypeScale.footnote.font)
                    .foregroundStyle(C.strong)
                    .accessibilityHidden(true)
                DomyText(text, .footnote, tone: .strong, weight: .semibold, lines: 1)
            }
            .padding(.horizontal, T.Space.s3)
            .padding(.vertical, T.Space.s1)
            .background(C.tint, in: Capsule())
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("路上：\(text)")
    }
}

/// 路線膠囊前面的小圖：走路、地鐵、計程車、火車或巴士。認不出來的用一般的路線圖
func legSymbol(_ mode: String?) -> String {
    guard let mode else { return "questionmark.circle" }
    if mode.contains("走") || mode.contains("旁邊") { return "figure.walk" }
    if mode.contains("計程車") { return "car.fill" }
    if mode.contains("火車") { return "train.side.front.car" }
    if mode.contains("地鐵") || mode.contains("捷運") { return "tram.fill" }
    if mode.contains("公車") || mode.contains("巴士") { return "bus.fill" }
    return "arrow.triangle.turn.up.right.diamond"
}

/// 一條直線，從上緣中間到下緣中間。畫成虛線接起上下兩站
private struct LegLine: Shape {
    func path(in rect: CGRect) -> Path {
        var p: Path = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        return p
    }
}

/// 剛拔起來的那一站
private struct PulledStop: Identifiable {
    let id: UUID = UUID()
    let name: String
    let size: StopSize
    let line: String
}

/// 這一天整天都在路上，沒有能排的時段
func dayOnRoad(_ trip: Trip, _ day: Int) -> Bool {
    return PARTS.allSatisfy { (p: Part) -> Bool in slotAt(trip, day, p) == nil }
}

/// 核對狀態短的說法，放在下一站卡那一行後面：「看過官方頁」「二手資料」「未核對」。日期在一站頁
private func sourceWord(_ s: FactStatus) -> String {
    switch s {
    case .official: return "看過官方頁"
    case .second: return "二手資料"
    case .none: return "未核對"
    }
}

/// 旅途中的下一站卡（線框 A2，改版研究 2026-11-28 第 4 項）。「這站不去」在卡的右上角，跟會改行程的按鈕拉開（02-流程 9-1）；
/// 點站名進一站；再來是須知（帶核對狀態）、交通、給司機看和找路兩顆，最下面是拔起來。
/// 那天或那個時段不開、手機又算得出移到哪裡時，找路下面多一塊淡紅區：狀況、修法為什麼可行、移過去那一顆當主鈕，
/// 拔起來退成次要（多米 2026-12-09 決定 1）。卡外面是之後那一站和附近還有什麼
struct TripNextStop: View {
    let trip: Trip
    let day: Int

    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    // 剛拔起來的那一站。有值的時候整個畫面是拔蘿蔔的那一下
    @State private var pulled: PulledStop? = nil
    /// 給司機看的那一站。有值的時候是全螢幕的韓文名稱
    @State private var driver: Stop? = nil
    /// 按了「這站不去」、要問只這次還是以後不排的那一站。跟一站頁同一個半頁
    @State private var dropping: Stop? = nil
    /// 半頁收起來之後才做的事。半頁還開著就改行程，這張卡會在收半頁的同時換成下一站，兩個動畫會撞在一起
    @State private var afterDrop: (() -> Void)? = nil

    /// 旅途中的現在。修法不放已經過了的時段，按下去移站時 moveItem 也照這個擋
    private var now: TripNow? {
        guard let phase = store.phase else { return nil }
        return tripNow(chatClock(phase))
    }

    var body: some View {
        let all: [Found] = dayStops(trip, day)
        let left: [Found] = all.filter { (x: Found) -> Bool in x.it.status == .kept }
        return VStack(alignment: .leading, spacing: T.Space.s3) {
            Card {
                if let next = left.first {
                    nextStop(next, all)
                } else if all.isEmpty && dayOnRoad(trip, day) {
                    DomyText("今天都在路上", .title2)
                    DomyText("抵達前、離開後的時段不排東西。", .body, tone: .secondary)
                } else if all.isEmpty {
                    // 一站都沒排，沒有東西可以拔，不能說都拔完了
                    DomyText("今天沒有排站", .title2)
                    DomyText("時間是你的。想找地方，看看下面「附近還有什麼」。", .body, tone: .secondary)
                } else {
                    DomyText("今天的都拔完了", .title2)
                    DomyText("剩下的時間是你的。", .body, tone: .secondary)
                }
            }
            .fullScreenCover(item: $driver) { (it: Stop) in
                DriverView(name: it.n, kr: it.kr, addr: factOf(it.id)?.addr)
            }
            .sheet(item: $dropping, onDismiss: runAfterDrop) { (it: Stop) in
                StopDropPane(
                    it: it, choices: learnChoices(it, store.s.settings),
                    onPick: { (choice: LearnChoice?) -> Void in
                        let id: String = it.id
                        afterDrop = { drop(id, choice) }
                        dropping = nil
                    },
                    onClose: { dropping = nil }
                )
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
            }
            if left.count > 1 {
                afterRow(left[1])
            }
            DomyButton("附近還有什麼", variant: .secondary, size: .compact) {
                sheets.open(.nearby(day: day))
            }
            .accessibilityIdentifier("next-nearby")
        }
        .fullScreenCover(item: $pulled) { (p: PulledStop) in
            PullMoment(name: p.name, size: p.size, line: p.line) {
                setPulled(nil)
            }
            .presentationBackground(Color.clear)
        }
    }

    /// 拔蘿蔔那一下自己淡入淡出，所以開和關都不要系統的滑入動畫
    private func setPulled(_ next: PulledStop?) {
        var quiet: Transaction = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            pulled = next
        }
    }

    @ViewBuilder
    private func nextStop(_ next: Found, _ all: [Found]) -> some View {
        let it: Stop = next.it
        let fix: StopFix? = stopFix(trip, it.id, now)
        HStack(alignment: .center, spacing: T.Space.s2) {
            DomyText("下一站・\(PART[need: next.s.part])・\(areaOf(it))", .footnote, tone: .secondary)
                .fillLeading()
            Button {
                skip(it)
            } label: {
                DomyText("這站不去", .subheadline, tone: .strong, lines: 1)
                    .frame(minHeight: T.Size.touch)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // 只縮按鈕的高度：左邊字放大、換行的時候，上下才不會貼到卡邊和站名
            .padding(.vertical, -T.Space.s2)
            .accessibilityIdentifier("next-skip")
        }
        titleButton(it)
        warns(next, fixed: fix != nil)
        tipLine(it)
        DomyText(legText(next, all), .subheadline, tone: .secondary)
        if !it.kr.isEmpty {
            // 給司機看在左、找路在右，跟一站頁同一個順序（多米 2026-12-09 決定 7）。字級放大時兩顆放不下，改成一顆一列
            PairLayout(spacing: T.Space.s2) {
                DomyButton("給司機看", variant: .secondary, size: .compact, fullWidth: true) {
                    driver = it
                }
                .accessibilityIdentifier("next-driver")
                DomyButton("用 Naver 找路", variant: .secondary, size: .compact, fullWidth: true) {
                    openNaver(it.kr)
                }
                .accessibilityIdentifier("next-naver")
            }
        }
        if let fix {
            fixBlock(next, fix)
        }
        DomyButton("去過了，拔起來", variant: fix == nil ? .primary : .secondary, fullWidth: true, haptic: false) {
            pull(it)
        }
        .accessibilityIdentifier("next-pull")
    }

    /// 今天去不了的原因；去得了的話，排的時段不開、今天要注意的，各一行疊在一起。
    /// 算得出修法的時候，不開的那句改寫在下面的淡紅區，這裡只留要注意的
    @ViewBuilder
    private func warns(_ next: Found, fixed: Bool) -> some View {
        let it: Stop = next.it
        let shut: StopShut? = fixed ? nil : stopShut(trip, it, next.s.day, store.phase)
        let partShut: String? = fixed ? nil : stopPartShut(trip, it, next.s, store.phase)
        let caution: String? = stopCaution(trip, it, next.s.day, store.phase)
        if let shut {
            WarnTag(shut.gone ? shut.why : "今天\(kindWords(it.c).shut)：\(shut.why)")
                .accessibilityIdentifier("next-closed")
        } else if partShut != nil || caution != nil {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                if let partShut {
                    WarnTag(partShut)
                        .accessibilityIdentifier("next-part-closed")
                }
                if let caution {
                    WarnTag("今天要注意：\(caution)")
                        .accessibilityIdentifier("next-caution")
                }
            }
        }
    }

    /// 須知一行，放在交通上面，後面帶核對到哪裡（改版研究 R07）。沒有須知就講沒有，灰字、不能按
    @ViewBuilder
    private func tipLine(_ it: Stop) -> some View {
        if let tip = tipOf(it) {
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
                DomyText(tip.text, .subheadline)
                    .fillLeading()
                DomyText(sourceWord(tip.status), .caption, tone: .secondary, lines: 1)
                    .fixedSize()
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("next-tip")
        } else {
            DomyText("這一站還沒有須知", .subheadline, tone: .secondary)
                .accessibilityIdentifier("next-tip")
        }
    }

    /// 出狀況時的淡紅區：第一行狀況，第二行修法為什麼可行加來源，下面是移過去那一顆（主鈕）和「手機算的」。
    /// 移站本來就能復原，不加確認框
    private func fixBlock(_ next: Found, _ fix: StopFix) -> some View {
        let it: Stop = next.it
        let shut: StopShut? = stopShut(trip, it, next.s.day, store.phase)
        let what: String =
            shut.map { (s: StopShut) -> String in "今天\(kindWords(it.c).shut)：\(s.why)" }
            ?? stopPartShut(trip, it, next.s, store.phase) ?? ""
        let source: String = sourceWord(factOf(it.id)?.status ?? FactStatus.none)
        return VStack(alignment: .leading, spacing: T.Space.s2) {
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
                Image(systemName: shut == nil ? "clock" : "calendar")
                    .font(T.TypeScale.footnote.font.weight(.semibold))
                    .foregroundStyle(C.destructive)
                    .accessibilityHidden(true)
                DomyText(what, .subheadline, tone: .destructive)
                    .fillLeading()
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(shut == nil ? "next-part-closed" : "next-closed")
            HStack(alignment: .firstTextBaseline, spacing: T.Space.s2) {
                DomyText(fix.why, .subheadline)
                    .fillLeading()
                DomyText(source, .caption, tone: .secondary, lines: 1)
                    .fixedSize()
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("next-fix-why")
            HStack(alignment: .center, spacing: T.Space.s3) {
                DomyButton(fix.title, fullWidth: true) {
                    applyFix(it, fix)
                }
                .accessibilityIdentifier("next-fix")
                DomyText("手機算的", .caption, tone: .secondary, lines: 1)
                    .fixedSize()
            }
        }
        .padding(T.Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.destructiveSoft, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("next-fix-block")
    }

    /// 站名那一塊，點了進一站（S06）
    private func titleButton(_ it: Stop) -> some View {
        Button {
            nav.push(.stop(id: it.id))
        } label: {
            HStack(spacing: T.Space.s3) {
                CatIcon(it)
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(it.n, .title2)
                    if !it.kr.isEmpty {
                        DomyText(it.kr, .subheadline, tone: .secondary)
                    }
                }
                .fillLeading()
                Chevron()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("下一站，\(it.n)，看這一站")
        .accessibilityIdentifier("next-detail")
    }

    /// 從上一站（第一站是從住的地方）過來怎麼去、大概多久。手機算的，一律帶（估）
    private func legText(_ next: Found, _ all: [Found]) -> String {
        let legs: [Leg?] = dayLegs(trip, store.s.settings, day)
        let found: Int? = all.firstIndex { (x: Found) -> Bool in x.it.id == next.it.id }
        let at: Int = found ?? 0
        let from: String = at == 0 ? "住的地方" : all[at - 1].it.n
        if at < legs.count, let l = legs[at] {
            return "從\(from)・\(l.mode)・\(l.min) 分鐘（估）"
        }
        return "從\(from)過去的距離不明，到時候查地圖"
    }

    /// 下一站之後的那一站，點了進一站
    private func afterRow(_ x: Found) -> some View {
        Button {
            nav.push(.stop(id: x.it.id))
        } label: {
            HStack(spacing: T.Space.s3) {
                DomyText("之後・\(PART[need: x.s.part])・\(x.it.n)", .subheadline)
                    .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .padding(.horizontal, T.Space.s4)
            .frame(minHeight: T.Size.touch)
            .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityIdentifier("next-after")
    }

    private func pull(_ it: Stop) {
        let id: String = it.id
        let name: String = it.n
        let line: String = PULL_LINES.randomElement() ?? ""
        setPulled(PulledStop(name: name, size: it.s, line: line))
        store.act(undoable: true, animated: false) { (d: inout AppState) -> String? in
            if var trip = d.trip, let x = findItem(trip, id) {
                trip.slots[x.si].items[x.ii].status = .pulled
                d.trip = trip
            }
            return "「\(name)」拔起來了。點那一站可以寫一句、加照片。"
        }
    }

    /// 照算好的修法移過去。跟移到別的時段同一條規則（moveItem），按下那一刻的時段過了就不移，講原因
    private func applyFix(_ it: Stop, _ fix: StopFix) {
        let id: String = it.id
        let name: String = it.n
        let day: Int = fix.day
        let part: Part = fix.part
        let title: String = fix.title
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let err: String? = moveItem(&trip, id, day, part, at)
            d.trip = trip
            if let err { return err }
            return "「\(name)」\(title)了。"
        }
    }

    /// 「這站不去」：跟一站頁右上那一顆同一個動作。有「以後不排」可以選就開同一個半頁問；
    /// 自己加的、AI 加的沒得選，直接放到下次再來，提示條上有復原
    private func skip(_ it: Stop) {
        if learnChoices(it, store.s.settings).isEmpty {
            drop(it.id, nil)
        } else {
            dropping = it
        }
    }

    private func runAfterDrop() {
        let f: (() -> Void)? = afterDrop
        afterDrop = nil
        f?()
    }

    private func drop(_ id: String, _ choice: LearnChoice?) {
        Haptic.impact(.light)
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return dropStop(&d, id, choice)
        }
    }
}
