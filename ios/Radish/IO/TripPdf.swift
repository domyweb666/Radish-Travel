// 大字版行程的 PDF（這趟的設定 → 傳給旅伴看 → 大字版，可以列印）。
// 一天一份 HTML（RadishCore/ShareTrip.swift 的 bigPrintHtml），每一份都從新的一頁開始；
// 一天放不下就接到下一頁，不縮字、不截字。分頁交給系統的列印排版，這裡只給紙張大小。
import UIKit

/// A4，單位是點
private let TRIP_PAPER: CGRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)
/// 四邊留 15 公釐左右，一般印表機都印得到
private let TRIP_PAPER_EDGE: CGFloat = 42
private let TRIP_FOOT_HEIGHT: CGFloat = 34
private let TRIP_FOOT_FONT: CGFloat = 20

/// 一天一個。系統預設的紙張大小照地區走，這裡蓋掉固定成 A4
private final class TripPageRenderer: UIPrintPageRenderer {
    private let day: Int
    /// 這一天總共幾頁，畫之前填
    var total: Int = 1

    init(day: Int) {
        self.day = day
        super.init()
        footerHeight = TRIP_FOOT_HEIGHT
    }

    override var paperRect: CGRect {
        return TRIP_PAPER
    }

    override var printableRect: CGRect {
        return TRIP_PAPER.insetBy(dx: TRIP_PAPER_EDGE, dy: TRIP_PAPER_EDGE)
    }

    /// 一天超過一頁才寫頁碼，印出來散掉了排得回去
    override func drawFooterForPage(at pageIndex: Int, in footerRect: CGRect) {
        if total < 2 { return }
        let text: NSString = "第 \(day) 天，第 \(pageIndex + 1) 頁（共 \(total) 頁）" as NSString
        let look: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: TRIP_FOOT_FONT),
            .foregroundColor: UIColor.black,
        ]
        let size: CGSize = text.size(withAttributes: look)
        let at: CGPoint = CGPoint(x: TRIP_PAPER.midX - size.width / 2, y: footerRect.maxY - size.height)
        text.draw(at: at, withAttributes: look)
    }
}

/// 每一天的 HTML 排成一份 A4 的 PDF。有一天排不出來就整份不給（回 nil），不傳少一天的檔。
/// 系統的列印排版只能在主執行緒跑
@MainActor
func tripPdf(_ days: [String]) -> Data? {
    if days.isEmpty { return nil }
    let data: NSMutableData = NSMutableData()
    var whole: Bool = true
    UIGraphicsBeginPDFContextToData(data, TRIP_PAPER, nil)
    for (i, html) in days.enumerated() {
        let renderer: TripPageRenderer = TripPageRenderer(day: i + 1)
        let words: UIMarkupTextPrintFormatter = UIMarkupTextPrintFormatter(markupText: html)
        renderer.addPrintFormatter(words, startingAtPageAt: 0)
        let count: Int = renderer.numberOfPages
        if count < 1 {
            whole = false
            break
        }
        renderer.total = count
        renderer.prepare(forDrawingPages: NSRange(location: 0, length: count))
        for page in 0..<count {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: page, in: TRIP_PAPER)
        }
    }
    UIGraphicsEndPDFContext()
    return whole ? data as Data : nil
}

/// 存成暫存檔，回傳檔案位置。同名的舊檔會蓋掉（PhotoStore.writeTemp 只收文字，所以 PDF 自己寫）
func writeTripPdf(_ name: String, _ data: Data) -> URL? {
    let file: URL = FileManager.default.temporaryDirectory.appendingPathComponent(name)
    do {
        try data.write(to: file, options: .atomic)
        return file
    } catch {
        return nil
    }
}
