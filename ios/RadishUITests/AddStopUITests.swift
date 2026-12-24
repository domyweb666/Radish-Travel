import CoreLocation
import MapKit
import XCTest

/// 加一站查得到（2026-12-15，歸 P2）。前兩條不靠網路：帶 -uitest-places，加一站的半頁固定給三筆明洞附近的假地點
/// （Sheets/AddSheet.swift 的 AddPlaceLookup.fakeHits）。從場景 plan 的「更多」→「自己加一站」進去。
/// 第三條直接在測試程序裡問 Apple 地圖，只記錄查到幾家，不擋綠燈。找、捲、點在 SceneShared.swift
final class AddStopUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "AddStop-" + method
    }

    /* ---------- 進加一站、打字 ---------- */

    /// 開場景 plan（出發前的五天），切到那一天，從更多進「自己加一站」
    private func openAdd(_ day: Int) {
        openScene("plan", ["-uitest-places"])
        see("open-map")
        see("day-tab-\(day)").tap()
        pause(2)
        toTop()
        see("open-more").tap()
        tapId("more-add", inSheet: true)
        see("add-name")
    }

    private func typeName(_ text: String) {
        let field: XCUIElement = fieldById("add-name")
        field.tap()
        let up: Bool = app.keyboards.firstMatch.waitForExistence(timeout: 8)
        XCTAssertTrue(up, "點了打字框，鍵盤沒有出來")
        // 最後按完成收鍵盤：候選多的時候，下面幾列才不會被鍵盤蓋住點不到
        field.typeText(text + "\n")
        let keyboard: XCUIElement = app.keyboards.firstMatch
        _ = waitUntil(timeout: 5) { !keyboard.exists }
        pause()
    }

    /// 這趟清單裡自己加的那一列（代號是 m 開頭），用名字認
    private func ownRow(_ title: String) -> XCUIElement {
        let predicate: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-m", title)
        return app.descendants(matching: .any).matching(predicate).firstMatch
    }

    /// 這一天的交通列裡，字含 part 的有幾列
    private func legCount(_ day: Int, _ part: String) -> Int {
        let predicate: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "leg-\(day)-", part)
        return app.descendants(matching: .any).matching(predicate).count
    }

    /// 往下捲到那一列看得到
    private func bringRow(_ row: XCUIElement) {
        for _ in 0..<8 {
            if row.exists && placed(row.frame) && row.frame.maxY <= bottomLimit(false) { return }
            drag(0.66, 0.3)
        }
    }

    /* ---------- 測試 ---------- */

    func test01打字選候選_排進這天_地圖和交通都有它() {
        openAdd(2)
        pause()
        shot("第一步-只有打字框")
        XCTAssertFalse(byId("add-go").exists, "還沒選之前不該有排進去那顆")
        XCTAssertFalse(byId("add-part-am").exists, "還沒選之前不該有上午下午晚上")
        typeName("cafe")
        see("add-hit-0")
        see("add-name-only")
        shot("第一步-打字跳出候選")
        XCTAssertFalse(byId("add-go").exists, "還沒選之前不該有排進去那顆")
        tapId("add-hit-0", inSheet: true)
        // 第二步：選了才有時段和主鈕
        see("add-picked")
        see("add-part-am")
        let first: String = see("add-go").label
        XCTAssertTrue(first.contains("排進第 2 天"), "主鈕要寫排進哪一天哪個時段：\(first)")
        XCTAssertTrue(see("add-later").label.contains("下次再來"), "有位置的，這趟先不排是放進下次再來")
        tapId("add-part-eve", inSheet: true)
        pause()
        let picked: String = byId("add-go").label
        XCTAssertTrue(picked.contains("排進第 2 天晚上"), "點了晚上，主鈕沒有跟著換：\(picked)")
        shot("第二步-選時段")
        tapId("add-go", inSheet: true)
        // 回到這天：清單裡有它，前後的交通有分鐘數
        pause(2)
        let row: XCUIElement = ownRow("測試咖啡店")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "排進去之後，第 2 天的清單沒看到那一站")
        bringRow(row)
        pause()
        shot("排進第2天晚上")
        XCTAssertEqual(legCount(2, "不知道多遠"), 0, "有位置的站，這天不該有算不出來的交通")
        // 搭地鐵的寫「約 35 分（估）」，其他寫「15 分鐘（估）」
        XCTAssertGreaterThan(legCount(2, "（估）"), 0, "這天的交通要有分鐘數")
        XCTAssertTrue(see("day-total-2").label.contains("分鐘"), "這天路上大約幾分鐘要算得出來")
    }

    func test02只記名字也加得進去_順路有空再去留著() {
        openAdd(3)
        typeName("Cafe Onion")
        tapId("add-name-only", inSheet: true)
        see("add-picked")
        XCTAssertTrue(see("add-later").label.contains("順路有空再去"), "只記名字的，次要那顆還是順路有空再去")
        pause()
        shot("只記名字-第二步")
        // 換一個：回第一步，打的字還在
        tapId("add-change", inSheet: true)
        see("add-name-only")
        XCTAssertFalse(byId("add-go").exists, "回到第一步不該有排進去那顆")
        tapId("add-name-only", inSheet: true)
        tapId("add-go", inSheet: true)
        pause(2)
        let row: XCUIElement = ownRow("Cafe Onion")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "只記名字也要排得進第 3 天")
        bringRow(row)
        pause()
        shot("只記名字-排進第3天")
    }

    /// 20 家台灣人常去的首爾店，中文名、韓文名各問 Apple 地圖一次，把查到幾家寫進測試紀錄
    /// （附件「AddStop-Apple地圖查得到幾家」，截圖資料夾裡也放一份 .txt）。
    /// 只記錄，不擋綠燈：沒網路、被限流、查不到都算「沒查到」。問法跟 app 一樣限首爾附近；
    /// app 打字時用的是候選（MKLocalSearchCompleter），這裡用整句查（MKLocalSearch），數字只能當參考
    func test03Apple地圖查得到幾家_只記錄不擋() async {
        let shops: [(String, String)] = [
            ("明洞餃子", "명동교자"), ("土俗村蔘雞湯", "토속촌삼계탕"), ("陳玉華奶奶一隻雞", "진옥화할매원조닭한마리"),
            ("王妃家", "왕비집"), ("姜虎東白丁", "강호동백정"), ("Isaac Toast 明洞", "이삭토스트 명동"),
            ("神仙雪濃湯", "신선설농탕"), ("本粥", "본죽"), ("橋村炸雞", "교촌치킨"), ("鳳雛燉雞", "봉추찜닭"),
            ("Cafe Onion 安國", "어니언 안국"), ("London Bagel Museum", "런던베이글뮤지엄"), ("Nudake", "누데이크"),
            ("雪冰", "설빙"), ("Olive Young 明洞", "올리브영 명동"), ("大創 明洞", "다이소 명동"),
            ("Line Friends 弘大", "라인프렌즈 홍대"), ("Gentle Monster", "젠틀몬스터"), ("廣藏市場", "광장시장"),
            ("樂天超市 首爾站", "롯데마트 서울역"),
        ]
        var lines: [String] = []
        var zhFound: Int = 0
        var krFound: Int = 0
        var either: Int = 0
        for shop in shops {
            let zh: String? = await AddStopUITests.mapHit(shop.0)
            let kr: String? = await AddStopUITests.mapHit(shop.1)
            if zh != nil { zhFound += 1 }
            if kr != nil { krFound += 1 }
            if zh != nil || kr != nil { either += 1 }
            lines.append("\(shop.0)：\(zh ?? "沒查到")｜\(shop.1)：\(kr ?? "沒查到")")
            // 問太快會被 Apple 地圖限流
            try? await Task.sleep(nanoseconds: 2_500_000_000)
        }
        let head: String =
            "Apple 地圖查首爾的店（限首爾附近）：\(shops.count) 家裡，中文名查到 \(zhFound) 家、韓文名查到 \(krFound) 家、"
            + "中文或韓文至少一個查到 \(either) 家。冒號後面是 Apple 地圖回的第一筆名字。"
        let report: String = ([head] + lines).joined(separator: "\n")
        let attachment: XCTAttachment = XCTAttachment(string: report)
        attachment.name = "AddStop-Apple地圖查得到幾家"
        attachment.lifetime = .keepAlways
        add(attachment)
        NSLog("%@", "[AddStop] " + report)
        if let dir = ProcessInfo.processInfo.environment["RADISH_SCREENSHOT_DIR"], !dir.isEmpty {
            let url: URL = URL(fileURLWithPath: dir, isDirectory: true)
                .appendingPathComponent("AddStop-Apple地圖查得到幾家.txt")
            // 寫不進去不算錯，附件裡還有一份
            try? report.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    /// 問 Apple 地圖一次。查到而且在首爾附近（離市廳 60 公里內）回第一筆的名字；其他都回 nil
    private static func mapHit(_ text: String) async -> String? {
        let center: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 37.5665, longitude: 126.9780)
        let request: MKLocalSearch.Request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        request.region = MKCoordinateRegion(center: center, latitudinalMeters: 80_000, longitudinalMeters: 80_000)
        request.resultTypes = [.pointOfInterest, .address]
        request.regionPriority = .required
        do {
            let response: MKLocalSearch.Response = try await MKLocalSearch(request: request).start()
            guard let item = response.mapItems.first else { return nil }
            let spot: CLLocationCoordinate2D = item.placemark.coordinate
            let here: CLLocation = CLLocation(latitude: spot.latitude, longitude: spot.longitude)
            let city: CLLocation = CLLocation(latitude: center.latitude, longitude: center.longitude)
            if here.distance(from: city) > 60_000 { return nil }
            return item.name ?? "（沒有名字）"
        } catch {
            return nil
        }
    }
}
