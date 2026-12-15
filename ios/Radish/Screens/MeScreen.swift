// 我（分頁最上層）／平常的我（推進頁）：設一次，每趟照這個排；我的旅行、下次再來也收在這裡（原本的旅行分頁）；送給 AI 的資料（可以收回）、備份、測試用的開關。
// 主畫面只是一張清單，每列寫著現在的值；點一列才打開那一項來改（那些卡在 MeEditors.swift）。
// 2026-12-15 打底：多兩個推進頁 MeDataScreen（AI 和資料）、MeDevScreen（開發測試用），先沿用這一頁原本的那幾列，還沒有入口。
// 對應 mobile/src/screens/MeScreen.tsx。
import SwiftUI
import UIKit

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

struct MeScreen: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @State private var editing: MeEditing?
    @State private var backup: String = ""
    @State private var importErr: String?
    /// true 是「我」分頁的最上層：標題叫「我」，上面多一區我的旅行。從別處推進來的是平常的我
    private let root: Bool
    /// 只畫其中一區、自己一頁（MeDataScreen、MeDevScreen 用）。nil 是整頁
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
                    sections
                }
            } else if let only {
                Screen(only.title) {
                    onlySections(only)
                }
            } else {
                Screen("平常的我") {
                    sections
                }
            }
        }
        .sheet(item: $editing, onDismiss: { importErr = nil }) { (kind: MeEditing) in
            MeEditorSheet(kind: kind, backup: $backup, importErr: $importErr, close: { editing = nil })
                .environment(store)
                .tint(C.accent)
        }
    }

    @ViewBuilder private var sections: some View {
        if root {
            tripsSection
        }
        kindSection
        usualSection
        learnedSection
        budgetSection
        dataSection
        if let trip = store.s.trip {
            debugSection(trip)
        }
    }

    /// 自己一頁的那一區。打底先放原本那幾列：AI 和資料是資料那一區整塊，開發測試用是連電腦和假裝現在是
    @ViewBuilder private func onlySections(_ part: MeOnly) -> some View {
        switch part {
        case .data:
            dataSection
        case .dev:
            DomySection {
                row("連電腦的 Claude CLI", store.bridgeSet ? maskedBridge(BRIDGE_URL) : "沒有連", .bridge)
            }
            if let trip = store.s.trip {
                debugSection(trip)
            }
        }
    }

    /// 我的旅行：現在這趟、其他排好的、去過的、下次再來（原本的旅行分頁，點進去看）
    private var tripsSection: some View {
        let count: Int = (store.s.trip == nil ? 0 : 1) + store.s.shelf.count + store.s.baskets.count
        let value: String = count == 0 ? "還沒有" : "\(count) 趟"
        return DomySection("我的旅行") {
            SettingsRow("我的旅行和下次再來", value: value) {
                nav.push(.trips)
            }
            .accessibilityIdentifier("me-row-trips")
            SettingsRow("去過的地方", value: worldValue) {
                nav.push(.world)
            }
            .accessibilityIdentifier("me-row-world")
            SettingsRow("成就", value: milestoneLine(milestones(store.s))) {
                nav.push(.achievements)
            }
            .accessibilityIdentifier("me-row-achievements")
        }
    }

    private var worldValue: String {
        let list: [WorldCountry] = worldOf(store.s)
        if list.isEmpty { return "還沒有" }
        let cities: Int = list.reduce(0) { (n: Int, c: WorldCountry) -> Int in n + c.cities.count }
        return "\(list.count) 個國家、\(cities) 個城市"
    }

    /// 旅遊類型：個人遊、親子遊、情侶、朋友多人各一套平常的我，選哪一種下面就是那一套
    private var kindSection: some View {
        let now: TripKind = store.s.kind
        let tail: String = store.s.trip != nil ? "換了之後，回「這趟」可以照新的那一套重排。" : ""
        return DomySection(
            "旅遊類型",
            footer: "每一種各有一套平常的我，下面改的是「\(TRIP_KIND[need: now])」那一套。第一次換到某一種，先照現在這一套抄一份。\(tail)"
        ) {
            ChipRow {
                ForEach(TripKind.allCases, id: \.self) { (k: TripKind) in
                    Chip(TRIP_KIND[need: k], selected: now == k) {
                        if k == now { return }
                        Haptic.select()
                        store.act(undoable: true) { (d: inout AppState) -> String? in
                            switchKind(&d, k) ? "換成「\(TRIP_KIND[need: k])」那一套平常的我。" : nil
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

    private var usualSection: some View {
        let tail: String = store.s.trip != nil ? "改了之後，回「這趟」可以照新的重排。" : ""
        return DomySection(root ? "平常的我（\(TRIP_KIND[need: store.s.kind])）" : TRIP_KIND[need: store.s.kind], footer: "設一次，之後每趟都照這個排。\(tail)") {
            row("旅行回來想怎樣", purposeText, .purposes)
            row("一天排多滿", MeOptions.label(MeOptions.pace, st.pace), .pace)
            row("吃的偏好", foodText, .food)
            row("過敏和不吃的", eatText, .avoid)
            row("喜歡做什麼", likesText, .play)
            row("早上", MeOptions.label(MeOptions.wake, st.wake), .wake)
            row("怎麼移動", MeOptions.label(MeOptions.move, st.move), .move)
            row("一天能走多少", MeOptions.label(MeOptions.walk, st.walk), .walk)
            row("身體上要避開的", bodyText, .body)
            row("住哪一帶", MeOptions.label(MeOptions.base, st.base), .base)
            // QC-0013 #105：從預算那區搬上來，估花費和 AI 推薦旅館都照這個
            row("住宿偏好", MeOptions.label(MeOptions.stays, st.stay), .stay)
        }
    }

    private var learnedSection: some View {
        let value: String = st.learned.isEmpty ? "還沒有" : "\(st.learned.count) 條"
        return DomySection(footer: "你在行程上拿掉一站、選了「以後不排」，會記在這裡。每一條都寫著是哪一次記的。") {
            row("從行程學到的", value, .learned)
        }
    }

    private var budgetSection: some View {
        // 住宿只在上面「住宿偏好」改一個地方；住一晚多少照那裡估
        DomySection("預算", footer: "只拿來估這趟大概花多少，不會影響排哪些站。住一晚多少照上面的「住宿偏好」估。") {
            row("一天吃喝", money(st.budget), .budget)
        }
    }

    private var dataSection: some View {
        DomySection(
            "資料",
            footer: "行程、去過的旅行、照片、設定都只存在這支手機裡，沒有網路也看得到。換手機前先複製備份；備份裡沒有照片，照片要另外留。"
        ) {
            // 填了就直接問 Claude；金鑰存在鑰匙圈，不進備份
            row("Claude API 金鑰", store.claudeKeySet ? maskedClaudeKey(CLAUDE_KEY) : "沒有填", .claude)
            // 開發測試用：連自己電腦的 Claude CLI，有連就先用它
            row("連電腦的 Claude CLI", store.bridgeSet ? maskedBridge(BRIDGE_URL) : "沒有連", .bridge)
            // 線框 A17：寫現在會送去哪裡、那個地方同意了沒。收回之後下次要送給 AI 前會再問一次
            row("送給 AI 的資料", aiText, .ai)
            SettingsRow("複製備份") {
                copyBackup()
            }
            .accessibilityIdentifier("me-row-backup")
            row("貼上備份還原", nil, .importBackup)
            SettingsRow("全部清掉重來", destructive: true) {
                editing = .reset
            }
            .accessibilityIdentifier("me-reset")
        }
    }

    /// 例：Anthropic・已同意。點進去可以收回
    private var aiText: String {
        guard let dest = store.aiDest else {
            return store.s.aiAgreed.isEmpty ? "沒有接 AI" : "沒有接 AI・可以收回"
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
        return DomySection("測試用", footer: "正式版會照日期自動進入旅途中。這裡讓你出發前先看旅途中的樣子。") {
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

/// AI 和資料（Push.data）：Claude API 金鑰、送給 AI 的資料、複製備份、貼上備份還原、全部清掉重來。
/// 2026-12-15 打底：先畫「我」原本的資料那一區，還沒有入口
struct MeDataScreen: View {
    var body: some View {
        MeScreen(only: .data)
    }
}

/// 開發測試用（Push.dev）：連電腦的 Claude CLI、假裝現在是。
/// 2026-12-15 打底：先畫原本那兩列，還沒有入口
struct MeDevScreen: View {
    var body: some View {
        MeScreen(only: .dev)
    }
}
