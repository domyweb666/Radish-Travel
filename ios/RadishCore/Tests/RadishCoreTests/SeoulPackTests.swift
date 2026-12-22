// 資料包能不能用（checkPack），和開 app 時用哪一份（PackStore）。
import XCTest

@testable import RadishCore

final class SeoulPackTests: XCTestCase {
    private let base: SeoulPack = builtInPack()
    /// 比打包的新一天
    private var newer: String { return addDays(base.made, 1) }
    private var today: String { return addDays(base.made, 3) }

    /// 打包的那份包起來，日期換成 made，再照 change 改
    private func pack(
        _ made: String? = nil, _ change: (inout [String: Any]) -> Void = { (_: inout [String: Any]) -> Void in }
    ) throws -> Data {
        var p: SeoulPack = base
        p.made = made ?? newer
        p.checked.checked = made ?? newer
        let data: Data = try JSONEncoder().encode(p)
        var raw: [String: Any] = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        change(&raw)
        return try JSONSerialization.data(withJSONObject: raw)
    }

    private func edit(_ raw: inout [String: Any], _ key: String, _ change: (inout [String: Any]) -> Void) {
        var part: [String: Any] = (raw[key] as? [String: Any]) ?? [:]
        change(&part)
        raw[key] = part
    }

    private func verdict(_ data: Data) -> PackVerdict {
        return checkPack(data, base, today: today).verdict
    }

    private func assertBad(_ data: Data, _ what: String, line: UInt = #line) {
        let got: (pack: SeoulPack?, verdict: PackVerdict) = checkPack(data, base, today: today)
        XCTAssertNil(got.pack, what, line: line)
        if case .bad = got.verdict { return }
        XCTFail("\(what)：\(got.verdict)", line: line)
    }

    /* ---------- 能不能用 ---------- */

    func test打包的那份_換成新日期就驗得過() throws {
        let got: (pack: SeoulPack?, verdict: PackVerdict) = checkPack(try pack(), base, today: today)
        XCTAssertEqual(got.verdict, PackVerdict.ok)
        XCTAssertEqual(got.pack?.made, newer)
        XCTAssertEqual(got.pack?.seoul.places.count, base.seoul.places.count)
        XCTAssertEqual(got.pack?.checked.facts.count, base.checked.facts.count)
    }

    /// ios/tools/build-pack.mjs 是把兩個資料檔原封不動合起來，這條照同樣做法合一次
    func test兩個資料檔直接合起來_app收得下() throws {
        let dir: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../Sources/RadishCore/Resources").standardizedFileURL
        func file(_ name: String) throws -> [String: Any] {
            let data: Data = try Data(contentsOf: dir.appendingPathComponent(name))
            return try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        }
        var checked: [String: Any] = try file("seoul-checked.json")
        checked["checked"] = newer
        let raw: [String: Any] = [
            "schema": PACK_SCHEMA, "made": newer, "seoul": try file("seoul.json"), "checked": checked,
        ]
        XCTAssertEqual(verdict(try JSONSerialization.data(withJSONObject: raw)), PackVerdict.ok)
    }

    func test日期沒有比較新_不收() throws {
        XCTAssertEqual(verdict(try pack(base.made)), PackVerdict.older)
        XCTAssertEqual(verdict(try pack(addDays(base.made, -30))), PackVerdict.older)
        assertBad(try pack(addDays(today, 30)), "很久以後的日期")
        assertBad(try pack("2026-13-40"), "沒有這一天")
        assertBad(try pack { (d: inout [String: Any]) -> Void in d["made"] = self.today }, "兩個日期不一樣")
    }

    /// app 更新之後，打包的比之前下載的新
    func test打包的比較新_用打包的() throws {
        var later: SeoulPack = base
        later.made = addDays(base.made, 2)
        XCTAssertEqual(checkPack(try pack(), later, today: today).verdict, PackVerdict.older)
    }

    func test格式不對_不收() throws {
        assertBad(Data("不是 JSON".utf8), "不是 JSON")
        assertBad(Data(), "空的")
        assertBad(Data(count: PACK_MAX_BYTES + 1), "太大")
        assertBad(try pack { (d: inout [String: Any]) -> Void in d["schema"] = 2 }, "schema 2")
        assertBad(try pack { (d: inout [String: Any]) -> Void in d["checked"] = nil }, "少一份")
    }

    func test表少一個鍵_不收() throws {
        let holes: [(table: String, key: String)] = [
            (table: "area", key: "A"), (table: "adj", key: "J"), (table: "hotel", key: "D"),
            (table: "cat", key: "eat"), (table: "food", key: "fine"), (table: "purpose", key: "see"),
            (table: "part", key: "pm"), (table: "stay", key: "lux"), (table: "tabooLevel", key: "2"),
        ]
        for hole in holes {
            let data: Data = try pack { (d: inout [String: Any]) -> Void in
                self.edit(&d, "seoul") { (s: inout [String: Any]) -> Void in
                    self.edit(&s, hole.table) { (t: inout [String: Any]) -> Void in t[hole.key] = nil }
                }
            }
            assertBad(data, "\(hole.table) 少了 \(hole.key)")
        }
    }

    /// 改地點清單
    private func placesPack(_ change: ([[String: Any]]) -> [[String: Any]]) throws -> Data {
        return try pack { (d: inout [String: Any]) -> Void in
            self.edit(&d, "seoul") { (s: inout [String: Any]) -> Void in
                let list: [[String: Any]] = (s["places"] as? [[String: Any]]) ?? []
                s["places"] = change(list)
            }
        }
    }

    func test地點少一半_代號重複_位置跑掉_不收() throws {
        assertBad(
            try placesPack { (list: [[String: Any]]) -> [[String: Any]] in Array(list.prefix(list.count / 2)) }, "少一半")
        assertBad(try placesPack { (list: [[String: Any]]) -> [[String: Any]] in list + list.prefix(1) }, "代號重複")
        assertBad(
            try placesPack { (list: [[String: Any]]) -> [[String: Any]] in
                var out: [[String: Any]] = list
                out[0]["lat"] = 25.03
                return out
            }, "不在首爾")
        // p0 是景福宮，排好的站照代號查休館日
        assertBad(
            try placesPack { (list: [[String: Any]]) -> [[String: Any]] in
                var out: [[String: Any]] = list
                out[0]["n"] = "別的地方"
                out[0]["kr"] = "다른 곳"
                out[0]["lat"] = 37.45
                return out
            }, "同一個代號換成別的地方")
    }

    func test檢查表的代號不見了_不收() throws {
        let data: Data = try pack { (d: inout [String: Any]) -> Void in
            self.edit(&d, "seoul") { (s: inout [String: Any]) -> Void in
                let list: [[String: Any]] = (s["checklist"] as? [[String: Any]]) ?? []
                s["checklist"] = Array(list.dropFirst())
            }
        }
        assertBad(data, "檢查表少一條")
    }

    /// 改景福宮的核對結果
    private func factPack(_ change: (inout [String: Any]) -> Void) throws -> Data {
        return try pack { (d: inout [String: Any]) -> Void in
            self.edit(&d, "checked") { (c: inout [String: Any]) -> Void in
                self.edit(&c, "facts") { (f: inout [String: Any]) -> Void in self.edit(&f, "p0", change) }
            }
        }
    }

    func test有http的連結_不收() throws {
        assertBad(
            try factPack { (f: inout [String: Any]) -> Void in
                f["src"] = [["name": "某網站", "url": "http://example.com/a"]]
            }, "來源是 http")
        assertBad(try factPack { (f: inout [String: Any]) -> Void in f["tip"] = "看 http://example.com" }, "字裡有 http")
        XCTAssertEqual(
            verdict(
                try factPack { (f: inout [String: Any]) -> Void in
                    f["src"] = [["name": "某網站", "url": "https://example.com/a"]]
                }), PackVerdict.ok)
    }

    func test時間和天數亂寫_不收() throws {
        assertBad(try factPack { (f: inout [String: Any]) -> Void in f["times"] = ["99999999999999999999:00-1:00"] }, "時間")
        assertBad(try factPack { (f: inout [String: Any]) -> Void in f["closed"] = [9] }, "星期")
        assertBad(
            try factPack { (f: inout [String: Any]) -> Void in f["book"] = ["how": "x", "decideDays": 9_000_000] }, "天數")
    }

    /* ---------- 開 app 用哪一份 ---------- */

    private func folder() throws -> URL {
        let dir: URL = FileManager.default.temporaryDirectory.appendingPathComponent("pack-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock { () -> Void in try? FileManager.default.removeItem(at: dir) }
        return dir
    }

    private func has(_ dir: URL, _ name: String) -> Bool {
        return FileManager.default.fileExists(atPath: dir.appendingPathComponent(name).path)
    }

    func test測試環境一律用打包的() {
        XCTAssertNil(PackStore.current)
        XCTAssertEqual(packMade(), base.made)
    }

    func test換上之後正常開起來_下次還用它() throws {
        let dir: URL = try folder()
        XCTAssertNil(PackStore.pick(dir, today: today), "沒有下載過")
        try pack().write(to: dir.appendingPathComponent(PackStore.fileName))
        XCTAssertEqual(PackStore.pick(dir, today: today)?.made, newer)
        XCTAssertTrue(has(dir, PackStore.trialName), "還在試")
        PackStore.settle(dir)
        XCTAssertFalse(has(dir, PackStore.trialName))
        XCTAssertEqual(PackStore.pick(dir, today: today)?.made, newer)
    }

    func test換上之後沒開成_下次退回打包的() throws {
        let dir: URL = try folder()
        try pack().write(to: dir.appendingPathComponent(PackStore.fileName))
        XCTAssertNotNil(PackStore.pick(dir, today: today))
        // 沒有 settle 就又開了一次
        XCTAssertNil(PackStore.pick(dir, today: today))
        XCTAssertFalse(has(dir, PackStore.fileName))
        XCTAssertFalse(has(dir, PackStore.trialName))
    }

    func test存的檔壞了_刪掉用打包的() throws {
        let dir: URL = try folder()
        try Data("壞掉".utf8).write(to: dir.appendingPathComponent(PackStore.fileName))
        XCTAssertNil(PackStore.pick(dir, today: today))
        XCTAssertFalse(has(dir, PackStore.fileName))
        XCTAssertFalse(has(dir, PackStore.trialName), "不是沒開成，記號不留")
    }
}
