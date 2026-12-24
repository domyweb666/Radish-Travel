// UI 測試的場景：開一趟第三步的選牌（介面重新規劃片 12）。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
// 都是「選牌選到一半、app 被關掉」的存檔（AppState.startCards），打開直接停在第三步，不用每條測試都把前兩步填一次。
//   cards        三天後出發的五天，第一輪，還沒留
//   cards-half   同一趟，前兩輪都留了第一張，停在第三輪
//   cards-long   十四天，前兩輪都留了第一張：格子表一屏放不下，要左右捲
//   cards-old    同 cards-half，但出發日已經過了：不接著選，回第一步從空白填
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneCards(_ name: String) -> AppState? {
            switch name {
            case "cards": return cardsScene(from: 3, days: 5, keep: 0)
            case "cards-half": return cardsScene(from: 3, days: 5, keep: 2)
            case "cards-long": return cardsScene(from: 3, days: 14, keep: 2)
            case "cards-old": return cardsScene(from: -2, days: 5, keep: 2)
            default: return nil
            }
        }

        /// from 是幾天後出發，keep 是已經留了幾輪（每輪都留第一張）。
        /// 條件、設定、亂數都跟畫面用的同一套，打開之後手上的牌才不會被重發
        private static func cardsScene(from: Int, days: Int, keep: Int) -> AppState {
            var d: AppState = start()
            let day: String = addDays(todayISO(), from)
            let draft: TripDraft = TripDraft(
                city: "seoul", base: .C, start: day, days: days, arrive: .am, leave: .pm, people: 2)
            let terms: CardTerms = CardTerms(start: day, days: days, arrive: .am, leave: .pm, base: .C)
            let rules: CardRules = CardRules(settings: d.settings)
            var deal: CardDeal = cardStart(terms, rules, cardRoll)
            for _ in 0..<keep {
                cardKeep(&deal, rules, cardRoll)
            }
            d.startCards = StartCards(draft: draft, deal: deal)
            return d
        }
    }
#endif
