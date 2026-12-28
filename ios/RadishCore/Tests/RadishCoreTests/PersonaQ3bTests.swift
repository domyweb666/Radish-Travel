// 第二輪客群卡點 Q3b（2026-12-29）：等超過 60 秒換一句、住宿那行寫怎麼算的、旅途中自己加的那一條打得了勾。
import XCTest

@testable import RadishCore

private func q3bDraft(people: Int) -> TripDraft {
    return TripDraft(
        tweaks: nil, city: nil, base: nil, stayName: nil, name: nil, cover: nil,
        start: "2026-12-04", days: 5, arrive: .am, leave: .eve, people: people
    )
}

private func q3bStayNote(people: Int) throws -> String {
    let st: Settings = defaultSettings()
    let t: Trip = generate(q3bDraft(people: people), st)
    let row: CostRow = try XCTUnwrap(cost(t, st).rows.first { (r: CostRow) -> Bool in r.name == "住宿" })
    return row.note
}

final class PersonaQ3bTests: XCTestCase {
    func test等超過六十秒換一句() {
        XCTAssertEqual(wholeWaitTitle(0), WHOLE_WAIT_TEXT)
        XCTAssertEqual(wholeWaitTitle(60), WHOLE_WAIT_TEXT)
        XCTAssertEqual(wholeWaitTitle(61), WHOLE_WAIT_LONG)
        XCTAssertFalse(WHOLE_WAIT_LONG.contains("一分鐘"))
    }

    func test住宿那行寫怎麼算的() throws {
        let two: String = try q3bStayNote(people: 2)
        XCTAssertTrue(two.contains("一間兩人分（估）"), two)
        XCTAssertTrue(two.contains("青旅"), two)
        let one: String = try q3bStayNote(people: 1)
        XCTAssertTrue(one.contains("一個人住一間（估）"), one)
    }

    func test自己加的那一條_勾跟檢查表是同一個() throws {
        var t: Trip = generate(q3bDraft(people: 1), defaultSettings())
        XCTAssertTrue(addOwnCheck(&t, "買合利他命", .todo, id: "9"))
        let mine: CheckItem = try XCTUnwrap(t.ownChecks?.first)
        XCTAssertTrue(checklistOf(t).contains { (r: CheckItem) -> Bool in r.id == mine.id })
    }
}
