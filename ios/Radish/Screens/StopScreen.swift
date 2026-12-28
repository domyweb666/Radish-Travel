// 一站（S06，線框 .uiux/03-線框/線框/A5-Stop）：推進頁。
// 2026-12-24（介面重新規劃片 7，.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 Stop）：還沒去的站收成一屏，五塊：
// 標題（名字、當地名稱、第幾天哪個時段哪一帶）→ 要先訂的卡（有才有；排在今天的站，這個位置先放「今天這站」：
// 怎麼來、給司機看、找路、去過了收起來、記一筆）→ 三列（開放、建議停留、怎麼去）→ 不是今天的站，給司機看和找路接在這裡
// （2026-12-25 新手走查：原本收在第二層，臨時想先去的人找不到）→ 兩顆並排（換一個、移到別天）
// → 一列推進第二層（Screens/StopMoreScreen.swift：記一筆（今天的站上面已經有，不放）、照片、來源、你貼的連結、小提醒、其他地圖、全年的開放、訂之前要知道的）。
// 出狀況的修法（FixBlock）留在標題下面。
// 右上角「改」（2026-12-26 以前是沒有字的「⋯」）打開改這一站（Sheets/StopMenuSheet.swift，跟這趟站列右邊那顆同一張）：鎖住、這站不去都在那裡，這一頁自己不再放。
// 換一個、移到別天、訂的時間也都開 Sheets 的半頁，這一頁自己開的只剩過敏告知卡，給司機看是全螢幕。
// 去過的站照舊：最上面那一行下面就是寫一句和照片，再來花的、須知、韓文名和找路、開放、來源。
// QC-0013：不再顯示「為什麼排」；照片（去沒去過都能加）和「在這裡花的」在 StopScreenMine.swift。
// 原本是彈出卡 mobile/src/sheets/StopSheet.tsx（SwiftUI 版的 Sheets/StopSheet.swift），2026-11-23 改成推進頁。
// 這趟裡找不到的話改查首爾資料包（附近還有什麼的「看那站」、剛拿掉又從舊的入口進來的），只給看。
// 「我的時間和備註」（StopMineRow，2026-12-29）：寫了的在兩顆並排上面，沒寫的在最下面。
// 每一塊的畫面在 StopScreenParts.swift 和 Components/StopFacts.swift。
import SwiftUI

struct StopScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    /// 這一頁看過這一站在這趟裡。記在這裡不靠 onChange 的舊值：掛在 Group 上的 onChange 是跟著裡面那一頁走的，
    /// 站不見的那一下裡面換成另一頁，新的那一份從「不在」開始算，等不到「從在變成不在」，就不會退
    @State private var wasHere: Bool = false
    private let id: String

    init(id: String) {
        self.id = id
    }

    var body: some View {
        let trip: Trip? = store.s.trip
        let found: Found? = trip.flatMap { (t: Trip) -> Found? in findItem(t, id) }
        // 別的城市那一趟不會查到首爾的地點
        let place: Place? = found == nil ? placesOf(trip?.city).first(where: { (p: Place) -> Bool in p.id == id }) : nil  // city-ok: 不在這趟裡的地方只查得到資料包的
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
        // 剛被拿掉、換掉（在改這一站半頁按的、或用講的改掉的）：這一站不在這趟裡了，回上一頁。提示條上有復原
        .onChange(of: found != nil, initial: true) { (_: Bool, now: Bool) in
            if now {
                wasHere = true
            } else if wasHere {
                // 先收回再退：換頁那一下就算叫到兩次，也只退一層
                wasHere = false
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
/// 不給移時段、換一個、不想去、收起來；要排進來在附近還有什麼那張半頁按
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
            SheetScaffold(foodCardTitle(store.s.trip, store.s.settings), onClose: { allergy = false }) {
                AllergyCardView(list: tripSettings(store.s.settings, store.s.trip?.tweaks).allergy)
            }
            .sheetHeights([.fraction(0.75), .large])  // domy-ignore: 半頁高度照 A13
            .environment(store)
            .environment(sheets)
            .environment(nav)
            .tint(C.accent)
        }
        .fullScreenCover(isPresented: $driver) {
            DriverView(
                name: place.n, kr: place.kr, addr: factOf(place.id)?.addr,
                wheelchair: store.s.settings.body.contains(.wheelchair))
        }
    }

    private var header: some View {
        let picture: StopPicture? = StopPicture(photos: nil, scene: sceneOf(place.id), edge: StopPicture.page)
        return StopSide(picture) {
            headerLines(icon: picture == nil)
        }
    }

    /// icon 是要不要放種類圖示：有場景圖就不放，種類後面那行字有寫
    private func headerLines(icon: Bool) -> some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            HStack(alignment: .center, spacing: T.Space.s3) {
                if icon {
                    CatIcon(place)
                }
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

/// 剛收起來的那一站。有值的時候整個畫面是收一張牌的那一下（跟下一站卡同一個做法）
private struct StopPulled: Identifiable {
    let id: UUID = UUID()
    let name: String
    let line: String
    let card: VisitedCard
    let earlier: [VisitedCard]
}

/// 找得到這一站時的整頁
private struct StopPage: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav
    let id: String
    let trip: Trip
    let found: Found

    /// 過敏告知卡（半頁）。這一頁自己開的半頁只剩這一張
    @State private var allergy: Bool = false
    @State private var driver: Bool = false
    /// 剛收起來的那一站。有值的時候整個畫面是收一張牌的那一下
    @State private var pulled: StopPulled? = nil

    private var it: Stop { found.it }

    /// 自己寫過幾點到或備註，或站名裡黏著時間、可以拆出來
    private var noted: Bool {
        return it.clock != nil || it.memo != nil || splitNameClock(it) != nil
    }

    /// 右上角放不放「改」。去過的站、已經回來的這趟，改這一站半頁裡沒有可以改的，就不放
    private var canEdit: Bool {
        return it.status == .kept && store.phase != Phase.done
    }

    var body: some View {
        Screen(it.n) {
            content
        }
        .toolbar {
            if canEdit {
                if #available(iOS 26.0, *) {
                    // 「改」自己有底和框，跟站列那顆一樣；系統再畫一層玻璃底會疊成兩圈，關掉
                    ToolbarItem(placement: .topBarTrailing) {
                        menuButton
                            // 關掉底之後系統留給底的那一點空還在，會離右緣 20；往右推回來，跟左邊返回離左緣一樣是 16
                            .offset(x: T.Space.s1)
                    }
                    .sharedBackgroundVisibility(.hidden)
                } else {
                    ToolbarItem(placement: .topBarTrailing) {
                        menuButton
                    }
                }
            }
        }
        .sheet(isPresented: $allergy) {
            SheetScaffold(foodCardTitle(trip, store.s.settings), onClose: { allergy = false }) {
                AllergyCardView(list: tripSettings(store.s.settings, trip.tweaks).allergy)
            }
            // 半頁，上面還看得到這一站（線框 A13）。韓文五行要一次看完，比系統的半頁高一點
            .sheetHeights([.fraction(0.75), .large])  // domy-ignore: 半頁高度照 A13
            .environment(store)
            .environment(sheets)
            .environment(nav)
            .tint(C.accent)
        }
        .fullScreenCover(isPresented: $driver) {
            DriverView(
                name: it.n, kr: it.kr, addr: factOf(it.id)?.addr, city: trip.cityNow,
                wheelchair: store.s.settings.body.contains(.wheelchair))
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

    /// 這站排在今天（旅途中）。只有今天的站，收起來是實心主鈕（多米 2026-12-09 決定 2 甲）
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
            it: it, trip: trip, slot: found.s, shut: shut, partShut: partShut, caution: caution,
            fixed: plan != nil, booking: stopHasBookCard(it, shut)
        )
        .padding(.top, -T.Space.s4)
        // 收一張牌那一下掛在這一行上：這一行去沒去過都在，收起來的同時下面換成去過的排法也不會跟著不見
        .fullScreenCover(item: $pulled) { (p: StopPulled) in
            PullMoment(name: p.name, line: p.line, card: p.card, earlier: p.earlier) {
                setPulled(nil)
            }
            .presentationBackground(Color.clear)
        }
        if it.status == .pulled {
            pulledContent
        } else {
            keptContent(plan)
                // 規格：標題那一塊到第一張卡隔 16。外框每塊隔 24，這裡縮回 8
                .padding(.top, -T.Space.s2)
        }
    }

    /// 去過了：最上面那一行下面就是那一句和照片，先寫回憶；再來花的、須知、韓文名和找路。開放、怎麼訂照整年的寫在後面
    @ViewBuilder
    private var pulledContent: some View {
        StopVisitBlock(id: id, it: it, tripId: trip.id)
        StopMineRow(id: id, it: it, tripId: trip.id)
        StopPhotoBlock(id: id, it: it, tripId: trip.id)
        StopSpendBlock(id: id, it: it, trip: trip, day: found.s.day)
        StopInfoSection(
            it: it, hasOpen: opensKnown(factOf(it.id), it.c, shut), noBook: bookUnknown(it, shut))
        StopHintRows(it: it)
        StopLinkRow(it: it)
        StopAllergyEntry(it: it, trip: trip) {
            allergy = true
        }
        StopPlaceCard(it: it) {
            driver = true
        }
        StopUnpullButton(id: id, it: it)
        StopFactBlocks(it: it, shut: shut, visit: visit)
        StopOtherMaps(it: it)
    }

    /// 還沒去：收成一屏，每塊隔 12（外框是每塊隔 24，所以自己包一欄）。
    /// 出狀況的修法最先；排在今天的接著放「今天這站」（交通、找路、收起來，第一屏就按得到）；
    /// 再來要先訂的卡、三列、找路兩顆（不是今天的站）、兩顆並排、推進第二層的那一列。
    /// 須知、照片、花的、來源、其他地圖都在第二層
    private func keptContent(_ fix: StopFix?) -> some View {
        // 今天這塊只有旅途中的今天才有（today 看的就是旅途中第幾天）
        let todayBlock: Bool = today
        return VStack(alignment: .leading, spacing: T.Space.s3) {
            if let fix {
                fixBlock(fix)
            }
            if todayBlock {
                StopTodayBlock(
                    trip: trip, found: found, fixed: fix != nil,
                    onDriver: { driver = true },
                    onAllergy: { allergy = true },
                    onPull: { pull() }
                )
                // 沒資料的城市沒有告知卡，今天那塊沒有那顆，當天要看的提醒照樣放這裡
                if !trip.hasPack {  // city-ok: 告知卡只有韓文的，別的城市放提醒
                    StopAllergyEntry(it: it, trip: trip) {
                        allergy = true
                    }
                }
            }
            // 一頁只留一顆實心主鈕：上面有收起來、修法的時候，打開訂票頁退成次要樣子
            StopBookCard(it: it, shut: shut, visit: visit, primary: !todayBlock && fix == nil)
            StopBriefCard(trip: trip, found: found, shut: shut, visit: visit, cautioned: caution != nil, withWay: !todayBlock)
            // 不是今天的站也會臨時想先去：給司機看、找路接在「怎麼去」下面，不用進第二層找。
            // 排在今天的站這兩顆在上面「今天這站」那一塊，這裡不再放一次
            if !todayBlock && (!it.kr.isEmpty || (it.lat != nil && it.lng != nil)) {
                StopRouteButtons(it: it, onDriver: { driver = true })
            }
            // 有位置、只是韓文地址沒查到的站（自己加、Apple 地圖查的）不算「不知道在哪」
            if it.kr.isEmpty && (it.lat == nil || it.lng == nil) {
                StopNoPlace(it: it)
            }
            // 寫了的放在按鈕上面看得到；還沒寫的放最下面，不把第一屏撐長
            if noted {
                StopMineRow(id: id, it: it, tripId: trip.id)
            }
            StopActionPair(id: id, trip: trip, today: todayBlock, onPull: { pull() })
            StopMoreRow(it: it, today: todayBlock)
            if !noted {
                StopMineRow(id: id, it: it, tripId: trip.id)
            }
        }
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

    /// 右上角「改」：打開改這一站（換一個、移到別天或別的時段、訂好了、鎖住、這站不去）。
    /// 樣子和念法跟這趟站列右邊那顆一樣。導覽列不會跟著字變高，所以字只放到一般字級的最大
    private var menuButton: some View {
        DomyButton("改", variant: .secondary, size: .compact, label: "改這一站：\(it.n)") {
            sheets.open(.stopMenu(id: id))
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .fixedSize()
        .accessibilityIdentifier("stop-menu-open")
    }

    /// 收一張牌那一下自己淡入淡出，所以開和關都不要系統的滑入動畫
    private func setPulled(_ next: StopPulled?) {
        var quiet: Transaction = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            pulled = next
        }
    }

    /// 去過了，收起來：先演收一張牌那一下，再改狀態（跟下一站卡同一個做法）。能復原
    private func pull() {
        let stopId: String = id
        let name: String = it.n
        let line: String = PULL_LINES.randomElement() ?? ""
        setPulled(
            StopPulled(name: name, line: line, card: VisitedCard(it, trip), earlier: cardsInCase(trip, except: stopId)))
        // 同一下還開著全螢幕的收牌動畫，資料不帶動畫，兩個才不會撞在一起
        store.act(undoable: true, animated: false) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            guard let x = findItem(trip, stopId) else { return nil }
            trip.slots[x.si].items[x.ii].status = .pulled
            d.trip = trip
            return "「\(name)」收起來了。"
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
}
