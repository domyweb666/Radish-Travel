// UI 測試的場景：今日（介面重新規劃片 8）。名字對不上回 nil，UITestScenes.swift 會再問下一個檔。
//   seoul-today-open       十幾天後出發（跟 seoul-checked 同一趟：第 2 天上午景福宮、下午昌德宮與後苑）。要先訂的只剩昌德宮與後苑（p6）沒標，
//                          它去的那天往前 6 天才開賣，所以還沒開賣、排得出開賣提醒；提醒沒開。今日的下一件要辦的就是它
//   seoul-today-open-on    同一趟，提醒開著（通知權限沒給也不會跳視窗：排通知那一步自己會看權限，沒有就不排）
//   seoul-today-booked-at  同一趟，要先訂的都標訂好，昌德宮與後苑記了自己訂的時間 13:30；當成旅途中第 2 天。
//                          早上 9 點它是「之後」那一列，配 -uitest-hour 14 它是下一站
// UITestScenes.swift 的 bookTrip、checked 是 private，這裡用不到，標訂好自己寫一份（markStops）。
#if DEBUG
    import Foundation

    extension UITestScenes {
        static func sceneToday(_ name: String) -> AppState? {
            switch name {
            case "seoul-today-open": return openSoonScene(remind: false)
            case "seoul-today-open-on": return openSoonScene(remind: true)
            case "seoul-today-booked-at": return bookedAtScene()
            default: return nil
            }
        }

        /// 這趟要先訂的站都標成訂好了。skip 那一站留著不標
        private static func markStops(_ d: inout AppState, skip: String?) {
            guard let trip = d.trip else { return }
            for x in allItems(trip) where needsBook(x.it) && x.it.id != skip {
                d.checks[bookKey(x.it.id)] = true
            }
        }

        private static func openSoonScene(remind: Bool) -> AppState {
            var d: AppState = palace(shut: false)
            markStops(&d, skip: "p6")
            d.remind = remind
            return d
        }

        private static func bookedAtScene() -> AppState {
            var d: AppState = palace(shut: false)
            markStops(&d, skip: nil)
            if var trip = d.trip, let x = findItem(trip, "p6") {
                trip.slots[x.si].items[x.ii].bookAt = "13:30"
                d.trip = trip
            }
            return onDay(d, 2)
        }
    }
#endif
