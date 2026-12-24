// 「我」這一包四個畫面，同一個 MeScreen 照模式畫（2026-12-15 拆開，原本一頁七區要捲四個螢幕）：
// 1. 我（分頁最上層，root）：一張短清單，每列一個去處、右邊寫現在的值，不放灰字。最下面一行版本號。
// 2. 平常的我（Push.me）：旅遊類型、每趟都沿用的十一列、從行程學到的（有才出現）、預算。每段灰字最多一行。
// 3. AI 和資料（Push.data，MeDataScreen）：Claude API 金鑰、送給 AI 的資料、備份檔（BackupRows.swift）、文字備份、全部清掉重來。
// 4. 開發測試用（Push.dev，MeDevScreen）：連電腦的 Claude CLI、假裝現在是、更新提示測試。只在測試版有入口。
// 點一列打開來改的那些卡在 MeEditors.swift。對應 mobile/src/screens/MeScreen.tsx。
import StoreKit
import SwiftUI
import UIKit
import UpdateNotice

/// 「我」底下自己一頁的那一區：AI 和資料（Push.data）、開發測試用（Push.dev）
fileprivate enum MeOnly {
    case data, dev

    var title: String {
        switch self {
        case .data: return "AI 和資料"
        case .dev: return "開發測試用"
        }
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
    @State private var editing: MeEditing?
    @State private var backup: String = ""
    @State private var importErr: String?
    /// 根頁要不要放「開發測試用」那一列。開發版一開始就是 true；正式簽的版本問過收據才知道
    @State private var showDev: Bool = DEV_ALWAYS
    /// 多米回了幾則還沒讀，所有回報加起來（App 回到前景時問官網、清單頁撈到時加總，SupportChatUnread 存的）
    @AppStorage(SupportChatSetup.unreadKey) private var supportUnread: Int = 0
    /// App Store 有新版本時要不要提醒。關掉就不查、不提醒（Packages/UpdateNotice 讀同一個鍵）
    @AppStorage(UpdateNoticeSetup.enabledKey) private var productUpdates: Bool = true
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
        .task {
            if root && !showDev {
                showDev = await fromTestFlight()
            }
        }
    }

    /* ---------- 我（根頁） ---------- */

    /// 一列一個去處，右邊寫現在的值。沒有東西的（去過的地方、下次再來）不出現
    @ViewBuilder private var rootSections: some View {
        DomySection {
            SettingsRow("我的旅行", value: tripsValue) {
                nav.push(.trips)
            }
            .accessibilityIdentifier("me-row-trips")
            if !worldOf(store.s).isEmpty {
                SettingsRow("去過的地方", value: worldValue) {
                    nav.push(.world)
                }
                .accessibilityIdentifier("me-row-world")
            }
            SettingsRow("成就", value: milestoneValue(milestones(store.s))) {
                nav.push(.achievements)
            }
            .accessibilityIdentifier("me-row-achievements")
            SettingsRow("平常的我", value: TRIP_KIND[need: store.s.kind]) {
                nav.push(.me)
            }
            .accessibilityIdentifier("me-row-usual")
            if !store.s.seeds.isEmpty {
                SettingsRow("下次再來", value: "\(store.s.seeds.count) 個") {
                    nav.push(.later)
                }
                .accessibilityIdentifier("me-row-later")
            }
            SettingsRow("AI 和資料", value: store.aiDest == nil ? "沒接 AI" : "有接 AI") {
                nav.push(.data)
            }
            .accessibilityIdentifier("me-row-data")
        }
        // 支援對話：寫意見、附截圖給多米，回覆出現在同一頁。這款 App 原本沒有寄信或表單的回饋入口
        if SupportChatSetup.config != nil {
            DomySection(footer: SupportChatText.settingsFooter) {
                SettingsRow(SupportChatText.title, value: supportUnread > 0 ? SupportChatText.unreadBadge(supportUnread) : nil) {
                    nav.push(.support)
                }
                .accessibilityIdentifier("me-row-support")
            }
        }
        DomySection(footer: "App Store 有新版本時提醒你一次。") {
            ToggleRow(UpdateNoticeText.settingsTitle, icon: "bell.badge.fill", isOn: $productUpdates)
                .accessibilityIdentifier("me-updates")
        }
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

    /// 還在排的幾趟：現在這趟、其他排好的，加上去過的地方找不到的（跟我的旅行那一頁列的一樣）
    private var tripsValue: String {
        let count: Int = (store.s.trip == nil ? 0 : 1) + store.s.shelf.count + basketsOutsideWorld(store.s).count
        return count == 0 ? "還沒有" : "\(count) 趟"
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
        return build.isEmpty ? "蘿蔔旅行 \(version)" : "蘿蔔旅行 \(version)（\(build)）"
    }

    /* ---------- 平常的我 ---------- */

    @ViewBuilder private var usualSections: some View {
        kindSection
        usualSection
        if !st.learned.isEmpty {
            learnedSection
        }
        budgetSection
    }

    /// 自己一頁的那一區：AI 和資料、開發測試用
    @ViewBuilder private func onlySections(_ part: MeOnly) -> some View {
        switch part {
        case .data:
            dataSection
            subwaySection
        case .dev:
            DomySection(footer: "TestFlight 和開發版才有這一頁。") {
                row("連電腦的 Claude CLI", store.bridgeSet ? maskedBridge(BRIDGE_URL) : "沒有連", .bridge)
            }
            if let trip = store.s.trip {
                debugSection(trip)
            }
            updateTestSection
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
        return DomySection("旅遊類型", footer: tripKind) {
            ChipRow {
                ForEach(TripKind.allCases, id: \.self) { (k: TripKind) in
                    Chip(TRIP_KIND[need: k], selected: now == k, onSurface: true) {
                        if k == now { return }
                        Haptic.select()
                        store.act(undoable: false) { (d: inout AppState) -> String? in
                            guard switchKind(&d, k) else { return nil }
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
        if !st.meh.isEmpty { parts.append("不愛 \(st.meh.count) 樣") }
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
        DomySection(TRIP_KIND[need: store.s.kind], footer: "設一次，每趟都照這個。「想住哪種」不會改變排哪幾站。") {
            row("旅行回來想怎樣", purposeText, .purposes)
            row("一天排多滿", MeOptions.label(MeOptions.pace, st.pace), .pace)
            row("喜歡吃的", foodText, .food)
            row("過敏和不吃的", eatText, .avoid)
            row("喜歡做什麼", likesText, .play)
            row("早上", MeOptions.label(MeOptions.wake, st.wake), .wake)
            row("怎麼移動", MeOptions.label(MeOptions.move, st.move), .move)
            row("一天能走多少", MeOptions.label(MeOptions.walk, st.walk), .walk)
            row("身體上要避開的", bodyText, .body)
            row("住哪一帶", MeOptions.label(MeOptions.base, st.base), .base)
            // QC-0013 #105：從預算那區搬上來，估花費和 AI 推薦旅館都照這個
            row("想住哪種", MeOptions.label(MeOptions.stays, st.stay), .stay)
        }
    }

    private var learnedSection: some View {
        // 有學到的才畫這一區（usualSections 擋著）
        DomySection(footer: "拿掉一站時選了「以後不排」的，記在這裡。") {
            row("從行程學到的", "\(st.learned.count) 條", .learned)
        }
    }

    private var budgetSection: some View {
        // 住宿只在上面「想住哪種」改一個地方；住一晚多少照那裡估
        DomySection("想花多少錢", footer: "只拿來估花費。") {
            row("一天吃喝", money(st.budget), .budget)
        }
    }

    private var dataSection: some View {
        DomySection(footer: "手機有開 iCloud 備份的話，行程和照片也會跟著備份。那是 Apple 在做，這裡看不到有沒有成功。") {
            // 填了就直接問 Claude；金鑰存在鑰匙圈，不進備份
            row("Claude API 金鑰", store.claudeKeySet ? maskedClaudeKey(CLAUDE_KEY) : "沒有填", .claude)
            // 線框 A17：寫現在會送去哪裡、那個地方同意了沒。收回之後下次要送給 AI 前會再問一次
            row("送給 AI 的資料", aiText, .ai)
            BackupRows()
            BackupRow("複製備份", note: "只有文字，沒有照片") {
                copyBackup()
            }
            .accessibilityIdentifier("me-row-backup")
            BackupRow("貼上備份還原", note: "只有文字，沒有照片") {
                editing = .importBackup
            }
            .accessibilityIdentifier("me-row-import")
            PackDateRow()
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
            DomySection("地鐵班表從哪來", footer: "\(net.checked) 整理。走路、等車是手機估的。") {
                ForEach(net.sources, id: \.self) { (source: String) in
                    TextRow(source)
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
        case .server: name = "蘿蔔旅行伺服器"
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

/// AI 和資料（Push.data）：Claude API 金鑰、送給 AI 的資料、備份檔、複製備份、貼上備份還原、全部清掉重來。從「我」的那一列進來
struct MeDataScreen: View {
    var body: some View {
        MeScreen(only: .data)
    }
}

/// 開發測試用（Push.dev）：連電腦的 Claude CLI、假裝現在是。「我」最下面那一列進來，只有測試版有那一列
struct MeDevScreen: View {
    var body: some View {
        MeScreen(only: .dev)
    }
}
