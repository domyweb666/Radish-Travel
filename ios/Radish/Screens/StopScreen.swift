// 一站（S06，線框 .uiux/03-線框/線框/A5-Stop）：推進頁。
// 2026-12-15（.uiux/07-實用與體驗-2026-12-15/ P4）：今天要按的放最上面，沒資料的格子不畫。
// 還沒去的站：最上面那一行（下面一行講資料核對到哪裡）→ 出狀況的修法（FixBlock）→ 排在今天的放「今天這站」
// （從上一站怎麼來、給司機看、用 Naver 找路、去過了拔起來）→ 建議停留和那天的開放、怎麼訂、須知、在這裡花的那一列、
// （不是今天的）交通和找路 → 想改這一站、照片、來源、用別的地圖開。
// 去過的站：最上面那一行下面就是寫一句和照片，再來花的、須知、韓文名和找路、開放、來源。
// QC-0013：不再顯示「為什麼排」；照片（去沒去過都能加）和「在這裡花的」在 StopScreenMine.swift。
// 右上角是這站不去。最下面原本掛跟 AI 講的那一列，QC-0013 拿掉了，要問 AI 到問 AI 分頁。
// 原本是彈出卡 mobile/src/sheets/StopSheet.tsx（SwiftUI 版的 Sheets/StopSheet.swift），2026-11-23 改成推進頁。
// 這趟裡找不到的話改查首爾資料包（附近還有什麼的「看那站」、剛拿掉又從舊的入口進來的），只給看。
// 每一塊的畫面在 StopScreenParts.swift；換一個、不去這一站、過敏告知卡是這一頁自己開的半頁，給司機看是全螢幕。
import SwiftUI

/// 這一頁自己開的半頁。移到別的時段走 Sheets 的 .move(id:)，不在這裡
enum StopPane: String, Identifiable {
    case swap, drop, allergy

    var id: String { rawValue }
}

struct StopScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    private let id: String

    init(id: String) {
        self.id = id
    }

    var body: some View {
        let trip: Trip? = store.s.trip
        let found: Found? = trip.flatMap { (t: Trip) -> Found? in findItem(t, id) }
        // 別的城市那一趟不會查到首爾的地點
        let place: Place? = found == nil ? placesOf(trip?.city).first(where: { (p: Place) -> Bool in p.id == id }) : nil
        Group {
            if let trip, let found {
                StopPage(id: id, trip: trip, found: found)
            } else if let place {
                // 不在這趟裡的地方，只給看：附近還有什麼的「看那站」，或剛拿掉、從舊的入口進來的
                StopPreview(place: place)
            } else {
                StopGone()
            }
        }
        // 剛被拿掉、換掉（在這頁按的、或用講的改掉的）：這一站不在這趟裡了，回上一頁。提示條上有復原
        .onChange(of: found != nil) { (old: Bool, new: Bool) in
            if old && !new {
                dismiss()
            }
        }
    }
}

/// 進來的時候這一站就已經不在了（例：剛復原過、從舊的入口點進來）
private struct StopGone: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Screen("這一站") {
            DomyEmptyState(
                icon: IconPaths.sprout,
                title: "這一站已經不在這趟了",
                message: "可能剛被拿掉或換掉了。拿掉的站會在「下次再來」，可以排回來。",
                actionTitle: "回上一頁",
                action: { dismiss() }
            )
        }
    }
}

/// 不在這趟裡的地方（首爾資料包 PLACES 裡的）：建議停留、須知、預估花費、韓文名、給司機看、Naver，
/// 跟這趟裡的站一樣，開放／怎麼訂／來源排在要按的後面。
/// 不給移時段、換一個、不想去、拔起來；要排進來在附近還有什麼那張半頁按
private struct StopPreview: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let place: Place

    @State private var driver: Bool = false
    @State private var allergy: Bool = false

    private var it: Stop {
        planToStop(place, why)
    }

    /// 歇業了。不在這趟裡沒有日期，看不出哪天休館
    private var shut: StopShut? {
        placeShut(place.id)
    }

    /// 放在「下次再來」
    private var later: Bool {
        let placeId: String = place.id
        return store.s.seeds.contains { (x: Seed) -> Bool in x.stop?.id == placeId }
    }

    /// 這一頁不知道是從哪裡點進來的，只講確定的事。畫面上不顯示（QC-0013），換成上面的小標籤
    private var why: String {
        if later {
            return "現在不在這趟裡，放在「下次再來」。"
        }
        return "現在不在這趟裡。這是首爾資料包裡的地點。"
    }

    var body: some View {
        Screen(place.n) {
            header
                .padding(.top, -T.Space.s4)
            StopInfoSection(
                it: it, hasOpen: opensKnown(factOf(place.id), place.c, shut), noBook: bookUnknown(it, shut))
            StopHintRows(it: it)
            if let trip = store.s.trip {
                StopAllergyEntry(it: it, trip: trip) {
                    allergy = true
                }
            }
            StopPlaceCard(it: it) {
                driver = true
            }
            StopFactBlocks(it: it, shut: shut, visit: nil)
            StopOtherMaps(it: it)
        }
        .sheet(isPresented: $allergy) {
            SheetScaffold("過敏告知卡", onClose: { allergy = false }) {
                AllergyCardView(list: tripSettings(store.s.settings, store.s.trip?.tweaks).allergy)
            }
            .presentationDetents([.fraction(0.75), .large])  // domy-ignore: 半頁高度照 A13
            .environment(store)
            .environment(sheets)
            .environment(nav)
            .tint(C.accent)
        }
        .fullScreenCover(isPresented: $driver) {
            DriverView(name: place.n, kr: place.kr, addr: factOf(place.id)?.addr)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            HStack(alignment: .center, spacing: T.Space.s3) {
                CatIcon(place)
                DomyText("\(AREA[need: place.a])・\(kindName(place))", .subheadline, tone: .secondary)
                    .fillLeading()
            }
            if let shut {
                WarnTag(shut.why)
                    .accessibilityIdentifier("stop-closed")
            }
            TagRow {
                Tag("不在這趟裡", tone: .accent)
                if later {
                    Tag("放在下次再來")
                }
                if place.b == true {
                    Tag("要先訂", tone: .accent)
                }
            }
            StopCheckedLine(it: it)
        }
    }
}

/// 剛拔起來的那一站。有值的時候整個畫面是拔蘿蔔的那一下（跟下一站卡同一個做法）
private struct StopPulled: Identifiable {
    let id: UUID = UUID()
    let name: String
    let size: StopSize
    let line: String
}

/// 找得到這一站時的整頁
private struct StopPage: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let id: String
    let trip: Trip
    let found: Found

    @State private var pane: StopPane?
    @State private var driver: Bool = false
    /// 半頁收起來之後才做的事（拿掉、換掉）。在半頁還開著的時候改行程，這一頁會在收半頁的同時被拿掉，兩個動畫會撞在一起
    @State private var afterPane: (() -> Void)?
    /// 剛拔起來的那一站。有值的時候整個畫面是拔蘿蔔的那一下
    @State private var pulled: StopPulled? = nil

    private var it: Stop { found.it }

    private var choices: [LearnChoice] {
        learnChoices(it, store.s.settings)
    }

    var body: some View {
        Screen(it.n) {
            content
        }
        .toolbar {
            // 去過了的站不能拿掉（要先按「按錯了，這站還沒去」）
            if it.status == .kept {
                ToolbarItem(placement: .topBarTrailing) {
                    removeButton
                }
            }
        }
        .sheet(item: $pane, onDismiss: runAfterPane) { (p: StopPane) in
            paneView(p)
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
        }
        .fullScreenCover(isPresented: $driver) {
            DriverView(name: it.n, kr: it.kr, addr: factOf(it.id)?.addr, city: trip.cityNow)
        }
    }

    /// 這一站那天去不了（休館、歇業）。去得了、去過了是 nil
    private var shut: StopShut? {
        stopShut(trip, it, found.s.day, store.phase)
    }

    /// 排的這個時段不開。那天整天不開的只講那天不開
    private var partShut: String? {
        stopPartShut(trip, it, found.s, store.phase)
    }

    /// 那天要注意、但不算不開的
    private var caution: String? {
        stopCaution(trip, it, found.s.day, store.phase)
    }

    /// 去這一站的那天，YYYY-MM-DD
    private var visit: String {
        addDays(trip.start, found.s.day - 1)
    }

    /// 這站排在今天（旅途中）。只有今天的站，拔起來是實心主鈕（多米 2026-12-09 決定 2 甲）
    private var today: Bool {
        guard case .trip(let now)? = store.phase else { return false }
        return found.s.day == now
    }

    /// 旅途中的現在。修法不放已經過了的時段，按下去移站時 moveItem 也照這個擋。不在旅途中是 nil
    private var now: TripNow? {
        return store.phase.flatMap { (p: Phase) -> TripNow? in tripNow(chatClock(p)) }
    }

    /// 那天不開、這個時段不開，而且手機算得出移到哪裡（RadishCore/StopFix.swift）。沒出狀況、算不出來是 nil。
    /// 過去的日子不講不開（shut、partShut 都是 nil），也就不給修法
    private var fix: StopFix? {
        if shut == nil && partShut == nil { return nil }
        return stopFix(trip, it.id, now)
    }

    @ViewBuilder
    private var content: some View {
        let plan: StopFix? = fix
        StopHeader(
            it: it, trip: trip, slot: found.s, shut: shut, partShut: partShut, caution: caution, fixed: plan != nil
        )
        .padding(.top, -T.Space.s4)
        // 拔蘿蔔那一下掛在這一行上：這一行去沒去過都在，拔起來的同時下面換成去過的排法也不會跟著不見
        .fullScreenCover(item: $pulled) { (p: StopPulled) in
            PullMoment(name: p.name, size: p.size, line: p.line) {
                setPulled(nil)
            }
            .presentationBackground(Color.clear)
        }
        if it.status == .pulled {
            pulledContent
        } else {
            keptContent(plan)
        }
    }

    /// 去過了：最上面那一行下面就是那一句和照片，先寫回憶；再來花的、須知、韓文名和找路。開放、怎麼訂照整年的寫在後面
    @ViewBuilder
    private var pulledContent: some View {
        StopVisitBlock(id: id, it: it, tripId: trip.id)
        StopPhotoBlock(id: id, it: it, tripId: trip.id)
        StopSpendBlock(id: id, it: it, trip: trip, day: found.s.day)
        StopInfoSection(
            it: it, hasOpen: opensKnown(factOf(it.id), it.c, shut), noBook: bookUnknown(it, shut))
        StopHintRows(it: it)
        StopLinkRow(it: it)
        StopAllergyEntry(it: it, trip: trip) {
            pane = .allergy
        }
        StopPlaceCard(it: it) {
            driver = true
        }
        edit
        StopFactBlocks(it: it, shut: shut, visit: visit)
        StopOtherMaps(it: it)
    }

    /// 還沒去：出狀況的修法最先；排在今天的接著放「今天這站」（交通、找路、拔起來，第一屏就按得到），
    /// 下面找路兩顆、過敏入口、實心拔起來就不再畫。再來建議停留和那天的開放、怎麼訂、須知、花的那一列；
    /// 不是今天的站在這裡放交通和找路。移到別的時段、換一個、照片、來源放後面
    @ViewBuilder
    private func keptContent(_ fix: StopFix?) -> some View {
        // 今天這塊只有旅途中的今天才有（today 看的就是旅途中第幾天）
        let todayBlock: Bool = today
        if let fix {
            fixBlock(fix)
                // 標頭下面隔 20：外框每塊隔 24，這裡縮 4
                .padding(.top, -T.Space.s1)
        }
        if todayBlock {
            StopTodayBlock(
                trip: trip, found: found, fixed: fix != nil,
                onDriver: { driver = true },
                onAllergy: { pane = .allergy },
                onPull: { pull() }
            )
            .padding(.top, fix == nil ? -T.Space.s1 : 0)
        }
        StopOpenCard(it: it, shut: shut, visit: visit)
        StopBookCard(it: it, shut: shut, visit: visit)
        StopInfoSection(
            it: it, hasOpen: opensKnown(factOf(it.id), it.c, shut), noBook: bookUnknown(it, shut),
            withStay: false)
        StopHintRows(it: it)
        StopLinkRow(it: it)
        // 沒資料的城市沒有告知卡，今天那塊沒有那顆，提醒照樣放這裡
        if !todayBlock || !trip.hasPack {
            StopAllergyEntry(it: it, trip: trip) {
                pane = .allergy
            }
        }
        StopSpendLine(id: id, it: it, trip: trip, day: found.s.day)
        // 有位置、只是韓文地址沒查到的站（自己加、Apple 地圖查的）不算「不知道在哪」：找路照給（整合補的）
        if it.kr.isEmpty && (it.lat == nil || it.lng == nil) {
            StopNoPlace(it: it)
        } else if !todayBlock {
            VStack(alignment: .leading, spacing: T.Space.s3) {
                StopLegText(trip: trip, found: found)
                StopRouteButtons(it: it) {
                    driver = true
                }
            }
        }
        edit
        StopPhotoBlock(id: id, it: it, tripId: trip.id)
        if let f = factOf(it.id), !f.src.isEmpty {
            StopSourceEntry(fact: f)
        }
        StopOtherMaps(it: it)
    }

    /// 出狀況時的修法（共用的 FixBlock）：不開的那句、為什麼這樣修可行、移過去那一顆主鈕、「手機算的」。
    /// 不開的那句沿用 stop-closed、stop-part-closed，標頭就不再講一次。移站本來就能復原，不加確認框
    private func fixBlock(_ fix: StopFix) -> some View {
        let dayWord: String = today ? "今天" : "這天"
        let what: String =
            shut.map { (s: StopShut) -> String in "\(dayWord)\(kindWords(it.c).shut)：\(s.why)" }
            ?? partShut ?? ""
        return FixBlock(
            title: what, why: fix.why, source: "手機算的",
            actionTitle: fix.title, action: { applyFix(fix) }, primary: true,
            identifier: "stop-fix-block", titleId: shut == nil ? "stop-part-closed" : "stop-closed",
            actionId: "stop-fix", icon: shut == nil ? "clock" : "calendar")
    }

    private var edit: some View {
        StopEditBlock(
            id: id, it: it, trip: trip, today: today,
            onSwap: { pane = .swap },
            onPull: { pull() })
    }

    /// 拔蘿蔔那一下自己淡入淡出，所以開和關都不要系統的滑入動畫
    private func setPulled(_ next: StopPulled?) {
        var quiet: Transaction = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            pulled = next
        }
    }

    /// 去過了，拔起來：先開拔蘿蔔那一下，再改狀態（跟下一站卡同一個做法）。能復原
    private func pull() {
        let stopId: String = id
        let name: String = it.n
        let line: String = PULL_LINES.randomElement() ?? ""
        setPulled(StopPulled(name: name, size: it.s, line: line))
        // 同一下還開著全螢幕的拔蘿蔔，資料不帶動畫，兩個才不會撞在一起
        store.act(undoable: true, animated: false) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            guard let x = findItem(trip, stopId) else { return nil }
            trip.slots[x.si].items[x.ii].status = .pulled
            d.trip = trip
            return "「\(name)」拔起來了。"
        }
    }

    /// 照算好的修法移過去。跟移到別的時段同一條規則（moveItem），按下那一刻的時段過了就不移，講原因。能復原
    private func applyFix(_ fix: StopFix) {
        let stopId: String = id
        let name: String = it.n
        let day: Int = fix.day
        let part: Part = fix.part
        let title: String = fix.title
        let at: TripNow? = now
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let err: String? = moveItem(&trip, stopId, day, part, at)
            d.trip = trip
            if let err { return err }
            return "「\(name)」\(title)了。"
        }
    }

    /// 右上角「這站不去」（跟下一站卡同一個名字，多米 2026-12-09 決定 7）。
    /// 跟移到別的時段、換一個分開放（.uiux/03-線框/方向說明-暫定.md：A5 畫的時候定的）
    private var removeButton: some View {
        Button {
            if choices.isEmpty {
                // 自己加的、AI 加的站沒有東西可以記成「以後不排」，直接放到下次再來，提示條上有復原
                drop(nil)
            } else {
                pane = .drop
            }
        } label: {
            // 導覽列會幫它畫一顆膠囊底，左右留一點空，字才不會貼邊
            DomyText("這站不去", .body, tone: .strong, lines: 1)
                .padding(.horizontal, T.Space.s2)
                .frame(minHeight: T.Size.touch)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("stop-remove")
    }

    @ViewBuilder
    private func paneView(_ p: StopPane) -> some View {
        switch p {
        case .swap:
            StopSwapPane(
                it: it, trip: trip,
                onPick: { (place: Place) -> Void in later { swap(place) } },
                onClose: { pane = nil })
        case .drop:
            StopDropPane(
                it: it, choices: choices,
                onPick: { (choice: LearnChoice?) -> Void in later { drop(choice) } },
                onClose: { pane = nil })
        case .allergy:
            SheetScaffold("過敏告知卡", onClose: { pane = nil }) {
                AllergyCardView(list: tripSettings(store.s.settings, trip.tweaks).allergy)
            }
            // 半頁，上面還看得到這一站（線框 A13）。韓文五行要一次看完，比系統的半頁高一點
            .presentationDetents([.fraction(0.75), .large])  // domy-ignore: 半頁高度照 A13
        }
    }

    /// 先收半頁，收完再做
    private func later(_ f: @escaping () -> Void) {
        afterPane = f
        pane = nil
    }

    private func runAfterPane() {
        let f: (() -> Void)? = afterPane
        afterPane = nil
        f?()
    }

    /// 這站不去。choice 有給的話，順便記成「以後都不排」；兩件事算同一步，可以一起復原。
    /// 跟下一站卡走同一步（RadishCore/StopFix.swift 的 dropStop）
    private func drop(_ choice: LearnChoice?) {
        Haptic.impact(.light)
        let stopId: String = id
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return dropStop(&d, stopId, choice)
        }
    }

    /// 換成候選的那一個。換完這一站的代號會變，這一頁會自己回上一頁
    private func swap(_ p: Place) {
        let stopId: String = id
        let name: String = it.n
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            let old: Stop? = findItem(trip, stopId)?.it
            let err: String? = replaceWith(&trip, stopId, p)
            d.trip = trip
            if err == nil, let old { returnSwapped(&d, old) }
            return err ?? "「\(name)」換成「\(p.n)」了。"
        }
    }
}
