import StoreKitTest
import XCTest

/// 付費頁（這趟通行證）和它的三個入口。app 在 Sheets/PassSheet.swift、App/AppStore+Pass.swift；
/// 入口在 Components/TalkBar.swift（句數用完那一顆）、Screens/AskScreen.swift（還剩幾句那一行）、Screens/TripSettingsScreen.swift（set-pass）。
///   場景 quota        這趟的 AI 句數用完了
///   場景 pass-trial   試用還剩 12 句
///   場景 pass-has     買過一張，還剩 87 句
/// 只有走蘿蔔旅行後端的才算句數：都帶 -uitest-dest endpoint（假的後端，請求全部攔下來）。
/// -uitest-pass <名字>：付費頁直接停在那個狀態，按購買、再綁一次、用在這趟都是假的，不碰 StoreKit、沒有真的付款流程。
///   ok 讀到價格、noprice 價格讀不到、loading、buying、pending、binding、offline、rejected、locked、owed、unclaimed
/// 只有 test10 沒帶 -uitest-pass，用 StoreKitTest 的假商品（Pass.storekit）真的走一次購買和綁定。
/// 找、捲、點在 SceneShared.swift。
final class PassUITests: SceneUITestCase {
    /// 每條測試的檔名不一樣，流水號相同也不會互蓋
    override var shotPrefix: String {
        let last: String = name.components(separatedBy: " ").last ?? name
        var method: String = last.replacingOccurrences(of: "]", with: "")
        if method.hasPrefix("test") {
            method = String(method.dropFirst(4))
        }
        return "Pass-" + method
    }

    /// 走蘿蔔旅行的後端、同意過了
    private let server: [String] = ["-uitest-dest", "endpoint", "-uitest-agreed"]
    private let dark: [String] = ["-uitest-dark"]
    private let big: [String] = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
    /// 系統最大的那一級
    private let biggest: [String] = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    /// test10 用的假商店，測試跑完之前要留著
    private var storeSession: SKTestSession?

    private func pass(_ state: String) -> [String] {
        return ["-uitest-pass", state]
    }

    /* ---------- 小工具 ---------- */

    /// 點釘住不跟著捲的東西（講的那一列裡的、付費頁下緣的）：等到點得到再點，不用 tapId（bring 會白捲一次）
    private func tapPinned(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let button: XCUIElement = see(id, file: file, line: line)
        let ready: Bool = waitUntil(timeout: 8) { button.exists && self.placed(button.frame) && button.isHittable }
        XCTAssertTrue(ready, "\(id) 點不到", file: file, line: line)
        button.tap()
    }

    /// 問 AI 分頁句數用完那一顆「買這趟通行證」，點了等付費頁出來
    private func openPassFromAsk(file: StaticString = #filePath, line: UInt = #line) {
        openAsk(file: file, line: line)
        see("chat-hold", file: file, line: line)
        tapPinned("chat-pass", file: file, line: line)
        see("pass-main", file: file, line: line)
        pause(0.6)
    }

    /// 付費頁下緣那顆主要按鈕上的字
    private func mainTitle() -> String {
        return byId("pass-main").label
    }

    private func waitPassClosed(file: StaticString = #filePath, line: UInt = #line) {
        let closed: Bool = waitUntil(timeout: 10) { !self.isThere("pass-main") }
        XCTAssertTrue(closed, "付費頁沒有收掉", file: file, line: line)
        pause(0.6)
    }

    /// 開 app 停在句數用完，付費頁放成那個狀態，從問 AI 進去截一張
    private func shootState(_ state: String, _ title: String, _ extra: [String] = []) {
        openScene("quota", server + pass(state) + extra)
        openPassFromAsk()
        shot(title)
    }

    /* ---------- 入口 ---------- */

    func test01問AI句數用完_進付費頁_先不用() {
        openScene("quota", server + pass("ok"))
        openAsk()
        see("chat-hold")
        see("chat-pass")
        pause()
        shot("問AI-句數用完有買的那一顆")
        tapPinned("chat-pass")
        see("pass-main")
        see("pass-why")
        see("pass-scope")
        see("pass-free")
        pause()
        shot("付費頁")
        XCTAssertTrue(mainTitle().hasPrefix("購買 "), "主要按鈕不是購買加價格：\(mainTitle())")
        // 消耗型商品不能恢復購買，畫面上不該有那幾個字
        XCTAssertFalse(hasText("恢復購買"), "付費頁不該有恢復購買")
        XCTAssertFalse(hasText("找回購買"), "付費頁不該有找回購買")
        tapPinned("pass-later")
        waitPassClosed()
        // 沒買：還是句數用完
        see("chat-hold")
    }

    func test02這趟的設定_進付費頁_問AI有還剩幾句() {
        openScene("pass-trial", server + pass("ok"))
        openTripSettings()
        let row: XCUIElement = bring("set-pass")
        XCTAssertTrue(row.label.contains("12"), "這趟通行證那一列沒寫還剩幾句：\(row.label)")
        pause()
        shot("這趟的設定-通行證那一列")
        row.tap()
        see("pass-main")
        let why: XCUIElement = see("pass-why")
        XCTAssertTrue(why.label.contains("12"), "付費頁沒寫這趟還剩幾句：\(why.label)")
        pause()
        shot("付費頁-試用還有剩")
        closeSheetAndWait()
        waitPassClosed()
        goBack()
        openAsk()
        let line: XCUIElement = see("ask-left")
        XCTAssertTrue(line.label.contains("12"), "問 AI 沒寫還剩幾句：\(line.label)")
        // 還有剩的時候不放買的那一顆
        XCTAssertFalse(isThere("chat-pass"), "還有句數，不該出現買這趟通行證")
        pause()
        shot("問AI-還剩幾句那一行")
    }

    func test03已經有通行證_設定那一列和付費頁() {
        openScene("pass-has", server + pass("ok"))
        openTripSettings()
        let row: XCUIElement = bring("set-pass")
        XCTAssertTrue(row.label.contains("87"), "這趟通行證那一列沒寫還剩幾句：\(row.label)")
        row.tap()
        see("pass-main")
        let why: XCUIElement = see("pass-why")
        XCTAssertTrue(why.label.contains("已經有通行證"), "付費頁沒寫這趟已經有通行證：\(why.label)")
        pause()
        shot("付費頁-已經有通行證")
    }

    /// 不是走蘿蔔旅行後端的（自己填金鑰）：三個入口都不出現，畫面跟以前一樣
    func test04自己填金鑰_沒有入口() {
        openScene("plan", ["-uitest-dest", "key", "-uitest-agreed"])
        openTripSettings()
        see("set-share")
        XCTAssertFalse(isThere("set-pass"), "自己填金鑰的不該有這趟通行證那一列")
        pause()
        shot("自己填金鑰-這趟的設定")
        goBack()
        openAsk()
        XCTAssertFalse(isThere("ask-left"), "自己填金鑰的不該寫還剩幾句")
        XCTAssertFalse(isThere("chat-pass"), "自己填金鑰的不該有買這趟通行證")
    }

    /* ---------- 買（假的） ---------- */

    func test05按購買_買好了看得到還剩幾句() {
        openScene("quota", server + pass("ok"))
        openPassFromAsk()
        tapPinned("pass-main")
        let done: XCUIElement = see("pass-done")
        XCTAssertTrue(done.label.contains("100"), "買好了沒寫這趟還能問幾句：\(done.label)")
        XCTAssertEqual(mainTitle(), "好")
        pause()
        shot("買好了")
        tapPinned("pass-main")
        waitPassClosed()
        // 回到問 AI：不再是句數用完，最上面寫還剩幾句
        let line: XCUIElement = see("ask-left")
        XCTAssertTrue(line.label.contains("100"), "買好之後問 AI 沒寫還剩幾句：\(line.label)")
        XCTAssertFalse(isThere("chat-pass"), "買好了還有買這趟通行證那一顆")
        pause()
        shot("買好了-回到問AI")
    }

    /* ---------- 各種狀態 ---------- */

    func test06狀態_還在忙的() {
        shootState("noprice", "價格讀不到")
        XCTAssertEqual(mainTitle(), "再讀一次")
        shootState("loading", "讀價格中")
        XCTAssertFalse(byId("pass-main").isEnabled, "讀價格的時候主要按鈕還按得下去")
        shootState("buying", "付款中")
        XCTAssertFalse(byId("pass-main").isEnabled, "付款的時候主要按鈕還按得下去")
        shootState("pending", "等家長同意")
        XCTAssertFalse(byId("pass-main").isEnabled, "等家長同意的時候主要按鈕還按得下去")
        shootState("binding", "開通中")
        XCTAssertFalse(byId("pass-main").isEnabled, "開通的時候主要按鈕還按得下去")
    }

    func test07狀態_沒買成的() {
        shootState("offline", "沒買成-沒網路")
        XCTAssertEqual(mainTitle(), "再試一次")
        see("pass-line")
        shootState("rejected", "沒買成-付款沒完成")
        XCTAssertEqual(mainTitle(), "再試一次")
        shootState("locked", "沒買成-手機關掉了購買")
        // 再試也不會成的，按鈕照舊是購買
        XCTAssertTrue(mainTitle().hasPrefix("購買 "), "關掉了購買，主要按鈕應該照舊是購買：\(mainTitle())")
    }

    func test08付了還沒綁成_再綁一次() {
        shootState("owed", "付了還沒開通")
        XCTAssertEqual(mainTitle(), "再綁一次")
        // 錢已經付了：不能再放一顆購買
        XCTAssertFalse(isThere("pass-later"), "付了還沒開通的時候不該有先不用（那是配購買的）")
        tapPinned("pass-main")
        see("pass-done")
        pause()
        shot("再綁一次-開通了")
    }

    func test09不知道用在哪一趟_用在這趟() {
        shootState("unclaimed", "還沒決定用在哪一趟")
        XCTAssertEqual(mainTitle(), "用在這趟")
        tapPinned("pass-main")
        see("pass-done")
        pause()
        shot("用在這趟-開通了")
    }

    /* ---------- 真的買（StoreKitTest 的假商品） ---------- */

    /// 不帶 -uitest-pass：商品和價格跟 Apple 的測試商店拿，真的走 purchase、綁定（假的後端回綁好了）、finish。
    /// 測試包裡讀不到 Pass.storekit 就跳過，不算失敗
    func test10真的買一張_測試商店() throws {
        let session: SKTestSession
        do {
            session = try SKTestSession(configurationFileNamed: "Pass")
        } catch {
            throw XCTSkip("測試包裡讀不到 Pass.storekit：\(error)")
        }
        session.resetToDefaultState()
        session.clearTransactions()
        // 不跳付款確認，直接成功
        session.disableDialogs = true
        storeSession = session
        openScene("quota", server + ["-uitest-ai", "ok"])
        openPassFromAsk()
        let priced: Bool = waitUntil(timeout: 30) { self.mainTitle().hasPrefix("購買 ") }
        XCTAssertTrue(priced, "沒有跟測試商店拿到價格，主要按鈕是：\(mainTitle())")
        pause()
        shot("真的買-拿到價格")
        // GitHub 的模擬器常常沒接上測試商店，拿到的是 Apple 真商品的價格（$3.99）。再按下去會跳登入，買不成，跳過
        if !mainTitle().contains("120") {
            throw XCTSkip("沒接上測試商店，價格是 Apple 真商品的：\(mainTitle())。真的買一次要用真機驗")
        }
        tapPinned("pass-main")
        let done: XCUIElement = see("pass-done", timeout: 40)
        XCTAssertTrue(done.label.contains("100"), "買好了沒寫這趟還能問幾句：\(done.label)")
        pause()
        shot("真的買-買好了")
    }

    /// 後端壞掉的時候按購買：付款前就停下來，Apple 那邊一筆交易都沒有
    func test14後端連不上_不扣款() throws {
        let session: SKTestSession
        do {
            session = try SKTestSession(configurationFileNamed: "Pass")
        } catch {
            throw XCTSkip("測試包裡讀不到 Pass.storekit：\(error)")
        }
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        storeSession = session
        openScene("quota", server + ["-uitest-ai", "fail"])
        openPassFromAsk()
        let priced: Bool = waitUntil(timeout: 30) { self.mainTitle().hasPrefix("購買 ") }
        XCTAssertTrue(priced, "沒有跟測試商店拿到價格，主要按鈕是：\(mainTitle())")
        tapPinned("pass-main")
        let stopped: Bool = waitUntil(timeout: 30) { self.mainTitle() == "再試一次" }
        XCTAssertTrue(stopped, "後端壞掉沒有停下來，主要按鈕是：\(mainTitle())")
        let line: String = see("pass-line").label
        XCTAssertTrue(line.contains("現在連不上"), "後端壞掉的原因寫錯了：\(line)")
        // 沒接上測試商店的時候，走到付款會停在「付款中…」和登入框，上面那一條就會紅
        XCTAssertTrue(session.allTransactions().isEmpty, "後端壞掉還是付了款")
        pause()
        shot("後端連不上-沒扣款")
    }

    /* ---------- 深色、大字 ---------- */

    func test11深色() {
        shootState("ok", "深色-付費頁", dark)
        shootState("offline", "深色-沒買成", dark)
    }

    func test12最大字級() {
        shootState("ok", "最大字級-付費頁", biggest)
        // 主要按鈕釘在下緣，字再大也要按得到
        let main: XCUIElement = byId("pass-main")
        XCTAssertTrue(placed(main.frame) && main.isHittable, "最大字級時購買按不到")
        drag(0.6, 0.3)
        pause()
        shot("最大字級-付費頁-往下捲")
    }

    func test13深色大字_沒買成和買好了() {
        shootState("offline", "深色大字-沒買成", dark + big)
        // 輔助大字時那行字在上面可以捲的地方
        see("pass-line")
        tapPinned("pass-main")
        see("pass-done")
        pause()
        shot("深色大字-買好了")
    }
}
