// 地圖上看得到哪一塊、號碼圓點和住的地方各畫在哪（2026-12-20）。只算數字，畫在 Radish/Components/DayMap.swift。
// 系統會把要看的範圍放寬到跟地圖一樣的寬高比，所以先算出真正看得到的範圍，再用螢幕上的點數比兩顆會不會疊到。
import Foundation

/// 號碼圓點、房子圓底的直徑（點），跟 NumDot、HomeDot 的 T.Space.s6 一樣
let MAP_DOT: Double = 24
/// 圓點和字牌左右留白加起來（點），跟 NumDot 的內距一樣
private let MAP_LABEL_PAD: Double = 12
/// 兩顆之間至少空這麼多（點）
private let MAP_DOT_GAP: Double = 2
/// 地圖最下面那排 Apple 地圖的字佔多高（點）
private let MAP_LEGAL: Double = 24
/// 房子和「住的地方」字牌中間空這麼多（點）
private let MAP_TAG_GAP: Double = 4

/* ---------- 經度跨過 180 度（斐濟、阿留申） ---------- */

/// 一串經度跨過 180 度時，把負的加 360 變成連續的。沒有跨過就原封不動
func lngUnfold(_ lngs: [Double]) -> [Double] {
    guard let lo = lngs.min(), let hi = lngs.max(), hi - lo > 180 else { return lngs }
    let out: [Double] = lngs.map { (x: Double) -> Double in x < 0 ? x + 360 : x }
    guard let outLo = out.min(), let outHi = out.max(), outHi - outLo < hi - lo else { return lngs }
    return out
}

/// 展開過的經度收回 -180 到 180
func lngWrap(_ lng: Double) -> Double {
    if lng > 180 { return lng - 360 }
    if lng < -180 { return lng + 360 }
    return lng
}

/// a 在 b 東邊幾度，走近的那一邊
func lngGap(_ a: Double, _ b: Double) -> Double {
    return lngWrap(a - b)
}

/// 地圖真正看得到的範圍，跟地圖同一個寬高比。ptLat、ptLng 是一度在螢幕上有幾點
struct MapFit: Equatable, Sendable {
    let centerLat: Double
    let centerLng: Double
    let ptLat: Double
    let ptLng: Double
    let width: Double
    let height: Double
    /// 上面被蓋住的高度（點），圓點不放進去
    let top: Double

    var spanLat: Double { return height / ptLat }
    var spanLng: Double { return width / ptLng }

    /// 從左邊算過來幾點
    func x(_ lng: Double) -> Double {
        return width / 2 + lngGap(lng, centerLng) * ptLng
    }

    /// 從上面算下來幾點
    func y(_ lat: Double) -> Double {
        return height / 2 - (lat - centerLat) * ptLat
    }
}

/// 把這些點放進 width × height 的地圖。padLat、padLng 是範圍要比點多留幾倍，minSpan 是至少看多大一塊（度），
/// top 是上面被蓋住的高度：最上面那顆圓點整顆要在它下面。沒有點回 nil
func mapFit(
    _ pts: [MapDotIn], width: Double, height: Double, padLat: Double, padLng: Double, minSpan: Double, top: Double
) -> MapFit? {
    let lats: [Double] = pts.map { (p: MapDotIn) -> Double in p.lat }
    let lngs: [Double] = lngUnfold(pts.map { (p: MapDotIn) -> Double in p.lng })
    guard width > 0, height > 0, let minLat = lats.min(), let maxLat = lats.max(),
        let minLng = lngs.min(), let maxLng = lngs.max()
    else { return nil }
    let midLat: Double = (minLat + maxLat) / 2
    let squeeze: Double = cos(midLat * Double.pi / 180)
    // 上下各留多少點。上面有東西蓋著時，上面讓到它下面、下面只讓開 Apple 地圖的字，中間留給點
    let even: Double = height * (1 - 1 / padLat) / 2
    let above: Double = top > 0 ? top + MAP_DOT / 2 + MAP_DOT_GAP : even
    let below: Double = top > 0 ? MAP_LEGAL + MAP_DOT / 2 : even
    let room: Double = max(height - above - below, MAP_DOT)
    // 高和寬哪一邊先滿就照那一邊。經度一度比緯度一度短，要乘 cos
    let byLat: Double = height / max((maxLat - minLat) * height / room, minSpan) * squeeze
    let byLng: Double = width / max((maxLng - minLng) * padLng, minSpan)
    let ptLng: Double = min(byLat, byLng)
    let ptLat: Double = ptLng / squeeze
    // 點的正中間落在留下來那一塊的正中間，鏡頭跟著往北移
    let down: Double = above + room / 2 - height / 2
    return MapFit(
        centerLat: midLat + down / ptLat, centerLng: lngWrap((minLng + maxLng) / 2), ptLat: ptLat, ptLng: ptLng,
        width: width, height: height, top: top)
}

/// 圓點多寬：字少是圓的，字多是膠囊。em 是字的大小（點）
func mapDotWidth(_ label: String, em: Double) -> Double {
    var w: Double = MAP_LABEL_PAD
    for ch in label {
        w += ch == "、" ? em : em * 0.65
    }
    return max(MAP_DOT, w)
}

/// 兩顆圓點疊到了沒。dx、dy 是正中間差幾點，wa、wb 是各自多寬
private func mapDotsTouch(_ dx: Double, _ dy: Double, _ wa: Double, _ wb: Double) -> Bool {
    let flat: Double = max(0, abs(dx) - (wa + wb) / 2 + MAP_DOT)
    return (flat * flat + dy * dy).squareRoot() < MAP_DOT + MAP_DOT_GAP
}

/// 兩顆併成一顆：號碼照大小排，位置照站數取平均
private func mapJoin(_ a: MapDotGroup, _ b: MapDotGroup) -> MapDotGroup {
    var rows: [(num: Int, key: String)] = []
    for g in [a, b] {
        for (num, key) in zip(g.nums, g.keys) {
            rows.append((num: num, key: key))
        }
    }
    rows.sort { (l: (num: Int, key: String), r: (num: Int, key: String)) -> Bool in l.num < r.num }
    let nums: [Int] = rows.map { (r: (num: Int, key: String)) -> Int in r.num }
    let na: Double = Double(a.keys.count)
    let nb: Double = Double(b.keys.count)
    let lngs: [Double] = lngUnfold([a.lng, b.lng])
    return MapDotGroup(
        keys: rows.map { (r: (num: Int, key: String)) -> String in r.key }, nums: nums,
        lat: (a.lat * na + b.lat * nb) / (na + nb), lng: lngWrap((lngs[0] * na + lngs[1] * nb) / (na + nb)),
        label: numsLabel(nums))
}

/// 在這張地圖上會疊到的站併成一顆。最近的兩顆先併，併到沒有疊到的為止
func mapMerge(_ stops: [MapDotIn], _ fit: MapFit, em: Double) -> [MapDotGroup] {
    // 座標一樣的先併
    var out: [MapDotGroup] = mapDotGroups(stops, latGap: 0, lngGap: 0)
    while out.count > 1 {
        var best: (a: Int, b: Int, far: Double)? = nil
        for a in 0..<(out.count - 1) {
            for b in (a + 1)..<out.count {
                let dx: Double = lngGap(out[a].lng, out[b].lng) * fit.ptLng
                let dy: Double = (out[a].lat - out[b].lat) * fit.ptLat
                let wa: Double = mapDotWidth(out[a].label, em: em)
                let wb: Double = mapDotWidth(out[b].label, em: em)
                if !mapDotsTouch(dx, dy, wa, wb) { continue }
                let far: Double = dx * dx + dy * dy
                if let now = best, now.far <= far { continue }
                best = (a: a, b: b, far: far)
            }
        }
        guard let hit = best else { break }
        out[hit.a] = mapJoin(out[hit.a], out[hit.b])
        out.remove(at: hit.b)
    }
    return out
}

/// 畫出來的一顆：哪幾站，和要從原本的位置往右、往下挪幾點
struct MapPlaced: Equatable, Sendable {
    let group: MapDotGroup
    let dx: Double
    let dy: Double
}

/// 「住的地方」那塊字牌放房子哪一邊。兩邊都擠就不放
enum MapTagSide: Equatable, Sendable {
    case right, left, hidden
}

/// 一張地圖上全部的圓點怎麼擺
struct MapScene: Equatable, Sendable {
    let dots: [MapPlaced]
    let tag: MapTagSide
}

/// 站先併好，再跟房子比：疊到房子的那顆往旁邊挪到剛好不疊，不准疊到別顆，也不准出去。
/// 最後看「住的地方」字牌放右邊還是左邊，兩邊都會蓋到號碼或超出地圖就收掉
func mapScene(_ stops: [MapDotIn], home: MapDotIn?, _ fit: MapFit, em: Double) -> MapScene {
    let groups: [MapDotGroup] = mapMerge(stops, fit, em: em)
    var spots: [(x: Double, y: Double, w: Double)] = groups.map { (g: MapDotGroup) -> (x: Double, y: Double, w: Double) in
        (x: fit.x(g.lng), y: fit.y(g.lat), w: mapDotWidth(g.label, em: em))
    }
    let from: [(x: Double, y: Double, w: Double)] = spots
    var tag: MapTagSide = .hidden
    if let home {
        let hx: Double = fit.x(home.lng)
        let hy: Double = fit.y(home.lat)
        for i in spots.indices where mapDotsTouch(spots[i].x - hx, spots[i].y - hy, spots[i].w, MAP_DOT) {
            spots[i] = mapBeside(i, spots, hx, hy, fit)
        }
        // 字牌：em 大的四個字，比圓點矮，高度照圓點算
        let tagW: Double = em * 4 + MAP_LABEL_PAD
        let off: Double = MAP_DOT / 2 + MAP_TAG_GAP + tagW / 2
        for side in [MapTagSide.right, MapTagSide.left] {
            let cx: Double = side == .right ? hx + off : hx - off
            if cx - tagW / 2 < 0 || cx + tagW / 2 > fit.width { continue }
            let hit: Bool = spots.contains { (s: (x: Double, y: Double, w: Double)) -> Bool in
                return abs(s.x - cx) < (s.w + tagW) / 2 && abs(s.y - hy) < MAP_DOT
            }
            if !hit {
                tag = side
                break
            }
        }
    }
    let dots: [MapPlaced] = groups.indices.map { (i: Int) -> MapPlaced in
        MapPlaced(group: groups[i], dx: spots[i].x - from[i].x, dy: spots[i].y - from[i].y)
    }
    return MapScene(dots: dots, tag: tag)
}

/// 第 i 顆疊到房子了：在房子旁邊找一個離原本最近、又不疊到別顆的位置。一樣近就先左、再右、下、上。
/// 近的一圈都滿了就往外找一圈；真的都沒有，放正左邊（號碼至少不會被房子蓋住）
private func mapBeside(
    _ i: Int, _ spots: [(x: Double, y: Double, w: Double)], _ hx: Double, _ hy: Double, _ fit: MapFit
) -> (x: Double, y: Double, w: Double) {
    let me: (x: Double, y: Double, w: Double) = spots[i]
    let sideX: Double = (me.w + MAP_DOT) / 2 + MAP_DOT_GAP
    let sideY: Double = MAP_DOT + MAP_DOT_GAP
    for ring in 1...3 {
        let rx: Double = sideX * Double(ring)
        let ry: Double = sideY * Double(ring)
        let tries: [(x: Double, y: Double)] = [
            (x: hx - rx, y: me.y), (x: hx + rx, y: me.y), (x: me.x, y: hy + ry), (x: me.x, y: hy - ry),
            (x: hx - rx, y: hy + ry), (x: hx + rx, y: hy + ry), (x: hx - rx, y: hy - ry), (x: hx + rx, y: hy - ry),
        ]
        var best: (x: Double, y: Double, far: Double)? = nil
        for t in tries {
            if t.x - me.w / 2 < 0 || t.x + me.w / 2 > fit.width { continue }
            if t.y - MAP_DOT / 2 < fit.top || t.y + MAP_DOT / 2 > fit.height { continue }
            var clear: Bool = true
            for j in spots.indices where j != i {
                if mapDotsTouch(spots[j].x - t.x, spots[j].y - t.y, spots[j].w, me.w) {
                    clear = false
                    break
                }
            }
            if !clear { continue }
            let far: Double = (t.x - me.x) * (t.x - me.x) + (t.y - me.y) * (t.y - me.y)
            // 差不到一點點算一樣近，照上面的先後
            if let now = best, now.far <= far + 0.01 { continue }
            best = (x: t.x, y: t.y, far: far)
        }
        if let best {
            return (x: best.x, y: best.y, w: me.w)
        }
    }
    return (x: hx - sideX, y: me.y, w: me.w)
}
