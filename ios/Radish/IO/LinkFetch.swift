// 貼連結要連網的那一段。只做一件事：短網址（Google、Apple 地圖）看它轉去哪，只收轉址的 Location，不讀網頁內容。
// 不帶 cookie、不留快取；只准 https，每一次轉址都重新檢查網域（RadishCore/PlaceLink.swift 的 linkFollows、linkHop），最多跟 4 次、10 秒。
// LinkPaste 是貼上之後的狀態：讀到什麼、要講哪一句、Apple 地圖查到哪一筆。自己加一站（AddSheet）和住宿查位置（StayPick）共用。
// UI 測試（帶 -uitest）一律當成打不開，不連網。
import Foundation
import Observation

/// 短網址看完的結果
enum LinkTrace {
    case read(LinkRead)
    /// 沒有網路，還沒看
    case offline
    /// 打不開、逾時、轉到不該去的地方
    case failed
}

/// 全部加起來最多等幾秒
private let LINK_WAIT_S: TimeInterval = 10

/// 不讓系統自己跟轉址：每一次都停下來，由 followLink 檢查過才連下一個
private final class LinkHold: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

private func linkSession(_ hold: LinkHold) -> URLSession {
    let config: URLSessionConfiguration = URLSessionConfiguration.ephemeral
    config.httpShouldSetCookies = false
    config.httpCookieAcceptPolicy = .never
    config.httpCookieStorage = nil
    config.urlCache = nil
    config.urlCredentialStorage = nil
    config.timeoutIntervalForResource = LINK_WAIT_S
    return URLSession(configuration: config, delegate: hold, delegateQueue: nil)
}

/// 短網址轉去哪。ask 是 LinkRead.ask
@MainActor
func followLink(_ ask: String) async -> LinkTrace {
    #if DEBUG
        if MapFake.testing { return LinkTrace.failed }
    #endif
    if !NetWatch.shared.online { return LinkTrace.offline }
    let hold: LinkHold = LinkHold()
    let session: URLSession = linkSession(hold)
    defer { session.invalidateAndCancel() }
    let deadline: Date = Date().addingTimeInterval(LINK_WAIT_S)
    var now: String = ask
    for count in 1...LINK_HOPS_MAX {
        let left: TimeInterval = deadline.timeIntervalSinceNow
        if left <= 0 || Task.isCancelled { return LinkTrace.failed }
        // 檢查用的網域要跟真的會連的一樣
        guard linkFollows(now), let url = URL(string: now), url.host?.lowercased() == linkHost(now) else {
            return LinkTrace.failed
        }
        var request: URLRequest = URLRequest(
            url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: left)
        request.httpShouldHandleCookies = false
        let answer: URLResponse
        do {
            // bytes 收到標頭就回來，內容不讀，馬上取消
            let got: (URLSession.AsyncBytes, URLResponse) = try await session.bytes(
                for: request, delegate: hold)
            got.0.task.cancel()
            answer = got.1
        } catch {
            return LinkTrace.failed
        }
        guard let http = answer as? HTTPURLResponse, (300..<400).contains(http.statusCode),
            let to = http.value(forHTTPHeaderField: "Location")
        else { return LinkTrace.failed }
        switch linkHop(to, from: now, count: count) {
        case .done(let read): return LinkTrace.read(read)
        case .go(let next): now = next
        case .stop: return LinkTrace.failed
        }
    }
    return LinkTrace.failed
}

/// Apple 地圖查到的跟連結、地址的位置差這麼遠（公里）以上，就當成查錯家，不列出來
private let LINK_SAME_KM: Double = 1
/// 自己一個字一個字打網址的，停這麼久（秒）才開始看，免得打到一半就被收走
private let LINK_TYPING_S: TimeInterval = 2
/// 打字框一次多這麼多個字以上，當成貼上的（打字一次只多一兩個）
let LINK_PASTE_JUMP: Int = 8

/// 貼上連結之後的狀態。畫面看 reading、line、link，候選看 found、spot
@MainActor
@Observable
final class LinkPaste {
    /// 正在看這個連結是哪裡
    private(set) var reading: Bool = false
    /// 看完要跟使用者講的那句
    private(set) var line: String?
    /// 讀到的東西。沒貼連結是 nil
    private(set) var read: LinkRead?
    /// Apple 地圖查到的那一筆，要使用者點了才算
    @ObservationIgnored private var hit: AddFound?
    /// 有新的查詢結果就加一，讓畫面重畫
    private var round: Int = 0
    /// 幫忙填進打字框的字。使用者改掉之後，剛才查到的那一筆就不算
    @ObservationIgnored private var filled: String = ""
    @ObservationIgnored private var task: Task<Void, Never>?

    /// 要留在那一站上的連結
    var link: String? {
        return read?.link
    }

    /// 打字框現在是這個字時，Apple 地圖查到的那一筆
    func found(_ name: String) -> AddFound? {
        if round == 0 || name != filled { return nil }
        return hit
    }

    /// 連結自己給的位置，名字用打字框現在的字。Apple 地圖查到同名的就不用再列一次
    func spot(_ name: String) -> AddFound? {
        guard let read, let lat = read.lat, let lng = read.lng, !name.isEmpty else { return nil }
        if let same = found(name), linkSameName(same.name, name) { return nil }
        return AddFound(name: name, kr: read.kr ?? "", lat: lat, lng: lng, cat: .shop)
    }

    /// 打字框裡是連結（或 Naver、Kakao 的分享文字）。typing 是一個字一個字打的。
    /// 看完會叫 fill，把店名填進打字框，讀不到就填空的
    func take(
        _ text: String, typing: Bool, max: Int, stay: Bool = false, city: CityInfo = SEOUL_CITY,
        fill: @escaping @MainActor (String) -> Void
    ) {
        task?.cancel()
        clear()
        reading = true
        task = Task { @MainActor [weak self] in
            if typing {
                try? await Task.sleep(for: .seconds(LINK_TYPING_S))
            }
            if Task.isCancelled { return }
            await self?.run(text, max, stay, city, fill)
        }
    }

    /// 打字框改成一般的字了：還在看的那個連結不用看了。已經看完的留著
    func halt() {
        if !reading { return }
        task?.cancel()
        reading = false
    }

    /// 不留這個連結
    func drop() {
        task?.cancel()
        clear()
    }

    private func clear() {
        reading = false
        line = nil
        read = nil
        hit = nil
        filled = ""
    }

    private func run(
        _ text: String, _ max: Int, _ stay: Bool, _ city: CityInfo, _ fill: @MainActor (String) -> Void
    ) async {
        guard var got = readShared(text) else {
            reading = false
            return
        }
        var said: String? = nil
        if got.name == nil && got.lat == nil, let ask = got.ask {
            let trace: LinkTrace = await followLink(ask)
            if Task.isCancelled { return }
            switch trace {
            case .read(let far):
                // 留下來的還是使用者貼的那個短網址
                let pasted: String? = got.link
                got = far
                got.link = pasted
            case .offline:
                said = LINK_OFFLINE_TEXT
            case .failed:
                said = linkBadText(stay: stay, city: city)
            }
        }
        if let lat = got.lat, let lng = got.lng, !linkInCity(city, lat, lng) {
            // 這個城市以外的不收，連結也不留
            clear()
            line = cityFarText(city)
            fill("")
            return
        }
        let name: String = String(linkTitle(got).prefix(max)).trimmingCharacters(in: .whitespacesAndNewlines)
        read = got
        filled = name
        line = said ?? linkLine(got, stay: stay, city: city)
        reading = false
        fill(name)
        if !name.isEmpty {
            await look(got, city)
        }
    }

    /// 拿讀到的名字問 Apple 地圖。有位置或地址的，只收在那附近的
    private func look(_ got: LinkRead, _ city: CityInfo) async {
        var pin: (lat: Double, lng: Double)? = nil
        var near: (lat: Double, lng: Double)? = nil
        if let lat = got.lat, let lng = got.lng {
            pin = (lat: lat, lng: lng)
        } else if let lat = got.nearLat, let lng = got.nearLng {
            near = (lat: lat, lng: lng)
        }
        var byAddress: AddFound? = nil
        if pin == nil, let kr = got.kr, case .found(let place) = await lookupPlace(kr, near: nil, city: city) {
            byAddress = place
            pin = (lat: place.lat, lng: place.lng)
        }
        for query in linkQueries(got) {
            if Task.isCancelled { return }
            guard case .found(let place) = await lookupPlace(query, near: pin ?? near, city: city) else { continue }
            if let pin, linkKm(pin, (lat: place.lat, lng: place.lng)) > LINK_SAME_KM { continue }
            show(place)
            return
        }
        // 店名查不到，地址查得到：用地址的位置，名字還是店名
        if let byAddress, let kr = got.kr {
            show(AddFound(name: filled, kr: kr, lat: byAddress.lat, lng: byAddress.lng, cat: byAddress.cat))
        }
    }

    private func show(_ place: AddFound) {
        if Task.isCancelled { return }
        hit = place
        round += 1
    }
}
