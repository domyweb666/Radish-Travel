// 「我」的備份那一頁的那幾列：存一份備份檔、用備份檔換回來、換回剛才那份。
// 這趟的設定（Screens/TripSettingsScreen.swift）也放「存一份備份檔」那一列（saveOnly），存的一樣是手機裡全部的趟。
// 放在 MeScreen 的 backupSection 裡（2026-12-24 從「AI 和資料」搬出來，備份在「我」自己一列），
// 分隔線由外面的 DomySection 畫，所以系統的存檔、選檔畫面要掛在某一列上，不能掛在整包外面。
// 讀寫檔案在 IO/BackupIO.swift，換回來的規矩也寫在那裡。
import SwiftUI
import UniformTypeIdentifiers

/// 這支手機上次存好備份檔是哪一天（ISO 日期）。只記在這支手機，不進備份：換到別支手機還原，那支沒存過就不該寫存過。
/// 系統的存檔畫面回報存成功才記；「我」的「備份」那一列有記才寫日期
let BACKUP_SAVED_KEY: String = "backup.savedOn"

/// 「我」的「備份」那一列右邊的字。沒存過是 nil，不寫「還沒備份」去催
func backupSavedText(_ savedOn: String, today: String) -> String? {
    if savedOn.isEmpty { return nil }
    return "上次 \(fmtDayYear(savedOn, today: today))"
}

/// 一列能按的：標題下面一行小字。長得跟 SettingsRow 一樣，只是多那行小字
struct BackupRow: View {
    let title: String
    let note: String
    var disabled: Bool = false
    let action: () -> Void

    init(_ title: String, note: String, disabled: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.note = note
        self.disabled = disabled
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(title, .body, tone: disabled ? .disabled : .primary)
                    DomyText(note, .footnote, tone: .secondary)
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
        .disabled(disabled)
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title)，\(note)")
        .accessibilityAddTraits(.isButton)
    }
}

struct BackupRows: View {
    private enum Busy {
        case none, saving, opening, back
    }

    @Environment(AppStore.self) private var store
    @State private var busy: Busy = .none
    /// 做好、等他選要存在哪裡的那一份
    @State private var made: BackupMade?
    @State private var saving: Bool = false
    @State private var choosing: Bool = false
    @State private var pick: BackupPick?
    /// 有沒有換之前留的那一份
    @State private var kept: Bool = false
    /// 只放「存一份備份檔」那一列：這趟的設定用（識別碼 set-backup）。換回來的那兩列只在「我」的備份那一頁
    private let saveOnly: Bool

    init(saveOnly: Bool = false) {
        self.saveOnly = saveOnly
    }

    var body: some View {
        saveRow
        if !saveOnly {
            openRow
            if kept {
                keptRow
            }
        }
    }

    /* ---------- 存一份 ---------- */

    private var saveRow: some View {
        BackupRow(
            "存一份備份檔",
            note: busy == .saving ? "正在把每一趟和照片收成一個檔…" : "每一趟、照片、設定和問 AI 的對話都在裡面，可以放進 iCloud 雲碟",
            disabled: busy != .none
        ) {
            save()
        }
        .accessibilityIdentifier(saveOnly ? "set-backup" : "me-row-backup-save")
        .fileExporter(
            isPresented: $saving,
            document: made.map { (m: BackupMade) -> BackupDocument in BackupDocument(file: m.file) },
            contentType: UTType.json,
            defaultFilename: "蘿蔔旅行備份-\(store.today).json"
        ) { (result: Result<URL, any Error>) -> Void in
            saved(result)
        }
        // 換過、貼上備份、全部清掉之後都會跳提示，跟著再看一次有沒有留著的那一份
        .task(id: store.notice?.id) {
            kept = BackupIO.hasKept()
        }
    }

    private func save() {
        guard busy == .none else { return }
        busy = .saving
        let state: AppState = store.s
        let day: String = store.today
        Task {
            let out: BackupMakeResult = await BackupIO.make(state, day: day)
            busy = .none
            switch out {
            case .ok(let file):
                made = file
                saving = true
            case .failed(let why):
                store.say(why)
            }
        }
    }

    private func saved(_ result: Result<URL, any Error>) {
        switch result {
        case .success:
            if let made {
                UserDefaults.standard.set(store.today, forKey: BACKUP_SAVED_KEY)
                store.say(backupSaved(trips: made.trips, photos: made.photos, lost: made.lost))
            }
        case .failure(let error):
            if !cancelled(error) {
                store.say("備份檔沒有存成功，換個地方再存一次。")
            }
        }
        made = nil
        BackupIO.clearTemp("out")
    }

    /// 他自己按了取消，不是出錯
    private func cancelled(_ error: any Error) -> Bool {
        return (error as? CocoaError)?.code == CocoaError.Code.userCancelled
    }

    /* ---------- 用備份檔換回來 ---------- */

    private var openRow: some View {
        BackupRow(
            "用備份檔換回來",
            note: busy == .opening ? "正在讀這個檔…" : "先看這份有什麼，再決定要不要換",
            disabled: busy != .none
        ) {
            choose()
        }
        .accessibilityIdentifier("me-row-backup-open")
        .fileImporter(isPresented: $choosing, allowedContentTypes: [UTType.json]) {
            (result: Result<URL, any Error>) -> Void in
            switch result {
            case .success(let url):
                look(url)
            case .failure(let error):
                if !cancelled(error) {
                    store.say("這個檔打不開，手機裡的每一趟都沒有動到。")
                }
            }
        }
        .sheet(item: $pick, onDismiss: { BackupIO.clearTemp("in") }) { (one: BackupPick) in
            BackupConfirmSheet(pick: one, close: { pick = nil })
                .environment(store)
                .tint(C.accent)
        }
    }

    private func choose() {
        #if DEBUG
            // UI 測試的場景已經放好一個檔，不開系統的選檔畫面
            if let url = UITestScenes.backupURL {
                look(url)
                return
            }
        #endif
        choosing = true
    }

    private func look(_ url: URL) {
        guard busy == .none else { return }
        busy = .opening
        Task {
            let out: BackupOpenResult = await BackupIO.openFile(url)
            // 等系統的選檔畫面收完，馬上再升一張會升不起來
            try? await Task.sleep(for: .milliseconds(400))
            busy = .none
            switch out {
            case .ok(let one):
                pick = one
            case .failed(let why):
                store.say(why)
            }
        }
    }

    /* ---------- 換回剛才那份 ---------- */

    private var keptRow: some View {
        BackupRow("換回剛才那份", note: "換掉之前先留了一份", disabled: busy != .none) {
            back()
        }
        .accessibilityIdentifier("me-row-backup-kept")
    }

    /// 現在這份也會先留著，按錯了再按一次就回來
    private func back() {
        guard busy == .none else { return }
        guard let old = BackupIO.readKept() else {
            store.say("留著的那份讀不出來，手機裡的每一趟都沒有動到。")
            return
        }
        busy = .back
        let ok: Bool = BackupIO.swapIn(store, old)
        busy = .none
        store.say(ok ? "換回剛才那份了。" : BackupIO.failedSwap)
    }
}

/// 換之前先問：這份是哪天存的、有幾趟、幾張照片
private struct BackupConfirmSheet: View {
    @Environment(AppStore.self) private var store
    let pick: BackupPick
    let close: () -> Void
    @State private var busy: Bool = false

    var body: some View {
        SheetScaffold("換成這一份？", onClose: { leave() }) {
            DomyText(backupAsk(made: pick.made, trips: backupCounts(pick.state).trips, photos: pick.photos.count), .body)
                .accessibilityIdentifier("backup-confirm-text")
            DomyText("換掉之前會先把現在的留一份，之後可以換回來。", .footnote, tone: .secondary)
            DomyButton(busy ? "正在換…" : "換成這一份", disabled: busy, fullWidth: true) {
                go()
            }
            .accessibilityIdentifier("backup-confirm-go")
            DomyButton("先不要", variant: .secondary, disabled: busy, fullWidth: true) {
                leave()
            }
            .accessibilityIdentifier("backup-confirm-cancel")
        }
        .interactiveDismissDisabled(busy)
    }

    private func leave() {
        if busy { return }
        close()
    }

    private func go() {
        guard !busy else { return }
        busy = true
        Task {
            let photos: BackupPhotoResult = await BackupIO.putPhotos(pick)
            switch photos {
            case .failed:
                busy = false
                store.say(BackupIO.failedSwap)
            case .ok(let lost, let wrote):
                guard BackupIO.swapIn(store, pick.state) else {
                    BackupIO.dropPhotos(wrote)
                    busy = false
                    store.say(BackupIO.failedSwap)
                    return
                }
                close()
                store.say(backupDone(lost: lost))
            }
        }
    }
}
