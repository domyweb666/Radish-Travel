// 「我」這一包五個畫面，同一個 MeScreen 照模式畫（2026-12-15 拆開，原本一頁七區要捲四個螢幕）：
// 1. 我（分頁最上層，root）：我的旅行（現在這趟、開新的一趟）、平常的我那一組、備份那一組、外觀那一組、使用說明那一組，每列一個去處、右邊寫現在的值。最下面一行版本號。
// 2. 平常的我（Push.me）：旅遊類型、每趟都沿用的十一列（住哪一帶只有首爾列）、從哪裡出發、從行程學到的（有才出現）、預算。每段灰字最多一行。
// 3. AI 和資料（Push.data，MeDataScreen）：送給 AI 的資料、資料包日期、地鐵班表的出處、開發測試用的入口，全部清掉重來單獨一塊在最下面。
// 4. 備份（Push.backup，MeBackupScreen）：備份檔（BackupRows.swift）、文字備份。2026-12-24 從 AI 和資料搬出來，在「我」自己一列。
// 5. 開發測試用（Push.dev，MeDevScreen）：Claude API 金鑰、連電腦的 Claude CLI，每一版都從「AI 和資料」進得來（2026-12-25 新手走查）；
//    假裝現在是、更新提示測試只有測試版才畫，測試版在根頁最下面也有一個入口。
// 2026-12-24 介面重新規劃片 1（.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 Me）：根頁照新的分組；「支援對話」那一列改叫「回報問題」。
// 2026-12-28 照豆鍵的設定補齊：「成就」加回來，多了外觀、使用說明、新功能。沒有恢復購買：通行證是消耗型，Apple 不給恢復（PassSheet.swift）。
// 點一列打開來改的那些卡在 MeEditors.swift。對應 mobile/src/screens/MeScreen.tsx。
import StoreKit
import SwiftUI
import UIKit
import UpdateNotice

/// 「我」底下自己一頁的那一區：AI 和資料（Push.data）、備份（Push.backup）、開發測試用（Push.dev）
fileprivate enum MeOnly {
    case data, backup, dev

    var title: String {
        switch self {
        case .data: return "AI 和資料"
        case .backup: return "備份"
        case .dev: return "開發測試用"
        }
    }
}

/// 根頁「我的旅行」那一組的第一列：上面這趟的名字，下面一行什麼時候出發。點了進我的旅行
private struct MeTripsRow: View {
    let title: String
    let meta: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                    DomyText(title, .headline, lines: 2)
                    DomyText(meta, .footnote, tone: .secondary, numeric: true)
                }
                .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row + T.Space.s3)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title)，\(meta)")
        .accessibilityAddTraits(.isButton)
    }
}

/// 根頁「我的旅行」那一組的第二列：加號和產品色的字。按了就開一趟，不是進下一頁，所以不畫箭頭
private struct MeNewTripRow: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                LineIcon(IconPaths.plus, color: C.strong)
                DomyText(title, .headline, tone: .strong).fillLeading()
            }
            .padding(.vertical, T.Space.s2)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
    }
}

/// 開發版一律看得到「開發測試用」
#if DEBUG
    private let DEV_ALWAYS: Bool = true
#else
    private let DEV_ALWAYS: Bool = false
#endif

/// 這一份是不是從 TestFlight 裝的：App Store 的收據寫著 sandbox 才算。
/// 拿不到收據（沒網路、沒登入）就當不是，寧可藏起來也不讓一般人看到開發用的列。
/// 注意：App 審核拿到的那一份也是 sandbox，審核的人看得到這一頁
private func fromTestFlight() async -> Bool {
    do {
        let result: VerificationResult<AppTransaction> = try await AppTransaction.shared
        switch result {
        case .verified(let tx):
            return tx.environment == .sandbox
        case .unverified(let tx, _):
            return tx.environment == .sandbox
        }
    } catch {
        return false
    }
}

struct MeScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets
    @State private var editing: MeEditing?
    @State private var backup: String = ""
    @State private var importErr: String?
    /// 是不是測試版：根頁要不要放「開發測試用」那一列，那一頁要不要畫測試用的兩塊。開發版一開始就是 true；正式簽的版本問過收據才知道
    @State private var showDev: Bool = DEV_ALWAYS
    /// 按了開新的一趟、現在這趟還沒走完：先問一次
    @State private var askNewTrip: Bool = false
    /// 旅行牌開著的那一次
    @State private var travel: TravelOpen? = nil
    /// 多米回了幾則還沒讀，所有回報加起來（App 回到前景時問官網、清單頁撈到時加總，SupportChatUnread 存的）
    @AppStorage(SupportChatSetup.unreadKey) private var supportUnread: Int = 0
    /// App Store 有新版本時要不要提醒。關掉就不查、不提醒（Packages/UpdateNotice 讀同一個鍵）
    @AppStorage(UpdateNoticeSetup.enabledKey) private var productUpdates: Bool = true
    /// 外觀：跟著系統、淺色、深色。外殼（RadishApp.swift）讀同一個鍵
    @AppStorage(LookMode.key) private var look: LookMode = .system
    /// 這支手機上次存好備份檔是哪一天（BackupRows.swift 存的）。沒存過是空的，備份那一列就不寫日期
    @AppStorage(BACKUP_SAVED_KEY) private var backupSaved: String = ""
    /// true 是「我」分頁的最上層：一張短清單。false 是推進來的平常的我
    private let root: Bool
    /// 只畫其中一區、自己一頁（MeDataScreen、MeDevScreen 用）。nil 是根頁或平常的我
    private let only: MeOnly?

    init(root: Bool = false) {
        self.root = root
        self.only = nil
    }

    fileprivate init(only: MeOnly) {
        self.root = false
        self.only = only
    }

    private var st: Settings { store.s.settings }

    var body: some View {
        Group {
            if root {
                Screen("我", actions: { TopActions() }) {
                    rootSections
                }
            } else if let only {
                Screen(only.title) {
                    onlySections(only)
                }
            } else {
                Screen("平常的我") {
                    usualSections
                }
            }
        }
        .sheet(item: $editing, onDismiss: { importErr = nil }) { (kind: MeEditing) in
            MeEditorSheet(kind: kind, backup: $backup, importErr: $importErr, close: { editing = nil })
                .environment(store)
                .tint(C.accent)
        }
        .modifier(NewTripAsk(asking: $askNewTrip, start: { startNewTrip() }))
        // 牌上那顆寫「用這張開一趟」：先存好，再照開新的一趟那一套走，現在這趟還沒走完會先問
        .modifier(TravelCover(open: $travel, onUsed: { newTrip() }))
        .task {
            if (root || only == .dev) && !showDev {
                showDev = await fromTestFlight()
            }
        }
    }

    /* ---------- 我（根頁） ---------- */

    /// 五組：我的旅行、平常的我那一組、備份那一組、外觀和產品更新、使用說明那一組。
    /// 沒有東西的（下次再來、去過的地方）不出現；成就一直都在。測試版才有的開發測試用留在最下面
    @ViewBuilder private var rootSections: some View {
        tripsBlock
        DomySection {
            SettingsRow("平常的我", value: TRIP_KIND[need: store.s.kind]) {
                nav.push(.me)
            }
            .accessibilityIdentifier("me-row-usual")
            if !store.s.seeds.isEmpty {
                SettingsRow("下次再來", value: "\(store.s.seeds.count) 站") {
                    nav.push(.later)
                }
                .accessibilityIdentifier("me-row-later")
            }
            if !worldOf(store.s).isEmpty {
                SettingsRow("去過的地方", value: worldValue) {
                    nav.push(.world)
                }
                .accessibilityIdentifier("me-row-world")
            }
            SettingsRow("成就", value: milestoneValue(milestones(store.s), store.s.stickers)) {
                nav.push(.achievements)
            }
            .accessibilityIdentifier("me-row-achievements")
        }
        DomySection {
            // 有記上次存檔那天才寫日期；沒存過不寫「還沒備份」
            SettingsRow("備份", value: backupSavedText(backupSaved, today: store.today)) {
                nav.push(.backup)
            }
            .accessibilityIdentifier("me-row-backup")
            SettingsRow("AI 和資料", value: store.aiDest == nil ? "沒接 AI" : "有接 AI") {
                nav.push(.data)
            }
            .accessibilityIdentifier("me-row-data")
        }
        DomySection(footer: "App Store 有新版本時提醒你一次。") {
            lookRow
            ToggleRow(UpdateNoticeText.settingsTitle, icon: "bell.badge.fill", isOn: $productUpdates)
                .accessibilityIdentifier("me-updates")
        }
        helpBlock
        if showDev {
            DomySection {
                SettingsRow("開發測試用") {
                    nav.push(.dev)
                }
                .accessibilityIdentifier("me-row-dev")
            }
        }
        DomyText(versionLine, .footnote, tone: .secondary, align: .center)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("me-version")
    }

    private var lookRow: some View {
        PickerRow("外觀", value: look.title) {
            ForEach(LookMode.allCases, id: \.self) { (mode: LookMode) in
                Button(mode.title) { look = mode }
            }
        }
        .accessibilityIdentifier("me-row-look")
    }

    /// 使用說明、新功能、回報問題
    private var helpBlock: some View {
        DomySection {
            SettingsRow("使用說明") {
                nav.push(.help)
            }
            .accessibilityIdentifier("me-row-help")
            // 這一版沒寫新功能就沒有這一列
            if !UpdateNoticeSetup.newsLines.isEmpty {
                SettingsRow(UpdateNoticeText.whatsNewTitle) {
                    nav.push(.news)
                }
                .accessibilityIdentifier("me-row-whatsnew")
            }
            // 回報問題：寫意見、附截圖給多米，回覆出現在同一頁（SupportChat/ 那一包）
            if SupportChatSetup.config != nil {
                SettingsRow("回報問題", value: supportUnread > 0 ? SupportChatText.unreadBadge(supportUnread) : nil) {
                    nav.push(.support)
                }
                .accessibilityIdentifier("me-row-support")
            }
        }
    }

    /// 我的旅行：小標、現在這趟那一列（點了進我的旅行，其他排好的、收起來的都在那一頁）、開新的一趟
    private var tripsBlock: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText("我的旅行", .footnote, tone: .secondary)
                .padding(.horizontal, T.Space.s1)
                .accessibilityAddTraits(.isHeader)
            DomySection {
                MeTripsRow(title: tripsTitle, meta: tripsMeta) {
                    nav.push(.trips)
                }
                .accessibilityIdentifier("me-row-trips")
                MeNewTripRow(title: store.s.trip == nil ? "開一趟" : "開新的一趟") {
                    newTrip()
                }
                .accessibilityIdentifier("me-row-new-trip")
            }
        }
    }

    /// 現在這趟還沒走完就先問，按了取消什麼都不動；沒有這趟、已經走完的直接開
    private func newTrip() {
        if store.asksBeforeNewTrip {
            askNewTrip = true
            return
        }
        startNewTrip()
    }

    /// 現在這趟先讓出來（可以復原），再切到這趟分頁，那裡就是開一趟。還沒走完的放到其他排好的，在我的旅行找得回來；
    /// 已經走完的收進去過的地方、升起回顧。問的字、問不問、怎麼讓出來跟我的旅行那一頁共用（TripsScreen.swift）
    private func startNewTrip() {
        store.startNewTrip(sheets, go: { nav.show(.trip) })
    }

    /// 還在排的一共幾趟：現在這趟、其他排好的，加上去過的地方找不到的（跟我的旅行那一頁列的一樣）
    private var tripsCount: Int {
        return (store.s.trip == nil ? 0 : 1) + store.s.shelf.count + basketsOutsideWorld(store.s).count
    }

    /// 有這趟寫這趟的名字；沒有就寫這一列是什麼
    private var tripsTitle: String {
        return store.s.trip.map { (t: Trip) -> String in tripTitle(t) } ?? "排好的旅行"
    }

    /// 例：1/8（五）出發・現在這趟。還有別趟時後面多寫一共幾趟，才知道點進去還有
    private var tripsMeta: String {
        let count: Int = tripsCount
        guard let trip = store.s.trip else {
            return count == 0 ? "還沒有" : "\(count) 趟"
        }
        var parts: [String] = []
        switch store.phase {
        case .plan?:
            parts.append("\(fmtDayFar(trip.start, today: store.today))出發")
        case .trip(let day)?:
            parts.append("旅途中第 \(day) 天")
        case .done?:
            parts.append("已經回來了")
        case nil:
            break
        }
        parts.append("現在這趟")
        if count > 1 {
            parts.append("一共 \(count) 趟")
        }
        return parts.joined(separator: "・")
    }

    private var worldValue: String {
        let list: [WorldCountry] = worldOf(store.s)
        let cities: Int = list.reduce(0) { (n: Int, c: WorldCountry) -> Int in n + c.cities.count }
        return "\(list.count) 個國家、\(cities) 個城市"
    }

    /// 例：蘿蔔旅行 0.10.0（12）
    private var versionLine: String {
        let info: [String: Any] = Bundle.main.infoDictionary ?? [:]
        let version: String = info["CFBundleShortVersionString"] as? String ?? ""
        let build: String = info["CFBundleVersion"] as? String ?? ""
        return build.isEmpty ? "黑桃旅行 \(version)" : "黑桃旅行 \(version)（\(build)）"
    }

    /* ---------- 平常的我 ---------- */

    @ViewBuilder private var usualSections: some View {
        kindSection
        TravelRow { travel = TravelOpen(store) }
        usualSection
        homeSection
        if !st.learned.isEmpty {
            learnedSection
        }
        budgetSection
    }

    /// 自己一頁的那一區：AI 和資料、備份、開發測試用
    @ViewBuilder private func onlySections(_ part: MeOnly) -> some View {
        switch part {
        case .data:
            dataSection
            subwaySection
            devEntrySection
            resetSection
        case .backup:
            backupSection
        case .dev:
            DomySection {
                // 填了就直接問 Claude；金鑰存在鑰匙圈，不進備份
                row("Claude API 金鑰", store.claudeKeySet ? maskedClaudeKey(CLAUDE_KEY) : "沒有填", .claude)
                row("連電腦的 Claude CLI", store.bridgeSet ? maskedBridge(BRIDGE_URL) : "沒有連", .bridge)
            }
            if showDev {
                if let trip = store.s.trip {
                    debugSection(trip)
                }
                updateTestSection
            }
        }
    }

    /// 旅遊類型：個人遊、親子遊、情侶、朋友多人各一套平常的我，選哪一種下面就是那一套，整個 app 也照那一套。
    /// 換了不給「復原」：提示條的復原退不回這一步（審查 #87），再點一次原本那種就回來了
    /// 換了不會改這趟是哪一種（switchKind 只動 kind 和 settings，這趟照自己那一套，見 tripOwnSettings），
    /// 所以這趟跟現在這一種不同時，灰字和提示條都講清楚這趟排好的站沒動（字在 TripKind.swift）。
    /// 開一趟時沒選跟誰去的，不講這趟是哪一種。
    /// 不講「之後開一趟照這套排」：開一趟的表單可以另選類型（StartTrip 會 switchKind）；
    /// 也不講「還是照某一套排」：舊檔這趟沒記類型時，tripOwnSettings 回的是現在這一套，換一版會照新的
    private var kindSection: some View {
        let now: TripKind = store.s.kind
        let tripKind: String? = store.s.trip.flatMap { (t: Trip) -> String? in tripKindNote(now, t) }
        // 換一種整頁的值都跟著換，新手會以為設定被洗掉：先講清楚原本那套還在（多米 2026-12-26 定維持四套）
        let keeps: String = "每一種各記一套。換了之後，原本那套還在，點回來就是原樣。過敏和絕對不吃的只有一份，每一種旅行都算數。"
        let note: String = keeps + (tripKind ?? "")
        return DomySection("旅遊類型", footer: note) {
            ChipRow {
                ForEach(TripKind.allCases, id: \.self) { (k: TripKind) in
                    Chip(kindChipText(store.s, k), selected: now == k, onSurface: true) {
                        if k == now {
                            // 點了本來就選著的：值沒變，記下是他自己選的
                            if store.s.kindTold != true {
                                store.mutate { (d: inout AppState) in d.kindTold = true }
                            }
                            return
                        }
                        Haptic.select()
                        store.act(undoable: false) { (d: inout AppState) -> String? in
                            guard switchKind(&d, k) else { return nil }
                            d.kindTold = true
                            return kindSwitchedText(k, d.trip)
                        }
                    }
                    .accessibilityIdentifier("me-kind-\(k.rawValue)")
                }
            }
            .padding(.vertical, T.Space.s3)
        }
    }

    /// 清單上的一列：右邊寫現在的值，點了打開那一項
    private func row(_ label: String, _ value: String?, _ kind: MeEditing) -> some View {
        SettingsRow(label, value: value) {
            editing = kind
        }
        .accessibilityIdentifier("me-row-\(kind.rawValue)")
    }

    /* ---------- 每一列右邊的字 ---------- */

    private var purposeText: String {
        if st.purposes.isEmpty { return "都可以" }
        let names: [String] = st.purposes.map { (k: Purpose) -> String in PURPOSE[need: k] }
        return names.joined(separator: "、")
    }

    private var foodText: String {
        let fp: [FoodKind: Int] = foodPct(st)
        var top: FoodKind = .street
        var best: Int = fp[.street] ?? 0
        for k in FoodKind.allCases {
            let v: Int = fp[k] ?? 0
            if v > best {
                top = k
                best = v
            }
        }
        return "\(FOOD[need: top].name)為主"
    }

    private var eatText: String {
        var parts: [String] = []
        if !st.allergy.isEmpty { parts.append("過敏 \(st.allergy.count) 樣") }
        if !st.avoid.isEmpty { parts.append("不吃 \(st.avoid.count) 樣") }
        let meh: [String] = mehShown(st)
        if !meh.isEmpty { parts.append("不愛 \(meh.count) 樣") }
        return parts.isEmpty ? "沒有" : parts.joined(separator: "、")
    }

    private var likesText: String {
        let likes: [Cat] = Cat.allCases.filter { (k: Cat) -> Bool in (st.play[k] ?? 0) != 0 }
        var names: [String] = likes.map { (k: Cat) -> String in CAT[need: k] }
        names.append(contentsOf: st.tags)
        if names.isEmpty { return "都可以" }
        if names.count > 2 { return "\(names[0])等 \(names.count) 種" }
        return names.joined(separator: "、")
    }

    private var bodyText: String {
        if st.body.isEmpty { return "沒有" }
        let names: [String] = st.body.map { (k: BodyLimit) -> String in BODY_TEXT[k] ?? "" }
        return names.joined(separator: "、")
    }

    /* ---------- 區塊 ---------- */

    /// 住宿偏好不影響排哪幾站（PlanGenerate 不看 stay），灰字要跟點進去那張講的一樣
    private var usualSection: some View {
        DomySection(TRIP_KIND[need: store.s.kind], footer: "設一次，每趟都沿用。住宿偏好不影響排哪幾站。") {
            row("旅行回來想怎樣", purposeText, .purposes)
            row("一天排多滿", MeOptions.label(MeOptions.pace, st.pace), .pace)
            row("吃的偏好", foodText, .food)
            row("過敏和不吃的", eatText, .avoid)
            row("喜歡做什麼", likesText, .play)
            row("早上", MeOptions.label(MeOptions.wake, st.wake), .wake)
            row("怎麼移動", MeOptions.label(MeOptions.move, st.move), .move)
            row("一天能走多少", MeOptions.label(MeOptions.walk, st.walk), .walk)
            row("身體上要避開的", bodyText, .body)
            if store.s.trip?.hasPack ?? true {  // city-ok: 住哪一帶只有首爾有分區。還沒有這趟照舊列
                row("住哪一帶", MeOptions.label(MeOptions.base, st.base), .base)
            }
            // QC-0013 #105：從預算那區搬上來，估花費和 AI 推薦旅館都照這個
            row("住宿偏好", MeOptions.label(MeOptions.stays, st.stay), .stay)
        }
    }

    /// 從哪裡出發：四種旅行共用一份，所以不放在上面那一組。沒選過照手機的地區猜（homeOfPhone）
    private var homeSection: some View {
        DomySection(footer: "每一種旅行都算數。沒選過先當台灣，手機地區設在香港、澳門、馬來西亞、新加坡的就照那裡。入境、插座、駕照都照這裡講。") {
            row("從哪裡出發", MeOptions.label(MeOptions.homes, MeOptions.home), .home)
        }
    }

    private var learnedSection: some View {
        // 有學到的才畫這一區（usualSections 擋著）
        DomySection(footer: "拿掉一站時選了「以後不排」的，記在這裡。") {
            row("從行程學到的", "\(st.learned.count) 條", .learned)
        }
    }

    private var budgetSection: some View {
        // 住宿只在上面「住宿偏好」改一個地方；住一晚多少照那裡估
        DomySection("預算", footer: "只拿來估花費。") {
            row("一天吃喝", money(st.budget), .budget)
        }
    }

    /// 備份那一頁：備份檔三列（BackupRows），再來只有文字的兩列
    private var backupSection: some View {
        DomySection(footer: "手機有開 iCloud 備份的話，每一趟和照片也會跟著備份。那是 Apple 在做，這裡看不到有沒有成功。") {
            BackupRows()
            // 識別碼原本是 me-row-backup，那個名字給根頁的「備份」那一列用了
            BackupRow("複製備份", note: "只有文字，沒有照片") {
                copyBackup()
            }
            .accessibilityIdentifier("me-row-backup-copy")
            BackupRow("貼上備份還原", note: "只有文字，沒有照片") {
                editing = .importBackup
            }
            .accessibilityIdentifier("me-row-import")
        }
    }

    private var dataSection: some View {
        DomySection {
            // 線框 A17：寫現在會送去哪裡、那個地方同意了沒。收回之後下次要送給 AI 前會再問一次
            row("送給 AI 的資料", aiText, .ai)
            PackDateRow()
        }
    }

    /// 金鑰和連電腦收在這裡面。填過、連過的，右邊寫出來才找得到
    private var devEntrySection: some View {
        DomySection(footer: "自己填 AI 金鑰、連電腦，在這裡面。") {
            SettingsRow("開發測試用", value: devText) {
                nav.push(.dev)
            }
            .accessibilityIdentifier("me-data-dev")
        }
    }

    /// 兩樣都有就寫電腦：要 AI 的句子先送電腦
    private var devText: String? {
        if store.bridgeSet { return "有連電腦" }
        return store.claudeKeySet ? "有填金鑰" : nil
    }

    /// 單獨一塊放最下面，不跟平常會點的列排在一起
    private var resetSection: some View {
        DomySection {
            SettingsRow("全部清掉重來", destructive: true) {
                editing = .reset
            }
            .accessibilityIdentifier("me-reset")
        }
    }

    /// 地鐵班表的出處，授權要求要列。字在 subway.json 的 sources
    @ViewBuilder private var subwaySection: some View {
        let _: Bool = store.subwayReady
        if let net = SubwayGate.net {
            DomySection("首爾地鐵班表的出處", footer: "\(factYearDay(net.checked)) 整理。走路、等車是手機估的。") {
                ForEach(net.sources, id: \.self) { (source: String) in
                    prepTextRow(source)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("me-subway-sources")
        }
    }

    /// 例：Anthropic・已同意。點進去可以收回
    private var aiText: String {
        guard let dest = store.aiDest else {
            return store.s.aiAgreed.isEmpty ? "沒接 AI" : "沒接 AI・可以收回"
        }
        let name: String
        switch dest.kind {
        case .bridge: name = "你連的電腦"
        case .key: name = "Anthropic"
        case .server: name = "黑桃旅行伺服器"
        }
        return store.aiAgreedHere ? "\(name)・已同意" : "\(name)・還沒同意"
    }

    /// 備份不帶送給 AI 的同意：還原到哪支手機，就由那支手機自己問
    private func copyBackup() {
        var out: AppState = store.s
        revokeAI(&out)
        let data: Data? = try? JSONEncoder().encode(out)
        if let data, let text = String(data: data, encoding: .utf8) {
            UIPasteboard.general.string = text
            store.say("備份複製好了，貼到備忘錄存起來。")
        } else {
            store.say("複製不了，等一下再試一次。")
        }
    }

    /* ---------- 測試用 ---------- */

    /// 更新提示的測試開關。模擬的兩個不看「一天查一次、同一版只提示一次」，也不留紀錄
    private var updateTestSection: some View {
        DomySection(UpdateNoticeText.testSection) {
            SettingsRow(UpdateNoticeText.simulateUpdate) {
                UpdateNoticeSetup.center.simulateUpdate()
            }
            .accessibilityIdentifier("me-updates-simulate")
            SettingsRow(UpdateNoticeText.simulateWhatsNew) {
                UpdateNoticeSetup.center.simulateWhatsNew()
            }
            .accessibilityIdentifier("me-updates-whatsnew")
            SettingsRow(UpdateNoticeText.clearRecords) {
                UpdateNoticeSetup.center.clearRecords()
                store.say(UpdateNoticeText.cleared)
            }
            .accessibilityIdentifier("me-updates-clear")
        }
    }

    private func debugText(_ trip: Trip) -> String {
        guard let day = store.s.debugDay else { return "照日期" }
        return day > trip.days ? "已經回來" : "第 \(day) 天"
    }

    private func setDebug(_ day: Int?) {
        store.mutate { (d: inout AppState) in
            guard d.trip != nil else { return }
            d.debugDay = day
        }
    }

    // TS 是按一下輪到下一個（照日期 → 第 1 天 → … → 已經回來 → 照日期）。這裡把全部選項列在選單裡直接選
    private func debugSection(_ trip: Trip) -> some View {
        let days: [Int] = trip.days >= 1 ? Array(1...trip.days) : []
        return DomySection(footer: "出發前先看旅途中、回來後的樣子。") {
            PickerRow("假裝現在是", value: debugText(trip)) {
                Button("照日期") { setDebug(nil) }
                ForEach(days, id: \.self) { (day: Int) in
                    Button("第 \(day) 天") { setDebug(day) }
                }
                Button("已經回來") { setDebug(trip.days + 1) }
            }
            .accessibilityIdentifier("me-row-debugDay")
        }
    }
}

/// AI 和資料（Push.data）：送給 AI 的資料、資料包日期、開發測試用的入口、全部清掉重來。從「我」的那一列進來
struct MeDataScreen: View {
    var body: some View {
        MeScreen(only: .data)
    }
}

/// 備份（Push.backup）：存一份備份檔、用備份檔換回來、換回剛才那份、複製備份、貼上備份還原。從「我」的「備份」那一列進來
struct MeBackupScreen: View {
    var body: some View {
        MeScreen(only: .backup)
    }
}

/// 開發測試用（Push.dev）：Claude API 金鑰、連電腦的 Claude CLI，測試版多了假裝現在是、更新提示測試。
/// 從「AI 和資料」進來；測試版在「我」最下面也有一列
struct MeDevScreen: View {
    var body: some View {
        MeScreen(only: .dev)
    }
}
