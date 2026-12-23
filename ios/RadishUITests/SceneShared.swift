import XCTest

/// 場景測試（Scene*UITests）共用的底座：截圖檔名，和找、捲、點、打字這幾個多個檔都用的函式。
/// 2026-12-15 打底從 SceneUITests.swift 拆出來，函式內容一字沒改，只拿掉 private。
/// 只有一個檔用的（例 openAsk、openMove、fillWish）留在那個檔裡當 private。
///
/// 為什麼多一層 SceneUITestCase、不直接寫成 RadishUITestCase 的 extension：StopQCUITests、ErrandsUITests、
/// FlowUITests、FormQCUITests 各有同名的 private 函式（byId、see、pause、drag、bring、tapId、bottomLimit…），
/// 共用的放在 RadishUITestCase 上會撞名編不過。所以只有場景測試繼承這一層。
/// 這個檔歸最後整合那一步，各包不改；要不一樣的做法，在自己的檔另取名字寫一個 private 的。
class SceneUITestCase: RadishUITestCase {
    /// 每條測試的檔名不一樣，流水號相同也不會互蓋。name 是 -[SceneTodayUITests test01給司機看與拔蘿蔔]，
    /// 截圖叫 Scene-01給司機看與拔蘿蔔-01-給司機看：前面照舊是 Scene-，跟拆檔前一樣
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "Scene-" + method
    }
}

extension SceneUITestCase {
    /* ---------- 找、捲、點 ---------- */

    /// 從空白開 app，停在那個場景
    func openScene(_ scene: String, _ extra: [String] = []) {
        let args: [String] = ["-uitest-scene", scene] + extra
        launch(reset: true, args)
        seeTabBar(timeout: 40)
    }

    func byId(_ id: String) -> XCUIElement {
        return idQuery(id).firstMatch
    }

    /// 等那個識別碼出現（不管有沒有被捲到畫面外）
    @discardableResult
    func see(
        _ id: String, timeout: TimeInterval = 15, file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        let element: XCUIElement = byId(id)
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "沒看到識別碼 \(id)", file: file, line: line)
        return element
    }

    /// 讓動畫跑完
    func pause(_ seconds: TimeInterval = 1) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    /// 捲半個螢幕左右。起點放在中間，不會拖到最下面講的那一列
    func drag(_ from: CGFloat, _ to: CGFloat) {
        let a: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
        let b: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .default, thenHoldForDuration: 0.2)
    }

    /// 看得到、不會被蓋住的最下緣。半頁裡沒有分頁列，只看螢幕和鍵盤
    func bottomLimit(_ inSheet: Bool) -> CGFloat {
        var limit: CGFloat = app.frame.maxY - 34
        if !inSheet {
            if let top = tabBarTop() {
                limit = min(limit, top - 8)
            }
        } else if let top = noticeTop() {
            // 半頁裡的提示條也會蓋住下緣
            limit = min(limit, top - 8)
        }
        let keyboard: XCUIElement = app.keyboards.firstMatch
        if keyboard.exists && !keyboard.frame.isEmpty {
            limit = min(limit, keyboard.frame.minY - 8)
        }
        return limit
    }

    /// 位置讀得到。捲出畫面的輸入框，位置會是空的或無限大
    func placed(_ frame: CGRect) -> Bool {
        return !frame.isEmpty && !frame.isInfinite && frame.minY.isFinite && frame.maxY.isFinite
    }

    /// 這趟分頁的地圖到天數分頁那一塊的上下緣。不在這趟分頁、在看「整趟」（沒有地圖）就是 nil。
    /// 2026-12-10 起這一塊不再黏在上面，會跟著整頁捲走；還留著這個判斷，是不讓 bring 把東西停在跟它疊到的位置
    func pinBand() -> (top: CGFloat, bottom: CGFloat)? {
        let map: XCUIElement = byId("open-map")
        let tab: XCUIElement = byId("day-tab-1")
        guard map.exists, tab.exists, placed(map.frame), placed(tab.frame) else { return nil }
        return (top: map.frame.minY, bottom: tab.frame.maxY)
    }

    /// 是不是地圖、天數分頁那一塊裡面的東西（含「整趟」那一格 day-tab-all）
    func inPin(_ id: String) -> Bool {
        return id == "open-map" || id.hasPrefix("day-tab-")
    }

    /// 這趟分頁捲回最上面：右上角的更多點得到為止。
    /// 旅途中第 2 天起，打開這趟大約 0.4 秒後會自己把地圖和天數捲到頂；點天數分頁也會捲。之後要點頁頂的東西先叫這個
    func toTop() {
        for _ in 0..<10 {
            let more: XCUIElement = byId("open-more")
            if more.exists && placed(more.frame) && more.frame.minY >= 44 && more.isHittable { return }
            drag(0.25, 0.8)
        }
    }

    /// 捲到整個看得到。在上面就往回捲，在下面就往下捲；捲不動了就停。
    /// 位置讀不到的（捲出畫面的輸入框）先往下找，找不到再往回找
    @discardableResult
    func bring(
        _ id: String, inSheet: Bool = false, file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        let element: XCUIElement = see(id, file: file, line: line)
        var lost: Int = 0
        for _ in 0..<16 {
            let before: CGRect = element.frame
            if !placed(before) {
                lost += 1
                if lost <= 5 {
                    drag(0.66, 0.3)
                } else {
                    drag(0.3, 0.62)
                }
                continue
            }
            let band: (top: CGFloat, bottom: CGFloat)? = inSheet || inPin(id) ? nil : pinBand()
            // 狀態列底下那一條有遮底，藏在裡面的點不到；跟地圖、天數分頁疊到的也不點
            if before.minY < 64 {
                drag(0.3, 0.62)
            } else if let band, before.minY < band.bottom, before.maxY > band.top {
                drag(0.3, 0.62)
            } else if before.maxY > bottomLimit(inSheet) {
                drag(0.66, 0.3)
            } else {
                break
            }
            if element.frame == before { break }
        }
        return element
    }

    /// 識別碼可能掛在整格（小標加輸入框）上，先找真的輸入框
    func fieldById(_ id: String) -> XCUIElement {
        for query in [app.textFields, app.textViews] {
            let hit: XCUIElement = query.matching(identifier: id).firstMatch
            if hit.exists { return hit }
        }
        return byId(id)
    }

    /// 捲到真的點得到的輸入框。捲過頭就一小步一小步往回捲
    func bringField(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        // 講的那一列釘在最下面，不用捲
        let pinned: Bool = id.hasSuffix("-input")
        see(id, file: file, line: line)
        if !pinned { bring(id, file: file, line: line) }
        for _ in 0..<10 {
            let field: XCUIElement = fieldById(id)
            let box: CGRect = field.frame
            if placed(box) && box.minY >= 64 {
                if !pinned && box.maxY > bottomLimit(false) {
                    drag(0.55, 0.4)
                    continue
                }
                if field.isHittable { return field }
            }
            drag(0.4, 0.55)
        }
        let last: XCUIElement = fieldById(id)
        let ok: Bool = placed(last.frame) && last.isHittable
        XCTAssertTrue(ok, "捲不到輸入框 \(id)", file: file, line: line)
        return last
    }

    /// 等打的字全部進到框裡。慢的機器上 typeText 回來時，字可能還沒打完；字真的掉了會停在這裡，寫出框裡剩什麼
    func waitTyped(_ id: String, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let done: Bool = waitUntil(timeout: 60) { (self.fieldById(id).value as? String) == text }
        let now: String = (fieldById(id).value as? String) ?? "讀不到"
        XCTAssertTrue(done, "\(id) 打了「\(text)」，框裡是「\(now)」", file: file, line: line)
    }

    /// 打開鍵盤，截圖，確認分頁列沒有露在鍵盤上面、輸入框整個在鍵盤上面
    func typeAndCheck(_ id: String, _ text: String, _ title: String) {
        let field: XCUIElement = bringField(id)
        field.tap()
        let keyboard: XCUIElement = app.keyboards.firstMatch
        let up: Bool = keyboard.waitForExistence(timeout: 8)
        XCTAssertTrue(up, "點了 \(id)，鍵盤沒有出來")
        field.typeText(text)
        pause()
        shot(title)
        XCTAssertFalse(tabBarAboveKeyboard(), "鍵盤出來了，分頁列還露在鍵盤上面")
        let box: CGRect = fieldById(id).frame
        if placed(box) && placed(keyboard.frame) {
            XCTAssertLessThanOrEqual(box.maxY, keyboard.frame.minY + 1, "\(id) 被鍵盤蓋到")
        }
    }

    func tapId(
        _ id: String, inSheet: Bool = false, file: StaticString = #filePath, line: UInt = #line
    ) {
        bring(id, inSheet: inSheet, file: file, line: line).tap()
    }

    /// 用「更多 → 復原上一步」復原，只能在這趟分頁用。提示條的「復原」只留 8 秒，CI 上看完畫面、截完圖常常就過了；
    /// 這一列不會過時，跟提示條按的是同一個 store.undo()
    func undoFromMore(file: StaticString = #filePath, line: UInt = #line) {
        toTop()
        see("open-more", file: file, line: line).tap()
        tapId("more-undo", inSheet: true, file: file, line: line)
    }

    /// 等一下，看那個識別碼在不在。不在不算錯
    func has(_ id: String, _ seconds: TimeInterval = 4) -> Bool {
        return byId(id).waitForExistence(timeout: seconds)
    }
}
