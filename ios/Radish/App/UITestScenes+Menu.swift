// UI 測試的場景：換一個的三張牌（介面重新規劃片 10）。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
//   seoul-swap-few   十天後出發的首爾五天，第 2 天只有上午一站：水原華城（p49）。近郊的主要景點只有三個、隔壁沒有別帶，
//                    另外兩個（愛寶樂園 p50、南怡島 p51）都沒排，所以換一個剛好兩張
//   seoul-swap-none  同一趟，三個近郊都排進去了（p49 第 2 天、p50 第 3 天、p51 第 4 天，都在上午）：p49 一張都沒得換。
//                    第 2 天下午明洞逛街（p10）當成換過三輪了，晚上石村湖散步（p29）當成換過兩輪、剩最後一輪
//   seoul-swap-nowhere  同 seoul-swap-none，但別帶的主要景點都說過以後不排：p49 連別帶都沒得換
//   seoul-swap-quota    同 seoul-lock（第 2 天上午 p28、下午 p10、晚上 p29），這趟的 AI 句數用完了。要配 -uitest-dest endpoint
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneMenu(_ name: String) -> AppState? {
            switch name {
            case "seoul-swap-few": return swapFewScene()
            case "seoul-swap-none": return swapNoneScene()
            case "seoul-swap-nowhere": return swapNowhereScene()
            case "seoul-swap-quota": return swapQuotaScene()
            default: return nil
            }
        }

        private static func swapFewScene() -> AppState {
            var d: AppState = seoulPlan()
            guard var trip = d.trip else { return d }
            clear(&trip, [2])
            // 排出來的行程可能已經有這兩站，拿掉才會是候選
            let away: Set<String> = ["p50", "p51"]
            for i in trip.slots.indices {
                trip.slots[i].items.removeAll { (it: Stop) -> Bool in away.contains(it.id) }
            }
            put(&trip, "p49", 2, .am)
            d.trip = trip
            return d
        }

        private static func swapNoneScene() -> AppState {
            var d: AppState = seoulPlan()
            guard var trip = d.trip else { return d }
            clear(&trip, [2, 3, 4])
            put(&trip, "p49", 2, .am)
            put(&trip, "p10", 2, .pm)
            put(&trip, "p29", 2, .eve)
            put(&trip, "p50", 3, .am)
            put(&trip, "p51", 4, .am)
            setSwaps(&trip, "p10", 3)
            setSwaps(&trip, "p29", 2)
            d.trip = trip
            return d
        }

        private static func swapNowhereScene() -> AppState {
            var d: AppState = swapNoneScene()
            let big: [Place] = PLACES.filter { (p: Place) -> Bool in p.s == .L && p.a != .J }
            d.settings.learned += big.map { (p: Place) -> Learned in
                return Learned(id: "no-\(p.id)", kind: .place, key: p.id, n: p.n, source: "測試")
            }
            return d
        }

        /// 句數用完的寫法跟 UITestScenes.swift 的 quota 一樣：寫進 PassStore 會讀的那一格
        private static func swapQuotaScene() -> AppState? {
            guard var d = sceneLock("seoul-lock") else { return nil }
            syncAIUsed(&d)
            if let id = d.trip?.id {
                var book: PassBook = PassBook()
                book.account = aiAccount ?? ""
                passEmpty(&book, id, at: Date().timeIntervalSince1970)
                PassDisk.saveBook(book)
            }
            return d
        }

        /// 當成這一站已經換過幾輪
        private static func setSwaps(_ trip: inout Trip, _ id: String, _ count: Int) {
            guard let x = findItem(trip, id) else { return }
            trip.slots[x.si].items[x.ii].swaps = count
        }
    }
#endif
