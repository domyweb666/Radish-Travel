import UIKit
import XCTest

/// 場景測試：一站的圖（2026-12-25 多米選的 B，Components/StopPicture.swift）。
/// 這趟每天的清單、去過的那一趟，圓圖示的位置換成場景圖；一站頁的圖在站名下面、那幾行字的左邊。
/// 自己放了照片就換成照片，清單右邊不再有小照片；配不到圖照舊是圓圖示。
/// 圖對 VoiceOver 是隱藏的，用識別碼找不到，不為了測試讓它念出來：清單看截圖的顏色，一站頁看字有沒有讓到圖的右邊
final class ScenePictureUITests: SceneUITestCase {
    /* ---------- 看截圖的顏色 ---------- */

    /// 一張截圖的點。x、y 用畫面的點數，不是像素
    private struct Pixels {
        let bytes: [UInt8]
        let width: Int
        let height: Int
        let scale: CGFloat

        func at(_ x: CGFloat, _ y: CGFloat) -> [Int] {
            let px: Int = min(max(Int(x * scale), 0), width - 1)
            let py: Int = min(max(Int(y * scale), 0), height - 1)
            let start: Int = (py * width + px) * 4
            return [Int(bytes[start]), Int(bytes[start + 1]), Int(bytes[start + 2])]
        }
    }

    private func pixels() throws -> Pixels {
        let image: CGImage = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage, "截圖讀不出來")
        let width: Int = image.width
        let height: Int = image.height
        var bytes: [UInt8] = [UInt8](repeating: 0, count: width * height * 4)
        let drawn: Bool = bytes.withUnsafeMutableBytes { (raw: UnsafeMutableRawBufferPointer) -> Bool in
            guard
                let context = CGContext(
                    data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        XCTAssertTrue(drawn, "截圖畫不進記憶體")
        return Pixels(bytes: bytes, width: width, height: height, scale: CGFloat(width) / app.frame.width)
    }

    private func gap(_ a: [Int], _ b: [Int]) -> Int {
        return zip(a, b).reduce(0) { (sum: Int, pair: (Int, Int)) -> Int in sum + abs(pair.0 - pair.1) }
    }

    /// 卡片的底色：列左邊留白的正中間，圖和號碼都不會畫到
    private func paper(_ shot: Pixels, _ row: CGRect) -> [Int] {
        return shot.at(row.minX + 8, row.midY)
    }

    /// 列左邊是圓角方形的圖，不是圓圖示：左上角往內 5 點，圓碰不到、圓角方形蓋得到
    private func hasPicture(_ row: CGRect) throws -> Bool {
        let shot: Pixels = try pixels()
        let corner: [Int] = shot.at(row.minX + 16 + 5, row.midY - 22 + 5)
        return gap(corner, paper(shot, row)) > 30
    }

    /// 圖那一格取幾點的顏色，拿來比換了沒有。避開左下的號碼
    private func face(_ row: CGRect) throws -> [Int] {
        let shot: Pixels = try pixels()
        var out: [Int] = []
        for dx in [12, 22, 32] {
            for dy in [6, 14] {
                out += shot.at(row.minX + 16 + CGFloat(dx), row.midY - 22 + CGFloat(dy))
            }
        }
        return out
    }

    /// 列的最右邊、原本放小照片的那 44 見方是空的，只有卡片底色
    private func rightIsEmpty(_ row: CGRect) throws -> Bool {
        let shot: Pixels = try pixels()
        let base: [Int] = paper(shot, row)
        for dx in stride(from: CGFloat(8), through: 44, by: 4) {
            for dy in stride(from: CGFloat(-16), through: 16, by: 4)
            where gap(shot.at(row.maxX - dx, row.midY + dy), base) > 30 {
                return false
            }
        }
        return true
    }

    /* ---------- 走到要看的地方 ---------- */

    private func rowNamed(_ title: String) -> XCUIElement {
        let rule: NSPredicate = NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "stop-row-", title)
        let row: XCUIElement = app.descendants(matching: .any).matching(rule).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "清單裡沒看到「\(title)」")
        return bring(row.identifier)
    }

    /// 一站頁那幾行字的左緣。左邊有 96 的圖會讓到 100 以後，沒有圖是靠左的 20
    private func titleLeft() -> CGFloat {
        return see("stop-title").frame.minX
    }

    /// 從系統相簿挑第一張。模擬器自己帶了幾張照片。
    /// 相簿是系統的畫面，格子的識別碼固定，字會跟著語言變，兩種都認
    private func pickPhoto() {
        tapId("stop-add-photo")
        let rule: NSPredicate = NSPredicate(
            format: "identifier == %@ OR label BEGINSWITH %@ OR label BEGINSWITH %@", "PXGGridLayout-Info", "照片", "Photo")
        let photo: XCUIElement = app.images.matching(rule).firstMatch
        // 相簿還在「載入中」時去問畫面，一問就卡 30 秒，三次都逾時（run 51988108299）。
        // 先不問，讓它載完再找
        pause(45)
        XCTAssertTrue(photo.waitForExistence(timeout: 90), "系統相簿裡沒有照片可以挑")
        pause(2)
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let added: Bool = waitUntil(timeout: 40) { self.isThere("stop-photo-0") }
        XCTAssertTrue(added, "挑了照片，第二層沒有出現那一張")
    }

    /* ---------- 測試 ---------- */

    /// 首爾：清單兩站都是場景圖，一站頁的圖在字的左邊
    func test91清單與一站頁有場景圖() throws {
        openScene("seoul-checked")
        tapId("day-tab-2")
        pause()
        for id in ["stop-row-p0", "stop-row-p6"] {
            let row: CGRect = bring(id).frame
            XCTAssertTrue(try hasPicture(row), "\(id) 左邊不是場景圖")
        }
        shot("場景圖-清單")
        tapId("stop-row-p0")
        XCTAssertGreaterThan(titleLeft(), 100, "一站頁的字沒有讓出左邊的圖")
        pause()
        shot("場景圖-一站頁")
    }

    /// 配不到圖的站：清單照舊是圓圖示，一站頁沒有圖、字靠左
    func test92配不到圖的站照舊() throws {
        openScene("stop-own")
        tapId("day-tab-2")
        pause()
        let row: XCUIElement = rowNamed("測試用的小店")
        XCTAssertFalse(try hasPicture(row.frame), "配不到圖的站，左邊該是圓圖示")
        shot("沒有場景圖-清單")
        row.tap()
        XCTAssertLessThan(titleLeft(), 40, "沒有圖的一站頁，字要靠左")
        pause()
        shot("沒有場景圖-一站頁")
    }

    /// 沒有整理好資料的城市：照站名配
    func test93東京的站有場景圖() throws {
        openScene("tokyo", ["-uitest-places"])
        tapId("day-tab-2")
        pause()
        let row: XCUIElement = rowNamed("淺草寺")
        XCTAssertTrue(try hasPicture(row.frame), "淺草寺左邊不是場景圖")
        shot("場景圖-東京清單")
        row.tap()
        XCTAssertGreaterThan(titleLeft(), 100, "東京的一站頁沒有圖")
        pause()
        shot("場景圖-東京一站頁")
    }

    /// 放了照片：清單左邊和一站頁都換成照片，清單右邊沒有小照片；照片在第二層照樣看得到
    func test94放了照片就換成照片() throws {
        openScene("seoul-checked")
        tapId("day-tab-2")
        pause()
        let before: [Int] = try face(bring("stop-row-p0").frame)
        tapId("stop-row-p0")
        see("stop-title")
        openStopDetail()
        pickPhoto()
        pause()
        shot("照片-第二層")
        goBack()
        XCTAssertGreaterThan(titleLeft(), 100, "放了照片的一站頁，字的左邊沒有照片")
        pause()
        shot("照片-一站頁")
        goBack()
        let row: CGRect = bring("stop-row-p0").frame
        pause()
        shot("照片-清單")
        XCTAssertTrue(try hasPicture(row), "放了照片的站，左邊沒有圖")
        XCTAssertGreaterThan(gap(try face(row), before), 60, "放了照片，左邊還是場景圖")
        XCTAssertTrue(try rightIsEmpty(row), "放了照片的站，清單右邊還有小照片")
    }

    /// 深色大字：一站頁的圖改在字的上面，字不被擠成一條
    func test95深色大字_清單與一站頁() {
        openScene(
            "seoul-checked",
            ["-uitest-dark", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        tapId("day-tab-2")
        pause()
        bring("stop-row-p0")
        shot("深色大字-場景圖-清單")
        tapId("stop-row-p0")
        XCTAssertLessThan(titleLeft(), 40, "大字時圖要在字的上面，字用整排寬")
        pause()
        shot("深色大字-場景圖-一站頁")
    }

    /// 收起來的那一趟（東京，第一站銀座逛街）：清單也是場景圖
    func test96去過的那一趟有場景圖() throws {
        openScene("trips")
        openTab("me")
        tapId("me-row-world")
        see(TOKYO_RADISH)
        tapId("world-trip-uitest")
        let row: CGRect = bring("album-item-0").frame
        pause()
        XCTAssertTrue(try hasPicture(row), "去過的那一趟，第一站左邊不是場景圖")
        shot("場景圖-去過的那一趟")
    }
}
