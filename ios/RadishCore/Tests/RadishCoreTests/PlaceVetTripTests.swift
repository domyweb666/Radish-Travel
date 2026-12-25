// 整趟查地圖：日文店名像不像同一家、查詢順序、查完改一站、最上面那一行字。真的去查 Apple 地圖的那段在 app 裡，這裡不連網。
import XCTest

@testable import RadishCore

final class PlaceVetTripTests: XCTestCase {
    private func ask(_ n: String, _ kr: String = "", _ lat: Double? = nil, _ lng: Double? = nil) -> VetAsk {
        return VetAsk(n: n, kr: kr, lat: lat, lng: lng)
    }

    private func aiStop(_ id: String, _ n: String, _ kr: String = "", seen: Bool? = nil) -> Stop {
        return Stop(
            id: id, n: n, kr: kr, a: nil, s: .S, c: .eat, lat: 33.59, lng: 130.40, status: .kept, swaps: 0,
            why: "AI 提的，還沒核對過", ai: true, seen: seen)
    }

    /* ---------- 日文店名：同一家 ---------- */

    func test假名店名_一樣的算同一家() {
        XCTAssertEqual(vetMatch(ask("卡羅烏龍麵", "かろのうろん"), "かろのうろん"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("卡羅烏龍麵", "かろのうろん"), "カロノウロン"), VetMatch.same, "片假名平假名互通")
        XCTAssertEqual(vetMatch(ask("運河城", "キャナルシティ博多"), "キャナル・シティ博多"), VetMatch.same, "中點不算字")
        XCTAssertEqual(vetMatch(ask("運河城", "キャナルシティ博多"), "ｷｬﾅﾙｼﾃｨ博多"), VetMatch.same, "半形片假名")
        XCTAssertEqual(vetMatch(ask("拉麵", "らーめん二男坊"), "ラーメン二男坊"), VetMatch.same, "長音和片假名")
        XCTAssertEqual(vetMatch(ask("拉麵", "らーめん二男坊"), "らあめん二男坊"), VetMatch.unsure, "寫法不同，不硬猜")
    }

    func test分店後綴_有寫沒寫都算同一家() {
        let saka: VetAsk = ask("佐嘉枝烏龍麵 本店", "さか枝うどん 本店")
        XCTAssertEqual(vetMatch(saka, "さか枝うどん 本店"), VetMatch.same)
        XCTAssertEqual(vetMatch(saka, "さか枝うどん本店"), VetMatch.same, "沒空格")
        XCTAssertEqual(vetMatch(saka, "さか枝うどん"), VetMatch.same, "地圖沒寫分店")
        XCTAssertEqual(vetMatch(saka, "さか枝"), VetMatch.same, "種類可有可無")
        XCTAssertEqual(vetMatch(ask("佐嘉枝", "さか枝"), "さか枝うどん 本店"), VetMatch.same, "AI 沒寫分店")

        let maki: VetAsk = ask("牧烏龍麵 博多巴士總站店", "牧のうどん 博多バスターミナル店")
        XCTAssertEqual(vetMatch(maki, "牧のうどん 博多バスターミナル店"), VetMatch.same)
        XCTAssertEqual(vetMatch(maki, "牧のうどん　博多ﾊﾞｽﾀｰﾐﾅﾙ店"), VetMatch.same, "全形空格、半形片假名")
        XCTAssertEqual(vetMatch(maki, "牧のうどん博多バスターミナル店"), VetMatch.same, "沒空格的分店")
        XCTAssertEqual(vetMatch(maki, "牧のうどん"), VetMatch.same)
    }

    func test店名前面的類別詞_可有可無() {
        let shin: VetAsk = ask("ShinShin 拉麵 博多 Deitos 店", "博多らーめんShinShin 博多デイトス店")
        XCTAssertEqual(vetMatch(shin, "博多らーめんShinShin 博多デイトス店"), VetMatch.same)
        XCTAssertEqual(vetMatch(shin, "ShinShin 博多デイトス店"), VetMatch.same)
        XCTAssertEqual(vetMatch(shin, "博多ラーメン ＳｈｉｎＳｈｉｎ 博多デイトス店"), VetMatch.same, "全形英文")
        XCTAssertEqual(vetMatch(shin, "博多らーめん Shin-Shin"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("一鶴", "骨付鳥 一鶴"), "一鶴 高松店"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("若葉豬排", "とんかつ わか葉"), "わか葉"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("一蘭"), "一蘭 天神西通り店"), VetMatch.same, "AI 沒寫分店")
        XCTAssertEqual(vetMatch(ask("一蘭拉麵"), "一蘭 天神西通り店"), VetMatch.same, "中文名多一個種類")
    }

    /* ---------- 日文店名：不是同一家、說不準 ---------- */

    func test不同分店_不能當同一家() {
        XCTAssertEqual(vetMatch(ask("一蘭 本店", "一蘭 本店"), "一蘭 博多店"), VetMatch.unsure)
        XCTAssertEqual(vetMatch(ask("一蘭", "一蘭 本店"), "一蘭 博多店"), VetMatch.unsure, "中文名沒寫分店也不能放行")
        XCTAssertEqual(vetMatch(ask("一蘭 本店"), "一蘭 天神西通り店"), VetMatch.unsure)
        XCTAssertEqual(vetMatch(ask("一蘭 本店", "一蘭 本店"), "一蘭 総本店"), VetMatch.unsure)
        XCTAssertEqual(
            vetMatch(ask("牧烏龍麵", "牧のうどん 博多バスターミナル店"), "牧のうどん 空港店"), VetMatch.unsure)
        XCTAssertEqual(
            vetMatch(ask("ShinShin", "博多らーめんShinShin 博多デイトス店"), "ShinShin 天神本店"), VetMatch.unsure,
            "英文一樣、分店不一樣")
        XCTAssertEqual(vetMatch(ask("佐嘉枝", "さか枝うどん 本店"), "さか枝うどん 南新町店"), VetMatch.unsure)
    }

    func test不同的店_不合() {
        let canal: VetAsk = ask("博多運河城", "キャナルシティ博多")
        XCTAssertEqual(vetMatch(canal, "博多リバレイン"), VetMatch.differ, "只有地名一樣")
        XCTAssertEqual(vetMatch(canal, "キャナルシティ博多"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("佐嘉枝", "さか枝うどん 本店"), "うどんバカ一代"), VetMatch.differ, "只有種類一樣")
        XCTAssertEqual(
            vetMatch(ask("ShinShin", "博多らーめんShinShin 博多デイトス店"), "らーめん二男坊 博多本店"), VetMatch.differ)
        XCTAssertEqual(vetMatch(ask("卡羅烏龍麵", "かろのうろん"), "博多"), VetMatch.differ, "只查到地名")
        XCTAssertNotEqual(vetMatch(ask("天神內臟", "天神ホルモン"), "博多ホルモン"), VetMatch.same)
        XCTAssertNotEqual(vetMatch(ask("元祖長濱屋", "元祖長浜屋"), "元祖ラーメン長浜家"), VetMatch.same, "名字很像的另一家")
        XCTAssertNotEqual(vetMatch(ask("一蘭", "一蘭"), "一蘭の森"), VetMatch.same, "多出來的不是地名也不是分店")
    }

    func test中文名對不上日文_算說不準不算別家() {
        XCTAssertEqual(vetMatch(ask("博多運河城"), "キャナルシティ博多"), VetMatch.unsure)
        XCTAssertEqual(vetMatch(ask("卡羅烏龍麵"), "かろのうろん"), VetMatch.unsure)
        XCTAssertEqual(vetMatch(ask("運河城", "キャナルシティ博多"), "Canal City Hakata"), VetMatch.unsure, "地圖給英文，沒得比")
    }

    func test日文查到同一家_照樣看距離() {
        let near: VetAsk = ask("卡羅烏龍麵", "かろのうろん", 33.5925, 130.4105)
        XCTAssertEqual(
            vetJudge(near, name: "かろのうろん", kr: "福岡県福岡市博多区上川端町", lat: 33.5927, lng: 130.4108),
            VetAnswer.found(name: "かろのうろん", kr: "福岡県福岡市博多区上川端町", lat: 33.5927, lng: 130.4108))
        XCTAssertEqual(vetJudge(near, name: "博多リバレイン", kr: "", lat: 33.5950, lng: 130.4060), VetAnswer.missing)
        XCTAssertEqual(vetJudge(near, name: "かろのうろん", kr: "", lat: 33.2500, lng: 130.3000), VetAnswer.unsure, "同名但很遠")
    }

    func test韓文英文中文_照舊() {
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "어니언"), "어니언 성수점"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "카페 어니언 성수"), "어니언 성수점"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("Cafe Onion 聖水"), "Café Onion Seongsu"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "어니언 성수"), "대림창고"), VetMatch.differ)
        XCTAssertEqual(vetMatch(ask("Cafe Onion"), "Cafe Layered"), VetMatch.differ)
        XCTAssertEqual(vetMatch(ask("洋蔥咖啡", "어니언"), "Onion Seongsu"), VetMatch.unsure)
        XCTAssertEqual(vetMatch(ask("某某"), "某某 聖水店"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("鄭王廟", "วัดอรุณ"), "วัดอรุณราชวราราม"), VetMatch.unsure, "泰文沒有規則，照舊說不準")
        XCTAssertEqual(vetMatch(ask("鄭王廟", "วัดอรุณ"), "วัดอรุณ"), VetMatch.same)
        XCTAssertEqual(vetMatch(ask("鄭王廟", "Wat Arun"), "Wat Arun Ratchawararam"), VetMatch.same)
    }

    func test拆店名和分店() {
        XCTAssertEqual(vetJaName("牧のうどん 博多バスターミナル店"), VetJaName(core: "牧のうどん", branch: "博多ばすたみなる"))
        XCTAssertEqual(vetJaName("一蘭本店"), VetJaName(core: "一蘭", branch: "本"))
        XCTAssertEqual(vetJaName("蔦屋 書店"), VetJaName(core: "蔦屋書店", branch: nil), "書店是種類不是分店")
        XCTAssertEqual(vetJaName("かろのうろん"), VetJaName(core: "かろのうろん", branch: nil))
    }

    /* ---------- 查詢順序、這一輪的進度 ---------- */

    func test順序照給的_同一站只查一次_沒名字的不查() {
        let stops: [VetStop] = [
            VetStop(id: "a", n: "甲", kr: "かろのうろん", lat: 33.59, lng: 130.41),
            VetStop(id: "b", n: "乙"),
            VetStop(id: "a", n: "甲又來"),
            VetStop(id: "c", n: "  "),
        ]
        XCTAssertEqual(vetTripOrder(stops).map { (s: VetStop) -> String in s.id }, ["a", "b"])
        let run: VetRun = vetRunStart(stops)
        XCTAssertEqual(run.ids, ["a", "b"])
        XCTAssertFalse(run.over)
        XCTAssertTrue(vetRunStart([]).over, "沒有要查的就是查完了")
    }

    func test整趟沒有六個的上限() {
        let stops: [Stop] = (1...22).map { (i: Int) -> Stop in aiStop("s\(i)", "某某 \(i)") }
        XCTAssertEqual(vetStops(stops).count, 22)
        XCTAssertGreaterThan(vetStops(stops).count, VET_MAX)
    }

    func test只查AI加的而且還沒查過的() {
        var own: Stop = aiStop("own", "自己加的")
        own.ai = nil
        own.mine = true
        var bare: Stop = aiStop("bare", "沒位置")
        bare.lat = nil
        let stops: [Stop] = [aiStop("a", "甲", "かろのうろん"), own, aiStop("b", "乙", seen: true), aiStop("c", "丙", seen: false), bare]
        let asks: [VetStop] = vetStops(stops)
        XCTAssertEqual(asks.map { (s: VetStop) -> String in s.id }, ["a", "bare"])
        XCTAssertEqual(asks.first?.ask, ask("甲", "かろのうろん", 33.59, 130.40))
        XCTAssertNil(asks.last?.ask.lat, "少一個座標就當沒給位置")
        XCTAssertNil(asks.last?.ask.lng)
    }

    func test每一站查到哪裡() {
        var run: VetRun = vetRunStart([VetStop(id: "a", n: "甲"), VetStop(id: "b", n: "乙"), VetStop(id: "c", n: "丙")])
        XCTAssertEqual(run.state("a"), VetStopState.checking)
        XCTAssertNil(run.state("z"), "不在這一輪裡")
        run.put("a", VetAnswer.found(name: "甲", kr: "", lat: 1, lng: 2))
        run.put("z", VetAnswer.missing)
        XCTAssertEqual(run.state("a"), VetStopState.found)
        XCTAssertEqual(run.state("b"), VetStopState.checking)
        XCTAssertFalse(run.over)
        run.put("b", VetAnswer.missing)
        run.put("c", VetAnswer.unsure)
        XCTAssertEqual(run.state("b"), VetStopState.missing)
        XCTAssertEqual(run.state("c"), VetStopState.unsure)
        XCTAssertTrue(run.over, "全部有結果就是查完")
    }

    func test沒網路停下來_剩下的是還沒查_不是查不到() {
        var run: VetRun = vetRunStart([VetStop(id: "a", n: "甲"), VetStop(id: "b", n: "乙")])
        run.put("a", VetAnswer.found(name: "甲", kr: "", lat: 1, lng: 2))
        run.over = true
        XCTAssertEqual(run.state("b"), VetStopState.notYet)
        XCTAssertEqual(vetTally(run), VetTally(total: 2, found: 1, lost: 0, open: 1, running: false))
    }

    func test進度存得起來讀得回來() throws {
        var run: VetRun = vetRunStart([VetStop(id: "a", n: "甲"), VetStop(id: "b", n: "乙")])
        run.put("a", VetAnswer.missing)
        let back: VetRun = try JSONDecoder().decode(VetRun.self, from: JSONEncoder().encode(run))
        XCTAssertEqual(back, run)
    }

    /* ---------- 查完改那一站 ---------- */

    func test查得到_位置換成地圖上的() {
        var s: Stop = aiStop("a", "卡羅烏龍麵")
        XCTAssertEqual(vetStopTag(s, nil), "AI 加的・未核對")
        vetStopApply(&s, VetAnswer.found(name: "かろのうろん", kr: "福岡県福岡市博多区", lat: 33.5927, lng: 130.4108))
        XCTAssertEqual(s.lat, 33.5927)
        XCTAssertEqual(s.lng, 130.4108)
        XCTAssertEqual(s.seen, true)
        XCTAssertEqual(s.kr, "かろのうろん", "AI 沒給當地名稱，地圖上的是當地文字就用它")
        XCTAssertEqual(s.why, "AI 提的，位置在 Apple 地圖查得到")
        XCTAssertEqual(aiTag(s), "AI 加的・位置查得到")
        XCTAssertNil(vetStopNote(s))

        var named: Stop = aiStop("b", "一蘭", "一蘭 本店")
        named.why = "你說想吃拉麵"
        vetStopApply(&named, VetAnswer.found(name: "Ichiran", kr: "福岡県福岡市博多区中洲", lat: 33.59, lng: 130.40))
        XCTAssertEqual(named.kr, "一蘭 本店", "AI 給的當地名稱不蓋掉")
        XCTAssertEqual(named.why, "你說想吃拉麵", "別人寫的理由不動")

        var plain: Stop = aiStop("c", "某某")
        vetStopApply(&plain, VetAnswer.found(name: "Somewhere", kr: "福岡県福岡市", lat: 33.6, lng: 130.4))
        XCTAssertEqual(plain.kr, "福岡県福岡市", "地圖上的名字是英文就放地址")
    }

    func test查不到_站留著_標地圖沒找到_卡片多一句() {
        var s: Stop = aiStop("a", "不存在的店", "ないみせ")
        vetStopApply(&s, VetAnswer.missing)
        XCTAssertEqual(s.seen, false)
        XCTAssertEqual(s.lat, 33.59, "位置不動")
        XCTAssertEqual(aiTag(s), "AI 加的・地圖沒找到")
        XCTAssertEqual(vetStopNote(s), "地圖上找不到這個名字，去之前自己查")
        XCTAssertEqual(vetStops([s]).count, 0, "查過的不再查")
    }

    func test說不準_不動_不是AI加的也不動() {
        var s: Stop = aiStop("a", "某某")
        let before: Stop = s
        vetStopApply(&s, VetAnswer.unsure)
        XCTAssertEqual(s, before)
        XCTAssertNil(vetStopNote(s), "說不準的不能寫找不到")

        var own: Stop = aiStop("o", "自己加的")
        own.ai = nil
        let ownBefore: Stop = own
        vetStopApply(&own, VetAnswer.missing)
        XCTAssertEqual(own, ownBefore)
        XCTAssertNil(vetStopTag(own, nil))
    }

    func test小標_查的時候是查地圖中() {
        var s: Stop = aiStop("a", "某某")
        var run: VetRun = vetRunStart([VetStop(id: "a", n: "某某")])
        XCTAssertEqual(vetStopTag(s, run), "AI 加的・查地圖中")
        let hit: VetAnswer = VetAnswer.found(name: "某某", kr: "", lat: 33.6, lng: 130.4)
        run.put("a", hit)
        vetStopApply(&s, hit)
        XCTAssertEqual(vetStopTag(s, run), "AI 加的・位置查得到")

        let other: Stop = aiStop("b", "別站")
        XCTAssertEqual(vetStopTag(other, run), "AI 加的・未核對", "不在這一輪裡的照舊")
        var stopped: VetRun = vetRunStart([VetStop(id: "b", n: "別站")])
        stopped.over = true
        XCTAssertEqual(vetStopTag(other, stopped), "AI 加的・未核對", "停下來之後不能還寫查地圖中")
    }

    func test舊存檔沒有seen_讀得回來() throws {
        let old: String = """
            {"id":"ai1","n":"某某","kr":"","s":"S","c":"eat","status":"kept","swaps":0,"why":"","ai":true}
            """
        let s: Stop = try JSONDecoder().decode(Stop.self, from: Data(old.utf8))
        XCTAssertNil(s.seen)
        XCTAssertEqual(vetStopTag(s, nil), "AI 加的・未核對")
        var lost: Stop = s
        lost.seen = false
        let back: Stop = try JSONDecoder().decode(Stop.self, from: JSONEncoder().encode(lost))
        XCTAssertEqual(back.seen, false, "查不到要存得住")
    }

    /* ---------- 最上面那一行 ---------- */

    private func line(_ total: Int, _ found: Int, _ lost: Int, running: Bool = false) -> String? {
        return vetTallyLine(
            VetTally(total: total, found: found, lost: lost, open: total - found - lost, running: running))
    }

    func test那一行字() {
        XCTAssertEqual(line(20, 17, 3), "20 站裡 17 站地圖查得到，3 站沒查到")
        XCTAssertEqual(line(20, 20, 0), "20 站地圖都查得到")
        XCTAssertEqual(line(20, 0, 20), "20 站地圖都沒查到")
        XCTAssertEqual(line(20, 0, 0), "20 站都還沒查地圖")
        XCTAssertEqual(line(20, 5, 2), "20 站裡 5 站地圖查得到，2 站沒查到，13 站還沒查")
        XCTAssertEqual(line(20, 5, 0), "20 站裡 5 站地圖查得到，15 站還沒查")
        XCTAssertEqual(line(20, 0, 4), "20 站裡 4 站地圖沒查到，16 站還沒查")
        XCTAssertNil(line(0, 0, 0))
    }

    func test那一行字_還在查() {
        XCTAssertEqual(line(20, 0, 0, running: true), "正在查地圖，一共 20 站")
        XCTAssertEqual(line(20, 4, 1, running: true), "正在查地圖，20 站查好了 5 站")
    }

    func test那一行字_只有一站() {
        XCTAssertEqual(line(1, 1, 0), "這一站地圖查得到")
        XCTAssertEqual(line(1, 0, 1), "這一站地圖沒查到")
        XCTAssertEqual(line(1, 0, 0), "這一站還沒查地圖")
    }

    func test從這一輪算出那一行() {
        var run: VetRun = vetRunStart((1...20).map { (i: Int) -> VetStop in VetStop(id: "s\(i)", n: "某某 \(i)") })
        XCTAssertEqual(vetRunLine(run), "正在查地圖，一共 20 站")
        for i in 1...17 { run.put("s\(i)", VetAnswer.found(name: "某某", kr: "", lat: 1, lng: 2)) }
        run.put("s18", VetAnswer.missing)
        XCTAssertEqual(vetRunLine(run), "正在查地圖，20 站查好了 18 站")
        run.put("s19", VetAnswer.unsure)
        run.put("s20", VetAnswer.missing)
        XCTAssertEqual(vetRunLine(run), "20 站裡 17 站地圖查得到，3 站沒查到", "說不準的也算沒查到")
        XCTAssertNil(vetRunLine(nil))
        XCTAssertNil(vetRunLine(vetRunStart([])))
    }
}
