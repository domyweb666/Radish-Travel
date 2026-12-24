// 首爾定錨：改成任何城市都能開之前（commit cce0b56）首爾排出來是哪幾站，之後要一模一樣。
// 這個檔只用 cce0b56 就有的函式，新舊兩版都編得過，也不靠別的測試檔。
//
// 怎麼填：把這個檔原封不動放到 cce0b56 上跑 swift test --filter SeoulAnchorTests，
// 每一行 ANCHOR|名字|值，把值貼進下面 ANCHOR_WANT 同名那一格。只能抄 cce0b56 跑出來的，不准拿改過的版本來填。
// 空的一律算沒過。資料包或排法刻意改了，才回頭重新抄。
//
// 「重排一天」最後那句是畫面上的話，2026-12-24 改成小孩聽得懂的說法時跟著換，站的部分沒動。
//
// 值的寫法：第幾天＋時段＝站代號，照順序。off 是在路上，rest 是留白，none 是空著；有站又標留白的，後面加 ~。
import XCTest

@testable import RadishCore

private let ANCHOR_WANT: [String: String] = [
    "一般-開一趟": "1am=off 1pm=p9 1eve=p42~ 2am=p0 2pm=p6 2eve=p12~ 3am=p27 3pm=p26b,p24 3eve=p30a~ 4am=p46,p36 4pm=p10,p11 4eve=p16a~ 5am=p54 5pm=off 5eve=off",
    "一般-整趟重排": "1am=off 1pm=p9 1eve=p42~ 2am=p0 2pm=p6 2eve=p3~ 3am=p27 3pm=p31,p32 3eve=p30a~ 4am=p46,p10 4pm=p11,p15a 4eve=p16a~ 5am=p12 5pm=off 5eve=off",
    "一般-換一版": "1am=off 1pm=p9 1eve=p42~ 2am=p45 2pm=p4b,p10 2eve=p54~ 3am=p27 3pm=p35a,p31 3eve=p30b~ 4am=p3,p2 4pm=p8,p7 4eve=p16b~ 5am=p12 5pm=off 5eve=off",
    "一般-重排一天": "1am=off 1pm=p9 1eve=p42~ 2am=p0 2pm=p6 2eve=p12~ 3am=p56,p28 3pm=p31,p32 3eve=p4c~ 4am=p46,p36 4pm=p10,p11 4eve=p16a~ 5am=p54 5pm=off 5eve=off 第 3 天重新排好了",
    "短天數-開一趟": "1am=off 1pm=off 1eve=p30c 2am=p36 2pm=p37~ 2eve=p19 3am=p29 3pm=p32 3eve=off",
    "短天數-整趟重排": "1am=off 1pm=off 1eve=p30c 2am=p36 2pm=p37~ 2eve=p19 3am=p29 3pm=p32 3eve=off",
    "短天數-換一版": "1am=off 1pm=off 1eve=p30c 2am=p36 2pm=p37~ 2eve=p19 3am=p29 3pm=p32 3eve=off",
    "短天數-重排一天": "1am=off 1pm=off 1eve=p30c 2am=p25 2pm=p24~ 2eve=p42 3am=p29 3pm=p32 3eve=off 第 2 天重新排好了",
    "長天數-開一趟": "1am=off 1pm=off 1eve=off 2am=p0,p4a 2pm=p8,p7 2eve=p16b,p39~ 3am=p44,p46 3pm=p10,p15a 3eve=p47b,p43~ 4am=p50 4pm=rest 4eve=p42,p21~ 5am=p13c,p41 5pm=p23,p24 5eve=p33b,p28~ 6am=p17,p20b 6pm=p38,p37 6eve=p22b,p31~ 7am=p35a,p32 7pm=p30b,p29 7eve=p26c~ 8am=p51 8pm=rest 8eve=p34b~ 9am=p1,p5b 9pm=p40 9eve=p4b,p14b~ 10am=p18 10pm=p36 10eve=off",
    "長天數-整趟重排": "1am=off 1pm=off 1eve=off 2am=p0,p44 2pm=p10,p15a 2eve=p16a,p39~ 3am=p1,p4a 3pm=p8,p7 3eve=p33a,p14a~ 4am=p50 4pm=rest 4eve=p42,p21~ 5am=p27,p28 5pm=p31,p32 5eve=p47b,p37~ 6am=p13c,p41 6pm=p23,p24 6eve=p22a,p43~ 7am=p17,p18 7pm=p38,p36 7eve=p34a,p48~ 8am=p51 8pm=rest 8eve=p26a,p20a~ 9am=p45 9pm=p40 9eve=p30a~ 10am=rest 10pm=rest 10eve=off",
    "長天數-換一版": "1am=off 1pm=off 1eve=off 2am=p0,p45 2pm=p15b,p10 2eve=p16a,p39~ 3am=p8,p7 3pm=p1,p5a 3eve=p33a,p14b~ 4am=p51 4pm=rest 4eve=p42,p21~ 5am=p17,p18 5pm=p38,p37 5eve=p47b,p31~ 6am=p13c,p41 6pm=p26b,p35c 6eve=p22a,p28~ 7am=p30a,p29 7pm=p32,p36 7eve=p34b~ 8am=p50 8pm=rest 8eve=p4a,p20b~ 9am=p44 9pm=p40 9eve=p4c,p43~ 10am=rest 10pm=rest 10eve=off",
    "長天數-重排一天": "1am=off 1pm=off 1eve=off 2am=p0,p4a 2pm=p8,p7 2eve=p16b,p39~ 3am=p44,p46 3pm=p10,p15a 3eve=p47b,p43~ 4am=p50 4pm=rest 4eve=p42,p21~ 5am=p13c,p41 5pm=p23,p24 5eve=p33b,p28~ 6am=p45,p37 6pm=p38,p31 6eve=p22a,p17~ 7am=p35a,p32 7pm=p30b,p29 7eve=p26c~ 8am=p51 8pm=rest 8eve=p34b~ 9am=p1,p5b 9pm=p40 9eve=p4b,p14b~ 10am=p18 10pm=p36 10eve=off 第 6 天重新排好了，1 站沒動",
]

/// 固定亂數：同一個種子每次都一樣
private func anchorSeeded(_ seed: UInt64) -> () -> Double {
    var x: UInt64 = seed
    return { () -> Double in
        x = x &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(x >> 11) / 9_007_199_254_740_992.0
    }
}

private func anchorText(_ t: Trip) -> String {
    let parts: [String] = t.slots.map { (s: Slot) -> String in
        let ids: [String] = s.items.map { (it: Stop) -> String in it.id }
        var what: String = ids.joined(separator: ",")
        if ids.isEmpty {
            what = s.off == true ? "off" : (s.rest ? "rest" : "none")
        } else if s.rest {
            what += "~"
        }
        return "\(s.day)\(s.part.rawValue)=\(what)"
    }
    return parts.joined(separator: " ")
}

final class SeoulAnchorTests: XCTestCase {
    private func check(_ key: String, _ got: String) {
        print("ANCHOR|\(key)|\(got)")
        let want: String = ANCHOR_WANT[key] ?? ""
        if want.isEmpty {
            XCTFail("「\(key)」還沒填定錨值，這次跑出來是：\(got)")
            return
        }
        XCTAssertEqual(got, want, "首爾排出來跟 cce0b56 不一樣：\(key)")
    }

    /// 開一趟、整趟重排、換一版、重排第 day 天。後三個都從開好的那一趟出發，鎖住第一站
    private func run(_ name: String, _ draft: TripDraft, _ st: Settings, seed: UInt64, day: Int) throws {
        var old: Trip = generate(draft, st, true, anchorSeeded(seed))
        check("\(name)-開一趟", anchorText(old))

        let first: Found = try XCTUnwrap(allItems(old).first, "一站都沒排")
        old.slots[first.si].items[first.ii].lock = true
        let next: Trip = replanTrip(old, draftOf(old), st)
        check("\(name)-整趟重排", anchorText(next))

        // replanTrip 的洗牌不能給種子，這裡照它裡面的三步走，亂數換成固定的
        let held: Set<String> = tripHeld(old, [:])
        var other: Trip = generate(
            draftOf(old), st, true, anchorSeeded(seed + 100), avoid: heldPlaces(old, held))
        putHeld(old, &other, held)
        check("\(name)-換一版", anchorText(other))

        var d: AppState = AppState()
        d.settings = st
        d.trip = old
        let said: String = try XCTUnwrap(replanDay(&d, day, nil, rnd: anchorSeeded(seed + 200)))
        let one: Trip = try XCTUnwrap(d.trip)
        check("\(name)-重排一天", anchorText(one) + " " + said)
    }

    func test一般() throws {
        let draft: TripDraft = TripDraft(
            city: "seoul", base: .C, start: "2027-04-13", days: 5, arrive: .am, leave: .pm, people: 2)
        try run("一般", draft, defaultSettings(), seed: 11, day: 3)
    }

    func test短天數() throws {
        // 沒寫城市的舊檔也是首爾
        let draft: TripDraft = TripDraft(
            base: .G, start: "2027-01-15", days: 3, arrive: .pm, leave: .eve, people: 1)
        var st: Settings = defaultSettings()
        st.play = [.cafe: 2, .shop: 1]
        st.purposes = [.rest]
        st.walk = .less
        st.pace = .slow
        try run("短天數", draft, st, seed: 23, day: 2)
    }

    func test長天數不同偏好() throws {
        let draft: TripDraft = TripDraft(
            tweaks: [.treat], city: "seoul", base: .D, start: "2027-07-20", days: 10, arrive: .eve, leave: .eve,
            people: 4)
        var st: Settings = defaultSettings()
        st.play = [.art: 2, .sight: 2, .night: 1]
        st.purposes = [.see]
        st.food = [.street: 0, .local: 1, .famous: 3, .fine: 2]
        st.body = [.stairs, .heat]
        st.pace = .fast
        try run("長天數", draft, st, seed: 37, day: 6)
    }
}
