// 這一天的路線（S12，線框 A8）：地圖、每一段怎麼去，下緣釘著路上大約幾分鐘（估）和一顆找改法的鈕：
// 現在送得出去給 AI 寫「請 AI 提一個改法」，送不出去（沒接、沒網路、句數用完、還沒同意）寫「找順一點的排法」，由手機算。
// 半頁，可以拉到全高。下緣那一塊不跟著捲，半頁一打開就看得到；兩面都一樣，「這次會改」那一面釘的是改完幾分鐘和兩顆鈕。
// 分鐘數照 WholeGo.swift 的 roadLegs，跟清單同一份（AI 估的還算數就用它的），總數含從住的地方出發和回去；還沒填住的地方就不列也不算那兩段，寫清楚（字在 RadishCore/TripLines.swift，清單同一句）。
// 按「請 AI 提一個改法」之後，同一張換成「這次會改」那一面：哪幾站換時段、改完路上大約幾分鐘（估）、少幾分鐘（估），
// 「照這樣改」（可以復原）或「不用改」都回到路線那一面。能送 AI 就問 AI（只准同一天換時段），不能送就手機自己算；
// 規則、提示詞、試套都在 RadishCore/RouteSuggest.swift。
// 原本對應 mobile/src/sheets/MapSheet.tsx（看這天的地圖），2026-11-23 照 A 版線框改。
import SwiftUI

/// 第 i 段怎麼去：AI 估的寫「（AI 估）」，其他是手機算的。超出範圍就當成不明
private func mapLegNote(_ legs: [RoadLeg], _ i: Int) -> String {
    guard i >= 0 && i < legs.count else { return legText(nil) }
    if let go = legs[i].go { return goLegText(go) }
    return legText(legs[i].leg)
}

/// 路線的一段：從哪到哪、怎麼去
private struct RouteLeg: Identifiable {
    let id: Int
    let title: String
    let note: String
}

/// 住的地方 → 1 → 2 → … → 住的地方。號碼跟地圖上的標記一樣。還沒填住的地方那一頭不列；換住處那天頭尾不是同一間
private func routeLegs(
    _ home: (from: String, to: String), _ stops: [Stop], _ legs: [RoadLeg], ends: DayEnds
) -> [RouteLeg] {
    var out: [RouteLeg] = []
    for i in 0...stops.count {
        if ends.startMissing && i == 0 { continue }
        if ends.endMissing && i == stops.count { continue }
        let from: String = i == 0 ? home.from : "\(i) \(stops[i - 1].n)"
        let to: String = i == stops.count ? home.to : "\(i + 1) \(stops[i].n)"
        out.append(RouteLeg(id: i, title: "\(from) → \(to)", note: mapLegNote(legs, i)))
    }
    return out
}

/// 沒拿出改法時，路線那一面寫的一句。detail 是小字（錯誤代碼、為什麼這次是手機算的）
private struct RouteNote: Identifiable {
    /// 每一句都不一樣，連寫兩次一樣的話也要捲回最上面
    let id: UUID = UUID()
    var text: String
    var detail: String?
}

/// 捲回最上面用的代號
private let ROUTE_TOP: String = "route-top"

struct MapSheet: View {
    let day: Int
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    /// 有值就是「這次會改」那一面
    @State private var plan: RoutePlan?
    /// 手機算的時候，為什麼沒有問 AI（沒網路、句數用完、還沒同意）。問 AI 的是 nil
    @State private var planWhy: String?
    /// 在等 AI：按鈕變「AI 在想…」不能再按
    @State private var asking: Bool = false
    @State private var note: RouteNote?

    init(day: Int) {
        self.day = day
    }

    var body: some View {
        ScrollViewReader { (proxy: ScrollViewProxy) in
            SheetScaffold("第 \(day) 天的路線", onClose: { sheets.close() }) {
                VStack(alignment: .leading, spacing: T.Space.s4) {
                    faces
                }
                .id(ROUTE_TOP)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                footer
            }
            // 按鈕釘在下緣，按的時候可能正捲在下面：寫了一句話、換了一面，都捲回最上面才看得到
            .onChange(of: note?.id) { (_: UUID?, now: UUID?) in
                if now != nil {
                    toTop(proxy)
                }
            }
            .onChange(of: plan != nil) { (_: Bool, _: Bool) in
                toTop(proxy)
            }
        }
        .sheetHeights([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private var faces: some View {
        if let trip = store.s.trip {
            if let plan {
                suggestFace(plan)
            } else {
                content(trip)
            }
        } else {
            DomyText("現在沒有這趟。", .body, tone: .secondary)
        }
    }

    /// 釘在半頁下緣的那一塊。沒有這趟、這天沒有站就不出現
    @ViewBuilder
    private var footer: some View {
        if let trip = store.s.trip {
            if let plan {
                footerBox {
                    suggestFooter(plan)
                }
            } else if !stopsOf(trip).isEmpty {
                footerBox {
                    routeFooter(trip)
                }
            }
        }
    }

    private func footerBox<Inner: View>(@ViewBuilder _ inner: () -> Inner) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Hairline()
            VStack(alignment: .leading, spacing: T.Space.s3) {
                inner()
            }
            .padding(.top, T.Space.s3)
            .padding(.horizontal, T.Size.screenMargin)
            .padding(.bottom, T.Space.s3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(C.canvas.ignoresSafeArea(edges: .bottom))
    }

    private func toTop(_ proxy: ScrollViewProxy) {
        withAnimation(Motion.transition) {
            proxy.scrollTo(ROUTE_TOP, anchor: .top)
        }
    }

    private func stopsOf(_ trip: Trip) -> [Stop] {
        return dayStops(trip, day).map { (x: Found) -> Stop in x.it }
    }

    /* ---------- 路線那一面 ---------- */

    @ViewBuilder
    private func content(_ trip: Trip) -> some View {
        // 地鐵班表在背景讀好了要重畫。下緣的合計（routeFooter）一樣
        let _: Bool = store.subwayReady
        // 哪一帶只有首爾有。換住處那天早上和晚上不是同一間
        let area: (from: String, to: String) = homeEndWords(store.s.settings, trip, day)
        let home: (from: String, to: String) = (from: homeWord(trip, area.from), to: homeWord(trip, area.to))
        let ends: DayEnds = dayEnds(store.s.settings, trip, day)
        let date: String = fmtDay(addDays(trip.start, day - 1))
        let stops: [Stop] = stopsOf(trip)
        let legs: [RoadLeg] = roadLegs(trip, store.s.settings, day)
        DomyText(trip.hasPack ? "\(date)・從\(area.from)出發，回到\(area.to)" : date, .footnote, tone: .secondary)  // city-ok: 住哪一帶只有首爾有分區，只換字
        if stops.isEmpty {
            DomyText("這天沒有排站。", .body, tone: .secondary)
        } else {
            if let note {
                noteCard(note)
            }
            DayMap(points: dayMapPoints(trip, store.s.settings, stops, day: day), compact: true, city: trip.cityNow)
            let rows: [RouteLeg] = routeLegs(home, stops, legs, ends: ends)
            // 只有一站又還沒填住的地方：沒有路可以列
            if !rows.isEmpty {
                let byAI: Bool = legs.contains { (r: RoadLeg) -> Bool in r.go != nil }
                legSection(rows, trip.hasPack && trip.drive != true, byAI: byAI)  // city-ok: 班表只有首爾有，路線每個城市都有
            }
        }
    }

    /// 首爾寫「明洞（住的地方）」；其他城市、還不知道在哪的只寫住的地方
    private func homeWord(_ trip: Trip, _ area: String) -> String {
        return trip.hasPack && area != "住的地方" ? "\(area)（住的地方）" : area  // city-ok: 住哪一帶只有首爾有分區，只換字
    }

    @ViewBuilder
    private func routeFooter(_ trip: Trip) -> some View {
        let _: Bool = store.subwayReady
        let legs: [RoadLeg] = roadLegs(trip, store.s.settings, day)
        let ends: DayEnds = dayEnds(store.s.settings, trip, day)
        let total: String = routeTotalText(
            legs, pack: trip.hasPack, ends: ends, quiet: oneDayNoStay(trip))  // city-ok: 班表只有首爾有，合計每個城市都有
        // 當天來回、沒寫住哪、只有一站：沒有路要算，不放這一行
        if !total.isEmpty {
            DomyText(sentenceGlued(total), .subheadline, weight: .semibold, numeric: true)
                .accessibilityLabel(total)
                .accessibilityIdentifier("route-total")
        }
        askButton
    }

    private func legSection(_ rows: [RouteLeg], _ pack: Bool, byAI: Bool) -> some View {
        let head: String = byAI ? "寫「AI 估」的是 AI 估的，其他" : ""
        let footer: String =
            pack
            ? "\(head)時間是手機估的：地鐵照班表，其他照直線距離。出發前用 Naver 查。"
            : "\(head)時間是手機照直線距離估的，出發前再查一次地圖。"
        return DomySection(footer: footer) {
            ForEach(rows) { (row: RouteLeg) in
                // 大字時「2 站」「（估）」不會自己掉到下一行。念的照原字
                TextRow(row.title, note: legGlued(row.note))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(row.title)，\(row.note)")
            }
        }
    }

    private func noteCard(_ n: RouteNote) -> some View {
        Card(tone: .tint) {
            DomyText(n.text, .subheadline)
            if let detail = n.detail, !detail.isEmpty {
                DomyText(detail, .caption, tone: .secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("route-note")
    }

    private var askButton: some View {
        // 字照按下去會發生的事寫：送得出去才說請 AI，不然是手機自己找
        let idle: String = sendTo != nil ? "請 AI 提一個改法" : "找順一點的排法"
        return DomyButton(asking ? "AI 在想…" : idle, variant: .secondary, disabled: asking, fullWidth: true) {
            ask()
        }
        .accessibilityIdentifier("route-ask")
    }

    /* ---------- 這次會改那一面 ---------- */

    private func suggestFace(_ p: RoutePlan) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s4) {
            Card(tone: .tint) {
                Tag(p.by == .ai ? "AI 提的" : "手機算的，沒有問 AI", tone: p.by == .ai ? .accent : .neutral)
                DomyText("這次會改", .headline)
                if !p.reply.isEmpty {
                    DomyText(p.reply, .subheadline, tone: .secondary)
                }
                if let why = planWhy, !why.isEmpty {
                    DomyText(why, .caption, tone: .secondary)
                }
            }
            DomySection(footer: "只在這天裡換時段，站沒有增減。") {
                ForEach(p.moves, id: \.self) { (m: RouteMove) in
                    TextRow(routeMoveLine(m))
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("route-suggest")
    }

    @ViewBuilder
    private func suggestFooter(_ p: RoutePlan) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            DomyText("改完路上大約 \(p.after) 分鐘（估）", .subheadline, weight: .semibold, numeric: true)
            DomyText(routeSavingText(p), .footnote, tone: .secondary, numeric: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("route-saving")
        HStack(spacing: T.Space.s2) {
            DomyButton("照這樣改", fullWidth: true) {
                apply(p)
            }
            .accessibilityIdentifier("route-apply")
            DomyButton("不用改", variant: .secondary, fullWidth: true) {
                back()
            }
            .accessibilityIdentifier("route-skip")
        }
    }

    /* ---------- 動作 ---------- */

    /// 按下那一刻的「現在」。旅途中過去的時段、拔起來的站都不動
    private var clock: ChatClock? {
        return store.phase.map { (p: Phase) -> ChatClock in chatClock(p) }
    }

    /// 為什麼這次是手機算的。根本沒接 AI 就不多講
    private var phoneWhy: String? {
        if !store.aiOn { return nil }
        if let hold = store.talkHold {
            return hold == .offline ? "現在沒網路，這次先用手機算。" : "這趟問 AI 的句數用完了，這次先用手機算。"
        }
        if !store.aiAgreedHere {
            return store.s.aiAgreed.isEmpty ? ROUTE_NEED_CONSENT : ROUTE_NEW_DEST
        }
        return nil
    }

    /// 現在可以送去的地方：接了 AI、有網路、還有句數、那個地方同意過。有一樣不成立就是 nil
    private var sendTo: AIDest? {
        guard let dest = store.aiDest, store.talkHold == nil, store.aiAgreedHere else { return nil }
        return dest
    }

    /// 能送 AI 就問 AI；沒接 AI、沒網路、句數用完、現在會送去的地方還沒同意，就手機自己算
    private func ask() {
        guard let trip = store.s.trip, !asking else { return }
        let settings: Settings = store.s.settings
        let at: ChatClock? = clock
        let now: TripNow? = tripNow(at)
        let d: Int = day
        withAnimation(Motion.change) {
            note = nil
        }
        guard let dest = sendTo else {
            show(routePhone(trip, settings, d, now), by: .phone, why: phoneWhy)
            return
        }
        let prompt: String = routePrompt(trip, settings, d, at)
        let app: AppStore = store
        asking = true
        Task { @MainActor in
            do {
                // 走後端的話送整理好的欄位、記下剩幾句（AppStore+Pass.swift）
                let out: BrainOut = try await app.askRoute(prompt, trip, settings, d, at, dest)
                asking = false
                // 等的時候這趟可能變了（例：別的地方改了），照現在的行程試套
                guard let current = app.s.trip else { return }
                show(routeTry(current, app.s.settings, d, out.ops, now, by: .ai, reply: out.reply), by: .ai, why: nil)
            } catch {
                asking = false
                Haptic.notify(.error)
                withAnimation(Motion.change) {
                    note = RouteNote(text: ROUTE_ASK_FAILED, detail: failWhy(error, dest))
                }
            }
        }
    }

    /// AI 沒回好的白話原因（跟問 AI 旅程同一套，不寫 HTTP 數字）。不知道原因就不寫
    private func failWhy(_ error: Error, _ dest: AIDest) -> String? {
        let bridge: Bool = dest.kind == AIKind.bridge
        if let e = error as? AskError { return talkFailWhy(talkFailCode(e), bridge: bridge) }
        if let e = error as? URLError {
            // 等到逾時：送去 Anthropic 或後端的是那邊沒回，不講成網路斷了
            let late: Bool = e.code == URLError.Code.timedOut && !bridge
            return talkFailWhy(late ? TalkFail.busy : TalkFail.net, bridge: bridge)
        }
        return nil
    }

    /// 有改法就換到「這次會改」那一面，沒有就在路線那一面寫一句
    private func show(_ v: RouteVerdict, by: RouteBy, why: String?) {
        if case .plan(let p) = v {
            withAnimation(Motion.transition) {
                planWhy = why
                plan = p
            }
            return
        }
        withAnimation(Motion.change) {
            note = RouteNote(text: routeVerdictText(v, by), detail: why)
        }
    }

    /// 照這樣改：先照現在的行程再試一次（看的這段時間可能變了），還套得上才改，提示條帶復原
    private func apply(_ p: RoutePlan) {
        let d: Int = day
        let settings: Settings = store.s.settings
        let now: TripNow? = tripNow(clock)
        guard let trip = store.s.trip,
            case .plan(let fresh) = routeTry(trip, settings, d, p.ops, now, by: p.by, reply: p.reply)
        else {
            Haptic.notify(.error)
            back()
            withAnimation(Motion.change) {
                note = RouteNote(text: "這趟剛剛變了，這個改法套不上，這天先不動。", detail: nil)
            }
            return
        }
        store.act(undoable: true) { (s: inout AppState) -> String? in
            guard var t = s.trip else { return nil }
            var seeds: [Seed] = s.seeds
            applyOps(&t, &seeds, fresh.ops, now, true)
            s.trip = t
            s.seeds = seeds
            return "第 \(d) 天照這樣改了，路上大約 \(fresh.after) 分鐘（估）。"
        }
        back()
    }

    /// 回到路線那一面
    private func back() {
        withAnimation(Motion.transition) {
            plan = nil
            planWhy = nil
        }
    }
}
