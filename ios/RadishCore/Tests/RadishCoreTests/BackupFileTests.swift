// 備份檔的格式：存了再讀一樣、舊的文字備份讀得進來、壞檔和半套檔擋得住、照片檔名和張數。
// SwiftUI 版才有，mobile/tests 沒有對應的。
import XCTest

@testable import RadishCore

final class BackupFileTests: XCTestCase {
    private let day: String = "2026-12-23"

    private func jpeg(_ n: UInt8) -> Data {
        // 0xFB、0xFF 會編出 + 和 /，順便看斜線有沒有問題
        let bytes: [UInt8] = [0xFF, 0xD8, 0xFB, 0xFF, 0xBF, n, 0xFF, 0xD9]
        return Data(bytes)
    }

    /// 一趟，封面 cover.jpg、第一站 p1.jpg 和 p2.jpg，站名帶引號、括號、反斜線
    private func state() throws -> AppState {
        let draft: TripDraft = TripDraft(
            city: "seoul", base: .D, start: "2026-12-04", days: 3, arrive: .pm, leave: .pm, people: 2)
        var t: Trip = generate(draft, defaultSettings())
        let x: Found = try XCTUnwrap(allItems(t).first)
        t.id = "t1"
        t.cover = "cover.jpg"
        t.slots[x.si].items[x.ii].photos = ["p1.jpg", "p2.jpg"]
        t.slots[x.si].items[x.ii].say = "她說 \"很好吃\" }] \\ ,{["
        var d: AppState = AppState()
        d.trip = t
        return d
    }

    private func file(_ s: AppState, _ photos: [(String, Data)]) throws -> Data {
        var out: Data = try backupHead(s, made: day)
        for (i, p) in photos.enumerated() {
            out.append(backupPhotoPart(p.0, p.1, first: i == 0))
        }
        out.append(BACKUP_TAIL)
        return out
    }

    private func opened(
        _ data: Data, file: StaticString = #filePath, line: UInt = #line
    ) throws -> (state: AppState, made: String?, photos: [BackupPhoto]) {
        guard case .ok(let state, let made, let photos) = readBackup(data) else {
            XCTFail("讀不出來", file: file, line: line)
            throw CocoaError(.fileReadCorruptFile)
        }
        return (state: state, made: made, photos: photos)
    }

    private func kind(_ data: Data) -> String {
        switch readBackup(data) {
        case .ok: return "ok"
        case .newer: return "newer"
        case .broken: return "broken"
        case .bad: return "bad"
        }
    }

    private func kind(_ text: String) -> String {
        return kind(Data(text.utf8))
    }

    /* ---------- 讀得回來 ---------- */

    func test新檔_存了再讀一樣() throws {
        let s: AppState = try state()
        let data: Data = try file(s, [("cover.jpg", jpeg(1)), ("p1.jpg", jpeg(2)), ("p2.jpg", jpeg(3))])
        XCTAssertNotNil(try? JSONSerialization.jsonObject(with: data), "自己接的檔要是合格的 JSON")
        let back = try opened(data)
        XCTAssertEqual(back.state.trip, s.trip)
        XCTAssertEqual(back.made, day)
        XCTAssertEqual(back.photos.map { (p: BackupPhoto) -> String in p.name }, ["cover.jpg", "p1.jpg", "p2.jpg"])
        let bytes: [Data?] = back.photos.map { (p: BackupPhoto) -> Data? in backupPhotoData(data, p) }
        XCTAssertEqual(bytes, [jpeg(1), jpeg(2), jpeg(3)])
    }

    func test沒有照片也是合格的檔() throws {
        let data: Data = try file(AppState(), [])
        XCTAssertNotNil(try? JSONSerialization.jsonObject(with: data))
        XCTAssertTrue(try opened(data).photos.isEmpty)
    }

    func test別的程式重存過的_順序換了也讀得到() throws {
        let data: Data = try file(try state(), [("p1.jpg", jpeg(2))])
        let object: Any = try JSONSerialization.jsonObject(with: data)
        let again: Data = try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
        let back = try opened(again)
        XCTAssertEqual(back.made, day)
        let photo: BackupPhoto = try XCTUnwrap(back.photos.first)
        XCTAssertEqual(backupPhotoData(again, photo), jpeg(2), "斜線寫成 \\/ 也要還原")
    }

    func test切出來的一段資料也讀得到() throws {
        var data: Data = Data("前面多的".utf8)
        let skip: Int = data.count
        data.append(try file(try state(), [("p1.jpg", jpeg(2))]))
        let part: Data = data.dropFirst(skip)
        let photo: BackupPhoto = try XCTUnwrap(try opened(part).photos.first)
        XCTAssertEqual(backupPhotoData(part, photo), jpeg(2))
    }

    func test舊的文字備份_讀得進來() throws {
        let s: AppState = try state()
        let back = try opened(try JSONEncoder().encode(s))
        XCTAssertEqual(back.state, s)
        XCTAssertNil(back.made)
        XCTAssertTrue(back.photos.isEmpty)
    }

    func test不帶送給AI的同意() throws {
        var s: AppState = try state()
        s.aiAgreed = [AIDest(kind: .key, origin: "https://api.anthropic.com")]
        let back = try opened(try file(s, []))
        XCTAssertTrue(back.state.aiAgreed.isEmpty)
    }

    /* ---------- 擋得住 ---------- */

    func test不是備份的_回bad() {
        for text in ["", "{}", "[]", "亂字", "{\"a\":1}", "{\"settings\":null}", "{\"settings\":\"x\"}", "null"] {
            XCTAssertEqual(kind(text), "bad", text)
        }
    }

    func test比較新的版本_回newer() {
        XCTAssertEqual(kind("{\"radishBackup\":3,\"made\":\"2027-01-01\",\"trips\":[]}"), "newer")
    }

    func test斷在任何地方都不會當成好的() throws {
        let data: Data = try file(AppState(), [("p1.jpg", jpeg(2))])
        for n in 0..<data.count {
            XCTAssertNotEqual(kind(Data(data.prefix(n))), "ok", "斷在第 \(n) 個位元組")
        }
        XCTAssertEqual(kind(Data(data.prefix(data.count - 1))), "broken")
        XCTAssertEqual(kind("{\"radishBackup\":2,\"made\":\"2026-12-23\"}"), "broken", "沒有行程")
        XCTAssertEqual(kind("{\"radishBackup\":2,\"state\":{},\"photos\":{}}"), "broken", "行程是空的一包")
    }

    /* ---------- 照片 ---------- */

    func test檔名_只收自己存的那種() {
        XCTAssertTrue(safePhotoName("pmabc12.jpg"))
        for name in ["../a.jpg", "a/b.jpg", "a\\b.jpg", "a..jpg", ".jpg", ".a.jpg", "a.png", "a\".jpg", "a\n.jpg", ""] {
            XCTAssertFalse(safePhotoName(name), name)
        }
    }

    func test檔名有問題的_重複的_不是字的都跳過() throws {
        let text: String =
            "{\"radishBackup\":2,\"state\":{\"settings\":{}},\"photos\":{\"../a.jpg\":\"/9j/\",\"b.jpg\":\"/9j/\",\"b.jpg\":\"AAAA\",\"c.jpg\":5}}"
        // settings 是空的一包讀不讀得出來看 Settings，這裡換成真的
        let settings: String = String(decoding: try JSONEncoder().encode(defaultSettings()), as: UTF8.self)
        let full: String = text.replacingOccurrences(of: "\"settings\":{}", with: "\"settings\":\(settings)")
        let back = try opened(Data(full.utf8))
        XCTAssertEqual(back.photos.map { (p: BackupPhoto) -> String in p.name }, ["b.jpg"])
    }

    func test照片壞了_解不出來是nil() throws {
        let good: Data = try file(try state(), [("p1.jpg", Data("不是照片".utf8))])
        let photo: BackupPhoto = try XCTUnwrap(try opened(good).photos.first)
        XCTAssertNil(backupPhotoData(good, photo), "不是 JPEG")
        XCTAssertNil(backupPhotoData(good, BackupPhoto(name: "p1.jpg", at: 0..<(good.count + 1))), "超出範圍")
    }

    func test幾趟幾張_少照片算得出來() throws {
        var s: AppState = try state()
        var basket: Basket = Basket(id: "b1", title: "首爾")
        basket.cover = "p1.jpg"
        basket.chat = [ChatMsg(r: .me, t: "這家在哪", imgs: ["ask.jpg"])]
        s.baskets = [basket]
        let n: (trips: Int, photos: Int) = backupCounts(s)
        XCTAssertEqual(n.trips, 2)
        XCTAssertEqual(n.photos, 4, "cover、p1、p2、ask，重複的只算一次")
        let back = try opened(try file(s, [("p1.jpg", jpeg(1))]))
        let have: Set<String> = Set(back.photos.map { (p: BackupPhoto) -> String in p.name })
        XCTAssertEqual(photoRefs(back.state).subtracting(have), ["cover.jpg", "p2.jpg", "ask.jpg"])
        XCTAssertEqual(backupDone(lost: 3), "有 3 張照片在備份檔裡找不到，其他都換好了。")
    }

    /* ---------- 字 ---------- */

    func test畫面上的字() {
        XCTAssertEqual(
            backupAsk(made: day, trips: 3, photos: 12),
            "這份是 2026-12-23 存的，有 3 趟、12 張照片。換回來後，手機裡現在的會被這份換掉。")
        XCTAssertEqual(backupSaved(trips: 3, photos: 12, lost: 0), "備份檔存好了，3 趟、12 張照片。")
        XCTAssertEqual(backupDone(lost: 0), "換好了。")
    }
}
