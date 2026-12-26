import XCTest

/// 場景測試：一站頁（過敏告知卡、寫一句、核對過的開放與來源、要先訂、深色大字、沒有核對資料）。歸 P4。
/// 2026-12-15 從 SceneUITests.swift 拆出來。找、捲、點在 SceneShared.swift。
/// 下一站卡只放今日（多米 2026-12-15 決定 2）：從下一站卡點進一站（next-detail）的，都先 openTab("today")。
/// P4 補兩條：今天的站第一屏就按得到拔起來（test60）、今天的站出狀況時修法是主鈕（test61）
/// 2026-12-24（介面重新規劃片 7）：還沒去的站收成一屏，來源、全年的開放、訂之前要知道的
/// 搬到第二層，要先 openStopDetail()。新版面自己的測試在 SceneStopOnePageUITests。
/// 2026-12-25：給司機看、找路不分是不是今天都在第一屏
/// 2026-12-26：平常用東京的場景；過敏告知卡、Naver、核對資料、休館只有首爾有，用 seoul- 開頭的
final class SceneStopUITests: SceneUITestCase {
    /* ---------- 旅途中 ---------- */

    /// 首爾今天的站：過敏告知卡、用 Naver 找路都只有首爾有。多了告知卡那一顆，拔起來照樣不用捲就按得到
    func test02過敏告知卡() {
        openScene("seoul-trip")
        openTab("today")
        tapId("next-detail")
        let pull: XCUIElement = see("stop-pull")
        pause()
        shot("首爾今天的站-第一屏")
        XCTAssertTrue(has("stop-show", 2), "今天這站沒有給司機看")
        XCTAssertTrue(has("stop-naver", 2), "今天這站沒有用 Naver 找路")
        XCTAssertFalse(isThere("apple-route"), "首爾找路用 Naver，不該放 Apple 地圖那一顆")
        XCTAssertTrue(placed(pull.frame), "拔起來的位置讀不到")
        XCTAssertLessThanOrEqual(pull.frame.maxY, bottomLimit(false), "今天的站，第一屏就要按得到拔起來")
        // 今天的站：過敏告知卡在最上面「今天這站」那一塊
        tapId("stop-allergy")
        see("allergy-copy")
        pause()
        shot("過敏告知卡")
    }

    /// 從下一站卡點進今天的站：不用捲，第一屏就有給司機看、找路、去過了拔起來；按了先出拔蘿蔔那一下。
    /// 東京找路用 Apple 地圖，沒有韓文的過敏告知卡（場景設了過敏）；首爾的在 test02
    func test60今天的站第一屏與拔起來() {
        openScene("trip")
        openTab("today")
        tapId("next-detail")
        let pull: XCUIElement = see("stop-pull")
        pause()
        shot("今天的站-第一屏")
        XCTAssertTrue(has("stop-show", 2), "今天這站沒有給司機看")
        XCTAssertTrue(has("apple-route", 2), "今天這站沒有用 Apple 地圖找路")
        XCTAssertFalse(isThere("stop-naver"), "東京的站不該有用 Naver 找路")
        XCTAssertFalse(isThere("stop-allergy"), "告知卡只有韓文的，東京的站不該有")
        XCTAssertTrue(placed(pull.frame), "拔起來的位置讀不到")
        XCTAssertLessThanOrEqual(pull.frame.maxY, bottomLimit(false), "今天的站，第一屏就要按得到拔起來")
        pull.tap()
        see("pull-moment", timeout: 8)
        shot("今天的站-拔蘿蔔")
    }

    /// 今天的站排的時段不開、手機算得出移到哪：修法那一塊在最上面、是主鈕，按了移過去，那一塊就不見
    func test61今天的站出狀況的修法() {
        openScene("seoul-part-next")
        openTab("today")
        tapId("next-detail")
        see("stop-fix-block")
        see("stop-part-closed")
        see("stop-pull")
        pause()
        shot("今天的站-時段不開")
        tapId("stop-fix")
        pause()
        XCTAssertFalse(has("stop-fix-block", 2), "按了修法，一站頁還寫這個時段不開")
        XCTAssertTrue(has("notice-undo", 4), "移過去之後，提示條上沒有復原")
        shot("今天的站-時段不開-移過去之後")
    }

    /* ---------- 鍵盤出來時，分頁列不蓋輸入框 ---------- */

    func test23一站寫一句() {
        openScene("done")
        let rows: XCUIElementQuery = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "stop-row-"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 15), "清單裡沒有站")
        tapId(rows.firstMatch.identifier)
        typeAndCheck("visit-say", "hello", "一站-鍵盤出來")
    }

    /* ---------- 核對過的資料（資料在，那幾塊一定要出現） ---------- */

    func test26核對過的一站與來源() {
        openScene("seoul-checked")
        openPalace()
        shot("核對過的一站")
        XCTAssertFalse(isThere("stop-closed"), "有開的日子，不該寫休館")
        // 第一屏的開放那一列現在是一列合成的元素，字在它自己的 label
        let open: String = see("stop-open").label
        XCTAssertTrue(open.contains("開放"), "開放那一列沒有寫開放：\(open)")
        // 來源在第二層（2026-12-24 片 7）；給司機看 2026-12-25 起在第一屏
        XCTAssertFalse(isThere("stop-source"), "還沒去的站，來源不該還在第一屏")
        openStopDetail()
        see("stop-open-all")
        bring("stop-source")
        shot("核對過的一站-第二層的來源")
        byId("stop-source").tap()
        pause()
        shot("核對過的一站-來源")
        tapButton("關閉")
        pause()
        goBack()
        see("stop-title")
        tapId("stop-show")
        see("driver-close")
        pause()
        shot("給司機看-有沒有地址")
    }

    func test27要先訂的一站() {
        openScene("seoul-checked")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p6")
        see("stop-title")
        see("stop-book")
        pause()
        // 還沒去的站：第一屏是要先訂的卡、那天的開放、建議停留、怎麼去（2026-12-24 片 7）
        shot("要先訂的一站-第一屏")
        let title: String = see("stop-book-title").label
        XCTAssertTrue(title.contains("要先訂"), "還沒標訂好，卡的標題要寫要先訂：\(title)")
        XCTAssertTrue(has("stop-book-open", 2), "要先訂的卡上沒有打開訂票頁")
        XCTAssertTrue(has("stop-book-time", 2), "要先訂的卡上沒有填時間那一顆")
        // 看全年的展開鈕、訂之前要知道的那一列拿掉了，內容搬到第二層直接攤開
        for id in ["stop-open-year", "stop-book-more"] {
            XCTAssertFalse(isThere(id), "還沒去的站不該再有 \(id)")
        }
        openStopDetail()
        bring("stop-open-all")
        pause()
        shot("要先訂的一站-看全年")
        bring("stop-book-detail")
        pause()
        shot("要先訂的一站-訂之前要知道的")
    }

    func test28深色大字的這天休館() {
        let size: [String] = [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM", "-uitest-dark",
        ]
        openScene("seoul-closed", size)
        tapId("day-tab-2")
        pause()
        bring("day-closed-2")
        shot("深色大字-這天休館")
        tapId("stop-row-p0")
        see("stop-title")
        pause()
        shot("深色大字-一站")
        for index in 1...3 {
            drag(0.55, 0.15)
            shot("深色大字-一站-往下捲\(index)")
        }
        openStopDetail()
        shot("深色大字-一站-第二層")
        // 不是今天的站，給司機看也在第一屏（2026-12-25）
        goBack()
        see("stop-title")
        tapId("stop-show")
        see("driver-close")
        pause()
        shot("深色大字-給司機看")
    }

    func test33要先訂的一站往下捲() {
        openScene("seoul-checked")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-p6")
        see("stop-title")
        pause()
        shot("後苑-1")
        // 要先訂的站一屏放不下（2026-12-25）：規格那張是一句開賣、一行開放，真的資料是五行怎麼訂、三行開放、
        // 去和回兩段路，最下面那一列的下緣在 1002，看得到的只到 783；站名下面再加 96 的圖又多 40。
        // 所以要求改成：去之前要辦的（打開訂票頁、訂好了填時間）和那天開到幾點，不用捲就整塊看得到。
        // 不用先訂的站照舊要一屏看完（SceneStopOnePageUITests 的 test74）。
        // 位置先記下來，等後面的圖都拍完才比：沒過也看得到第二層的圖
        let limit: CGFloat = bottomLimit(false)
        var low: [String] = []
        for id in ["stop-book-open", "stop-book-time", "stop-open"] {
            let box: CGRect = see(id).frame
            if !placed(box) || box.maxY > limit { low.append("\(id) 下緣在 \(box.maxY)") }
        }
        // 最下面那一列捲得到、不被分頁列蓋住
        let more: CGRect = bring("stop-detail").frame
        let reached: Bool = placed(more) && more.maxY <= bottomLimit(false)
        shot("後苑-1-捲到最下面")
        // 往下捲的改拍第二層
        openStopDetail()
        for index in 1...4 {
            shot("後苑-第二層-\(index)")
            drag(0.66, 0.2)
        }
        XCTAssertTrue(low.isEmpty, "要先訂的站，第一屏不用捲就要看到怎麼訂和那天開到幾點（到 \(limit) 為止）：\(low)")
        XCTAssertTrue(reached, "要先訂的站，捲到底也看不到整列記一筆、照片、來源：下緣在 \(more.maxY)")
    }

    func test39要先訂但沒有核對資料() {
        openScene("seoul-nobook")
        tapId("day-tab-2")
        pause()
        tapId("stop-row-uitest-nobook")
        see("stop-title")
        pause()
        shot("沒有核對資料的要先訂")
        // 2026-12-24（片 7）：要先訂的站一定有那張卡，沒有訂票頁可以開。
        // 沒核對過要看得出來，叫人自己查整頁只講這一次（2026-12-25）
        let checked: String = see("stop-checked").label
        XCTAssertTrue(checked.contains("還沒核對") && checked.contains("自己查"), "沒講還沒核對、要自己查：\(checked)")
        let again: XCUIElementQuery = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "怎麼訂還沒查到"))
        XCTAssertEqual(again.count, 0, "卡上已經講還沒核對，不該再寫一句怎麼訂還沒查到")
        see("stop-book")
        let title: String = see("stop-book-title").label
        XCTAssertTrue(title.contains("要先訂"), "卡的標題要寫要先訂：\(title)")
        XCTAssertFalse(isThere("stop-book-open"), "沒有核對資料，不該有打開訂票頁")
        // 開放那一列也一定在：只講還沒查到，不再叫人自己查
        let open: String = see("stop-open").label
        XCTAssertTrue(open.contains("還沒查到"), "沒有核對資料，開放那一列要講還沒查到：\(open)")
        XCTAssertFalse(open.contains("自己查"), "卡上講過要自己查，開放那一列不再講一次：\(open)")
        // 給司機看在第一屏（2026-12-25）
        bring("stop-show")
        shot("沒有核對資料的要先訂-給司機看那一顆")
        // 來源、全年的開放、訂之前要知道的在第二層，沒有核對資料就都不出現
        openStopDetail()
        for id in ["stop-source", "stop-open-all", "stop-book-detail"] {
            XCTAssertFalse(isThere(id), "沒有核對資料，不該出現 \(id)")
        }
        shot("沒有核對資料的要先訂-第二層")
    }
}
