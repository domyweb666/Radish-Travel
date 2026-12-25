// UI 測試的場景：請 AI 排整趟（.vibe/排整趟規格.md）。假的 AI 回話也放這裡，場景和 UITestAIProtocol 用同一份。
//   whole-blank   首爾 4 天、還是空的一趟（選了帶長輩、寫了一句想要的）：最上面是「幫我排」那張
//   whole-done    同一趟，已經照下面那份假的回話排好：最上面是「這趟要先知道的事」「排不進去的」
// 啟動參數 -uitest-plan ok|bad|empty|slow：有帶的話，攔下來的 AI 請求一律當成排整趟來回（UITestScenes.swift 的 UITestAIProtocol）。
//   ok 回下面那一份；bad 回一段不是 JSON 的字；empty 回一站都沒有的；slow 一直不回（停在等待畫面）
//   quota（只有 -uitest-dest endpoint 有用）：假後端的 /v1/plan 回 402 plan_quota，行程不動、付費頁升起來
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneWhole(_ name: String) -> AppState? {
            switch name {
            case "whole-blank": return wholeBlankScene()
            case "whole-done": return wholeDoneScene()
            default: return nil
            }
        }

        /// 假的 AI 排的那一份。首爾 4 天：帶資料包代號的三站、AI 自己提的六站；
        /// 第 1 天上午（在路上）排了一站、同一家店排了兩次，手機收到之後會拿掉、留第一次
        static let wholeReply: String = #"""
            {"reply":"四天排好了，景福宮、廣藏市場和聖水洞都有排到。",
             "warn":["景福宮週二休息，所以排在別天。","三月早晚偏冷，帶一件外套。","熱門的店可能要排隊，營業時間出發前自己查。"],
             "days":[
              {"day":1,
               "am":{"stops":[{"n":"機場快線上的便當","local":"","c":"eat","s":"S","lat":37.46,"lng":126.44,"go":"","tip":"","why":""}]},
               "pm":{"stops":[{"id":"p10","n":"明洞逛街","local":"명동","c":"shop","s":"S","lat":37.5636,"lng":126.985,"go":"從住的地方走路 5 分鐘（估）","tip":"先放行李再逛","why":"喜歡逛街"}]},
               "eve":{"stops":[{"n":"明洞餃子","local":"명동교자 본점","c":"eat","s":"S","lat":37.5625,"lng":126.9856,"go":"走路 5 分鐘（估）","tip":"營業時間去之前查一下","why":"在地小館"}]}},
              {"day":2,
               "am":{"stops":[{"id":"p0","n":"景福宮","local":"경복궁","c":"sight","s":"L","lat":37.5796,"lng":126.977,"go":"地鐵 20 分鐘（估）","tip":"上午人比較少","why":"第一次來首爾"}]},
               "pm":{"stops":[{"n":"土俗村蔘雞湯","local":"토속촌 삼계탕","c":"eat","s":"S","lat":37.5777,"lng":126.9716,"go":"走路 10 分鐘（估）","tip":"長輩可以點清淡的","why":"帶長輩"},
                              {"n":"益善洞韓屋街","local":"익선동 한옥거리","c":"sight","s":"S","lat":37.5744,"lng":126.9896,"go":"計程車 10 分鐘（估）","tip":"巷子窄，慢慢走","why":"少走路"}]},
               "eve":{"stops":[{"id":"p9","n":"廣藏市場","local":"광장시장","c":"eat","s":"S","lat":37.5701,"lng":126.9995,"go":"走路 15 分鐘（估）","tip":"不吃牛的可以點綠豆煎餅","why":"媽媽不吃牛"}]}},
              {"day":3,
               "am":{"stops":[{"n":"聖水洞咖啡街","local":"성수동 카페거리","c":"cafe","s":"S","lat":37.5446,"lng":127.0559,"go":"地鐵 30 分鐘（估）","tip":"假日人多","why":"喜歡咖啡廳"}]},
               "pm":{"stops":[{"n":"首爾林","local":"서울숲","c":"nature","s":"S","lat":37.5444,"lng":127.0374,"go":"走路 10 分鐘（估）","tip":"有椅子可以休息","why":"帶長輩"},
                              {"n":"明洞餃子","local":"명동교자 본점","c":"eat","s":"S","lat":37.5625,"lng":126.9856,"go":"","tip":"","why":""}]},
               "eve":{"stops":[]}},
              {"day":4,
               "am":{"stops":[{"n":"南大門市場","local":"남대문시장","c":"shop","s":"S","lat":37.5592,"lng":126.9773,"go":"走路 10 分鐘（估）","tip":"買伴手禮","why":"回去前逛一下"}]},
               "pm":{"off":true},"eve":{"off":true}}],
             "left":["N 首爾塔：四天排不下，留到下次。"]}
            """#

        /// 一站都沒有的回話：手機要當成沒排成
        static let wholeEmptyReply: String = #"{"reply":"排不出來","warn":[],"days":[],"left":[]}"#

        /// 首爾 4 天、十天後出發、上午到下午走。選了帶長輩，寫了一句想要的
        private static func wholeBlank() -> Trip {
            var draft: TripDraft = TripDraft(
                city: "seoul", base: .C, start: addDays(todayISO(), 10), days: 4, arrive: .am, leave: .pm, people: 2)
            draft.who = [TripWho.elders]
            draft.wish = "媽媽不吃牛"
            var trip: Trip = blankTrip(draft)
            trip.planTweaks = []
            trip.kindUnsaid = true
            return trip
        }

        private static func wholeBlankScene() -> AppState {
            var d: AppState = start()
            d.trip = wholeBlank()
            return d
        }

        /// 照假的那一份排好的。排不成（規則改了）就退回空的那一趟，測試會看得出來
        private static func wholeDoneScene() -> AppState {
            var d: AppState = start()
            let blank: Trip = wholeBlank()
            d.trip = blank
            guard let out = readWholePlan(wholeReply) else { return d }
            if case .ok(let trip, _) = buildWholeTrip(out, blank, d.settings) {
                d.trip = trip
            }
            return d
        }
    }
#endif
