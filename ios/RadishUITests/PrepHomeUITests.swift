import XCTest

/// 準備分頁最上層（2026-12-24 介面重新規劃片 1，.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 Prep）：
/// 標題下一行還有幾天出發、先辦這幾件（出發前才有）、下面五列各推進一頁；回程和退稅自己一頁。
/// 推進去那幾頁裡面的東西在 SceneCheckUITests、ErrandsUITests、FeelUITests；東京那趟在 AnyCityUITests。
/// 哪幾件、順序、哪天的規則在 RadishCore 的 JourneyPrepTests，這裡看畫面有沒有出來、按了去哪、截圖。
/// 進法（openPrep、openGuide）在 SceneShared.swift。
final class PrepHomeUITests: SceneUITestCase {
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "PrepHome-" + method
    }

    private let bigDark: [String] = [
        "-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
    ]

    /// 五列的識別碼，照畫面由上到下
    private let rowIds: [String] = [
        "prep-row-bag", "prep-row-errands", "prep-row-notes", "prep-row-back", "prep-row-cost",
    ]

    private let markHead: String = "check-next-mark-"

    /// 五列都在，位置讀得到的照順序由上到下；四段切換沒有了
    private func seeRows(file: StaticString = #filePath, line: UInt = #line) {
        var last: CGFloat = -1
        for id in rowIds {
            let box: CGRect = see(id, file: file, line: line).frame
            if !placed(box) { continue }
            XCTAssertGreaterThan(box.minY, last, "\(id) 排的位置不對", file: file, line: line)
            last = box.minY
        }
        XCTAssertFalse(isThere("guide-parts"), "上面那排四段切換應該拿掉了", file: file, line: line)
    }

    /// 準備最上層不數還有幾件、不寫做了幾成（產品鐵則：不做成癮機制）
    private func noCounting(file: StaticString = #filePath, line: UInt = #line) {
        for word in ["還剩", "還差", "％", "%"] {
            XCTAssertFalse(hasText(word), "準備最上層不該有「\(word)」", file: file, line: line)
        }
    }

    /// 「先辦這幾件」左邊的圓圈。head 給 check-next-mark-b_ 就只找要先訂的站
    private func marks(_ head: String) -> XCUIElementQuery {
        let rule: NSPredicate = NSPredicate(format: "identifier BEGINSWITH %@", head)
        return app.descendants(matching: .any).matching(rule)
    }

    /// 圓圈現在念的是辦好了還是還沒辦。那一列不在了回空字串
    private func markValue(_ id: String) -> String {
        let element: XCUIElement = byId(id)
        guard element.exists else { return "" }
        return (element.value as? String) ?? ""
    }

    /// 等圓圈念成那個字
    private func waitMark(_ id: String, _ text: String, _ why: String, file: StaticString = #filePath, line: UInt = #line) {
        let ok: Bool = waitUntil(timeout: 8) { self.markValue(id) == text }
        XCTAssertTrue(ok, "\(why)：\(markValue(id))", file: file, line: line)
    }

    /// 那一頁的大標題（Kit/Scaffold.swift 的 screen-title）是不是這幾個字
    private func seeTitle(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let rule: NSPredicate = NSPredicate(format: "identifier == %@ AND label == %@", "screen-title", title)
        let hit: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 10), "大標題不是「\(title)」", file: file, line: line)
    }

    /* ---------- 第一屏：出發前、旅途中、回來後、沒有這趟 ---------- */

    func test01出發前_第一屏() {
        openScene("seoul-book")
        openPrep()
        seeTitle("準備")
        let head: String = see("prep-head").label
        XCTAssertTrue(head.contains("出發"), "標題下面沒有寫還有幾天出發：\(head)")
        see("check-next")
        seeRows()
        // 什麼都還沒標：行李箱那一列不寫放進幾件；花費是估的要寫估
        let bag: String = byId("prep-row-bag").label
        XCTAssertFalse(bag.contains("放進"), "還沒放東西，行李箱那一列不該寫放進幾件：\(bag)")
        let cost: String = byId("prep-row-cost").label
        XCTAssertTrue(cost.contains("估"), "花費那一列沒有寫是估的：\(cost)")
        for id in ["prep-row-notes", "prep-row-back"] {
            XCTAssertFalse(byId(id).label.contains("還沒有資料"), "首爾有整理好的資料：\(byId(id).label)")
        }
        pause()
        shot("出發前")
        noCounting()
        drag(0.72, 0.3)
        pause()
        shot("出發前-往下捲")
    }

    /// 出發之後沒有要辦的事，「先辦這幾件」整塊不出現；版面一樣是五列
    func test02旅途中_第一屏() {
        openScene("seoul-book-trip")
        openPrep()
        let head: String = see("prep-head").label
        XCTAssertTrue(head.contains("旅途中第 1 天"), "標題下面沒有寫旅途中第幾天：\(head)")
        XCTAssertFalse(isThere("check-next"), "出發之後不該還有先辦這幾件")
        seeRows()
        pause()
        shot("旅途中")
    }

    func test03回來後_第一屏() {
        openScene("seoul-ready-done")
        openPrep()
        let head: String = see("prep-head").label
        XCTAssertTrue(head.contains("已經回來了"), "標題下面沒有照實寫回來了：\(head)")
        XCTAssertFalse(isThere("check-next"), "回來之後不該還有先辦這幾件")
        seeRows()
        // 場景全部打勾了，但回來後那一頁不畫箱子：這一列也不寫放進幾件
        let bag: String = byId("prep-row-bag").label
        XCTAssertFalse(bag.contains("放進"), "回來之後，行李箱那一列不該寫放進幾件：\(bag)")
        pause()
        shot("回來後")
    }

    func test04深色大字_出發前() {
        openScene("seoul-book", bigDark)
        openPrep()
        bring("check-next")
        pause()
        shot("深色大字-先辦這幾件")
        seeRows()
        bring("prep-row-bag")
        pause()
        shot("深色大字-五列")
        bring("prep-row-cost")
        pause()
        shot("深色大字-五列-最下面")
    }

    /// 沒有這趟：五列都不在，只有一顆開一趟。當地須知、回程和退稅寫的是韓國，還不知道要去哪不能先擺
    func test05沒有這趟_只有開一趟() {
        openScene("start")
        openTab("guide")
        see("prep-start")
        XCTAssertFalse(isThere("prep-head"), "沒有這趟，不該寫還有幾天")
        XCTAssertFalse(isThere("check-next"), "沒有這趟，不該有先辦這幾件")
        for id in ["prep-row-bag", "prep-row-errands", "prep-row-notes", "prep-row-back", "prep-row-cost"] {
            XCTAssertFalse(isThere(id), "沒有這趟，不該有 \(id)")
        }
        pause()
        shot("沒有這趟")

        // 開一趟：切到這趟分頁，那裡就是開一趟
        see("prep-start")
        tapButton("開一趟")
        let trip: XCUIElement = tabButton("trip")
        XCTAssertTrue(waitUntil(timeout: 10) { trip.isSelected }, "按了開一趟，沒有切到這趟分頁")
        see("start-bar")
    }

    /* ---------- 五列各推進一頁 ---------- */

    func test06五列各自一頁_返回是準備() {
        openScene("seoul-book")
        // inside 是那一頁裡一定有的東西；當地須知沒有固定的識別碼，認「按天」那一顆
        let pages: [(part: String, inside: String?)] = [
            (part: "行李箱", inside: "check-summary"),
            (part: "代購", inside: "errand-what"),
            (part: "當地須知", inside: nil),
            (part: "回程和退稅", inside: "back-refund"),
            (part: "花費", inside: "spend-krw"),
        ]
        for page in pages {
            // openGuide 會等那一頁的大標題出來
            openGuide(page.part)
            if let inside = page.inside {
                see(inside)
            } else {
                let byDay: XCUIElement = app.buttons.matching(named("按天")).firstMatch
                XCTAssertTrue(byDay.waitForExistence(timeout: 10), "當地須知沒有「按天」")
            }
            pause()
            shot(page.part)
            goBack()
            see("prep-head")
            XCTAssertTrue(tabButton("guide").isSelected, "從\(page.part)返回，不在準備分頁")
        }
        // 在裡面某一頁時再點一次分頁，回準備最上層
        openGuide("花費")
        see("spend-krw")
        openPrep()
        let isOut: Bool = waitUntil(timeout: 8) { !self.isThere("spend-krw") }
        XCTAssertTrue(isOut, "在花費那一頁再點一次準備分頁，沒有退回最上層")
        see("prep-head")
    }

    /* ---------- 先辦這幾件 ---------- */

    /// 要先訂的站：點圓圈標訂好，那一列留在原位打勾，提示條可以復原；點右邊進那一站
    func test07先辦這幾件_要先訂的標訂好可以復原_右邊進那一站() {
        openScene("seoul-book")
        openPrep()
        bring("check-next")
        let first: XCUIElement = marks(markHead + "b_").firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 10), "先辦這幾件裡沒有要先訂的站")
        let markId: String = first.identifier
        let stepId: String = String(markId.dropFirst(markHead.count))
        XCTAssertEqual(markValue(markId), "還沒辦")

        tapId(markId)
        see("notice-undo")
        waitMark(markId, "辦好了", "點了圓圈沒有標起來")
        XCTAssertTrue(byId("check-next-\(stepId)").exists, "提示條還在，那一列要留在原位")
        XCTAssertTrue(anyElements(containing: "標成訂好了").firstMatch.exists, "提示條沒有講標成訂好了")
        shot("要先訂的-標訂好了")
        see("notice-undo").tap()
        waitMark(markId, "還沒辦", "按了復原沒有退回還沒辦")
        pause()
        shot("要先訂的-復原之後")

        // 右邊：怎麼訂在那一站，進那一站，不會標成訂好了
        tapId("check-next-\(stepId)")
        // 片 7：不是今天的站，給司機看搬到第二層了，認一站頁用標題下面那幾行
        see("stop-title")
        pause()
        shot("要先訂的-點右邊進那一站")
        goBack()
        see("prep-row-bag")
        XCTAssertEqual(markValue(markId), "還沒辦", "點右邊不該標成訂好了")
    }

    /// 要辦的事、行李：打勾留在原位，按錯了按復原或再點一次退回去；點右邊進行李箱那一頁（整張清單在那裡），那裡的勾也能復原
    func test08先辦這幾件_要辦的事打勾可以復原_右邊進檢查這趟() {
        openScene("seoul-book-booked")
        openPrep()
        bring("check-next")
        // 要先訂的都標訂好了：行李箱那一列寫放進幾件
        let bag: String = see("prep-row-bag").label
        XCTAssertTrue(bag.contains("放進"), "標訂好的站要算放進行李箱：\(bag)")
        let first: XCUIElement = marks(markHead).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 10), "先辦這幾件是空的")
        let markId: String = first.identifier
        XCTAssertFalse(markId.hasPrefix(markHead + "b_"), "要先訂的都標訂好了，不該還列在先辦這幾件：\(markId)")
        let stepId: String = String(markId.dropFirst(markHead.count))

        tapId(markId)
        waitMark(markId, "辦好了", "點了圓圈沒有打勾")
        XCTAssertTrue(byId("check-next-\(stepId)").exists, "提示條還在，那一列要留在原位")
        XCTAssertTrue(anyElements(containing: "標成辦好了").firstMatch.exists, "提示條沒有講標成辦好了")
        shot("要辦的事-打勾留在原位")
        see("notice-undo").tap()
        waitMark(markId, "還沒辦", "按了復原沒有退回還沒辦")
        pause()
        shot("要辦的事-復原之後")
        tapId(markId)
        waitMark(markId, "辦好了", "復原之後再點圓圈，沒有打勾")
        tapId(markId)
        waitMark(markId, "還沒辦", "再點一次沒有退回還沒辦")
        pause()
        shot("要辦的事-再點一次退回")

        tapId("check-next-\(stepId)")
        see("check-summary")
        let rowId: String = "check-\(stepId)"
        see(rowId)
        // 前面還有六站訂好的：打開就捲到那一條，不用自己往下找
        let isShown: Bool = waitUntil(timeout: 8) {
            let box: CGRect = self.byId(rowId).frame
            return self.placed(box) && box.minY >= 64 && box.maxY <= self.bottomLimit(false)
        }
        XCTAssertTrue(isShown, "進行李箱沒有捲到點的那一條：\(byId(rowId).frame)")
        pause()
        shot("要辦的事-點右邊進行李箱")
        XCTAssertEqual(markValue(rowId), "還沒打勾", "剛剛退回去了，這裡也要是還沒打勾")
        // 上一條提示條可能還在，貼著下緣的列會被它蓋住：先往上捲一點
        if bring(rowId).frame.maxY > app.frame.height * 0.7 { drag(0.66, 0.4) }
        tapId(rowId)
        waitMark(rowId, "已打勾", "行李箱裡點了沒有打勾")
        see("notice-undo").tap()
        waitMark(rowId, "還沒打勾", "行李箱裡的勾，按了復原沒有退回")
        goBack()
        see("prep-row-bag")
    }

    /// 提示條收掉之後，辦好的那一件才換成後面的事。提示條照正式的 8 秒（不帶 -uitest-notice-long），等它自己收
    func test09先辦這幾件_提示條收掉才換下一件() {
        launch(reset: true, ["-uitest-scene", "seoul-book-booked"], longNotice: false)
        seeTabBar(timeout: 40)
        openPrep()
        bring("check-next")
        let first: XCUIElement = marks(markHead).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 10), "先辦這幾件是空的")
        let markId: String = first.identifier
        tapId(markId)
        waitMark(markId, "辦好了", "點了圓圈沒有打勾")
        shot("換下一件-提示條還在")
        let noticeGone: Bool = waitUntil(timeout: 25) { !self.isThere("notice-bar") }
        XCTAssertTrue(noticeGone, "提示條沒有自己收掉")
        let rowGone: Bool = waitUntil(timeout: 8) { !self.isThere(markId) }
        XCTAssertTrue(rowGone, "提示條收掉了，辦好的那一件還留在先辦這幾件")
        // 後面還有事：整塊還在，換成別件
        XCTAssertTrue(marks(markHead).firstMatch.waitForExistence(timeout: 5), "辦好一件之後，先辦這幾件整塊不見了")
        pause()
        shot("換下一件-提示條收掉之後")
    }

    /* ---------- 回程和退稅 ---------- */

    /// 最後一天的今日：「看回程和退稅」推進回程和退稅（首爾有退稅單那一段），返回是今日
    func test10最後一天_今日進回程和退稅() {
        openScene("seoul-ready-last")
        openTab("today")
        XCTAssertEqual(bring("today-open-back").label, "看回程和退稅", "按鈕要跟點進去的標題同名")
        tapId("today-open-back")
        seeTitle("回程和退稅")
        see("back-refund")
        XCTAssertFalse(isThere("back-no-pack"), "首爾有整理好的資料，不該說沒有")
        pause()
        shot("最後一天-回程和退稅")
        bring("back-refund")
        pause()
        shot("最後一天-退稅單")
        goBack()
        see("today-focus")
        XCTAssertTrue(tabButton("today").isSelected, "從今日推進去的，返回應該還在今日")
    }
}
