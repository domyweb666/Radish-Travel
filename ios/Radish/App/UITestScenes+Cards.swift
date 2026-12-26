// UI 測試的場景：選牌退場（2026-12-26）之前留下的存檔。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
// 都是「選牌選到一半、app 被關掉」（AppState.startCards），打開之後留下的牌要在下次再來，前兩步帶進開一趟的表單。
//   cards        三天後出發的五天，第一輪，還沒留：沒有牌要救，停在第三步
//   cards-half   同一趟，前兩輪都留了第一張：兩張進下次再來，停在第三步
//   cards-long   十四天，前兩輪都留了第一張
//   cards-old    同 cards-half，但出發日已經過了：牌照樣救，回第一步重選日期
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
        /// 亂數固定，每次都是同樣的牌
        private static func cardsScene(from: Int, days: Int, keep: Int) -> AppState {
            var d: AppState = start()
            let day: String = addDays(todayISO(), from)
            let draft: TripDraft = TripDraft(
                city: "seoul", base: .C, start: day, days: days, arrive: .am, leave: .pm, people: 2)
            let terms: CardTerms = CardTerms(start: day, days: days, arrive: .am, leave: .pm, base: .C)
            let rules: CardRules = CardRules(settings: d.settings)
            var deal: CardDeal = cardStart(terms, rules, { () -> Double in 0 })
            for _ in 0..<keep {
                cardKeep(&deal, rules, { () -> Double in 0 })
            }
            d.startCards = StartCards(draft: draft, deal: deal)
            return d
        }
    }
#endif
