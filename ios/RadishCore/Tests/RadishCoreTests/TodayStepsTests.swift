// 今日分頁「今天的站」（TodaySteps.swift）
import XCTest

@testable import RadishCore

final class TodayStepsTests: XCTestCase {
    private func stop(_ id: String, _ status: StopStatus = .kept) -> Stop {
        return Stop(id: id, n: id, kr: "", s: .S, c: .cafe, status: status)
    }

    /// 第 2 天：上午 a、b，下午 c，晚上 d。第 1、3 天各一站
    private func trip(_ a: StopStatus, _ b: StopStatus) -> Trip {
        var t: Trip = Trip(start: "2027-03-10", days: 3, arrive: .am, leave: .eve, people: 2)
        t.slots = [
            Slot(day: 1, part: .am, items: [stop("昨天", .pulled)]),
            Slot(day: 2, part: .am, items: [stop("a", a), stop("b", b)]),
            Slot(day: 2, part: .pm, items: [stop("c")]),
            Slot(day: 2, part: .eve, items: [stop("d")]),
            Slot(day: 3, part: .am, items: [stop("明天")]),
        ]
        return t
    }

    private func now(_ part: Part) -> TripNow {
        return TripNow(day: 2, part: part, clock: "")
    }

    func test去過的_下一站_還沒到的() {
        let steps: [PathStep] = pathSteps(trip(.pulled, .kept), now(.am))
        XCTAssertEqual(steps.map { (x: PathStep) -> String in x.id }, ["a", "b", "c", "d"], "只有今天的站")
        XCTAssertEqual(steps.map { (x: PathStep) -> PathMark in x.mark }, [.been, .next, .ahead, .ahead])
        XCTAssertEqual(steps.map { (x: PathStep) -> Int in x.at }, [0, 1, 2, 3])
    }

    func test時段過了沒標去過的不在路上_去過的還在() {
        let steps: [PathStep] = pathSteps(trip(.pulled, .kept), now(.pm))
        XCTAssertEqual(steps.map { (x: PathStep) -> String in x.id }, ["a", "c", "d"])
        XCTAssertEqual(steps.map { (x: PathStep) -> PathMark in x.mark }, [.been, .next, .ahead])
        XCTAssertEqual(steps.map { (x: PathStep) -> Int in x.at }, [0, 1, 2], "少一站，彎的順序接著排")
    }

    func test不在旅途中_今天沒有站_是空的() {
        XCTAssertTrue(pathSteps(trip(.kept, .kept), nil).isEmpty)
        var t: Trip = trip(.kept, .kept)
        t.slots.removeAll { (x: Slot) -> Bool in x.day == 2 }
        XCTAssertTrue(pathSteps(t, now(.am)).isEmpty)
    }
}
