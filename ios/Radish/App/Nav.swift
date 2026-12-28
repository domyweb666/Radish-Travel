// 分頁和推進頁的總管：現在在哪個分頁、每個分頁推進到哪幾頁、這趟分頁在看哪一天。
// 畫面要推進一頁只說 `nav.push(.check)`，推進到現在這個分頁的堆疊裡。
// 用法：`@Environment(Nav.self) private var nav`。
import Observation
import SwiftUI

/// 分頁列的五格：今日／這趟／準備／問 AI 旅程／我（2026-12-10 多米的改版清單第 3 項）。
/// 原本的「旅行」分頁拿掉，我的旅行、去過的地方、下次再來收進「我」，各自一列。系統分頁列用它當每一格的值。
/// 2026-12-24 介面重新規劃片 1：「旅程須知」改叫「準備」，代號 guide 不換（測試和提示條都認這個代號）；「問 AI 旅程」片 9 才拿掉
enum TabKey: String, CaseIterable {
    case today, trip, guide, ask, me
}

/// 推進頁。從哪個分頁按的，就推進那個分頁
enum Push: Hashable {
    /// 行李箱那一頁：行李箱、全部要先訂的、要辦的事、行李。準備的「行李箱」那一列進來，今日、這趟的提醒也跳到這裡
    case check
    /// 同一頁，打開時捲到那一條（要辦的事、行李的代號，例：c3）。準備的「先辦這幾件」點右邊進來
    case checkItem(id: String)
    /// 當地須知：在當地、按天。準備的「當地須知」那一列進來
    case notes
    /// 回程和退稅：行李怎麼裝、退稅單怎麼分、伴手禮。準備的那一列進來，最後一天的今日也從這裡進
    case back
    /// 花費：準備的「花費」那一列進來，一站頁記一筆的地方也進得來
    case cost
    /// 代購：別人託這趟幫買的。準備的「代購」那一列進來
    case errands
    /// 平常的我：旅遊類型、每趟都沿用的那幾列、預算。從「我」的「平常的我」那一列進來（2026-12-15 起「我」最上層是短清單）
    case me
    /// 我的旅行：現在這趟、其他排好的、開新的一趟。從「我」進來
    case trips
    /// 一站（S06，線框 A5）：從這一天的清單、下一站卡、須知、行李箱那一頁、去過的那一趟進來
    case stop(id: String)
    /// 一站頁的第二層（Screens/StopMoreScreen.swift）：記一筆、照片、來源、小提醒、其他地圖、全年的開放、訂之前要知道的。
    /// 從一站頁第一屏最下面那一列進來
    case stopMore(id: String)
    /// 去過的那一趟（S20，線框 A16）：現在這趟，或某一趟已經收起來的
    case visited(AlbumSource)
    /// 去過的地方（設計稿 QC-0013「去過 2」）：地圖一張卡，下面照國家、城市分。從「我」進來
    case world
    /// 成就：行李箱貼紙，拿到的貼在箱子上（Screens/AchievementsScreen.swift）。從「我」進來，點上面滑下來那一條也到這裡
    case achievements
    /// 使用說明（Screens/HelpScreen.swift）。從「我」進來
    case help
    /// 這一版的新功能，隨時可以再看（Screens/HelpScreen.swift）。從「我」進來
    case news
    /// AI 和資料：Claude API 金鑰、送給 AI 的資料、清掉重來（MeScreen.swift 的 MeDataScreen）。從「我」進來
    case data
    /// 備份：存一份備份檔、用備份檔換回來、文字備份（MeScreen.swift 的 MeBackupScreen）。從「我」的「備份」那一列進來
    case backup
    /// 開發測試用：連電腦的 Claude CLI、假裝現在是（MeScreen.swift 的 MeDevScreen）。「我」最下面那一列，只有測試版有
    case dev
    /// 下次再來自己一頁（TripsScreen.swift 的 TripsLaterScreen）。從「我」進來，有東西才有那一列
    case later
    /// 回報問題：「我的回報」清單，點一張進對話頁（SupportChatSetup.swift 的 SupportChatPage）。從「我」進來
    case support
    /// 這趟的設定（Screens/TripSettingsScreen.swift）：日期、住的地方、幾個人、想怎麼玩，傳給旅伴看、貼上別處排好的行程，
    /// 換一趟或開新的一趟，最下面是這趟不排了收起來。從這趟右上角那顆進來（原本的「更多」半頁退場）
    case tripSettings
}

/// 跟 AI 講的那一列在看哪裡（輸入列左邊的小標）。這一天的最下面是 .day，一站的最下面是 .stop
enum TalkTarget: Hashable {
    case day(Int)
    case stop(id: String)
}

@MainActor
@Observable
final class Nav {
    var tab: TabKey = .today
    var today: [Push] = []
    var trip: [Push] = []
    var guide: [Push] = []
    var ask: [Push] = []
    var me: [Push] = []
    /// 這趟分頁在看第幾天。放在這裡，切到別的分頁再切回來還是同一天。nil 是跟著今天或第 1 天。
    /// 換了一趟、跨了一天由外殼的 DayWatch（RadishApp.swift）重設
    var tripDay: Int?
    /// 別的分頁要這趟停在「整趟」那一格（今日的「這趟」那一列）。這趟那一頁接到就切過去、收回 false。
    /// 用布林不用計數：這趟分頁第一次打開才建出來，那時候也要看得到這件事
    var wantsWholeTrip: Bool = false
    /// 點了「拿到新貼紙」那一條：成就頁打開後直接點開這一張。成就頁接到就收回 nil
    var wantsSticker: String?
    /// 已經在分頁最上層、又點了一次同一格分頁就加一：那個分頁的 Screen 捲回頁頂（R08）。
    /// 系統分頁列自己也會捲，這是保險；兩個一起捲停的位置一樣
    private(set) var topTap: Int = 0

    /// 推進一頁到現在這個分頁。最上面已經是這一頁就不再推一次（連按兩下）
    func push(_ page: Push) {
        switch tab {
        case .today:
            if today.last != page { today.append(page) }
        case .trip:
            if trip.last != page { trip.append(page) }
        case .guide:
            if guide.last != page { guide.append(page) }
        case .ask:
            if ask.last != page { ask.append(page) }
        case .me:
            if me.last != page { me.append(page) }
        }
    }

    /// 點分頁列：換到那個分頁；點的就是現在這個分頁，回到最上層。
    /// 系統分頁列（RadishApp.swift 的 TabView）的選取綁在這裡，再點一次同一格也會叫到
    func select(_ next: TabKey) {
        if next == tab {
            if stack(next).isEmpty {
                topTap += 1
            } else {
                popToRoot(next)
            }
        } else {
            tab = next
        }
    }

    /// 從別的分頁跳到某個分頁的最上層（例：我的旅行按了切到這一趟）
    func show(_ next: TabKey) {
        popToRoot(next)
        tab = next
    }

    /// 從別的分頁跳到準備。帶一頁就接著推進那一頁（例：.check 是行李箱那一列點進去的那一頁），返回是準備的最上層
    func showPrep(_ page: Push? = nil) {
        show(.guide)
        if let page {
            push(page)
        }
    }

    /// 從別的分頁跳到這趟，停在整趟
    func showWholeTrip() {
        wantsWholeTrip = true
        show(.trip)
    }

    /// 從任何地方跳到成就頁。給代號就接著點開那一張
    func showStickers(_ id: String? = nil) {
        wantsSticker = id
        if me.last != Push.achievements { me = [Push.achievements] }
        tab = .me
    }

    private func stack(_ key: TabKey) -> [Push] {
        switch key {
        case .today: return today
        case .trip: return trip
        case .guide: return guide
        case .ask: return ask
        case .me: return me
        }
    }

    private func popToRoot(_ key: TabKey) {
        switch key {
        case .today: today = []
        case .trip: trip = []
        case .guide: guide = []
        case .ask: ask = []
        case .me: me = []
        }
    }
}

/// 這一頁在哪個分頁裡。外殼（RadishApp.swift）在每個分頁的 NavigationStack 上設；半頁裡是 nil
private struct ShellTabEnvKey: EnvironmentKey {
    static let defaultValue: TabKey? = nil
}

extension EnvironmentValues {
    var shellTab: TabKey? {
        get { self[ShellTabEnvKey.self] }
        set { self[ShellTabEnvKey.self] = newValue }
    }
}

extension View {
    /// 每個分頁最上層用的：系統導覽列藏起來（標題和右上角自己畫），推進的頁面從這裡接
    func pushPages(_ backTitle: String) -> some View {
        self
            .navigationTitle(backTitle)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Push.self) { (page: Push) in
                PushPage(page: page)
            }
    }
}

/// 推進進來的那一頁。導覽列只放系統的返回，返回寫的是上一層的標題（例：首爾 5 天）；大標題在頁面裡
struct PushPage: View {
    @Environment(Nav.self) private var nav
    @Environment(\.colorScheme) private var scheme
    let page: Push

    var body: some View {
        Group {
            switch page {
            case .check:
                CheckScreen()
            case .checkItem(let id):
                CheckScreen(focus: id)
            case .notes:
                NotesScreen()
            case .back:
                BackScreen()
            case .cost:
                CostScreen()
            case .errands:
                ErrandsScreen()
            case .me:
                MeScreen()
            case .trips:
                TripsScreen(goTrip: { nav.show(.trip) })
            case .stop(let id):
                StopScreen(id: id)
            case .stopMore(let id):
                StopMoreScreen(id: id)
            case .visited(let source):
                VisitedScreen(source: source)
            case .world:
                WorldScreen()
            case .achievements:
                AchievementsScreen()
            case .help:
                HelpScreen()
            case .news:
                NewsScreen()
            case .data:
                MeDataScreen()
            case .backup:
                MeBackupScreen()
            case .dev:
                MeDevScreen()
            case .later:
                TripsLaterScreen()
            case .support:
                SupportChatPage()
            case .tripSettings:
                TripSettingsScreen()
            }
        }
        .toolbarBackground(C.canvas, for: .navigationBar)
        // 不指定的話，深橘色的東西捲到導覽列底下，系統會自己把時鐘和電池換成白字，米白底上看不到（2026-12-27）
        .toolbarColorScheme(scheme, for: .navigationBar)
    }
}

/// 分頁右上角那一排，今日、準備、問 AI 旅程、我都沒有圓鈕（這趟的在 TripScreen.swift 的 TripTopActions）。
/// 空的、不佔高度也要留著：外框（Screen）靠它認出是分頁最上層，再點分頁會捲回頁頂
struct TopActions: View {
    init() {}

    var body: some View {
        EmptyView()
    }
}
