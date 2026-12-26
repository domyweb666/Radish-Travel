// UI 測試的假 AI：「換一個」（-uitest-ai swap、swap-none）。收送在 UITestScenes+AskOnce.swift。
//   swap       東京：三個換同一站的 replace：東京國立博物館、合羽橋道具街，加一個行程裡已經有的上野公園（tokyo、plan、lock 都有，手機要丟掉，所以畫面上是兩個）。
//              首爾：第一個是資料包沒有的首爾路 7017，後面接資料包每一站的代號（排過的、那天不開的手機要丟掉，畫面上剩兩個）
//   swap-none  有回話，ops 是空的
// 那一站的代號每次開 app 都不一樣，從送來的那句「id 都是 …」裡讀；是不是首爾看那句有沒有講候選清單
#if DEBUG
    import Foundation

    extension UITestAIProtocol {
        static func swapOps(_ text: String) -> [[String: Any]] {
            let id: String = swapStopId(text)
            var places: [Any] = [
                [
                    "n": "東京國立博物館", "kr": "東京国立博物館", "c": "art", "s": "S", "tip": "館區很大，去之前查一下休館日",
                    "lat": 35.7188, "lng": 139.7765,
                ] as [String: Any],
                [
                    "n": "上野公園", "kr": "上野恩賜公園", "c": "nature", "s": "S", "tip": "", "lat": 35.7156, "lng": 139.7745,
                ] as [String: Any],
                [
                    "n": "合羽橋道具街", "kr": "かっぱ橋道具街", "c": "shop", "s": "S", "tip": "店家多半傍晚就休息，去之前查一下",
                    "lat": 35.7143, "lng": 139.7886,
                ] as [String: Any],
            ]
            if text.contains("候選清單裡有的 with 寫代號") {
                let road: [String: Any] = [
                    "n": "首爾路 7017", "kr": "서울로 7017", "c": "nature", "s": "S", "tip": "去之前查一下開放時間",
                    "lat": 37.5567, "lng": 126.9707,
                ]
                places = [road] + PLACES.map { (p: Place) -> Any in p.id }
            }
            return places.map { (p: Any) -> [String: Any] in
                return ["op": "replace", "id": id, "with": p]
            }
        }

        /// 送來的那句裡「id 都是 …」後面那個代號
        private static func swapStopId(_ text: String) -> String {
            guard let mark = text.range(of: "id 都是 ") else { return "" }
            let id: Substring = text[mark.upperBound...].prefix { (ch: Character) -> Bool in
                return ch.isASCII && (ch.isLetter || ch.isNumber || ch == "-" || ch == "_")
            }
            return String(id)
        }
    }
#endif
