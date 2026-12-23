// 資料包更新：去 PACK_URL 看有沒有新的景點資料，抓下來驗過先存著，下次開 app 才換上。
// 能不能用、開 app 用哪一份在 RadishCore/SeoulPack.swift（checkPack、PackStore）。
// PACK_URL 是空的就完全不連線。連線時只抓那個檔，不帶任何行程或使用者資料。
import Foundation
import Observation
import UIKit

/// 資料包的網址，要 https。空的就完全不連線。放在這個倉庫的 gh-pages 分支（多米 2026-12-23 定），
/// 裡面只有景點資料。檔名的 v1 跟 PACK_SCHEMA 走，格式改了就開新檔，舊版 app 還抓得到舊的
let PACK_URL: String = "https://domyweb666.github.io/Radish-Travel/pack/v1.json"

@MainActor
@Observable
final class PackUpdate {
    static let shared: PackUpdate = PackUpdate()

    /// 抓到新的了，下次開 app 換上
    private(set) var waiting: Bool = false

    @ObservationIgnored private var started: Bool = false
    /// 開起來幾秒沒事才算正常開起來
    private static let settleSeconds: Double = 5

    private init() {}

    /// RadishApp 在讀完存檔之後叫一次
    func start() {
        if started || PackStore.testing { return }
        started = true
        Task { @MainActor in
            // 先確定這一份開得起來，才去抓下一份：記號還在的時候換檔，下次會把新的也刪掉
            await self.settle()
            await self.check()
        }
    }

    /// 這次用的是下載的那一份，開起來沒事就拿掉「正在試」的記號。先進背景也算開起來了
    private func settle() async {
        guard PackStore.current != nil else { return }
        let token: NSObjectProtocol = NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: nil
        ) { (_: Notification) -> Void in
            PackStore.settle()
        }
        try? await Task.sleep(for: .seconds(PackUpdate.settleSeconds))
        PackStore.settle()
        NotificationCenter.default.removeObserver(token)
    }

    /// 一天最多問一次
    private func check() async {
        if PACK_URL.isEmpty { return }
        guard let url = URL(string: PACK_URL), url.scheme == "https", NetWatch.shared.online else { return }
        let today: String = todayISO()
        let inUse: String = packMade()
        let job: Task<Bool, Never> = Task.detached(priority: .utility) { () async -> Bool in
            return await packRefresh(url, today: today, inUse: inUse)
        }
        if await job.value { waiting = true }
    }
}

/// 伺服器回的
private enum PackReply: Sendable {
    /// 跟上次一樣
    case same
    case got(Data, String?)
    case failed
}

/// 去看有沒有新的，有就驗過存起來。存了一份比現在用的新的，回 true
private func packRefresh(_ url: URL, today: String, inUse: String) async -> Bool {
    var dir: URL = PackStore.folder()
    let dayFile: URL = dir.appendingPathComponent(PackStore.dayName)
    let tagFile: URL = dir.appendingPathComponent(PackStore.tagName)
    let last: String? = try? String(contentsOf: dayFile, encoding: .utf8)
    if last == today { return false }
    do {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        // 重新抓就有，不放進系統備份
        var values: URLResourceValues = URLResourceValues()
        values.isExcludedFromBackup = true
        try dir.setResourceValues(values)
        try today.write(to: dayFile, atomically: true, encoding: .utf8)
    } catch {
        // 記不下今天問過了，就不問，免得每次開 app 都問
        return false
    }
    // 第一行是哪一版 app 抓的，第二行是 ETag。app 更新之後格式和打包的資料都可能變，舊的 ETag 不能用
    let owner: String = "\(PACK_SCHEMA)|\(SeoulChecked.bundled.checked)"
    let kept: String = (try? String(contentsOf: tagFile, encoding: .utf8)) ?? ""
    let lines: [String] = kept.components(separatedBy: "\n")
    let tag: String? = lines.count == 2 && lines[0] == owner ? lines[1] : nil

    guard case .got(let data, let fresh) = await packFetch(url, tag: tag) else { return false }
    let result: (pack: SeoulPack?, verdict: PackVerdict) = checkPack(data)
    // 壞的不記 ETag，明天再抓一次看看
    if case .bad = result.verdict { return false }
    var saved: Bool = false
    if let pack = result.pack, pack.made > inUse {
        do {
            try data.write(to: dir.appendingPathComponent(PackStore.fileName), options: .atomic)
            saved = true
        } catch {
            return false
        }
    }
    if let fresh = fresh {
        try? "\(owner)\n\(fresh)".write(to: tagFile, atomically: true, encoding: .utf8)
    } else {
        try? FileManager.default.removeItem(at: tagFile)
    }
    return saved
}

/// 抓檔案。超過 PACK_MAX_BYTES 就停，不會一直收
private func packFetch(_ url: URL, tag: String?) async -> PackReply {
    let config: URLSessionConfiguration = URLSessionConfiguration.ephemeral
    config.timeoutIntervalForRequest = 20
    config.timeoutIntervalForResource = 60
    config.httpShouldSetCookies = false
    let session: URLSession = URLSession(configuration: config)
    defer { session.invalidateAndCancel() }
    var request: URLRequest = URLRequest(url: url)
    request.cachePolicy = .reloadIgnoringLocalCacheData
    if let tag = tag { request.setValue(tag, forHTTPHeaderField: "If-None-Match") }
    do {
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse, http.url?.scheme == "https" else { return .failed }
        if http.statusCode == 304 { return .same }
        if http.statusCode != 200 || http.expectedContentLength > Int64(PACK_MAX_BYTES) { return .failed }
        var data: Data = Data()
        for try await byte in bytes {
            data.append(byte)
            if data.count > PACK_MAX_BYTES { return .failed }
        }
        return .got(data, http.value(forHTTPHeaderField: "ETag"))
    } catch {
        return .failed
    }
}
