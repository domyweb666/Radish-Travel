// 照站名挑場景圖（mobile/ 沒有對應的 TS）。首爾整理好的地點照 CardScenes 的對照表，其他的看名字配。
// 字和規矩在 .uiux/13-介面重新規劃-2026-12-23/場景圖/pick_rules.py，那邊也有一份同樣的 Python 規則；
// 改規則兩邊要一起改，測試題（Tests/RadishCoreTests/scene-cases.json）兩邊跑同一份。
// 原則：配錯比配不到嚴重。說不準的地標退到種類圖，種類也看不出來就回 nil，畫面放種類圖示。
import Foundation

/// 這一站用哪張場景圖。順序：首爾的對照表、這個城市的地標、附近城市的地標、哪裡都只有一個的地標、種類圖、nil。
/// names 放中文、當地文字、英文，有什麼給什麼，不要放地址（地址裡有別的地名）。city 是這趟的城市
func scenePick(id: String?, names: [String], cat: Cat?, city: CityInfo?) -> String? {
    if let id, let known = sceneOf(id) { return known }
    return ScenePicker.bundled?.pick(names: names, cat: cat, city: city)
}

/// 行程裡的一站用哪張場景圖
func stopScene(_ it: Stop, _ t: Trip) -> String? {
    // 自己加的站，kr 放的是地圖查到的地址，不是名字
    let names: [String] = it.mine == true ? [it.n] : [it.n, it.kr]
    return scenePick(id: it.id, names: names, cat: it.c, city: t.cityNow)
}

/// scene-words.json 的樣子。字都整理過了（sceneKey），程式這邊直接比
struct SceneWords: Codable, Sendable {
    struct City: Codable, Sendable {
        var names: [String]
        var cc: String
        /// 一個城市包含好幾處（札幌含函館）的，每一處一個 [緯度, 經度]
        var at: [[Double]]
    }

    /// 地標。all 哪個城市都算；near 別的城市也有同名的，只有當地和附近算；only 整個站名就是它、又在當地才算
    struct Mark: Codable, Sendable {
        var s: String
        var id: String
        var c: Int
        var all: [String]?
        var near: [String]?
        var only: [String]?
    }

    /// 種類。only 整個站名就是它才算；eat 只有吃的站算；notEat 吃的站不算；food 是吃的喝的
    struct Kind: Codable, Sendable {
        var s: String
        var food: Bool?
        var all: [String]?
        var only: [String]?
        var eat: [String]?
        var notEat: [String]?
    }

    /// 兩個字一組：繁體、日文漢字 → 比對用的字
    var same: String
    var homeKm: Double
    var nearKm: Double
    var foldMin: Int
    /// 遮掉的詞：跟它重疊、又沒把它整個包進去的比對字不算（「大阪城市」不是大阪城）
    var mask: [String]
    /// 站名有這些字，就是地標旁邊的旅館、車站
    var aside: [String]
    /// 站名最後是這些字也是
    var asideEnd: [String]
    var cities: [City]
    var marks: [Mark]
    var kinds: [Kind]
}

/* ---------- 整理站名 ---------- */

/// 整理過的字，和每個字前面能不能切。cut 比 text 多一格，最後一格是結尾
struct SceneText: Sendable {
    var text: [UInt32]
    var cut: [Bool]
}

/// 全形半形、大小寫
private func sceneFlat(_ s: String) -> String {
    return s.precomposedStringWithCompatibilityMapping.lowercased()
}

private let SCENE_FOLD: [UInt32: String] = [
    0x111: "d", 0xF0: "d", 0x142: "l", 0xF8: "o", 0x131: "i", 0xDF: "ss", 0xE6: "ae", 0x153: "oe",
]

/// 去掉重音符號
private func sceneFold(_ s: String) -> String {
    var out: String.UnicodeScalarView = String.UnicodeScalarView()
    for u in s.decomposedStringWithCanonicalMapping.unicodeScalars where !(0x300...0x36F).contains(u.value) {
        if let plain = SCENE_FOLD[u.value] {
            out.append(contentsOf: plain.unicodeScalars)
        } else {
            out.append(u)
        }
    }
    return String(out).precomposedStringWithCanonicalMapping
}

/// 字和字中間不空格的文字：中日韓、泰、緬、高棉。這些用「包含」比，其他的要整個字
private func sceneSolid(_ v: UInt32) -> Bool {
    switch v {
    case 0x0E00...0x0EFF, 0x1000...0x109F, 0x1100...0x11FF, 0x1780...0x17FF, 0x3005...0x3007, 0x3040...0x30FF,
        0x31F0...0x31FF, 0x3400...0x9FFF, 0xAC00...0xD7AF, 0xF900...0xFAFF, 0x20000...0x3FFFF:
        return true
    default:
        return false
    }
}

/// 留字母、數字和附在上面的符號（泰文的母音是符號，不能丟）
private func sceneKeeps(_ u: Unicode.Scalar) -> Bool {
    switch u.properties.generalCategory {
    case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
        .nonspacingMark, .spacingMark, .enclosingMark, .decimalNumber, .letterNumber, .otherNumber:
        return true
    default:
        return false
    }
}

/* ---------- 挑圖 ---------- */

struct ScenePicker: Sendable {
    private enum Rule: Sendable {
        case all, near, only, eat, notEat
    }

    /// 比對字屬於什麼。Int 是 marks、kinds 的第幾個
    private enum What: Sendable {
        case mark(Int, Rule)
        case kind(Int, Rule)
        case mask
        case aside
        case asideEnd
    }

    private struct Entry: Sendable {
        let word: [UInt32]
        let what: What
        let order: Int
    }

    /// 站名裡中了一個字：第幾段文字的第幾個字到第幾個字
    private struct Hit {
        let text: Int
        let from: Int
        let to: Int
        let what: What
        let order: Int

        var size: Int {
            return to - from
        }

        func covers(_ o: Hit) -> Bool {
            return text == o.text && from <= o.from && o.to <= to
        }

        func crosses(_ o: Hit) -> Bool {
            return text == o.text && from < o.to && o.from < to
        }
    }

    let words: SceneWords
    private let same: [UInt32: UInt32]
    /// 用第一個字查，不必每站把幾千個字全比一遍
    private let index: [UInt32: [Entry]]

    /// 跟著 app 打包的那一份。讀不到就都不配
    static let bundled: ScenePicker? = sceneFile("scene-words").flatMap { (data: Data) -> ScenePicker? in
        guard let words = try? JSONDecoder().decode(SceneWords.self, from: data) else { return nil }
        return ScenePicker(words)
    }

    init(_ words: SceneWords) {
        self.words = words
        let pairs: [UInt32] = words.same.unicodeScalars.map { (u: Unicode.Scalar) -> UInt32 in u.value }
        var same: [UInt32: UInt32] = [:]
        for i in stride(from: 0, to: pairs.count - 1, by: 2) {
            same[pairs[i]] = pairs[i + 1]
        }
        self.same = same
        var index: [UInt32: [Entry]] = [:]
        var order: Int = 0
        func add(_ list: [String]?, _ what: What) {
            for w in list ?? [] {
                let word: [UInt32] = w.unicodeScalars.map { (u: Unicode.Scalar) -> UInt32 in u.value }
                guard let first = word.first else { continue }
                index[first, default: []].append(Entry(word: word, what: what, order: order))
                order += 1
            }
        }
        for (i, m) in words.marks.enumerated() {
            add(m.all, .mark(i, .all))
            add(m.near, .mark(i, .near))
            add(m.only, .mark(i, .only))
        }
        for (i, k) in words.kinds.enumerated() {
            add(k.all, .kind(i, .all))
            add(k.only, .kind(i, .only))
            add(k.eat, .kind(i, .eat))
            add(k.notEat, .kind(i, .notEat))
        }
        add(words.mask, .mask)
        add(words.aside, .aside)
        add(words.asideEnd, .asideEnd)
        self.index = index
    }

    private func squash(_ s: String) -> SceneText {
        var out: SceneText = SceneText(text: [], cut: [])
        var gap: Bool = true
        var last: Bool? = nil
        for u in s.unicodeScalars {
            guard sceneKeeps(u) else {
                gap = true
                continue
            }
            let v: UInt32 = same[u.value] ?? u.value
            let solid: Bool = sceneSolid(v)
            out.cut.append(gap || solid || last != solid)
            out.text.append(v)
            gap = false
            last = solid
        }
        out.cut.append(true)
        return out
    }

    /// 比對字存檔的樣子。測試拿來確認兩邊整理得一樣
    func key(_ s: String) -> String {
        var out: String.UnicodeScalarView = String.UnicodeScalarView()
        for v in squash(sceneFlat(s)).text {
            if let u = Unicode.Scalar(v) { out.append(u) }
        }
        return String(out)
    }

    private func hits(_ names: [String]) -> [Hit] {
        var texts: [(text: SceneText, least: Int)] = []
        for name in names {
            let plain: String = sceneFlat(name)
            let folded: String = sceneFold(plain)
            texts.append((text: squash(plain), least: 1))
            // 沒打重音符號的比對字也要配得到有打的站名，但太短的會配錯：phố 是街，phở 才是河粉
            if folded != plain { texts.append((text: squash(folded), least: words.foldMin)) }
        }
        var out: [Hit] = []
        for (t, row) in texts.enumerated() {
            let s: SceneText = row.text
            for i in s.text.indices where s.cut[i] {
                for e in index[s.text[i]] ?? [] {
                    let j: Int = i + e.word.count
                    guard e.word.count >= row.least, j <= s.text.count, s.cut[j], s.text[i..<j].elementsEqual(e.word)
                    else { continue }
                    let whole: Bool = e.word.count == s.text.count
                    switch e.what {
                    case .mark(_, let rule), .kind(_, let rule):
                        if rule == .only && !whole { continue }
                    case .asideEnd:
                        if j != s.text.count { continue }
                    case .mask, .aside:
                        break
                    }
                    out.append(Hit(text: t, from: i, to: j, what: e.what, order: e.order))
                }
            }
        }
        return out
    }

    /// 香港、澳門跟旁邊的城市算同一區
    private func land(_ cc: String?) -> String {
        let code: String = (cc ?? "").uppercased()
        return code == "HK" || code == "MO" ? "CN" : code
    }

    /// 這趟在資料裡的哪個城市（沒有就 nil），和附近有哪些城市
    private func around(_ city: CityInfo?) -> (home: Int?, near: Set<Int>) {
        guard let city else { return (home: nil, near: []) }
        let name: String = key(city.name)
        let named: Int? = name.isEmpty
            ? nil : words.cities.firstIndex { (c: SceneWords.City) -> Bool in c.names.contains(name) }
        guard city.isLocated else { return (home: named, near: []) }
        let here: String = land(city.cc)
        let reach: Double = max(words.nearKm, city.reach ?? 0)
        let far: [Double] = words.cities.map { (c: SceneWords.City) -> Double in
            if !here.isEmpty && land(c.cc) != here { return Double.infinity }
            var best: Double = Double.infinity
            for p in c.at where p.count == 2 {
                best = min(best, linkKm((lat: city.lat, lng: city.lng), (lat: p[0], lng: p[1])))
            }
            return best
        }
        let near: Set<Int> = Set<Int>(far.indices.filter { (i: Int) -> Bool in far[i] <= reach })
        if let named, near.contains(named) { return (home: named, near: near) }
        let best: Int? = far.indices.min { (a: Int, b: Int) -> Bool in far[a] < far[b] }
        if let best, far[best] <= words.homeKm { return (home: best, near: near) }
        return (home: nil, near: near)
    }

    func pick(names: [String], cat: Cat?, city: CityInfo?) -> String? {
        let eats: Bool = cat == .eat || cat == .cafe
        let place: (home: Int?, near: Set<Int>) = around(city)
        var live: [Hit] = []
        var masks: [Hit] = []
        var asides: [Hit] = []
        for h in hits(names) {
            switch h.what {
            case .mask:
                masks.append(h)
            case .aside, .asideEnd:
                asides.append(h)
            case .mark(let i, let rule):
                let c: Int = words.marks[i].c
                if rule == .all || c == place.home || place.near.contains(c) { live.append(h) }
            case .kind(_, let rule):
                if (rule == .eat && !eats) || (rule == .notEat && eats) { continue }
                live.append(h)
            }
        }
        live = live.filter { (h: Hit) -> Bool in
            return !masks.contains { (m: Hit) -> Bool in h.crosses(m) && !h.covers(m) }
        }
        // 被更長的比對字整個包住的不算：「巴拿山纜車」是纜車，不是佛手橋
        let all: [Hit] = live
        live = all.filter { (h: Hit) -> Bool in
            return !all.contains { (o: Hit) -> Bool in o.size > h.size && o.covers(h) }
        }
        var marks: [Hit] = live.filter { (h: Hit) -> Bool in markAt(h) != nil }
        let kinds: [Hit] = live.filter { (h: Hit) -> Bool in kindAt(h) != nil }
        // 吃的站寫了吃什麼，就用吃的圖，不用旁邊地標的：「道頓堀 一蘭」是拉麵
        if eats {
            let food: [Hit] = kinds.filter { (h: Hit) -> Bool in kindAt(h)?.food == true }
            if let hit = lastLongest(food) { return kindAt(hit)?.s }
        }
        // 地標旁邊的旅館、車站、分店，不是地標本身。地標自己的名字就有的不算：帆船飯店、東京車站
        asides = asides.filter { (a: Hit) -> Bool in !marks.contains { (m: Hit) -> Bool in m.covers(a) } }
        if !asides.isEmpty {
            let side: [Hit] = kinds.filter { (h: Hit) -> Bool in asides.contains { (a: Hit) -> Bool in h.covers(a) } }
            if let hit = lastLongest(side) { return kindAt(hit)?.s }
            marks = []
        }
        let home: [Hit] = marks.filter { (h: Hit) -> Bool in
            return markAt(h).map { (m: SceneWords.Mark) -> Bool in m.c == place.home } ?? false
        }
        if !home.isEmpty { return firstLongest(home) }
        let near: [Hit] = marks.filter { (h: Hit) -> Bool in
            return markAt(h).map { (m: SceneWords.Mark) -> Bool in place.near.contains(m.c) } ?? false
        }
        if !near.isEmpty { return firstLongest(near) }
        // 剩下的都是哪個城市都算的（上面已經把只有當地算的濾掉）
        if !marks.isEmpty { return firstLongest(marks) }
        return lastLongest(kinds).flatMap { (h: Hit) -> String? in kindAt(h)?.s }
    }

    private func markAt(_ h: Hit) -> SceneWords.Mark? {
        guard case .mark(let i, _) = h.what else { return nil }
        return words.marks[i]
    }

    private func kindAt(_ h: Hit) -> SceneWords.Kind? {
        guard case .kind(let i, _) = h.what else { return nil }
        return words.kinds[i]
    }

    /// 地標：最長的，一樣長的取先寫的；同一個地方中了兩張不同的圖就不配
    private func firstLongest(_ hits: [Hit]) -> String? {
        let size: Int = hits.map { (h: Hit) -> Int in h.size }.max() ?? 0
        let best: [Hit] = hits.filter { (h: Hit) -> Bool in h.size == size }
        guard let first = best.min(by: { (a: Hit, b: Hit) -> Bool in (a.text, a.from) < (b.text, b.from) })
        else { return nil }
        var arts: Set<String> = []
        for h in best where h.text == first.text && h.from == first.from {
            if let m = markAt(h) { arts.insert(m.s) }
        }
        return arts.count == 1 ? arts.first : nil
    }

    /// 種類：最長的，一樣長的取後面寫的（「竹林咖啡」是咖啡），再一樣就照資料的順序
    private func lastLongest(_ hits: [Hit]) -> Hit? {
        return hits.min { (a: Hit, b: Hit) -> Bool in
            return (-a.size, a.text, -a.from, a.order) < (-b.size, b.text, -b.from, b.order)
        }
    }
}
