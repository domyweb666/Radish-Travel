// 貼連結加地點：從使用者貼的那段字讀出店名、韓文地址、位置。這個檔只看字，不連網（連網的在 Radish/IO/LinkFetch.swift）。
// 規則照 docs/競品研究-2026-12-22/10-貼連結解析.md 的實測：
// 1. Naver、Kakao 的分享文字本來就有店名和韓文地址，直接切。它們的店家頁 robots.txt 不准自動讀，不去開。
// 2. Google 店的位置只認網址裡的 !3d!4d 和 q=緯度,經度。@ 後面是畫面中心，最多差幾公里，只能當查 Apple 地圖的附近範圍。
// 3. 短網址只看它轉去哪（linkHop 決定下一步），不讀網頁內容。
// 貼別處排好的行程（包 6）也用 firstLink、readLink。
// 最下面是住宿：查到位置之後算哪一帶、改了哪一帶位置還留不留。
import Foundation

/* ---------- 型別 ---------- */

enum LinkSite: String, Sendable {
    case google, naver, kakao, apple, booking, agoda, airbnb, instagram, threads, other
}

/// 讀到的東西要多講一句的
enum LinkHint: String, Sendable {
    /// 名字是從訂房網站的網址猜的，可能是舊名
    case guessed
    /// 指的是一整區（例：江南區），沒有指到某一家店
    case area
    /// 分享的是一份清單，不是一家店
    case list
}

/// 從連結或分享文字讀到的。讀不到的欄位是 nil
struct LinkRead: Hashable, Sendable {
    var site: LinkSite
    /// 店名。Google 手機版分享的是「店名, 地址」一整串，要拿來查就用 linkQueries，要顯示就用 linkTitle
    var name: String? = nil
    /// 韓文地址
    var kr: String? = nil
    /// 店的位置。還沒檢查在不在這趟的城市附近，用之前先問 linkInCity
    var lat: Double? = nil
    var lng: Double? = nil
    /// 畫面中心（Google 的 @）。只能當附近範圍，不能存成地點
    var nearLat: Double? = nil
    var nearLng: Double? = nil
    /// Naver、Kakao 的店家編號，Apple 的地點編號
    var code: String? = nil
    var hint: LinkHint? = nil
    /// 是短網址，要連出去看它轉到哪。不用連就是 nil
    var ask: String? = nil
    /// 使用者貼的那個連結，追蹤參數拿掉了，可以直接存進 Stop.link。沒有連結是 nil
    var link: String? = nil
}

/// 短網址轉了一次之後怎麼辦
enum LinkHop: Hashable, Sendable {
    /// 讀得到東西了，不用再連
    case done(LinkRead)
    /// 還沒讀到，再看這個網址轉去哪
    case go(String)
    /// 不能再跟：轉到名單外的網域、轉太多次、網址不安全
    case stop
}

/// 短網址最多跟幾次
let LINK_HOPS_MAX: Int = 4
/// 離首爾市廳直線這麼遠（公里）以內才收，跟 AppleMap.swift 的 SEOUL_REACH_M 一樣
let LINK_SEOUL_KM: Double = 60
/// 一段字最多看前面幾個字
private let LINK_TEXT_MAX: Int = 4_000

/* ---------- 正規表示式和網址的小工具 ---------- */

/// 第一個符合的地方：每一組在 text 裡的範圍（第 0 個是整段），沒抓到的那一組是 nil
private func linkFind(_ pattern: String, _ text: String) -> [Range<String.Index>?]? {
    guard let rx = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
    let full: NSRange = NSRange(text.startIndex..<text.endIndex, in: text)
    guard let m = rx.firstMatch(in: text, options: [], range: full) else { return nil }
    var out: [Range<String.Index>?] = []
    for i in 0..<m.numberOfRanges {
        let r: NSRange = m.range(at: i)
        out.append(r.location == NSNotFound ? nil : Range(r, in: text))
    }
    return out
}

/// 第一個符合的地方，第 i 組抓到的字
private func linkGroup(_ pattern: String, _ text: String, _ i: Int) -> String? {
    guard let found = linkFind(pattern, text), i < found.count, let r = found[i] else { return nil }
    return String(text[r])
}

private func linkHas(_ pattern: String, _ text: String) -> Bool {
    return linkFind(pattern, text) != nil
}

/// 前後和中間多的空白收成一個
private func linkTidy(_ text: String) -> String {
    let bits: [String] = text.components(separatedBy: .whitespacesAndNewlines)
    return bits.filter { (x: String) -> Bool in !x.isEmpty }.joined(separator: " ")
}

/// 網址裡的一段字變回人看得懂的：+ 是空白，%XX 解開
private func linkText(_ raw: String) -> String {
    let spaced: String = raw.replacingOccurrences(of: "+", with: " ")
    return linkTidy(spaced.removingPercentEncoding ?? spaced)
}

/// 網址裡本來就能放的字。其他的（韓文、中文、|）先轉成 %XX 再拆，免得拆不開
private let LINK_LEGAL: CharacterSet = CharacterSet(
    charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~:/?#@!$&'()*+,;=%")

private func linkEncoded(_ url: String) -> String {
    return url.addingPercentEncoding(withAllowedCharacters: LINK_LEGAL) ?? url
}

private func linkParts(_ url: String) -> URLComponents? {
    return URLComponents(string: linkEncoded(url))
}

/// 網址的網域，一律小寫。拆不開是 nil
func linkHost(_ url: String) -> String? {
    guard let host = linkParts(url)?.host?.lowercased(), !host.isEmpty else { return nil }
    return host
}

/// 是這個網域，或它底下的
private func linkUnder(_ host: String, _ root: String) -> Bool {
    return host == root || host.hasSuffix("." + root)
}

private func linkQuery(_ parts: URLComponents) -> [(key: String, value: String)] {
    var out: [(key: String, value: String)] = []
    let raw: String = parts.percentEncodedQuery ?? ""
    for bit in raw.components(separatedBy: "&") {
        guard !bit.isEmpty else { continue }
        if let at = bit.firstIndex(of: "=") {
            let key: String = String(bit[..<at]).lowercased()
            out.append((key: key, value: linkText(String(bit[bit.index(after: at)...]))))
        } else {
            out.append((key: bit.lowercased(), value: ""))
        }
    }
    return out
}

/// 這個參數的值。沒有、是空的都是 nil
private func linkValue(_ query: [(key: String, value: String)], _ key: String) -> String? {
    for item in query where item.key == key && !item.value.isEmpty {
        return item.value
    }
    return nil
}

private func linkCoord(_ lat: String?, _ lng: String?) -> (lat: Double, lng: Double)? {
    guard let a = lat, let b = lng, let y = Double(a), let x = Double(b) else { return nil }
    if abs(y) > 90 || abs(x) > 180 { return nil }
    return (lat: y, lng: x)
}

/// 整段字就是一組座標：「37.5,126.9」「loc:37.5, 126.9 (地址)」。不是座標回 nil
private func linkPoint(_ text: String) -> (lat: Double, lng: Double, note: String?)? {
    let pattern: String =
        #"^(?:loc:)?\s*(-?\d{1,3}(?:\.\d+)?)\s*,\s*\+?(-?\d{1,3}(?:\.\d+)?)(?:\s*\((.*)\))?\s*$"#
    guard let spot = linkCoord(linkGroup(pattern, text, 1), linkGroup(pattern, text, 2)) else { return nil }
    let note: String? = linkGroup(pattern, text, 3).map { (x: String) -> String in linkTidy(x) }
    return (lat: spot.lat, lng: spot.lng, note: note)
}

private func linkHangul(_ text: String) -> Bool {
    return linkHas(#"[\uAC00-\uD7A3]"#, text)
}

/* ---------- 從一段字裡挑出連結 ---------- */

/// 一個網址。中文不算網址的字，緊接在後面的中文不會被一起吃進去；韓文算（KakaoMap 的網址會直接放韓文店名）
private let LINK_URL: String =
    #"(?i:https?)://(?:[A-Za-z0-9-]+\.)+[A-Za-z]{2,}(?::\d+)?(?:[/?#][!#-;=?-~\uAC00-\uD7A3]*)?"#

/// 一段字裡的第一個網址（http 或 https），原樣給，追蹤參數還在。沒有就是 nil
func firstLink(_ text: String) -> String? {
    guard let raw = linkGroup(LINK_URL, String(text.prefix(LINK_TEXT_MAX)), 0) else { return nil }
    var url: String = raw
    // 句尾的標點、多出來的右括號不是網址的
    while let last = url.last {
        if ".,;:!?'".contains(last) {
            url.removeLast()
            continue
        }
        let opens: Int = url.filter { (c: Character) -> Bool in c == "(" }.count
        let closes: Int = url.filter { (c: Character) -> Bool in c == ")" }.count
        if last == ")" && closes > opens {
            url.removeLast()
            continue
        }
        break
    }
    // 手機鍵盤會把開頭變大寫（Https://）
    guard let mark = url.range(of: "://") else { return nil }
    return url[..<mark.lowerBound].lowercased() + String(url[mark.lowerBound...])
}

/// 拿掉追蹤用的參數（utm_、igsh、fbclid、gclid、si），其他原樣
func cleanLink(_ url: String) -> String {
    var body: String = url
    var tail: String = ""
    if let at = url.firstIndex(of: "#") {
        body = String(url[..<at])
        tail = String(url[at...])
    }
    guard let mark = body.firstIndex(of: "?") else { return url }
    let drop: Set<String> = ["igsh", "igshid", "fbclid", "gclid", "si"]
    let bits: [String] = String(body[body.index(after: mark)...]).components(separatedBy: "&")
    let keep: [String] = bits.filter { (bit: String) -> Bool in
        let key: String = (bit.components(separatedBy: "=").first ?? "").lowercased()
        return !key.isEmpty && !key.hasPrefix("utm_") && !drop.contains(key)
    }
    let head: String = String(body[..<mark])
    return head + (keep.isEmpty ? "" : "?" + keep.joined(separator: "&")) + tail
}

/* ---------- 可不可以連 ---------- */

/// 可以連出去的網址：只准 https 和一般網域。帶帳號、IP、localhost、.local 這類都不准。每次轉址都要重新問一次
func linkAllowed(_ url: String) -> Bool {
    guard let parts = linkParts(url), parts.scheme?.lowercased() == "https" else { return false }
    if parts.user != nil || parts.password != nil { return false }
    if let port = parts.port, port != 443 { return false }
    guard let host = parts.host?.lowercased() else { return false }
    // 最後一段要是字母開頭：127.0.0.1、0x7f.1 這種不會過；沒有點的（localhost）也不會過
    if !linkHas(#"^(?:[a-z0-9-]+\.)+[a-z][a-z0-9-]+$"#, host) { return false }
    let inside: [String] = [".local", ".localhost", ".internal", ".lan", ".home", ".arpa"]
    return !inside.contains { (tail: String) -> Bool in host.hasSuffix(tail) }
}

private let GOOGLE_HOST: String = #"^(?:www\.|maps\.)?google\.(?:com|[a-z]{2}|com?\.[a-z]{2})$"#

/// 短網址只連這幾個網域，看它轉去哪。Naver、Kakao 的短網址轉完只剩編號，連了也沒用，所以不在裡面
func linkFollows(_ url: String) -> Bool {
    guard linkAllowed(url), let host = linkHost(url) else { return false }
    let names: Set<String> = ["maps.app.goo.gl", "goo.gl", "maps.apple", "maps.apple.com"]
    return names.contains(host) || linkHas(GOOGLE_HOST, host)
}

/* ---------- 讀網址 ---------- */

private func linkSite(_ host: String, _ path: String) -> LinkSite {
    let maps: Bool = path == "/maps" || path.hasPrefix("/maps/")
    if host == "maps.app.goo.gl" || (host == "goo.gl" && maps) { return .google }
    if linkHas(GOOGLE_HOST, host) && (maps || host.hasPrefix("maps.")) { return .google }
    if host == "maps.apple" || host == "maps.apple.com" { return .apple }
    if host == "naver.me" || linkUnder(host, "map.naver.com") || linkUnder(host, "place.naver.com") { return .naver }
    if host == "kko.to" || linkUnder(host, "map.kakao.com") { return .kakao }
    if linkUnder(host, "booking.com") { return .booking }
    if linkUnder(host, "agoda.com") { return .agoda }
    if linkHas(#"^(?:[a-z]+\.)?airbnb\.(?:com|[a-z]{2}|com?\.[a-z]{2})$"#, host) { return .airbnb }
    if linkUnder(host, "instagram.com") { return .instagram }
    if linkUnder(host, "threads.net") || linkUnder(host, "threads.com") { return .threads }
    return .other
}

/// 只看網址，不連網。讀不到名字、位置的欄位是 nil；短網址會有 ask
func readLink(_ url: String) -> LinkRead {
    guard let parts = linkParts(url), let host = parts.host?.lowercased() else {
        return LinkRead(site: .other, link: cleanLink(url))
    }
    let path: String = parts.percentEncodedPath
    let query: [(key: String, value: String)] = linkQuery(parts)
    let whole: String = linkEncoded(url)
    var r: LinkRead = LinkRead(site: linkSite(host, path), link: cleanLink(url))
    switch r.site {
    case .google:
        if host == "maps.app.goo.gl" || host == "goo.gl" {
            r.ask = linkAsk(url)
        } else {
            readGoogle(&r, path, query)
        }
    case .apple:
        if host == "maps.apple" || path.hasPrefix("/p/") {
            r.ask = linkAsk(url)
        } else {
            readApple(&r, path, query)
        }
    case .naver:
        r.code = linkGroup(#"(?:map\.naver\.com/.*?/place/|place\.naver\.com/[a-z]+/|[?&]pinId=)(\d+)"#, whole, 1)
    case .kakao:
        readKakao(&r, whole)
    case .booking:
        linkGuess(&r, linkGroup(#"^/hotel/[a-z]{2}/([^./?]+)"#, path, 1))
    case .agoda:
        linkGuess(&r, linkGroup(#"^/(?:[a-z]{2}-[a-z]{2}/)?([^/]+)/hotel/[a-z-]+-[a-z]{2}\.html"#, path, 1))
    case .airbnb, .instagram, .threads, .other:
        break
    }
    return r
}

/// 要連出去看的短網址。貼的是 http 就改用 https 連
private func linkAsk(_ url: String) -> String? {
    var safe: String = url
    if safe.lowercased().hasPrefix("http://") {
        safe = "https://" + String(safe.dropFirst("http://".count))
    }
    return linkFollows(safe) ? safe : nil
}

/// 名字的那段字：是座標就當位置，是手動放的圖釘（37°34'…）就沒有名字
private func linkName(_ r: inout LinkRead, _ text: String) {
    if text.isEmpty || text.lowercased().hasPrefix("place_id:") { return }
    if let spot = linkPoint(text) {
        r.lat = spot.lat
        r.lng = spot.lng
        if let note = spot.note, linkHangul(note) { r.kr = note }
        return
    }
    if linkHas(#"^\d{1,3}°"#, text) { return }
    r.name = text
    if linkHas(#"(?i)^[^,]+(?:\bdistrict|-gu|-dong)\s*,\s*seoul"#, text)
        || linkHas(#"^(?:대한민국\s+)?서울(?:특별시)?\s+\S+(?:구|동)$"#, text)
    {
        r.hint = .area
    }
}

private func readGoogle(_ r: inout LinkRead, _ path: String, _ query: [(key: String, value: String)]) {
    // 路線裡有好幾個點，不知道是哪一個
    if path.hasPrefix("/maps/dir") { return }
    let plain: String = path.replacingOccurrences(of: "%21", with: "!")
    if let raw = linkGroup(#"/maps/(?:place|search)/([^/@?]+)"#, plain, 1) {
        linkName(&r, linkText(raw))
    }
    if let spot = linkOnlyPin(plain) {
        r.lat = spot.lat
        r.lng = spot.lng
    }
    let center: String = #"/@(-?\d{1,3}(?:\.\d+)?),(-?\d{1,3}(?:\.\d+)?)"#
    if let near = linkCoord(linkGroup(center, plain, 1), linkGroup(center, plain, 2)) {
        r.nearLat = near.lat
        r.nearLng = near.lng
    }
    if r.name == nil && r.lat == nil, let text = linkValue(query, "q") ?? linkValue(query, "query") {
        linkName(&r, text)
    }
}

/// 網址裡的 !3d緯度!4d經度。出現兩組不一樣的就不猜，回 nil
private func linkOnlyPin(_ path: String) -> (lat: Double, lng: Double)? {
    let pattern: String = #"!3d(-?\d{1,3}(?:\.\d+)?)!4d(-?\d{1,3}(?:\.\d+)?)"#
    var rest: String = path
    var seen: (lat: Double, lng: Double)? = nil
    while let found = linkFind(pattern, rest), found.count == 3,
        let whole = found[0], let a = found[1], let b = found[2]
    {
        if let spot = linkCoord(String(rest[a]), String(rest[b])) {
            if let old = seen, old.lat != spot.lat || old.lng != spot.lng { return nil }
            seen = spot
        }
        rest = String(rest[whole.upperBound...])
    }
    return seen
}

private func readApple(_ r: inout LinkRead, _ path: String, _ query: [(key: String, value: String)]) {
    // frame 只是畫面中心；daddr 是路線
    if path.hasPrefix("/frame") || linkValue(query, "daddr") != nil { return }
    r.code = linkValue(query, "place-id")
    if let text = linkValue(query, "name") ?? linkValue(query, "q") {
        linkName(&r, text)
    }
    if let text = linkValue(query, "coordinate") ?? linkValue(query, "ll"), let spot = linkPoint(text) {
        r.lat = spot.lat
        r.lng = spot.lng
    }
    if let address = linkValue(query, "address") {
        if linkHangul(address) { r.kr = address }
        if r.name == nil && r.lat == nil { r.name = address }
    }
}

private func readKakao(_ r: inout LinkRead, _ whole: String) {
    // 名字加座標的那種要先試：/link/map/名字,緯度,經度
    let named: String = #"/link/(?:map|to)/([^,/?]+),(-?\d{1,3}(?:\.\d+)?),(-?\d{1,3}(?:\.\d+)?)"#
    if let raw = linkGroup(named, whole, 1),
        let spot = linkCoord(linkGroup(named, whole, 2), linkGroup(named, whole, 3))
    {
        r.name = linkText(raw)
        r.lat = spot.lat
        r.lng = spot.lng
        return
    }
    r.code = linkGroup(
        #"(?:place\.map\.kakao\.com(?::\d+)?/(?:m/)?|[?&](?:itemId|id)=|/link/(?:map|to)/)(\d+)"#, whole, 1)
}

/// 訂房網站網址裡的英文代稱，當成猜的名字
private func linkGuess(_ r: inout LinkRead, _ slug: String?) {
    guard let slug else { return }
    let name: String = linkText(slug.replacingOccurrences(of: "-", with: " "))
    if name.isEmpty { return }
    r.name = name
    r.hint = .guessed
}

/* ---------- 讀分享文字 ---------- */

/// Naver、Kakao 分享文字的開頭。韓文的照實測報告；英文、中文版的沒有真機看過，先一起認
private let LINK_MARK: String =
    #"\[(?:네이버 ?지도|네이버 플레이스|카카오맵|지도|(?i:NAVER) ?(?i:Map|地圖)|(?i:Kakao) ?(?i:Map))\]"#

private let LINK_REGION: String =
    "(?:서울|인천|경기|강원|부산|대구|대전|광주|울산|제주|충북|충남|전북|전남|경북|경남)(?:특별자치도|특별시|광역시|도)?"

/// 從「서울 종로구 …」那裡切開：前面的字、地址。沒有地址回 nil
private func linkAddress(_ line: String) -> (head: String, kr: String)? {
    let body: String = #"("# + LINK_REGION + #"\s+[^\s]+(?:구|시|군)\s+\S.*)$"#
    // 先要求前面是空白或開頭；貼進單行的框時換行可能被吃掉，黏在店名後面的再試一次
    for pattern in [#"(?:^|\s)"# + body, body] {
        guard let found = linkFind(pattern, line), found.count == 2, let r = found[1] else { continue }
        return (head: linkTidy(String(line[..<r.lowerBound])), kr: linkTidy(String(line[r])))
    }
    return nil
}

/// 有 [네이버지도] 這種開頭的分享文字，切出店名和地址。沒有那種開頭就不猜，回 nil
private func readMarked(_ text: String) -> LinkRead? {
    guard let found = linkFind(LINK_MARK, text), let mark = found[0] else { return nil }
    let rest: String = String(text[mark.upperBound...])
        .replacingOccurrences(of: LINK_URL, with: "\n", options: .regularExpression)
    let lines: [String] = rest.components(separatedBy: .newlines)
        .map { (x: String) -> String in linkTidy(x) }
        .filter { (x: String) -> Bool in !x.isEmpty }
    guard let first = lines.first else { return nil }
    let tag: String = text[mark].lowercased()
    var r: LinkRead = LinkRead(site: .other)
    if tag.contains("네이버") || tag.contains("naver") { r.site = .naver }
    if tag.contains("카카오") || tag.contains("kakao") { r.site = .kakao }
    for (index, line) in lines.enumerated() {
        guard let cut = linkAddress(line) else { continue }
        r.kr = cut.kr
        let name: String = index == 0 ? cut.head : first
        r.name = name.isEmpty ? nil : name
        return r
    }
    // 沒有地址：可能是只有店名，也可能是一整份清單
    if linkHas(#"장소를|확인해 ?보세요|리스트|TOP ?\d|[!！]$"#, first) {
        r.hint = .list
    } else {
        r.name = first
    }
    return r
}

/// 使用者貼的一整段字：先讀分享文字，再讀網址。沒有連結也沒有分享文字的開頭，就是一般打的字，回 nil
func readShared(_ text: String) -> LinkRead? {
    let head: String = String(text.prefix(LINK_TEXT_MAX))
    let said: LinkRead? = readMarked(head)
    guard let url = firstLink(head) else { return said }
    var r: LinkRead = readLink(url)
    guard let said else { return r }
    if said.hint == .list {
        r.name = nil
        r.hint = .list
        return r
    }
    if let name = said.name { r.name = name }
    if let kr = said.kr { r.kr = kr }
    return r
}

/// 這段字要不要當成連結處理（有網址，或有分享文字的開頭）
func holdsLink(_ text: String) -> Bool {
    return readShared(text) != nil
}

/* ---------- 短網址轉到哪 ---------- */

/// 短網址轉了一次。location 是伺服器說的下一個網址，from 是剛剛連的，count 是第幾次轉（從 1 開始）
func linkHop(_ location: String, from: String, count: Int) -> LinkHop {
    guard let base = URL(string: linkEncoded(from)),
        let joined = URL(string: linkEncoded(location), relativeTo: base)
    else { return .stop }
    var next: String = joined.absoluteString
    // 歐盟網路會先轉到同意頁，原本要去的在 continue 裡。不連同意頁，直接看那個
    if linkHost(next) == "consent.google.com" {
        guard let parts = linkParts(next), let inside = linkValue(linkQuery(parts), "continue") else { return .stop }
        next = inside
    }
    if !linkAllowed(next) { return .stop }
    let read: LinkRead = readLink(next)
    switch read.site {
    case .google, .apple, .naver, .kakao:
        if read.name != nil || read.lat != nil || read.code != nil { return .done(read) }
    case .booking, .agoda, .airbnb, .instagram, .threads, .other:
        return .stop
    }
    if count >= LINK_HOPS_MAX || !linkFollows(next) { return .stop }
    return .go(next)
}

/* ---------- 讀到之後怎麼用 ---------- */

/// 兩點直線幾公里。km() 是直線加三成，除回去
func linkKm(_ a: (lat: Double, lng: Double), _ b: (lat: Double, lng: Double)) -> Double {
    let walk: Double? = km(GeoPt(lat: a.lat, lng: a.lng), GeoPt(lat: b.lat, lng: b.lng))
    return (walk ?? Double.infinity) / 1.3
}

/// 連結、地圖、AI 給的位置能不能用在這趟：是真的經緯度，也在這個城市附近
func linkInCity(_ c: CityInfo, _ lat: Double, _ lng: Double) -> Bool {
    if !lat.isFinite || !lng.isFinite || abs(lat) > 90 || abs(lng) > 180 { return false }
    if lat == 0 && lng == 0 { return false }
    return inCityReach(c, lat, lng)
}

/// 在不在首爾附近（離市廳 60 公里內）。只留給首爾的舊測試，其他地方問 linkInCity
func linkInSeoul(_ lat: Double, _ lng: Double) -> Bool {
    return linkKm((lat: 37.5665, lng: 126.9780), (lat: lat, lng: lng)) <= LINK_SEOUL_KM
}

/// Google 手機版的「店名, 地址」只留第一個逗號前面。其他原樣
private func linkFirstPiece(_ r: LinkRead) -> String? {
    guard let name = r.name else { return nil }
    if r.site != .google || r.lat != nil { return name }
    let piece: String = linkTidy(name.components(separatedBy: ",").first ?? name)
    return piece.isEmpty ? name : piece
}

/// 填進打字框的名字。只有韓文地址就先填地址去查；位置有了、只差名字的是空字串，讓使用者自己取
func linkTitle(_ r: LinkRead) -> String {
    if let name = linkFirstPiece(r) { return name }
    return r.lat == nil ? (r.kr ?? "") : ""
}

/// 拿去問 Apple 地圖的字，照順序試：整串、第一個逗號前面那段
func linkQueries(_ r: LinkRead) -> [String] {
    var out: [String] = []
    for text in [r.name, linkFirstPiece(r)] {
        guard let text, !text.isEmpty, !out.contains(text) else { continue }
        out.append(text)
    }
    return out
}

private func linkKey(_ text: String) -> String {
    return text.lowercased().filter { (c: Character) -> Bool in c.isLetter || c.isNumber }
}

/// 名字像不像同一家：去掉空白和標點，一個包著另一個
func linkSameName(_ a: String, _ b: String) -> Bool {
    let x: String = linkKey(a)
    let y: String = linkKey(b)
    if x.isEmpty || y.isEmpty { return false }
    return x.contains(y) || y.contains(x)
}

let LINK_FAR_TEXT: String = "這個地方不在首爾附近，這版只排首爾。"
let LINK_OFFLINE_TEXT: String = "現在沒有網路，先記名字，之後再查它在哪。"

/// 短網址打不開時講的那句
func linkBadText(stay: Bool = false, city: CityInfo = SEOUL_CITY) -> String {
    return "這個連結打不開。" + linkTail(stay, city)
}

private func linkTail(_ stay: Bool, _ city: CityInfo) -> String {
    if stay && !cityHasPack(city.key) { return "打上住的地方的名字或地址。" }
    return stay ? "打上住的地方的名字或韓文地址。" : "把店名打進來，連結會幫你留著。"
}

/// 讀完之後要跟使用者講的那句。名字、位置都清楚就是 nil。stay 是在查住宿
func linkLine(_ r: LinkRead, stay: Bool = false, city: CityInfo = SEOUL_CITY) -> String? {
    if let hint = r.hint {
        switch hint {
        case .list: return "這段看起來是一份清單，看不出是哪一家。" + linkTail(stay, city)
        case .guessed: return "名字是從網址猜的，可能是舊名，看一下對不對。"
        case .area: return "這個連結指的是一整區，沒有指到哪一家店。"
        }
    }
    if r.name != nil { return nil }
    if r.lat != nil {
        return stay
            ? "這個連結只有位置，沒有名字。打上住的地方的名字，就用連結的位置。" : "這個連結只有位置，沒有店名。打個名字，就用連結的位置。"
    }
    if r.kr != nil { return nil }
    switch r.site {
    case .naver, .kakao:
        let app: String = r.site == .naver ? "Naver" : "Kakao"
        return "\(app) 的連結看不到名字。回去按分享、複製整段貼過來，或" + linkTail(stay, city)
    case .google, .apple, .booking, .agoda:
        return "這個連結裡沒有名字。" + linkTail(stay, city)
    case .airbnb:
        return stay ? "Airbnb 的連結看不到在哪。把房東給的地址打進來。" : "這種連結看不出在哪。" + linkTail(false, city)
    case .instagram, .threads, .other:
        return stay ? "這種連結看不出是哪裡。" + linkTail(true, city) : "這種連結看不出是哪家店，" + linkTail(false, city)
    }
}

/// 自己加的站，位置是連結給的：為什麼排這一站要照實寫
let LINK_PLACED_WHY: String = "你自己加的・你貼的連結給的位置"

/// 用連結給的位置做成一站。沒有種類可以對，跟只記名字一樣算購物
func linkedStop(_ name: String, kr: String, lat: Double, lng: Double, link: String?) -> Stop {
    var it: Stop = placedStop(name, kr: kr, lat: lat, lng: lng, c: .shop)
    it.why = LINK_PLACED_WHY
    it.link = link
    return it
}

/// 自己加一站，位置是連結給的。排哪一格跟 addPlaced 同一套，只有「為什麼排這一站」不一樣
func addLinked(
    _ t: inout Trip, _ seeds: inout [Seed], _ name: String, kr: String, lat: Double, lng: Double,
    _ day: Int? = nil, _ now: TripNow? = nil, part: Part? = nil, link: String? = nil
) -> String {
    let had: Set<String> = usedIds(t)
    let kept: Set<String> = Set(seeds.map { (s: Seed) -> String in s.id })
    let message: String = addPlaced(
        &t, &seeds, name, kr: kr, lat: lat, lng: lng, c: .shop, day, now, part: part, link: link)
    for x in allItems(t) where !had.contains(x.it.id) {
        t.slots[x.si].items[x.ii].why = LINK_PLACED_WHY
    }
    // 這趟排不進去的會放到下次再來
    for i in seeds.indices where !kept.contains(seeds[i].id) {
        seeds[i].stop?.why = LINK_PLACED_WHY
    }
    return message
}

/* ---------- 住宿的位置 ---------- */

/// 離這個位置最近的是哪一帶（明洞、弘大、江南、東大門）
func nearestBase(_ lat: Double, _ lng: Double) -> BaseKey {
    var best: BaseKey = .C
    var bestKm: Double = Double.infinity
    for k in BaseKey.allCases {
        let h: HotelPt = HOTEL[need: k]
        let far: Double = linkKm((lat: lat, lng: lng), (lat: h.lat, lng: h.lng))
        if far < bestKm {
            best = k
            bestKm = far
        }
    }
    return best
}

/// 手動改了住哪一帶：位置跟新的那一帶對不起來，拿掉。點的是同一帶就留著
func stayAfterBase(_ spot: StaySpot?, from: BaseKey?, to: BaseKey?) -> StaySpot? {
    return from == to ? spot : nil
}

/// 住宿名稱改了或清空了，位置就不是這一家的，一起拿掉。只差空白、大小寫的不算改。
/// 名稱存的時候最多 STAY_NAME_MAX 個字，查到的名字比較長也照那麼長比
func stayAfterName(_ spot: StaySpot?, _ name: String) -> StaySpot? {
    guard let spot else { return nil }
    let typed: String = stayNameKey(name)
    if typed.isEmpty { return nil }
    return typed == stayNameKey(String(spot.name.prefix(STAY_NAME_MAX))) ? spot : nil
}
