// UI 測試的場景：請 AI 排整趟（.vibe/排整趟規格.md）。假的 AI 回話也放這裡，場景和 UITestAIProtocol 用同一份。
//   whole-blank   東京 4 天、還是空的一趟（選了帶長輩、寫了一句想要的）：最上面是「幫我排」那張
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

        /// 假的 AI 排的那一份。東京 4 天，全部是 AI 自己提的（沒有資料包代號）。測試用假資料，座標是大概的；
        /// 第 1 天上午（在路上）排了一站，手機收到之後會拿掉；第 1 天晚上同一家店在同一段排了兩次，留第一次
        /// （2026-12-29 起不同天、不同段排兩次是刻意的、兩站都留，所以重複的那一筆要放在同一段才會進「手機幫你調過的」）
        static let wholeReply: String = #"""
            {"reply":"四天排好了，淺草、上野和清澄白河都有排到。",
             "warn":["美術館多半週一休息，去之前先查。","早晚溫差大，帶一件外套。","熱門的店可能要排隊，營業時間出發前自己查。"],
             "days":[
              {"day":1,
               "am":{"stops":[{"n":"機場電車上的便當","local":"","c":"eat","s":"S","lat":35.76,"lng":140.38,"go":"","tip":"","why":""}]},
               "pm":{"stops":[{"n":"銀座逛街","local":"銀座","c":"shop","s":"S","lat":35.6712,"lng":139.7662,"go":"從住的地方走路 5 分鐘（估）","tip":"先放行李再逛","why":"喜歡逛街"}]},
               "eve":{"stops":[{"n":"有樂町烤雞肉串","local":"有楽町","c":"eat","s":"S","lat":35.6750,"lng":139.7630,"go":"走路 8 分鐘（估）","tip":"營業時間去之前查一下","why":"在地小館"},
                               {"n":"有樂町烤雞肉串","local":"有楽町","c":"eat","s":"S","lat":35.6750,"lng":139.7630,"go":"","tip":"","why":""}]}},
              {"day":2,
               "am":{"stops":[{"n":"淺草寺","local":"浅草寺","c":"sight","s":"L","lat":35.7134,"lng":139.7955,"go":"地鐵 20 分鐘（估）","tip":"上午人比較少","why":"第一次來東京"}]},
               "pm":{"stops":[{"n":"合羽橋道具街","local":"かっぱ橋道具街","c":"shop","s":"S","lat":35.7143,"lng":139.7886,"go":"走路 10 分鐘（估）","tip":"店家多半傍晚就休息","why":"想買廚房用品"},
                              {"n":"上野公園","local":"上野恩賜公園","c":"nature","s":"S","lat":35.7140,"lng":139.7739,"go":"計程車 10 分鐘（估）","tip":"有椅子可以休息","why":"帶長輩"}]},
               "eve":{"stops":[{"n":"阿美橫町","local":"アメヤ横丁","c":"eat","s":"S","lat":35.7100,"lng":139.7745,"go":"走路 10 分鐘（估）","tip":"不吃牛的先問店家","why":"媽媽不吃牛"}]}},
              {"day":3,
               "am":{"stops":[{"n":"清澄白河咖啡街","local":"清澄白河","c":"cafe","s":"S","lat":35.6821,"lng":139.7988,"go":"地鐵 25 分鐘（估）","tip":"假日人多","why":"喜歡咖啡廳"}]},
               "pm":{"stops":[{"n":"清澄庭園","local":"清澄庭園","c":"nature","s":"S","lat":35.6800,"lng":139.7978,"go":"走路 5 分鐘（估）","tip":"慢慢走一圈","why":"帶長輩"}]},
               "eve":{"stops":[]}},
              {"day":4,
               "am":{"stops":[{"n":"築地場外市場","local":"築地場外市場","c":"eat","s":"S","lat":35.6654,"lng":139.7705,"go":"地鐵 15 分鐘（估）","tip":"買伴手禮","why":"回去前逛一下"}]},
               "pm":{"off":true},"eve":{"off":true}}],
             "left":["晴空塔：四天排不下，留到下次。"]}
            """#

        /// 一站都沒有的回話：手機要當成沒排成
        static let wholeEmptyReply: String = #"{"reply":"排不出來","warn":[],"days":[],"left":[]}"#

        /// 東京 4 天、十天後出發、上午到下午走。選了帶長輩，寫了一句想要的
        private static func wholeBlank() -> Trip {
            var draft: TripDraft = TripDraft(
                start: addDays(todayISO(), 10), days: 4, arrive: .am, leave: .pm, people: 2)
            draft.setCity(tokyoCity())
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
