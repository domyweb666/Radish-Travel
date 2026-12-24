// 備份檔：行程和照片存成一個 JSON 檔。這裡只管格式，讀寫檔案在 app 的 IO/BackupIO.swift。
// 長這樣：{"radishBackup":2,"made":"2026-12-23","state":{…},"photos":{"p1.jpg":"base64…"}}
// 照片可能有幾百張，所以寫的時候一張一張接上去，讀的時候只記每張在檔案的哪一段，要寫進手機時才一張一張解。
// 也認得以前「複製備份」那種只有文字的（整包就是 AppState）。
// SwiftUI 版才有，mobile/ 沒有對應的。
import Foundation

/// 備份檔格式的版本。格式改到舊版 app 讀不懂才加一
let BACKUP_VERSION: Int = 2

/// 備份檔的結尾：關掉 photos 和最外層
let BACKUP_TAIL: Data = Data("}}".utf8)

/// 備份檔裡的一張照片：檔名，和它的 base64 在檔案裡從第幾個位元組到第幾個（不含引號）
struct BackupPhoto: Hashable, Sendable {
    let name: String
    let at: Range<Int>
}

enum BackupRead {
    /// 讀得懂。made 是哪一天存的，只有文字的舊備份沒有寫。photos 只列檔名沒問題的
    case ok(state: AppState, made: String?, photos: [BackupPhoto])
    /// 比較新的版本存的
    case newer
    /// 是蘿蔔旅行的備份檔，但是沒存完整或壞了
    case broken
    /// 不是蘿蔔旅行的備份
    case bad
}

/* ---------- 照片 ---------- */

/// 這包狀態裡提到的照片檔名：現在這趟、放一邊的、去過的、下次再來的站，連封面，和問 AI 時附的圖（對話還在就算）
func photoRefs(_ s: AppState) -> Set<String> {
    var out: Set<String> = []
    var trips: [Trip] = s.shelf.map { (x: Shelved) -> Trip in x.trip }
    if let trip = s.trip { trips.append(trip) }
    for b in s.baskets {
        if let trip = b.trip { trips.append(trip) }
    }
    for t in trips {
        if let cover = t.cover { out.insert(cover) }
        for slot in t.slots {
            for it in slot.items { out.formUnion(it.photos ?? []) }
        }
    }
    for b in s.baskets {
        if let cover = b.cover { out.insert(cover) }
        for it in b.items { out.formUnion(it.photos ?? []) }
    }
    for seed in s.seeds { out.formUnion(seed.stop?.photos ?? []) }
    var chats: [ChatMsg] = s.chat
    for x in s.shelf { chats += x.chat }
    for b in s.baskets { chats += b.chat ?? [] }
    for m in chats { out.formUnion(m.imgs ?? []) }
    return out
}

/// 這個檔名可以拿來寫檔嗎。只收 .jpg，不收會跑到別的資料夾的、放進 JSON 要另外跳脫的
func safePhotoName(_ s: String) -> Bool {
    guard s.hasSuffix(".jpg"), s.count > 4, s.count <= 120, !s.hasPrefix("."), !s.contains("..") else { return false }
    // 斜線、反斜線、引號
    let banned: [UInt32] = [0x2F, 0x5C, 0x22]
    return s.unicodeScalars.allSatisfy { (c: Unicode.Scalar) -> Bool in
        let v: UInt32 = c.value
        if v < 32 || v == 127 { return false }
        return !banned.contains(v)
    }
}

/// 幾趟、用到幾張照片。趟數是現在這趟、放一邊的、去過的加起來
func backupCounts(_ s: AppState) -> (trips: Int, photos: Int) {
    let trips: Int = (s.trip == nil ? 0 : 1) + s.shelf.count + s.baskets.count
    return (trips: trips, photos: photoRefs(s).count)
}

/* ---------- 寫 ---------- */

/// 備份檔的開頭，到 photos 的左大括號為止。後面接 backupPhotoPart，最後接 BACKUP_TAIL。
/// 不帶送給 AI 的同意：換到哪支手機，就由那支手機自己問
func backupHead(_ s: AppState, made: String) throws -> Data {
    var state: AppState = s
    revokeAI(&state)
    let day: String = isBackupDay(made) ? made : todayISO()
    var out: Data = Data("{\"radishBackup\":\(BACKUP_VERSION),\"made\":\"\(day)\",\"state\":".utf8)
    out.append(try JSONEncoder().encode(state))
    out.append(Data(",\"photos\":{".utf8))
    return out
}

/// 接上一張照片。name 要先過 safePhotoName，first 是不是第一張
func backupPhotoPart(_ name: String, _ jpeg: Data, first: Bool) -> Data {
    var out: Data = Data("\(first ? "" : ",")\"\(name)\":\"".utf8)
    out.append(jpeg.base64EncodedData())
    out.append(Data("\"".utf8))
    return out
}

/* ---------- 讀 ---------- */

/// 看懂一份備份。data 可以是對應到檔案的（mappedIfSafe），這裡不會把照片讀出來
func readBackup(_ data: Data) -> BackupRead {
    let top: BackupTop = scanBackup(data)
    if let version = top.version {
        if version > BACKUP_VERSION { return .newer }
        guard version >= 1, top.whole, let at = top.state, let state = backupState(cut(data, at)) else { return .broken }
        var made: String?
        if let range = top.made {
            let text: String = String(decoding: cut(data, range), as: UTF8.self)
            made = isBackupDay(text) ? text : nil
        }
        return .ok(state: state, made: made, photos: top.photos)
    }
    guard let state = backupState(data) else { return .bad }
    return .ok(state: state, made: nil, photos: [])
}

/// 解出一張照片。解不開、不是 JPEG 就回 nil。data 要是 readBackup 讀的那一份
func backupPhotoData(_ data: Data, _ photo: BackupPhoto) -> Data? {
    guard photo.at.lowerBound >= 0, photo.at.upperBound <= data.count else { return nil }
    var text: Data = cut(data, photo.at)
    // 別的程式重存過的 JSON，斜線可能寫成 \/，先照 JSON 的規矩還原
    if text.contains(BackupScan.slash) {
        var list: Data = Data("[\"".utf8)
        list.append(text)
        list.append(Data("\"]".utf8))
        guard let plain = try? JSONDecoder().decode([String].self, from: list), let first = plain.first else { return nil }
        text = Data(first.utf8)
    }
    guard let jpeg = Data(base64Encoded: text) else { return nil }
    let mark: [UInt8] = [0xFF, 0xD8]
    return jpeg.starts(with: mark) ? jpeg : nil
}

/// 只有文字的那一包轉回狀態。AppState 解 {} 也會成功，所以一定要先確認有 settings
private func backupState(_ data: Data) -> AppState? {
    let top: BackupTop = scanBackup(data)
    guard top.whole, top.settings else { return nil }
    return AppState.hydrate(data)
}

/// 2026-12-23 這種寫法
private func isBackupDay(_ s: String) -> Bool {
    let parts: [Substring] = s.split(separator: "-", omittingEmptySubsequences: false)
    guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2 else { return false }
    return parts.allSatisfy { (p: Substring) -> Bool in
        p.allSatisfy { (c: Character) -> Bool in c >= "0" && c <= "9" }
    }
}

/// 照從頭數來的位置切一段出來（Data 的第一個位置不一定是 0）
private func cut(_ data: Data, _ at: Range<Int>) -> Data {
    let from: Int = data.startIndex + at.lowerBound
    let to: Int = data.startIndex + at.upperBound
    return data.subdata(in: from..<to)
}

/// 最外層找到的東西
private struct BackupTop {
    var version: Int?
    var made: Range<Int>?
    var state: Range<Int>?
    var photos: [BackupPhoto] = []
    /// 有 settings，而且是一包東西
    var settings: Bool = false
    /// 從頭到尾讀完了，沒有斷在半路
    var whole: Bool = false
}

private func scanBackup(_ data: Data) -> BackupTop {
    return data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) -> BackupTop in
        var scan: BackupScan = BackupScan(raw)
        return scan.top()
    }
}

/// 只走一遍，記下最外層每一項在哪裡，不把內容解出來。細節對不對交給 JSONDecoder
private struct BackupScan {
    static let slash: UInt8 = 0x5C
    private static let quote: UInt8 = 0x22
    private static let open: UInt8 = 0x7B
    private static let close: UInt8 = 0x7D
    private static let openList: UInt8 = 0x5B
    private static let closeList: UInt8 = 0x5D
    private static let comma: UInt8 = 0x2C
    private static let colon: UInt8 = 0x3A

    private let raw: UnsafeRawBufferPointer
    private var i: Int = 0

    init(_ raw: UnsafeRawBufferPointer) {
        self.raw = raw
        // 有些編輯器存檔會在最前面加記號（UTF-8 BOM）
        if raw.count >= 3, raw[0] == 0xEF, raw[1] == 0xBB, raw[2] == 0xBF {
            i = 3
        }
    }

    mutating func top() -> BackupTop {
        var out: BackupTop = BackupTop()
        guard take(BackupScan.open) else { return out }
        if take(BackupScan.close) {
            out.whole = atEnd()
            return out
        }
        while true {
            guard let key = string(), take(BackupScan.colon) else { return out }
            let name: String = text(key)
            if name == "photos", next() == BackupScan.open {
                guard let list = photos() else { return out }
                out.photos = list
            } else {
                let isObject: Bool = next() == BackupScan.open
                let isString: Bool = next() == BackupScan.quote
                guard let at = value() else { return out }
                switch name {
                case "radishBackup":
                    out.version = Int(text(at))
                case "made":
                    if isString { out.made = (at.lowerBound + 1)..<(at.upperBound - 1) }
                case "state":
                    if isObject { out.state = at }
                case "settings":
                    out.settings = isObject
                default:
                    break
                }
            }
            if take(BackupScan.comma) { continue }
            if take(BackupScan.close) {
                out.whole = atEnd()
            }
            return out
        }
    }

    /// photos 那一包：檔名對到 base64。檔名有問題的、重複的、不是字的跳過
    private mutating func photos() -> [BackupPhoto]? {
        var out: [BackupPhoto] = []
        var seen: Set<String> = []
        guard take(BackupScan.open) else { return nil }
        if take(BackupScan.close) { return out }
        while true {
            guard let key = string(), take(BackupScan.colon) else { return nil }
            let name: String = text(key)
            let isString: Bool = next() == BackupScan.quote
            guard let at = value() else { return nil }
            if isString, safePhotoName(name), !seen.contains(name) {
                seen.insert(name)
                out.append(BackupPhoto(name: name, at: (at.lowerBound + 1)..<(at.upperBound - 1)))
            }
            if take(BackupScan.comma) { continue }
            return take(BackupScan.close) ? out : nil
        }
    }

    private func text(_ at: Range<Int>) -> String {
        return String(decoding: raw[at], as: UTF8.self)
    }

    private mutating func skipSpace() {
        while i < raw.count {
            let c: UInt8 = raw[i]
            guard c == 0x20 || c == 0x0A || c == 0x0D || c == 0x09 else { return }
            i += 1
        }
    }

    /// 下一個不是空白的字，不往前走
    private mutating func next() -> UInt8? {
        skipSpace()
        return i < raw.count ? raw[i] : nil
    }

    private mutating func take(_ c: UInt8) -> Bool {
        guard next() == c else { return false }
        i += 1
        return true
    }

    private mutating func atEnd() -> Bool {
        return next() == nil
    }

    /// 一段字，回引號裡面那一段。沒有收尾的引號就是 nil
    private mutating func string() -> Range<Int>? {
        guard take(BackupScan.quote) else { return nil }
        let from: Int = i
        while i < raw.count {
            let c: UInt8 = raw[i]
            if c == BackupScan.quote {
                let at: Range<Int> = from..<i
                i += 1
                return at
            }
            i += c == BackupScan.slash ? 2 : 1
        }
        return nil
    }

    /// 任何一個值，回它從哪到哪（字的話含引號）
    private mutating func value() -> Range<Int>? {
        guard let first = next() else { return nil }
        let from: Int = i
        if first == BackupScan.quote {
            guard string() != nil else { return nil }
            return from..<i
        }
        var depth: Int = 0
        while i < raw.count {
            let c: UInt8 = raw[i]
            if c == BackupScan.quote {
                guard depth > 0, string() != nil else { return nil }
                continue
            }
            if c == BackupScan.open || c == BackupScan.openList {
                depth += 1
            } else if c == BackupScan.close || c == BackupScan.closeList {
                // 數字、true 這種沒有括號的，碰到外層的右括號就結束
                if depth == 0 { break }
                depth -= 1
                if depth == 0 {
                    i += 1
                    return from..<i
                }
            } else if depth == 0 && (c == BackupScan.comma || c == 0x20 || c == 0x0A || c == 0x0D || c == 0x09) {
                break
            }
            i += 1
        }
        return depth == 0 && i > from ? from..<i : nil
    }
}

/* ---------- 畫面上的字 ---------- */

/// 例：3 趟、12 張照片
func backupSize(_ trips: Int, _ photos: Int) -> String {
    return photos == 0 ? "\(trips) 趟，沒有照片" : "\(trips) 趟、\(photos) 張照片"
}

/// 換回來之前問的那一段
func backupAsk(made: String?, trips: Int, photos: Int) -> String {
    let when: String = made.map { (day: String) -> String in "這份是 \(day) 存的，" } ?? "這份沒寫是哪天存的，"
    return "\(when)有 \(backupSize(trips, photos))。換回來後，手機裡現在的會被這份換掉。"
}

/// 換好之後講的。lost 是行程裡有、備份檔和手機裡都找不到的照片
func backupDone(lost: Int) -> String {
    return lost == 0 ? "換好了。" : "有 \(lost) 張照片在備份檔裡找不到，其他都換好了。"
}

/// 存好之後講的。lost 是行程裡有、手機裡找不到檔案的照片
func backupSaved(trips: Int, photos: Int, lost: Int) -> String {
    let note: String = lost == 0 ? "" : "有 \(lost) 張照片在手機裡找不到，沒放進備份檔。"
    return "備份檔存好了，\(backupSize(trips, photos))。\(note)"
}
