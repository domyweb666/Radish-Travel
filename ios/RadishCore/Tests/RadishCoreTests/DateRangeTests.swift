// 月曆選區間（QC-0013 #104）：第一下到的那天、第二下回來那天，存的是到的那天＋天數。
// SwiftUI 版才有，mobile/tests 沒有對應的。
import XCTest

@testable import RadishCore

final class DateRangeTests: XCTestCase {
    func test第一下是出發日_第二下是回來那天_天數含頭尾() {
        let one: RangePick = pickRange(nil, nil, tapped: "2026-12-01")
        XCTAssertEqual(one, RangePick(start: "2026-12-01", days: nil, note: nil))
        XCTAssertEqual(rangeStep(one.start, one.days), .end)
        let two: RangePick = pickRange(one.start, one.days, tapped: "2026-12-08")
        XCTAssertEqual(two, RangePick(start: "2026-12-01", days: 8, note: nil))
        XCTAssertEqual(rangeStep(two.start, two.days), .start)
        XCTAssertEqual(rangeEnd(two.start, two.days), "2026-12-08")
    }

    func test兩端都選好了再點一下_從出發日重選() {
        let again: RangePick = pickRange("2026-12-01", 8, tapped: "2026-12-05")
        XCTAssertEqual(again, RangePick(start: "2026-12-05", days: nil, note: nil))
        // 點比原本出發日早的也一樣是新的出發日
        let earlier: RangePick = pickRange("2026-12-01", 8, tapped: "2026-11-28")
        XCTAssertEqual(earlier, RangePick(start: "2026-11-28", days: nil, note: nil))
    }

    func test等回來那天時點到比出發日早的_當新的出發日() {
        let r: RangePick = pickRange("2026-12-10", nil, tapped: "2026-12-03")
        XCTAssertEqual(r, RangePick(start: "2026-12-03", days: nil, note: nil))
    }

    /// 2026-12-30：轉機、當天來回開得了。同一天點兩次就是一天
    func test同一天點兩次_當天來回共一天() {
        let r: RangePick = pickRange("2026-12-01", nil, tapped: "2026-12-01")
        XCTAssertEqual(r, RangePick(start: "2026-12-01", days: 1, note: nil))
        XCTAssertEqual(rangeStep(r.start, r.days), .start, "兩端都選好了，再點是重選")
        XCTAssertEqual(rangeEnd(r.start, r.days), "2026-12-01")
        XCTAssertEqual(TRIP_DAYS_FLOOR, 1)
        XCTAssertEqual(pickRange("2026-12-01", nil, tapped: "2026-12-02").days, 2, "兩天一夜開得了")
        // 選好一天之後再點別天：從到的那天重選
        XCTAssertEqual(pickRange("2026-12-01", 1, tapped: "2026-12-03"), RangePick(start: "2026-12-03", days: nil, note: nil))
    }

    func test太遠的不收_講最晚哪天回來() {
        XCTAssertEqual(pickRange("2026-12-01", nil, tapped: "2026-12-14").days, 14)
        let r: RangePick = pickRange("2026-12-01", nil, tapped: "2026-12-15")
        XCTAssertEqual(r.start, "2026-12-01")
        XCTAssertNil(r.days)
        XCTAssertEqual(r.note, "一趟最多 14 天，回來那天最晚是 12/14（一）。更久的可以分兩趟，下一趟從 12/15（二）接著開。")
    }

    func test跨月跨年_天數照日子算() {
        XCTAssertEqual(pickRange("2026-11-28", nil, tapped: "2026-12-04").days, 7)
        XCTAssertEqual(pickRange("2026-12-29", nil, tapped: "2027-01-05").days, 8)
        XCTAssertEqual(rangeEnd("2026-12-29", 8), "2027-01-05")
        XCTAssertEqual(rangeReach("2026-12-29"), "2026-12-29"..."2027-01-11", "同一天也可以點")
    }

    func test上面那一行() {
        XCTAssertEqual(rangeLine(nil, nil), "點到的那天")
        XCTAssertEqual(rangeLine("2026-12-01", nil), "12/1（二）到・再點回來那天")
        XCTAssertEqual(rangeLine("2026-12-01", 8), "12/1（二）到・12/8（二）回來・共 8 天")
        XCTAssertEqual(rangeLine("2026-12-01", 1), "12/1（二）當天來回・共 1 天")
    }
}
