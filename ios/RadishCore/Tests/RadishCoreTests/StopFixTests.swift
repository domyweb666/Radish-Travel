// StopFix.swift：下一站出狀況時算好的修法、「這站不去」共用的那一步；MapDots.swift：地圖號碼圓點合併。
// 開不開全部是這裡手刻的，跟 seoul-checked.json 無關。SwiftUI 版才有，mobile/tests/ 沒有對應的。
import XCTest

@testable import RadishCore

private func fixStop(_ id: String, _ name: String, size: StopSize = .S, c: Cat = .eat) -> Stop {
    return Stop(
        id: id, n: name, kr: "", a: .C, s: size, c: c, lat: nil, lng: nil,
        status: .kept, swaps: 0, why: "測試"
    )
}

/// 空的三天，2027-04-13 到 4/15。沒有在路上的時段
private func fixTrip() -> Trip {
    var slots: [Slot] = []
    for day in 1...3 {
        for part in PARTS {
            slots.append(Slot(day: day, part: part, items: []))
        }
    }
    return Trip(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2, slots: slots)
}

private func fixPut(_ t: inout Trip, _ day: Int, _ part: Part, _ it: Stop) {
    guard let si = slotAt(t, day, part) else {
        XCTFail("第 \(day) 天沒有這個時段")
        return
    }
    t.slots[si].items.append(it)
}

private func neverShut(_ id: String, _ iso: String) -> String? {
    return nil
}

/// 古都食（g）每天只有晚上開
private func evenOnly(_ id: String, _ iso: String, _ part: Part) -> String? {
    return id == "g" && part != .eve ? "還沒開，16:00 才開" : nil
}

/// 古都食（g）上午不開，下午晚上開
private func amShut(_ id: String, _ iso: String, _ part: Part) -> String? {
    return id == "g" && part == .am ? "還沒開，12:00 才開" : nil
}

private func noPartShut(_ id: String, _ iso: String, _ part: Part) -> String? {
    return nil
}

final class StopFixTests: XCTestCase {
    /* ---------- 修法 ---------- */

    func test沒出狀況就沒有修法() {
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "古都食"))
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        XCTAssertNil(stopFix(t, "g", now, closed: neverShut, parts: noPartShut))
    }

    func test上午不開_今天晚上空著_移到今天晚上() {
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "古都食"))
        fixPut(&t, 2, .pm, fixStop("p", "下午那站"))
        fixPut(&t, 2, .pm, fixStop("q", "下午第二站"))
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        let fix: StopFix? = stopFix(t, "g", now, closed: neverShut, parts: evenOnly)
        XCTAssertEqual(fix?.day, 2)
        XCTAssertEqual(fix?.part, Part.eve)
        XCTAssertEqual(fix?.empty, true)
        XCTAssertEqual(fix?.title, "移到今天晚上")
        XCTAssertEqual(fix?.why, "晚上有開，今天晚上還空著")
    }

    func test先找得到的先用_下午只有一站也放得下() {
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "古都食"))
        fixPut(&t, 2, .pm, fixStop("p", "下午那站"))
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        let fix: StopFix? = stopFix(t, "g", now, closed: neverShut, parts: amShut)
        XCTAssertEqual(fix?.part, Part.pm)
        XCTAssertEqual(fix?.empty, false)
        XCTAssertEqual(fix?.title, "移到今天下午")
        XCTAssertEqual(fix?.why, "下午有開，今天下午還放得下")
    }

    func test主要景點不跟另一個主要景點擠同一個時段() {
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "景福宮", size: .L, c: .sight))
        fixPut(&t, 3, .am, fixStop("w", "樂天世界", size: .L, c: .fun))
        let shut: ClosedCheck = { (id: String, iso: String) -> String? in
            return id == "g" && iso == "2027-04-14" ? "每週三公休" : nil
        }
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        let fix: StopFix? = stopFix(t, "g", now, closed: shut, parts: noPartShut)
        XCTAssertEqual(fix?.day, 3)
        XCTAssertEqual(fix?.part, Part.pm)
        XCTAssertEqual(fix?.empty, true)
        XCTAssertEqual(fix?.why, "明天有開，下午還空著，但那天是最後一天，時間比較趕")
    }

    /// 最後一天要走。排在它後面的只有最後一天放得下才用；小站不受影響
    func test主要景點先找別天_最後一天放最後() {
        var t: Trip = Trip(start: "2027-04-13", days: 4, arrive: .am, leave: .eve, people: 2, slots: [])
        // 時段故意倒著放，確認順序是照規則排的，不是照存檔的順序
        for day in (1...4).reversed() {
            for part in PARTS {
                t.slots.append(Slot(day: day, part: part, items: []))
            }
        }
        fixPut(&t, 2, .am, fixStop("g", "景福宮", size: .L, c: .sight))
        fixPut(&t, 3, .am, fixStop("w", "樂天世界", size: .L, c: .fun))
        fixPut(&t, 3, .pm, fixStop("a", "下午一"))
        fixPut(&t, 3, .pm, fixStop("b", "下午二"))
        let shut: ClosedCheck = { (id: String, iso: String) -> String? in
            return id == "g" && iso == "2027-04-14" ? "每週三公休" : nil
        }
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        let mid: StopFix? = stopFix(t, "g", now, closed: shut, parts: noPartShut)
        XCTAssertEqual(mid?.day, 3)
        XCTAssertEqual(mid?.part, Part.eve)
        XCTAssertEqual(mid?.why, "明天有開，晚上還空著")
        fixPut(&t, 3, .eve, fixStop("c", "晚上一"))
        fixPut(&t, 3, .eve, fixStop("d", "晚上二"))
        let last: StopFix? = stopFix(t, "g", now, closed: shut, parts: noPartShut)
        XCTAssertEqual(last?.day, 4)
        XCTAssertEqual(last?.part, Part.am)
        XCTAssertEqual(last?.why, "第 4 天有開，上午還空著，但那天是最後一天，時間比較趕")
    }

    func test過了的時段不放_今天晚上滿了就排明天() {
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "古都食"))
        fixPut(&t, 2, .eve, fixStop("e1", "晚上一"))
        fixPut(&t, 2, .eve, fixStop("e2", "晚上二"))
        fixPut(&t, 3, .am, fixStop("m", "明天上午"))
        fixPut(&t, 3, .pm, fixStop("n1", "明天下午一"))
        fixPut(&t, 3, .pm, fixStop("n2", "明天下午二"))
        // 現在第 2 天晚上：上午、下午都過了
        let now: TripNow = TripNow(day: 2, part: .eve, clock: "19:00")
        let fix: StopFix? = stopFix(t, "g", now, closed: neverShut, parts: evenOnly)
        XCTAssertEqual(fix?.day, 3)
        XCTAssertEqual(fix?.part, Part.eve)
        XCTAssertEqual(fix?.title, "移到明天晚上")
        XCTAssertEqual(fix?.why, "明天晚上有開，還空著")
    }

    func test那天整天不開_同一天的時段都不算_換到開的那天() {
        var t: Trip = fixTrip()
        fixPut(&t, 2, .pm, fixStop("g", "古都食"))
        let shut: ClosedCheck = { (id: String, iso: String) -> String? in
            return id == "g" && iso == "2027-04-14" ? "每週三公休" : nil
        }
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        let fix: StopFix? = stopFix(t, "g", now, closed: shut, parts: noPartShut)
        XCTAssertEqual(fix?.day, 3)
        XCTAssertEqual(fix?.part, Part.am)
        XCTAssertEqual(fix?.why, "明天有開，上午還空著")
    }

    func test天天不開_去過了_找不到_都沒有修法() {
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "古都食"))
        let always: ClosedCheck = { (id: String, iso: String) -> String? in
            return id == "g" ? "歇業" : nil
        }
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        XCTAssertNil(stopFix(t, "g", now, closed: always, parts: noPartShut))
        // 只有上午開、上午又都過了或滿了
        let morning: PartCheck = { (id: String, iso: String, part: Part) -> String? in
            return id == "g" && part != .am ? "這個時段不開" : nil
        }
        var u: Trip = fixTrip()
        fixPut(&u, 2, .pm, fixStop("g", "古都食"))
        fixPut(&u, 3, .am, fixStop("a1", "一"))
        fixPut(&u, 3, .am, fixStop("a2", "二"))
        XCTAssertNil(stopFix(u, "g", TripNow(day: 2, part: .pm, clock: "13:00"), closed: neverShut, parts: morning))
        // 去過的不算
        var v: Trip = fixTrip()
        var pulled: Stop = fixStop("g", "古都食")
        pulled.status = .pulled
        fixPut(&v, 2, .am, pulled)
        XCTAssertNil(stopFix(v, "g", now, closed: neverShut, parts: evenOnly))
    }

    func test主要景點會超過兩個的那天不放() {
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "大景點", size: .L, c: .sight))
        fixPut(&t, 2, .eve, fixStop("x", "晚上那站"))
        fixPut(&t, 3, .am, fixStop("b1", "大一", size: .L, c: .sight))
        fixPut(&t, 3, .pm, fixStop("b2", "大二", size: .L, c: .sight))
        let shut: ClosedCheck = { (id: String, iso: String) -> String? in
            return id == "g" && iso == "2027-04-14" ? "每週三休館" : nil
        }
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        // 第 3 天已經兩個主要景點，晚上空著也不放；三天都看完了，沒有修法
        XCTAssertNil(stopFix(t, "g", now, closed: shut, parts: noPartShut))
    }

    /// 2026-12-15：自己加的站不算主要景點（isBig），舊存檔裡存成大站的也一樣，跟 bigCount 同一個算法
    func test自己加的站不算主要景點_兩邊算法一樣() {
        let shut: ClosedCheck = { (id: String, iso: String) -> String? in
            return id == "g" && iso == "2027-04-14" ? "每週三休館" : nil
        }
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        // 要移的那一站是自己加的（舊存檔存成大站）：第 3 天已經兩個主要景點也放得進去
        var t: Trip = fixTrip()
        var own: Stop = fixStop("g", "自己加的店", size: .L, c: .sight)
        own.mine = true
        fixPut(&t, 2, .am, own)
        fixPut(&t, 3, .am, fixStop("b1", "大一", size: .L, c: .sight))
        fixPut(&t, 3, .pm, fixStop("b2", "大二", size: .L, c: .sight))
        let fix: StopFix? = stopFix(t, "g", now, closed: shut, parts: noPartShut)
        XCTAssertEqual(fix?.day, 3)
        XCTAssertEqual(fix?.part, .am)
        XCTAssertEqual(fix?.empty, false)
        // 第 3 天那兩個大站有一個是自己加的：只算一個主要景點，大景點移得過去
        var u: Trip = fixTrip()
        fixPut(&u, 2, .am, fixStop("g", "大景點", size: .L, c: .sight))
        var mine: Stop = fixStop("b1", "自己加的大站", size: .L, c: .sight)
        mine.mine = true
        fixPut(&u, 3, .am, mine)
        fixPut(&u, 3, .pm, fixStop("b2", "大二", size: .L, c: .sight))
        XCTAssertEqual(bigCount(u, 3), 1)
        XCTAssertEqual(stopFix(u, "g", now, closed: shut, parts: noPartShut)?.day, 3)
    }

    func test修法按下去就是移站_而且算的跟移的對得上() {
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "古都食"))
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        guard let fix = stopFix(t, "g", now, closed: neverShut, parts: evenOnly) else {
            XCTFail("算不出修法")
            return
        }
        XCTAssertNil(moveItem(&t, "g", fix.day, fix.part, now))
        let x: Found? = findItem(t, "g")
        XCTAssertEqual(x?.s.day, 2)
        XCTAssertEqual(x?.s.part, Part.eve)
        // 移過去之後就沒狀況了
        XCTAssertNil(stopFix(t, "g", now, closed: neverShut, parts: evenOnly))
    }

    func test今天明天第幾天() {
        let now: TripNow = TripNow(day: 2, part: .am, clock: "09:30")
        XCTAssertEqual(fixDayWord(2, now), "今天")
        XCTAssertEqual(fixDayWord(3, now), "明天")
        XCTAssertEqual(fixDayWord(4, now), "第 4 天")
        XCTAssertEqual(fixDayWord(2, nil), "第 2 天")
    }

    /* ---------- 這站不去 ---------- */

    func test這站不去_只這次_放到下次再來() {
        var d: AppState = AppState()
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "古都食"))
        d.trip = t
        let msg: String? = dropStop(&d, "g", nil)
        XCTAssertEqual(msg, "「古都食」放到下次再來了。")
        XCTAssertNil(d.trip.flatMap { (x: Trip) -> Found? in findItem(x, "g") })
        XCTAssertEqual(d.seeds.first?.stop?.id, "g")
        XCTAssertEqual(d.seeds.first?.from?.day, 2)
        XCTAssertTrue(d.settings.learned.isEmpty)
    }

    func test這站不去_以後不排_記下來() {
        var d: AppState = AppState()
        var t: Trip = fixTrip()
        fixPut(&t, 2, .am, fixStop("g", "古都食"))
        d.trip = t
        let msg: String? = dropStop(&d, "g", LearnChoice(kind: .place, key: "g", n: "古都食"))
        XCTAssertEqual(msg, "「古都食」拿掉了。以後不排「古都食」，在「平常的我」可以拿掉這一條。")
        XCTAssertNil(d.trip.flatMap { (x: Trip) -> Found? in findItem(x, "g") })
        XCTAssertTrue(d.seeds.isEmpty)
        XCTAssertEqual(d.settings.learned.first?.key, "g")
        XCTAssertNil(dropStop(&d, "g", nil), "已經不在這趟了")
    }

    /* ---------- 地圖圓點 ---------- */

    func test號碼字_連號用連接號_不連號用頓號() {
        XCTAssertEqual(numsLabel([3]), "3")
        XCTAssertEqual(numsLabel([2, 1]), "1–2")
        XCTAssertEqual(numsLabel([1, 2, 3]), "1–3")
        XCTAssertEqual(numsLabel([1, 3]), "1、3")
        XCTAssertEqual(numsLabel([]), "")
    }

    func test太近的站併成一顆_遠的自己一顆() {
        let pts: [MapDotIn] = [
            MapDotIn(key: "a", num: 1, lat: 37.5600, lng: 126.9800),
            MapDotIn(key: "b", num: 2, lat: 37.5605, lng: 126.9803),
            MapDotIn(key: "c", num: 3, lat: 37.5800, lng: 127.0100),
        ]
        let groups: [MapDotGroup] = mapDotGroups(pts, latGap: 0.002, lngGap: 0.002)
        XCTAssertEqual(groups.count, 2)
        XCTAssertEqual(groups[0].label, "1–2")
        XCTAssertEqual(groups[0].keys, ["a", "b"])
        XCTAssertEqual(groups[0].lat, 37.56025, accuracy: 0.000001)
        XCTAssertEqual(groups[1].label, "3")
        // 距離設成 0 就一站一顆
        XCTAssertEqual(mapDotGroups(pts, latGap: 0, lngGap: 0).count, 3)
    }
}
