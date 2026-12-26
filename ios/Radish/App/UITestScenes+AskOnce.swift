// UI 測試的假 AI：請 AI 給候選的四種（App/AppStore+AskOnce.swift）共用的收送，還有重排一天、下雨、附近三種的回話。
//   -uitest-ai swap、day、rain、nearby   各回一份能用的；後面加 -none（例：day-none）是有回話、ops 是空的
//   換一站（swap）的內容在 UITestScenes+SwapAsk.swift
// day、rain、nearby 要配 -uitest-dest endpoint：照送來的欄位（行程、在看第幾天）組回話，另外兩種地方送的是整段提示詞，讀不出來，會回空的。
//   day      在看的那天：第一個沒鎖住的站 move 到當天最後一個能排的時段；其他沒鎖住的不提（app 要拿掉）；
//            第一個能排的時段 add 一個、最後一個能排的時段再 add 一個；另外故意多一個排在別天的 add、一個 remove，app 都要丟掉
//   rain     在看的那天、訊息裡寫了 [代號] 而且沒鎖住的站，各給一個 replace。東京第一個給的是室內的，最後多一個公園散步的，app 要丟掉
//   nearby   三個 add，第三個沒有座標；day、part 亂填的（第 1 天上午），app 不能照它排
// 首爾（city 的名字是首爾，或沒送 city）的候選寫代號，從送來的 candidates 裡挑；最後一個是清單裡沒有的地方。
// 在看第幾天讀 looking.day，所以 AskJob.look 要給 .day(第幾天)
#if DEBUG
    import Foundation

    extension UITestAIProtocol {
        /// 這個 -uitest-ai 是不是請 AI 給候選的那幾種
        static func isAskOnce(_ mode: String) -> Bool {
            let kind: String = mode.components(separatedBy: "-").first ?? ""
            return ["swap", "day", "rain", "nearby"].contains(kind)
        }

        func startAskOnce(_ mode: String) {
            guard let url = request.url,
                let response = HTTPURLResponse(
                    url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                    headerFields: ["Content-Type": "application/json"])
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            let sent: Data = UITestAIProtocol.askBody(request)
            var ops: [[String: Any]] = []
            switch mode {
            case "swap": ops = UITestAIProtocol.swapOps(String(decoding: sent, as: UTF8.self))
            case "day": ops = UITestAIProtocol.dayOps(sent)
            case "rain": ops = UITestAIProtocol.rainOps(sent)
            case "nearby": ops = UITestAIProtocol.nearbyOps(sent)
            default: break
            }
            let brain: [String: Any] = ["reply": "找好了，你看一下。", "ops": ops]
            var body: Data = UITestAIProtocol.askJSON(brain)
            if url.host == "api.anthropic.com" {
                let block: [String: Any] = ["type": "text", "text": String(decoding: body, as: UTF8.self)]
                let content: [[String: Any]] = [block]
                body = UITestAIProtocol.askJSON(["stop_reason": "end_turn", "content": content])
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        }

        /* ---------- 三種的回話 ---------- */

        private static func dayOps(_ sent: Data) -> [[String: Any]] {
            guard let ask = AskSeen(sent), let first = ask.parts.first, let last = ask.parts.last else { return [] }
            var out: [[String: Any]] = []
            if let stop = ask.free.first {
                out.append(["op": "move", "id": stop, "day": ask.day, "part": last])
            }
            let fresh: [[String: Any]] = ask.places(2)
            if fresh.count == 2 {
                out.append(add(fresh[0], ask.day, first))
                out.append(add(fresh[1], ask.day, last))
            }
            let away: [String: Any] = place("別天的地方", "別の日", "sight", 35.70, 139.77)
            out.append(add(["place": away], ask.day == 1 ? 2 : ask.day - 1, "pm"))
            if let stop = ask.free.last { out.append(["op": "remove", "id": stop]) }
            return out
        }

        private static func rainOps(_ sent: Data) -> [[String: Any]] {
            guard let ask = AskSeen(sent) else { return [] }
            let stops: [String] = ask.free.filter { (id: String) -> Bool in ask.message.contains("[\(id)]") }
            var out: [[String: Any]] = []
            for (i, spot) in ask.places(stops.count, indoor: true).enumerated() {
                out.append(["op": "replace", "id": stops[i], "with": spot["id"] ?? spot["place"] ?? ""])
            }
            if let stop = stops.first {
                let park: [String: Any] = place("測試用的公園", "テスト公園", "nature", 35.71, 139.78)
                out.append(["op": "replace", "id": stop, "with": park])
            }
            return out
        }

        private static func nearbyOps(_ sent: Data) -> [[String: Any]] {
            guard let ask = AskSeen(sent) else { return [] }
            var out: [[String: Any]] = ask.places(2).map { (spot: [String: Any]) -> [String: Any] in
                return add(spot, 1, "am")
            }
            let blank: [String: Any] = [
                "n": "測試用的喫茶店", "kr": "テスト喫茶", "c": "cafe", "s": "S", "tip": "去之前查一下有沒有開",
            ]
            out.append(add(["place": blank], 1, "am"))
            return out
        }

        private static func add(_ spot: [String: Any], _ day: Int, _ part: String) -> [String: Any] {
            var out: [String: Any] = spot
            out["op"] = "add"
            out["day"] = day
            out["part"] = part
            return out
        }

        fileprivate static func place(
            _ n: String, _ kr: String, _ c: String, _ lat: Double, _ lng: Double
        ) -> [String: Any] {
            return ["n": n, "kr": kr, "c": c, "s": "S", "tip": "去之前查一下開放時間", "lat": lat, "lng": lng]
        }

        /* ---------- 收送 ---------- */

        private static func askJSON(_ obj: [String: Any]) -> Data {
            let data: Data? = try? JSONSerialization.data(withJSONObject: obj, options: [])
            return data ?? Data("{}".utf8)
        }

        /// 進了 URLProtocol 的請求，內容會變成 httpBodyStream
        private static func askBody(_ request: URLRequest) -> Data {
            if let body = request.httpBody { return body }
            guard let stream = request.httpBodyStream else { return Data() }
            var out: Data = Data()
            var chunk: [UInt8] = [UInt8](repeating: 0, count: 4096)
            stream.open()
            defer { stream.close() }
            while true {
                let count: Int = stream.read(&chunk, maxLength: chunk.count)
                if count <= 0 { break }
                out.append(contentsOf: chunk[0..<count])
            }
            return out
        }
    }

    /// 送來的欄位（RadishCore/Server.swift 的 serverChatInput）裡，假的 AI 用得到的
    private struct AskSeen {
        let message: String
        /// 在看第幾天
        let day: Int
        /// 那天能排的時段：am、pm、eve，照順序
        let parts: [String]
        /// 那天可以動的站的代號：沒鎖住、沒去過、不是住的地方
        let free: [String]
        let seoul: Bool
        /// 首爾候選的代號，休館那幾個不拿
        let codes: [String]

        init?(_ sent: Data) {
            guard let obj = try? JSONSerialization.jsonObject(with: sent, options: []),
                let body = obj as? [String: Any], let input = body["input"] as? [String: Any],
                let trip = input["trip"] as? [String: Any], let looking = input["looking"] as? [String: Any],
                let day = looking["day"] as? Int
            else { return nil }
            message = input["message"] as? String ?? ""
            self.day = day
            // 每個城市都會送 city，首爾也是。看名字，不看有沒有這一欄
            let city: [String: Any]? = trip["city"] as? [String: Any]
            seoul = city == nil || city?["name"] as? String == SEOUL_CITY.name
            var parts: [String] = []
            var free: [String] = []
            for slot in trip["slots"] as? [[String: Any]] ?? [] {
                guard slot["day"] as? Int == day, slot["off"] == nil, let part = slot["part"] as? String else { continue }
                parts.append(part)
                for item in slot["items"] as? [[String: Any]] ?? [] {
                    guard let id = item["id"] as? String, item["locked"] == nil, item["pulled"] == nil, item["stay"] == nil
                    else { continue }
                    free.append(id)
                }
            }
            self.parts = parts
            self.free = free
            codes = (input["candidates"] as? [[String: Any]] ?? []).compactMap { (c: [String: Any]) -> String? in
                let shut: String = c["closed"] as? String ?? ""
                return shut.contains("不開") ? nil : c["id"] as? String
            }
        }

        /// 給 count 個地方，寫成 add 的樣子：["id": 代號] 或 ["place": 物件]。indoor 是要在室內的
        func places(_ count: Int, indoor: Bool = false) -> [[String: Any]] {
            var out: [[String: Any]] = []
            if seoul {
                // 資料包裡在室內、不用先訂的幾個（RainSwap.swift 的 RAIN_INDOOR）
                let inside: Set<String> = ["p1", "p15a", "p27", "p31", "p37", "p39", "p41", "p44", "p45"]
                let picks: [String] = indoor ? codes.filter { (id: String) -> Bool in inside.contains(id) } : codes
                out = picks.prefix(max(0, count - 1)).map { (id: String) -> [String: Any] in ["id": id] }
                out.append([
                    "place": UITestAIProtocol.place("測試用的展覽館", "테스트 전시관", "art", 37.5663, 126.9779)
                ])
            } else {
                out = [
                    ["place": UITestAIProtocol.place("東京國立博物館", "東京国立博物館", "art", 35.7188, 139.7765)],
                    ["place": UITestAIProtocol.place("墨田水族館", "すみだ水族館", "fun", 35.7101, 139.8107)],
                    ["place": UITestAIProtocol.place("國立科學博物館", "国立科学博物館", "art", 35.7163, 139.7764)],
                ]
            }
            return Array(out.prefix(max(0, count)))
        }
    }
#endif
