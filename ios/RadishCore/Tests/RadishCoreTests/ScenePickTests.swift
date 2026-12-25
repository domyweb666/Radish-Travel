// 照站名挑場景圖。題目在同資料夾的 scene-cases.json：97 個城市的地標各查中文和當地文字，加上手寫的站名和容易配錯的。
// 那份是 場景圖/export_app.py 產生的，手寫的題目改 場景圖/pick_cases.py。Python 那邊先跑過同一份，這裡確認 Swift 配得一樣。
import Foundation
import XCTest

@testable import RadishCore

final class ScenePickTests: XCTestCase {
    private struct Row: Decodable {
        struct Town: Decodable {
            var name: String
            var cc: String
            var lat: Double
            var lng: Double
        }

        var names: [String]
        var cat: Cat?
        var city: Town?
        var want: String?
        var group: String
    }

    private struct File: Decodable {
        var cases: [Row]
    }

    private func rows(_ group: String) throws -> [Row] {
        let here: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let data: Data = try Data(contentsOf: here.appendingPathComponent("scene-cases.json"))
        return try JSONDecoder().decode(File.self, from: data).cases.filter { (r: Row) -> Bool in r.group == group }
    }

    private func town(_ t: Row.Town?) -> CityInfo? {
        guard let t else { return nil }
        return CityInfo(key: "test", name: t.name, country: "", lat: t.lat, lng: t.lng, cc: t.cc)
    }

    private func check(_ rows: [Row]) {
        for r in rows {
            let got: String? = scenePick(id: nil, names: r.names, cat: r.cat, city: town(r.city))
            XCTAssertEqual(got, r.want, "\(r.city?.name ?? "沒有城市")那趟的「\(r.names.joined(separator: "／"))」")
        }
    }

    func test地標用中文和當地文字都配得到() throws {
        let list: [Row] = try rows("landmark")
        XCTAssertGreaterThan(list.count, 1100)
        check(list)
    }

    func test手寫的站名和容易配錯的() throws {
        let list: [Row] = try rows("hand")
        XCTAssertGreaterThan(list.count, 600)
        check(list)
    }

    /// 比對字存檔前是 Python 整理的，這裡再整理一次要一模一樣，不然會默默配不到
    func test比對字兩邊整理得一樣() throws {
        let picker: ScenePicker = try XCTUnwrap(ScenePicker.bundled, "scene-words.json 沒有跟著打包")
        let words: SceneWords = picker.words
        XCTAssertEqual(words.cities.count, 97)
        var all: [String] = words.mask + words.aside + words.asideEnd
        for m in words.marks {
            all += (m.all ?? []) + (m.near ?? []) + (m.only ?? [])
            XCTAssertTrue(words.cities.indices.contains(m.c), "\(m.id) 的城市不對")
            XCTAssertNotNil(sceneDrawing(m.s), "\(m.id) 指到沒有的圖 \(m.s)")
        }
        for k in words.kinds {
            all += (k.all ?? []) + (k.only ?? []) + (k.eat ?? []) + (k.notEat ?? [])
            XCTAssertNotNil(sceneDrawing(k.s), "種類指到沒有的圖 \(k.s)")
        }
        for w in all where picker.key(w) != w {
            XCTFail("「\(w)」整理成「\(picker.key(w))」")
        }
    }

    func test首爾的站照對照表不看名字() {
        XCTAssertEqual(scenePick(id: "p0", names: ["東京鐵塔"], cat: nil, city: SEOUL_CITY), sceneOf("p0"))
        XCTAssertNil(scenePick(id: nil, names: [""], cat: nil, city: nil))
        XCTAssertNil(scenePick(id: "m1", names: [], cat: .shop, city: SEOUL_CITY))
    }

    /// 寫法不同也是同一個：全形、大小寫、空白、簡體、日文漢字
    func test寫法不同配到同一張() {
        let tokyo: CityInfo = CityInfo(key: "jp", name: "東京都", country: "日本", lat: 35.68, lng: 139.69, cc: "JP")
        for name in ["淺草寺", "浅草寺", "ＳＥＮＳＯ－ＪＩ", "senso ji", "淺草 寺", "Sensoji Temple"] {
            XCTAssertEqual(scenePick(id: nil, names: [name], cat: nil, city: tokyo), "l01_03", name)
        }
    }

    /// 不知道城市在哪也不能配到別的城市的同名地標，更不能當掉
    func test不知道城市時只配哪裡都只有一個的() {
        XCTAssertEqual(scenePick(id: nil, names: ["晴空塔"], cat: nil, city: nil), "l01_02")
        XCTAssertNil(scenePick(id: nil, names: ["松島"], cat: nil, city: nil))
        let named: CityInfo = CityInfo(key: "jp", name: "仙台", country: "日本", lat: 0, lng: 0)
        XCTAssertEqual(scenePick(id: nil, names: ["松島"], cat: nil, city: named), "l23_01")
    }

    /// 自己加的站 kr 是地址：住址在道頓堀，不代表這一站是道頓堀
    func test自己加的站不看地址() {
        let osaka: CityInfo = CityInfo(key: "jp-osaka", name: "大阪市", country: "日本", lat: 34.69, lng: 135.50, cc: "JP")
        var t: Trip = Trip(start: "2027-03-01", days: 3, arrive: .am, leave: .pm, people: 2)
        t.city = osaka.key
        t.cityInfo = osaka
        var it: Stop = placedStop("朋友家", kr: "大阪市中央区道頓堀1-7", lat: 34.67, lng: 135.50, c: .shop)
        XCTAssertNil(stopScene(it, t))
        it.mine = nil
        XCTAssertEqual(stopScene(it, t), "l03_02")
    }
}
