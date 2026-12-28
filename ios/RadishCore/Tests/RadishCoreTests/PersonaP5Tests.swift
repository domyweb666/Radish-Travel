// 客群模擬的卡點 P5：自己打的過敏、每個國家的告知卡、當地須知、照國家和條件換的檢查表（2026-12-29）。
import XCTest

@testable import RadishCore

private func p5Trip(_ cc: String) -> Trip {
    var d: TripDraft = TripDraft(start: "2027-04-13", days: 3, arrive: .am, leave: .eve, people: 2)
    d.setCity(CityInfo(key: "x-\(cc)", name: "某城", country: "某國", lat: 1, lng: 1, cc: cc))
    return blankTrip(d)
}

private func p5Ids(_ t: Trip) -> [String] {
    return checklistOf(t).map { (r: CheckItem) -> String in r.id }
}

final class PersonaP5Tests: XCTestCase {
    func test自己打的過敏認得出來() {
        XCTAssertEqual(allergyWords(in: "3 歲的對花生和蛋嚴重過敏"), ["花生", "蛋"])
        XCTAssertEqual(allergyWords(in: "花生，蛋，都過敏"), ["花生", "蛋"])
        XCTAssertEqual(allergyWords(in: "海鮮過敏"), ["蝦蟹", "貝類", "魚"])
        XCTAssertEqual(allergyWords(in: "對花生過敏，愛吃魚"), ["花生"])
        XCTAssertEqual(allergyWords(in: "愛吃蛋。沒有過敏"), [])
        XCTAssertEqual(allergyWords(in: "花粉過敏，愛吃魚"), [])
    }

    func test旅行牌那句直接勾上_拿掉就不記_刪字也跟著拿掉() {
        var st: Settings = defaultSettings()
        let shown: TravelPicks = travelPicks(from: st, kind: nil)
        var p: TravelPicks = shown
        p.said = "對花生和蛋過敏"
        let line: String = p.said
        let heard: [String] = hearTravelAllergy(&p, was: "", now: line, heard: [])
        XCTAssertEqual(heard, ["花生", "蛋"])
        toggleTravelAllergy(&p, "蛋")
        applyTravelPicks(p, to: &st, shown: shown)
        XCTAssertEqual(st.allergy, ["花生"])
        let left: [String] = hearTravelAllergy(&p, was: line, now: "", heard: ["花生"])
        XCTAssertEqual(left, [])
        XCTAssertEqual(p.allergy, [])
        // 再打開牌，把花生點掉
        applyTravelPicks(p, to: &st, shown: travelPicks(from: st, kind: nil))
        XCTAssertEqual(st.allergy, [])
    }

    func test這趟那句的過敏不進平常的我() {
        var t: Trip = p5Trip("JP")
        t.wish = "弟弟對花生過敏"
        var st: Settings = defaultSettings()
        st.allergy = ["蛋"]
        XCTAssertEqual(tripAllergyWords(t, st), ["蛋", "花生"])
        XCTAssertEqual(st.allergy, ["蛋"])
    }

    func test每個國家都有過敏卡和吃素卡() throws {
        let all: [String] = ALLERGENS.map { (a: Allergen) -> String in a.n }
        for cc in ["KR", "JP", "TH", "VN", "FR", "DE", "IT", "ES", "HK", "CN", "US", "XX"] {
            let card: FoodCard = try XCTUnwrap(foodAllergyCard(all, cc: cc), cc)
            if cc != "HK" {
                XCTAssertFalse(card.text.contains("堅果"), "\(cc) 有過敏原沒翻到")
            }
            XCTAssertEqual(card.en == nil, card.lang == .en || card.lang.chinese, cc)
            XCTAssertNotEqual(vegCard(.yes, cc: cc).text, vegCard(.no, cc: cc).text, cc)
        }
        XCTAssertNil(foodAllergyCard([], cc: "JP"))
        XCTAssertTrue(try XCTUnwrap(foodAllergyCard(["花生"], cc: "KR")).text.contains("땅콩"))
    }

    func test檢查表照國家和條件() {
        let home: [String] = p5Ids(p5Trip("TW"))
        for id in ["c3", "c4", "c5"] { XCTAssertFalse(home.contains(id), id) }
        XCTAssertTrue(p5Ids(p5Trip("TH")).contains("x_tdac"))
        var t: Trip = p5Trip("JP")
        t.drive = true
        t.who = [.kids]
        let ids: [String] = p5Ids(t)
        for id in ["x_vjw", "x_drive", "x_seat", "x_kidmed"] { XCTAssertTrue(ids.contains(id), id) }
        XCTAssertEqual(Set<String>(ids).count, ids.count)
        XCTAssertEqual(checklistOf(p5Trip("XX")), CHECKLIST_ANY, "沒整理的國家照舊")
    }

    func test自己加一條_存得住_拿得掉() throws {
        var t: Trip = p5Trip("FR")
        XCTAssertTrue(addOwnCheck(&t, " 帶眼藥水 ", .pack, id: "1"))
        XCTAssertFalse(addOwnCheck(&t, "帶眼藥水", .pack, id: "2"))
        let back: Trip = try JSONDecoder().decode(Trip.self, from: try JSONEncoder().encode(t))
        XCTAssertEqual(checklistOf(back).last?.text, "帶眼藥水")
        XCTAssertNotNil(dropOwnCheck(&t, "x_own_1"))
        XCTAssertNil(t.ownChecks)
    }

    func test緊急電話同一支併成一列() throws {
        let jp: LocalFacts = try XCTUnwrap(localFacts("jp"))
        XCTAssertEqual(localSos(jp).map { (c: SosCall) -> String in c.number }, ["110", "119"])
        XCTAssertNil(localFacts("XX"))
        XCTAssertTrue(localSources(jp).allSatisfy(factHasSource))
    }
}
