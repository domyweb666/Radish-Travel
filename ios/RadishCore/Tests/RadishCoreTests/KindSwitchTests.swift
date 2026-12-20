// 換到別趟、復原換回別趟時，平常的我跟著換成那一趟的那一種（個人遊、親子遊、情侶、朋友多人）。
// 2026-12-15 加的：以前切到別趟後 d.kind 還停在上一趟那一種，畫面上看的、重排、送給 AI 的習慣都是別種的。
// SwiftUI 版才有，mobile/tests 沒有對應的。
import XCTest

@testable import RadishCore

final class KindSwitchTests: XCTestCase {
    private func plan(_ name: String, _ start: String, _ kind: TripKind?, _ st: Settings) -> Trip {
        var d: TripDraft = TripDraft(
            city: "seoul", name: name, start: start, days: 3, arrive: .am, leave: .eve, people: 2)
        d.kind = kind
        return generate(d, st)
    }

    /// 開著親子遊的 B（排滿），架上是個人遊的 A（輕鬆）。跟開一趟選了親子遊走的一樣：先放一邊、換一套、再排
    private func state() -> AppState {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        d.settings.pace = .slow
        d.trip = plan("A", "2026-12-01", .solo, d.settings)
        syncAIUsed(&d)
        shelveCurrent(&d)
        switchKind(&d, .family)
        d.settings.pace = .fast
        d.trip = plan("B", "2027-03-10", .family, d.settings)
        d.settingsDirty = false
        syncAIUsed(&d)
        return d
    }

    private func shelfId(_ d: AppState, _ name: String) throws -> String {
        let found: Shelved? = d.shelf.first { (x: Shelved) -> Bool in x.trip.name == name }
        return try XCTUnwrap(found).id
    }

    func test切到別趟_平常的我換成那一趟的那一種_送給AI的也是() throws {
        var d: AppState = state()
        XCTAssertEqual(d.kind, .family)
        let id1: String = try shelfId(d, "A")
        openShelved(&d, id1)
        XCTAssertEqual(d.trip?.name, "A")
        XCTAssertEqual(d.kind, .solo)
        XCTAssertEqual(d.settings.pace, .slow, "個人遊那一套")
        XCTAssertEqual(settingsOf(d, .family)?.pace, .fast, "親子遊那一套留著")
        XCTAssertFalse(d.settingsDirty, "剛切過來的這趟本來就是這一種，不算設定改過")
        // 送給 AI 的習慣（settingsSummary）和這趟是哪一種（kindLine）對得起來
        XCTAssertTrue(settingsSummary(d.settings).contains("節奏輕鬆"), settingsSummary(d.settings))
        XCTAssertEqual(kindLine(try XCTUnwrap(d.trip)), "這趟是個人遊。")

        let id2: String = try shelfId(d, "B")
        openShelved(&d, id2)
        XCTAssertEqual(d.kind, .family)
        XCTAssertEqual(d.settings.pace, .fast)
        XCTAssertTrue(settingsSummary(d.settings).contains("節奏排滿"), settingsSummary(d.settings))
        XCTAssertEqual(kindLine(try XCTUnwrap(d.trip)), "這趟是親子遊。")
        XCTAssertFalse(d.settingsDirty)
    }

    func test切到舊檔沒記哪一種的那趟_平常的我不動() throws {
        var d: AppState = state()
        let old: Trip = plan("舊", "2027-05-01", nil, d.settings)
        XCTAssertNil(old.kind)
        d.shelf.append(Shelved(id: newId("t"), trip: old, chat: []))
        syncAIUsed(&d)
        let id3: String = try shelfId(d, "舊")
        openShelved(&d, id3)
        XCTAssertEqual(d.trip?.name, "舊")
        XCTAssertEqual(d.kind, .family)
        XCTAssertEqual(d.settings.pace, .fast)
    }

    func test學到的不排_切趟跟著走() throws {
        var d: AppState = state()
        d.settings.learned = [Learned(id: "x", kind: .place, key: "p1", n: "某一站", source: "第 1 天")]
        let id4: String = try shelfId(d, "A")
        openShelved(&d, id4)
        XCTAssertEqual(d.kind, .solo)
        XCTAssertEqual(d.settings.learned.count, 1, "學到的是人學到的，不分哪一種旅行")
    }

    func test開新的一趟選了別種_復原_這趟和那一套一起回來() throws {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        d.settings.pace = .slow
        d.trip = plan("A", "2026-12-01", .solo, d.settings)
        syncAIUsed(&d)
        let before: AppState = d
        let snap: UndoSnap = undoSnap(d, swap: true)
        XCTAssertEqual(snap.kind, .solo)
        // 開一趟選了情侶：A 先放一邊，換成情侶那一套再排
        shelveCurrent(&d)
        switchKind(&d, .couple)
        d.settings.pace = .fast
        d.trip = plan("C", "2027-03-10", .couple, d.settings)
        syncAIUsed(&d)
        applyUndo(&d, snap)
        XCTAssertEqual(d.trip, before.trip)
        XCTAssertEqual(d.kind, .solo)
        XCTAssertEqual(d.settings.pace, .slow)
        XCTAssertEqual(settingsOf(d, .couple)?.pace, .fast, "情侶那一套沒有不見")
        XCTAssertFalse(d.settingsDirty)
        XCTAssertEqual(d.shelf.first?.trip.name, "C", "剛排的那趟放在其他排好的")
    }

    func test復原換回別趟_回到那一步之前看的那一種_還沒套的提醒也在() throws {
        var d: AppState = state()
        let id5: String = try shelfId(d, "A")
        openShelved(&d, id5)
        // 在「我」自己換成情侶那一套：A 是個人遊，標成設定改過
        switchKind(&d, .couple)
        XCTAssertTrue(d.settingsDirty)
        let snap: UndoSnap = undoSnap(d, swap: true)
        let id6: String = try shelfId(d, "B")
        openShelved(&d, id6)
        XCTAssertEqual(d.kind, .family)
        applyUndo(&d, snap)
        XCTAssertEqual(d.trip?.name, "A")
        XCTAssertEqual(d.kind, .couple, "退回去的是那一步之前的樣子")
        XCTAssertTrue(d.settingsDirty)
    }

    func test只改這趟的那一步復原_不動平常的我是哪一種() throws {
        var d: AppState = state()
        let snap: UndoSnap = undoSnap(d, swap: false)
        d.trip?.stayName = "民宿"
        switchKind(&d, .friends)
        applyUndo(&d, snap)
        XCTAssertNil(d.trip?.stayName)
        XCTAssertEqual(d.kind, .friends, "後來才換的那一種，不跟著退")
    }

    // MARK: 開一趟時沒選跟誰去（kindUnsaid）

    /// 沒選跟誰去的一趟，照個人遊那一套排。跟 StartTrip.go 做的一樣
    private func unsaid() -> AppState {
        var d: AppState = AppState()
        d.settings = defaultSettings()
        d.settings.pace = .slow
        var t: Trip = plan("沒選", "2026-12-01", .solo, d.settings)
        t.kindUnsaid = true
        d.trip = t
        syncAIUsed(&d)
        return d
    }

    func test沒選跟誰去_畫面和AI都不講_選了才講() throws {
        let d: AppState = unsaid()
        var t: Trip = try XCTUnwrap(d.trip)
        XCTAssertNil(saidKind(t))
        XCTAssertEqual(kindLine(t), "")
        XCTAssertNil(tripKindNote(.solo, t))
        XCTAssertEqual(tripKindNote(.couple, t), "這趟排好的站沒有跟著換。")
        XCTAssertEqual(kindSwitchedText(.couple, t), "換成情侶那一套。這趟排好的站沒動。")
        XCTAssertFalse(aiPrompt("第 2 天輕鬆一點", t, d.settings, []).contains("個人遊"))
        t.kindUnsaid = nil
        XCTAssertEqual(kindLine(t), "這趟是個人遊。")
        XCTAssertEqual(tripKindNote(.solo, t), "這趟是個人遊。")
        XCTAssertEqual(tripKindNote(.couple, t), "這趟是個人遊，排好的站沒有跟著換。")
        XCTAssertEqual(kindSwitchedText(.couple, t), "換成情侶那一套。這趟還是個人遊，排好的站沒動。")
        XCTAssertEqual(kindSwitchedText(.solo, t), "換成個人遊那一套。")
        XCTAssertEqual(kindSwitchedText(.solo, nil), "換成個人遊那一套。")
    }

    func test沒選跟誰去_存了再讀還記得_舊檔照舊() throws {
        let d: AppState = unsaid()
        let data: Data = try JSONEncoder().encode(d)
        let back: AppState = try XCTUnwrap(AppState.hydrate(data))
        XCTAssertEqual(back.trip?.kindUnsaid, true)
        // 舊檔沒有這一欄：讀得進來，跟以前一樣講
        let json: Any = try JSONSerialization.jsonObject(with: data)
        var raw: [String: Any] = try XCTUnwrap(json as? [String: Any])
        var trip: [String: Any] = try XCTUnwrap(raw["trip"] as? [String: Any])
        XCTAssertNotNil(trip.removeValue(forKey: "kindUnsaid"))
        raw["trip"] = trip
        let oldData: Data = try JSONSerialization.data(withJSONObject: raw)
        let old: AppState = try XCTUnwrap(AppState.hydrate(oldData))
        let oldTrip: Trip = try XCTUnwrap(old.trip)
        XCTAssertNil(oldTrip.kindUnsaid)
        XCTAssertEqual(kindLine(oldTrip), "這趟是個人遊。")
    }

    func test沒選跟誰去_重排還記得_換成別種再重排就會講_復原回得去() throws {
        var d: AppState = unsaid()
        _ = replanCurrent(&d)
        XCTAssertEqual(d.trip?.kindUnsaid, true, "照新的設定重排，還是沒選過")
        _ = reshuffleCurrent(&d)
        XCTAssertEqual(d.trip?.kindUnsaid, true, "換一版，還是沒選過")
        // 在「我」選了情侶，再照那一套重排：這趟就是情侶
        let snap: UndoSnap = undoSnap(d, swap: false)
        switchKind(&d, .couple)
        XCTAssertEqual(d.trip?.kindUnsaid, true, "只換平常的我，這趟沒動")
        _ = replanCurrent(&d)
        XCTAssertNil(d.trip?.kindUnsaid)
        XCTAssertEqual(kindLine(try XCTUnwrap(d.trip)), "這趟是情侶。")
        applyUndo(&d, snap)
        XCTAssertEqual(d.trip?.kindUnsaid, true)
        XCTAssertEqual(kindLine(try XCTUnwrap(d.trip)), "")
    }

    func test沒選跟誰去_切去別趟再回來_照舊換回那一套() throws {
        var d: AppState = unsaid()
        shelveCurrent(&d)
        switchKind(&d, .family)
        d.settings.pace = .fast
        d.trip = plan("B", "2027-03-10", .family, d.settings)
        syncAIUsed(&d)
        let back: String = try shelfId(d, "沒選")
        openShelved(&d, back)
        XCTAssertEqual(d.kind, .solo)
        XCTAssertEqual(d.settings.pace, .slow)
        XCTAssertEqual(d.trip?.kindUnsaid, true)
    }

    func test每一種旅行都有先幫忙選的人數_而且是表單上有的那幾顆() {
        for k in TripKind.allCases {
            let n: Int? = TRIP_KIND_PEOPLE[k]
            XCTAssertNotNil(n, "\(k.rawValue) 沒有先幫忙選的人數")
            XCTAssertTrue([1, 2, 4].contains(n ?? 0), "表單只有一個人、兩個人、三四個人")
        }
        XCTAssertEqual(TRIP_KIND_PEOPLE[.family], 4)
        XCTAssertEqual(TRIP_KIND_PEOPLE[.friends], 4)
    }
}
