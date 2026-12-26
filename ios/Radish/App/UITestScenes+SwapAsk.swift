// UI 測試的假 AI：沒有資料包的城市「換一個」（-uitest-ai swap、swap-none）。
//   swap       回三個換同一站的 replace：東京國立博物館、合羽橋道具街，加一個行程裡已經有的上野公園（手機要丟掉，所以畫面上是兩個）
//   swap-none  有回話，ops 是空的
// 那一站的代號每次開 app 都不一樣，從送來的那句「id 都是 …」裡讀
#if DEBUG
    import Foundation

    extension UITestAIProtocol {
        func startSwapAsk(_ how: String) {
            guard let url = request.url,
                let response = HTTPURLResponse(
                    url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                    headerFields: ["Content-Type": "application/json"])
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            var ops: [[String: Any]] = []
            if how == "swap" {
                let id: String = UITestAIProtocol.swapStopId(request)
                let places: [[String: Any]] = [
                    [
                        "n": "東京國立博物館", "kr": "東京国立博物館", "c": "art", "s": "S", "tip": "館區很大，去之前查一下休館日",
                        "lat": 35.7188, "lng": 139.7765,
                    ],
                    ["n": "上野公園", "kr": "上野恩賜公園", "c": "nature", "s": "S", "tip": "", "lat": 35.7156, "lng": 139.7745],
                    [
                        "n": "合羽橋道具街", "kr": "かっぱ橋道具街", "c": "shop", "s": "S", "tip": "店家多半傍晚就休息，去之前查一下",
                        "lat": 35.7143, "lng": 139.7886,
                    ],
                ]
                ops = places.map { (p: [String: Any]) -> [String: Any] in
                    return ["op": "replace", "id": id, "with": p]
                }
            }
            let brain: [String: Any] = ["reply": "找了幾個附近的，你挑一個。", "ops": ops]
            var body: Data = UITestAIProtocol.swapJSON(brain)
            if url.host == "api.anthropic.com" {
                let block: [String: Any] = ["type": "text", "text": String(decoding: body, as: UTF8.self)]
                let content: [[String: Any]] = [block]
                body = UITestAIProtocol.swapJSON(["stop_reason": "end_turn", "content": content])
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        }

        private static func swapJSON(_ obj: [String: Any]) -> Data {
            let data: Data? = try? JSONSerialization.data(withJSONObject: obj, options: [])
            return data ?? Data("{}".utf8)
        }

        /// 送來的那句裡「id 都是 …」後面那個代號
        private static func swapStopId(_ request: URLRequest) -> String {
            let text: String = String(decoding: swapBody(request), as: UTF8.self)
            guard let mark = text.range(of: "id 都是 ") else { return "" }
            let id: Substring = text[mark.upperBound...].prefix { (ch: Character) -> Bool in
                return ch.isASCII && (ch.isLetter || ch.isNumber || ch == "-" || ch == "_")
            }
            return String(id)
        }

        /// 進了 URLProtocol 的請求，內容會變成 httpBodyStream
        private static func swapBody(_ request: URLRequest) -> Data {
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
#endif
