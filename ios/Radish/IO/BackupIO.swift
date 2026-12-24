// 備份檔的讀寫：做出來、打開、照片寫回手機、整包換掉。格式在 RadishCore 的 BackupFile.swift。
// 不掉資料的規矩：
// 1. 選到的檔先整份看懂（沒存完整、不是備份、比較新的版本都擋在這裡），才問要不要換。
// 2. 照片先寫，同名的已經在就不蓋。寫到一半失敗，這次寫的拿掉，行程不動。
// 3. 換狀態之前，把當下的行程另外存一份 radish-travel-v1.before-import-<時間>.json。這份沒存成就不換。
//    檔名開頭不能改：PhotoStore.sweepRemoved 會保護 radish-travel-v1 開頭的檔裡提到的照片。
// 4. 換好、確定寫進手機了，才刪更早留的那一份。
// 照片一次只讀一張進記憶體，選到的檔用對應的方式讀（mappedIfSafe）。
import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// 做好的備份檔，還放在暫存資料夾
struct BackupMade: Sendable {
    let file: URL
    let trips: Int
    let photos: Int
    /// 行程裡有、手機裡找不到檔案的
    let lost: Int
}

enum BackupMakeResult: Sendable {
    case ok(BackupMade)
    case failed(String)
}

/// 選好、看懂了、等他按「換成這一份」的備份
struct BackupPick: Identifiable, Sendable {
    let id: String
    let state: AppState
    let made: String?
    /// 複製到暫存資料夾的那一份
    let file: URL
    let photos: [BackupPhoto]
}

enum BackupOpenResult: Sendable {
    case ok(BackupPick)
    case failed(String)
}

enum BackupPhotoResult: Sendable {
    /// lost 是備份檔和手機裡都找不到的張數，wrote 是這次寫進去的檔名
    case ok(lost: Int, wrote: [String])
    case failed
}

enum BackupIO {
    /// 檔案上限 1 GB，大約三千張照片。存的時候也擋，才不會存出一份換不回來的
    static let maxBytes: Int = 1024 * 1024 * 1024
    static let failedSwap: String = "沒有換成功，手機可能沒空間了。現在的行程還在，沒有變。"
    private static let keptMark: String = ".before-import-"

    /* ---------- 存一份 ---------- */

    /// 把行程和照片寫成暫存資料夾裡的一個檔，寫完再讀一次確定換得回來。在背景做
    static func make(_ s: AppState, day: String) async -> BackupMakeResult {
        return await Task.detached(priority: .userInitiated) { () -> BackupMakeResult in
            return makeNow(s, day: day)
        }.value
    }

    private static func makeNow(_ s: AppState, day: String) -> BackupMakeResult {
        clearTemp("out")
        let file: URL = tempDir("out").appendingPathComponent("backup.json")
        do {
            try FileManager.default.createDirectory(at: tempDir("out"), withIntermediateDirectories: true)
            let refs: [String] = photoRefs(s).sorted()
            let head: Data = try backupHead(s, made: day)
            try head.write(to: file)
            let out: FileHandle = try FileHandle(forWritingTo: file)
            defer { try? out.close() }
            _ = try out.seekToEnd()
            var size: Int = head.count
            var count: Int = 0
            for name in refs where safePhotoName(name) {
                let wrote: Int = try autoreleasepool { () throws -> Int in
                    guard let jpeg = try? Data(contentsOf: PhotoStore.url(name)), !jpeg.isEmpty else { return 0 }
                    let part: Data = backupPhotoPart(name, jpeg, first: count == 0)
                    try out.write(contentsOf: part)
                    return part.count
                }
                if wrote == 0 { continue }
                count += 1
                size += wrote
                if size > maxBytes {
                    clearTemp("out")
                    return .failed("照片太多，一個檔放不下，沒有存。手機裡的都還在。")
                }
            }
            try out.write(contentsOf: BACKUP_TAIL)
            try out.synchronize()
            let back: Data = try Data(contentsOf: file, options: .mappedIfSafe)
            guard case .ok(_, _, let photos) = readBackup(back), photos.count == count else {
                clearTemp("out")
                return .failed("備份檔沒存好，等一下再試一次。")
            }
            let trips: Int = backupCounts(s).trips
            return .ok(BackupMade(file: file, trips: trips, photos: count, lost: refs.count - count))
        } catch {
            clearTemp("out")
            return .failed("備份檔沒存好，手機可能沒空間了。清出一點空間再試。")
        }
    }

    /* ---------- 打開一份 ---------- */

    /// 看懂選到的那個檔。這一步只讀，不動手機裡的行程。在背景做
    static func openFile(_ url: URL) async -> BackupOpenResult {
        return await Task.detached(priority: .userInitiated) { () -> BackupOpenResult in
            return openNow(url)
        }.value
    }

    private static func openNow(_ url: URL) -> BackupOpenResult {
        clearTemp("in")
        let copy: URL = tempDir("in").appendingPathComponent("\(UUID().uuidString).json")
        let scoped: Bool = url.startAccessingSecurityScopedResource()
        defer {
            if scoped { url.stopAccessingSecurityScopedResource() }
        }
        // 先複製一份再讀：雲碟裡的檔讀到一半可能被換掉或收走
        var problem: String? = "這個檔打不開。手機裡的行程還在，沒有變。"
        var coordError: NSError?
        NSFileCoordinator(filePresenter: nil).coordinate(readingItemAt: url, options: [], error: &coordError) {
            (at: URL) -> Void in
            do {
                let size: Int = try at.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                if size > maxBytes {
                    problem = "這個檔太大，打不開。行程沒有變。"
                    return
                }
                try FileManager.default.createDirectory(at: tempDir("in"), withIntermediateDirectories: true)
                try FileManager.default.copyItem(at: at, to: copy)
                problem = nil
            } catch {
                NSLog("%@", "[backup] 選到的檔複製不過來：\(error)")
            }
        }
        if let problem {
            clearTemp("in")
            return .failed(problem)
        }
        guard let data = try? Data(contentsOf: copy, options: .mappedIfSafe) else {
            clearTemp("in")
            return .failed("這個檔打不開。手機裡的行程還在，沒有變。")
        }
        switch readBackup(data) {
        case .ok(let state, let made, let photos):
            // 只拿行程裡有提到的照片
            let used: Set<String> = photoRefs(state)
            let list: [BackupPhoto] = photos.filter { (p: BackupPhoto) -> Bool in used.contains(p.name) }
            return .ok(BackupPick(id: copy.lastPathComponent, state: state, made: made, file: copy, photos: list))
        case .newer:
            clearTemp("in")
            return .failed("這份是比較新的 app 存的。先更新 app 再換。行程沒有變。")
        case .broken:
            clearTemp("in")
            return .failed("這個備份檔壞了，或沒有存完。手機裡的行程還在，沒有變。")
        case .bad:
            clearTemp("in")
            return .failed("這個檔不是蘿蔔旅行的備份。手機裡的行程還在，沒有變。")
        }
    }

    /* ---------- 換 ---------- */

    /// 把備份檔裡的照片寫進手機，一次一張。已經有的不蓋；寫失敗就把這次寫的拿掉。在背景做
    static func putPhotos(_ pick: BackupPick) async -> BackupPhotoResult {
        return await Task.detached(priority: .userInitiated) { () -> BackupPhotoResult in
            return putPhotosNow(pick)
        }.value
    }

    private static func putPhotosNow(_ pick: BackupPick) -> BackupPhotoResult {
        var wrote: [String] = []
        do {
            let data: Data = try Data(contentsOf: pick.file, options: .mappedIfSafe)
            var byName: [String: BackupPhoto] = [:]
            for p in pick.photos { byName[p.name] = p }
            var lost: Int = 0
            for name in photoRefs(pick.state).sorted() {
                guard safePhotoName(name) else {
                    lost += 1
                    continue
                }
                let to: URL = PhotoStore.url(name)
                if FileManager.default.fileExists(atPath: to.path) { continue }
                let done: Bool = try autoreleasepool { () throws -> Bool in
                    guard let photo = byName[name], let jpeg = backupPhotoData(data, photo) else { return false }
                    try FileManager.default.createDirectory(
                        at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try jpeg.write(to: to, options: .atomic)
                    return true
                }
                if done {
                    wrote.append(name)
                } else {
                    lost += 1
                }
            }
            return .ok(lost: lost, wrote: wrote)
        } catch {
            dropPhotos(wrote)
            return .failed
        }
    }

    /// 後面沒換成：這次寫進去的照片拿掉。只給 putPhotos 回的那幾張用，本來就在的不在裡面
    static func dropPhotos(_ names: [String]) {
        for name in names {
            try? FileManager.default.removeItem(at: PhotoStore.url(name))
        }
    }

    /// 先把當下的行程另外存一份，再整包換掉。那一份沒存成就不換，回 false
    @MainActor static func swapIn(_ store: AppStore, _ next: AppState) -> Bool {
        let older: [URL] = keptFiles()
        let stamp: Int = Int(Date().timeIntervalSince1970 * 1000)
        let keep: URL = homeDir().appendingPathComponent("\(stem())\(keptMark)\(stamp).json")
        do {
            let data: Data = try JSONEncoder().encode(store.s)
            try FileManager.default.createDirectory(at: homeDir(), withIntermediateDirectories: true)
            try data.write(to: keep, options: .atomic)
        } catch {
            NSLog("%@", "[backup] 換之前的那一份存不起來：\(error)")
            return false
        }
        store.replaceAll(next, imported: true)
        store.flush(wait: true)
        // 換回剛才那份的時候，內容就來自更早那一份。新的真的寫進手機了才刪
        if let saved = try? Data(contentsOf: AppStore.defaultURL()), AppState.hydrate(saved) == store.s {
            for url in older where url != keep {
                try? FileManager.default.removeItem(at: url)
            }
        }
        return true
    }

    /// 有沒有換之前留的那一份
    static func hasKept() -> Bool {
        return !keptFiles().isEmpty
    }

    /// 換之前留的那一份，最近的。讀不出來是 nil
    static func readKept() -> AppState? {
        guard let url = keptFiles().last, let data = try? Data(contentsOf: url) else { return nil }
        return AppState.hydrate(data)
    }

    /// 全部清掉重來的時候，換之前留的也一起清
    static func dropKept() {
        for url in keptFiles() {
            try? FileManager.default.removeItem(at: url)
        }
    }

    /* ---------- 檔案在哪 ---------- */

    /// 換之前留的，舊的在前面（檔名是時間，位數一樣）
    private static func keptFiles() -> [URL] {
        let names: [String] = (try? FileManager.default.contentsOfDirectory(atPath: homeDir().path)) ?? []
        let head: String = stem() + keptMark
        return names.filter { (n: String) -> Bool in n.hasPrefix(head) && n.hasSuffix(".json") }
            .sorted()
            .map { (n: String) -> URL in homeDir().appendingPathComponent(n) }
    }

    private static func homeDir() -> URL {
        return AppStore.defaultURL().deletingLastPathComponent()
    }

    /// radish-travel-v1
    private static func stem() -> String {
        return AppStore.defaultURL().deletingPathExtension().lastPathComponent
    }

    /// out 放做好的，in 放選到的
    private static func tempDir(_ name: String) -> URL {
        return FileManager.default.temporaryDirectory
            .appendingPathComponent("radish-backup", isDirectory: true)
            .appendingPathComponent(name, isDirectory: true)
    }

    static func clearTemp(_ name: String) {
        try? FileManager.default.removeItem(at: tempDir(name))
    }
}

/// 交給系統存檔畫面的那一份。從檔案直接接過去，不讀進記憶體
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [UTType.json] }

    let file: URL

    init(file: URL) {
        self.file = file
    }

    /// 只用來存，不從這裡讀
    init(configuration: ReadConfiguration) throws {
        throw CocoaError(.fileReadUnknown)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        return try FileWrapper(url: file, options: [])
    }
}
