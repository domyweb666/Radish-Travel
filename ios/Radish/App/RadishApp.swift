// 蘿蔔旅行：五個分頁（今日／這趟／準備／問 AI 旅程／我），系統分頁列（TabView，2026-12-09 改版研究決定 5 從自畫懸浮膠囊換回來）。
// 2026-12-24 介面重新規劃片 1：「旅程須知」改叫「準備」；「問 AI 旅程」留到片 9 才拿掉，中間每一版問 AI 都還找得到。
// 打開時停在「今日」；還沒有這趟就停在「這趟」，那裡直接是開一趟（2026-12-15）。點兩下回頂、捲動邊緣、讀屏、叫出鍵盤時的位置都交給系統。
// 平常的我從右上角推進；原本的行前拆成行李箱那一頁、須知、花費三個推進頁（Nav.swift）。
import Combine
import SwiftUI
import UIKit

@main
struct RadishApp: App {
    @State private var store: AppStore
    @State private var sheets = Sheets()
    @State private var nav = Nav()
    @Environment(\.scenePhase) private var scenePhase
    /// 「我」的「外觀」選的（LookMode.swift）。沒選過就跟著系統
    @AppStorage(LookMode.key) private var look: LookMode = .system

    init() {
        let args: [String] = ProcessInfo.processInfo.arguments
        // UI 測試用：從空白開始。平常不會帶這個參數
        if args.contains("-uitest-reset") {
            try? FileManager.default.removeItem(at: AppStore.defaultURL())
            BackupIO.dropKept()
            // 「我」的備份那一列寫的上次存檔日期也清掉，每條測試從沒存過開始
            UserDefaults.standard.removeObject(forKey: BACKUP_SAVED_KEY)
            UserDefaults.standard.removeObject(forKey: LookMode.key)
        }
        if let endpoint = Bundle.main.object(forInfoDictionaryKey: "RadishAIEndpoint") as? String {
            AI_ENDPOINT = endpoint
        }
        // 後端只認 App Attest 簽過的請求。這支手機沒有（模擬器、少數機型）就當成沒接後端，照舊走本機指令
        AI_SERVER_OK = AIServer.supported
        AI_SERVER_SEND = { (path: String, fields: Data) async throws -> (body: Data, status: Int) in
            return try await AIServer.shared.send(path, fields)
        }
        // 從哪裡出發：沒在「平常的我」選過的，照手機設定的地區猜（homeOfPhone，只認港澳星馬，其他當台灣）。選過的由 AppStore 讀完檔放進 HomeFrom.picked
        HomeFrom.phone = Locale.current.region?.identifier ?? "TW"
        #if DEBUG
            // UI 測試不連真的後端：沒帶 -uitest-dest 的當成沒接 AI，帶了的由 UITestScenes 換成假的
            if args.contains("-uitest") {
                // 雲端模擬器的地區多半是美國，測試一律當成從台灣出發
                HomeFrom.phone = "TW"
                AI_ENDPOINT = ""
                UserDefaults.standard.removeObject(forKey: PassDisk.bookKey)
                UserDefaults.standard.removeObject(forKey: PassDisk.intentsKey)
            }
        #endif
        // 平常的我裡填的 Claude API 金鑰（存在鑰匙圈）。UI 測試從空白開始，不讀
        CLAUDE_KEY = args.contains("-uitest-reset") ? "" : SecretStore.load(.claudeKey)
        BRIDGE_URL = args.contains("-uitest-reset") ? "" : SecretStore.load(.bridge)
        #if DEBUG
            // UI 測試用的場景和假的 AI（UITestScenes.swift）。要在 AppStore 建起來之前
            UITestScenes.prepare(args)
            UpdateNoticeSetup.prepareForUITests(args)
        #endif
        // 地鐵班表等第一個畫面出來再到背景讀（AppStore.warmSubway），讀好之前先照直線估
        SubwayGate.hold()
        _store = State(initialValue: AppStore())
    }

    /// 照「外觀」選的，跟著系統是 nil。UI 測試指定深色的時候照測試的
    private var forcedScheme: ColorScheme? {
        #if DEBUG
            return UITestScenes.dark ? .dark : look.scheme
        #else
            return look.scheme
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
                .preferredColorScheme(forcedScheme)
                .task {
                    // 只有剛開 app 那一次：讀完檔，再刪以前拿掉的照片。之後復原紀錄可能還用得到，不能刪
                    if !store.ready {
                        store.load()
                        store.warmSubway()
                        PhotoStore.sweepRemoved(store.s, file: AppStore.defaultURL())
                        PackUpdate.shared.start()
                        // 買了還沒綁成的通行證補綁，順便問這趟的狀態（AppStore+Pass.swift）
                        store.passStart()
                        // 還沒有這趟：今日是空的，直接打開在「這趟」，那裡就是開一趟。有這趟照舊打開在今日
                        if store.s.trip == nil {
                            nav.tab = .trip
                        }
                    }
                    // 支援對話有沒有新回覆（還沒送過訊息就不連網）
                    await SupportChatSetup.refreshUnread()
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        store.refreshToday()
                        // 上次沒寫成功的，回來再寫一次。都寫好了就不做事
                        store.flush()
                        store.passWake()
                        // 回到前景：問一次支援對話有沒有新回覆（還沒送過訊息就不連網）
                        Task {
                            await SupportChatSetup.refreshUnread()
                        }
                    } else {
                        // 要離開前景（進多工畫面、回主畫面）：排著還沒寫的那一份現在就寫，被滑掉也不會掉
                        store.flush(wait: true)
                    }
                }
        }
    }
}

/// 盯著換了一趟、跨了一天：這趟分頁看的那一天跟著換。放在外殼，不在這趟分頁的時候也要跟
private struct DayWatch: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav

    /// 旅途中的今天是第幾天。不在旅途中就是 nil
    private var today: Int? {
        if case .trip(let d)? = store.phase { return d }
        return nil
    }

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onChange(of: store.s.trip?.id) { (_: String?, now: String?) in
                // 換了一趟：旅途中跳到今天，其他從第 1 天看起
                nav.tripDay = today
                // 「回去改條件」之後按復原，那一趟回來了：帶回開一趟表單的那份條件不留，下次開一趟從空白填
                if let now, store.startDraft.from == now {
                    store.startDraft = StartDraft()
                }
            }
            .onChange(of: today) { (_: Int?, now: Int?) in
                if let now {
                    nav.tripDay = now
                }
            }
            // app 一直開著過了凌晨 4 點：系統只在午夜通知，4 點自己看。對齊整分，今日頁那時也剛好重畫
            .task {
                while !Task.isCancelled {
                    let second: Int = Calendar.current.component(.second, from: Date())
                    try? await Task.sleep(for: .seconds(max(1, 60 - second)))
                    store.tickToday()
                }
            }
            // app 一直開著跨過午夜
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { (_: Notification) in
                store.refreshToday()
            }
    }
}

/// 外殼只看 store.ready，不讀行程資料：改一站的時候外殼不用跟著重算。通知的重排在 AppStore 存檔時做
struct RootView: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav

    var body: some View {
        @Bindable var sheets = sheets
        @Bindable var nav = nav
        ZStack {
            C.canvas.ignoresSafeArea()
            if store.ready {
                // 五格：今日／這趟／準備／問 AI 旅程／我（2026-12-10 改版，2026-12-24 旅程須知改叫準備）。推進頁的分頁列照系統預設留著。
                // 系統分頁按鈕設不了 accessibilityIdentifier，UI 測試用名字找（RadishUITestCase 的 tabButton）
                TabView(selection: tabPick) {
                    Tab("今日", systemImage: "sun.max", value: TabKey.today) {
                        NavigationStack(path: $nav.today) {
                            TodayScreen()
                                .pushPages("今日")
                        }
                        .environment(\.shellTab, .today)
                        .overlay(alignment: .bottom) { NoticeBar(tab: .today) }
                    }
                    Tab("這趟", systemImage: "point.topleft.down.curvedto.point.bottomright.up", value: TabKey.trip) {
                        NavigationStack(path: $nav.trip) {
                            TripScreen()
                        }
                        .environment(\.shellTab, .trip)
                        .overlay(alignment: .bottom) { NoticeBar(tab: .trip) }
                    }
                    Tab("準備", systemImage: "checklist", value: TabKey.guide) {
                        NavigationStack(path: $nav.guide) {
                            GuideScreen()
                                .pushPages("準備")
                        }
                        .environment(\.shellTab, .guide)
                        .overlay(alignment: .bottom) { NoticeBar(tab: .guide) }
                    }
                    Tab("問 AI 旅程", systemImage: "text.bubble", value: TabKey.ask) {
                        NavigationStack(path: $nav.ask) {
                            AskScreen()
                                .pushPages("問 AI 旅程")
                        }
                        .environment(\.shellTab, .ask)
                        .overlay(alignment: .bottom) { NoticeBar(tab: .ask) }
                    }
                    Tab("我", systemImage: "person.crop.circle", value: TabKey.me) {
                        NavigationStack(path: $nav.me) {
                            MeScreen(root: true)
                                .pushPages("我")
                        }
                        .environment(\.shellTab, .me)
                        .overlay(alignment: .bottom) { NoticeBar(tab: .me) }
                    }
                }
                .tint(C.accent)
                // 更新提示：讀完存檔、外殼畫出來之後才開始，查詢在背景，不擋打開的畫面（UpdateNoticeSetup.swift）
                .updateNotices()
                DayWatch()
                NoticeVoice()
                // 拿到新貼紙時從上面滑下來的那一條（Components/StickerBanner.swift）
                StickerBanner()
                // 請 AI 排整趟：等同意、等待、沒排成的那一張蓋滿整頁，連分頁列一起（Components/WholePlanViews.swift）
                WholeCover()
            }
        }
        .animation(Motion.transition, value: store.wholeCovering)
        // 鍵盤出來、收起來：講的那一列和提示條看 KeyboardStage 貼著鍵盤
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { (note: Notification) in
            KeyboardStage.shared.willShow(note)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { (_: Notification) in
            KeyboardStage.shared.willHide()
        }
        // 萬一漏掉前一個通知，還是要回來
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { (_: Notification) in
            KeyboardStage.shared.willHide()
        }
        .sheet(
            item: $sheets.req,
            onDismiss: {
                sheets.dismissed()
                if sheets.takeWhole() { store.wholeRedoFromBar() }
            }
        ) { req in
            SheetRouter(req: req)
                // 半頁開著的時候（在半頁裡講了「幫我排」）也要蓋得到
                .overlay { WholeCover() }
                // 半頁開著的時候付費頁從這一張裡面升（Sheets/PassSheet.swift）
                .passSheet()
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
        }
        // 付費頁（這趟通行證）：store.openPass() 開的。有別的半頁開著就交給上面那一個升
        .passSheet(on: sheets.req == nil)
    }

    /// 分頁列選的那一格。點的就是現在這格也會叫到 set：推進到裡面的頁面時回最上層（Nav.select）；
    /// 已經在最上層時捲回頁頂（系統會捲，Screen 也照 nav.topTap 捲一次當保險）
    private var tabPick: Binding<TabKey> {
        Binding<TabKey>(
            get: { nav.tab },
            set: { (next: TabKey) in nav.select(next) }
        )
    }
}
