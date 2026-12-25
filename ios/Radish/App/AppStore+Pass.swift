// 這趟通行證和 AI 句數，給畫面用的那一層：這趟有沒有通行證、還剩幾句、試用剩幾句、買、查、補綁。
// 沒有畫面。真的做事的在 IO/PassStore.swift（StoreKit、綁定）和 IO/AIServer.swift（簽章），規則在 RadishCore/Server.swift。
// 這裡的屬性都是唯讀的，讀的是 PassStore.shared（@Observable），畫面讀了會跟著重畫。
// 只有走蘿蔔旅行後端的人才有句數和通行證；自己填金鑰、連自己電腦的不限句數，這些屬性多半是 nil 或 0。
import Foundation

extension AppStore {
    /* ---------- 唯讀：這趟的狀態 ---------- */

    /// 現在是不是走蘿蔔旅行的後端（才有句數、才用得到通行證）。自己填金鑰、連電腦、沒接 AI 都是 false
    var passOn: Bool {
        _ = aiDest
        return aiMetered()
    }

    /// 現在這趟有幾張有效的通行證（後端上次講的，沒網路也看得到）。沒有這趟、沒買過是 0
    var tripPasses: Int {
        return passCount(PassStore.shared.book, s.trip?.id)
    }

    /// 現在這趟有沒有通行證
    var tripHasPass: Bool {
        return tripPasses > 0
    }

    /// 試用還剩幾句（整支手機共用，總共 AI_TRIAL_SAYS 句）。不是走後端是 nil
    var trialLeft: Int? {
        if !passOn { return nil }
        return passTrial(PassStore.shared.book)
    }

    /// 某一趟後端上次講的樣子：幾張、剩幾句、裡面幾句是試用、什麼時候講的。還沒問過是 nil
    func passInfo(_ tripId: String?) -> PassInfo? {
        guard let id = tripId else { return nil }
        return PassStore.shared.book.trips[id]
    }

    /// 通行證的價格，照使用者的地區和幣別（例：NT$120）。還沒跟 Apple 拿到是 nil，先叫 loadPass()
    var passPrice: String? {
        return PassStore.shared.product?.displayPrice
    }

    /// 買通行證現在走到哪（PassStage）：idle、loading、buying、pending、binding、bound、cancelled、failed
    var passStage: PassStage {
        return PassStore.shared.stage
    }

    /// 付了、還沒綁成的有幾筆。大於 0 的時候畫面要講「付款成功了，還沒開通」，可以按 retryPass()
    var passOwed: Int {
        return PassStore.shared.owed
    }

    /// 裡面不知道要綁哪一趟的有幾筆（別台裝置買的、紀錄不見了）。要使用者挑一趟，叫 claimPass(for:)
    var passUnclaimed: Int {
        return PassStore.shared.unclaimed
    }

    /* ---------- 動作 ---------- */

    /// 跟 Apple 拿商品和價格。付費頁出現的時候叫；拿過就不會再拿
    func loadPass() {
        Task { await PassStore.shared.loadProduct() }
    }

    /// 替一趟買一張通行證，沒給代號就是現在這趟。結果看 passStage。
    /// 買之前不用先同意把行程送給 AI：綁定只送這趟的代號和交易，不送行程
    func buyPass(for tripId: String? = nil) {
        guard let id = tripId ?? s.trip?.id else { return }
        Task { await PassStore.shared.buy(for: id) }
    }

    /// 問後端這一趟的狀態，沒給代號就是現在這趟。問到了屬性會跟著變；沒問到留著上次的
    func refreshPass(for tripId: String? = nil) {
        guard let id = tripId ?? s.trip?.id else { return }
        Task { await PassStore.shared.refresh(for: id) }
    }

    /// 付了還沒綁成的再綁一次（開 app、回前景也會自己做）
    func retryPass() {
        PassStore.shared.wake()
    }

    /// 不知道要綁哪一趟的那一筆，綁到這一趟。綁了不能換
    func claimPass(for tripId: String) {
        Task { await PassStore.shared.claim(for: tripId) }
    }

    /// 結果看完了（綁好了、取消了、沒成）：passStage 回到 idle
    func passDismiss() {
        PassStore.shared.clearStage()
    }

    /* ---------- 接線：開 app、回前景、問完一句 ---------- */

    /// 開 app 讀完存檔之後叫一次：補綁還沒綁成的；走後端、同意過的話順便問這趟的狀態
    func passStart() {
        #if DEBUG
            // UI 測試不碰 StoreKit、不連後端
            if ProcessInfo.processInfo.arguments.contains("-uitest") { return }
        #endif
        PassStore.shared.start()
        passSync()
    }

    /// 回前景叫
    func passWake() {
        #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-uitest") { return }
        #endif
        guard ready else { return }
        PassStore.shared.wake()
        passSync()
    }

    /// 問這趟的狀態。會送手機代號和這趟的代號給後端，所以同意過送去後端才問
    private func passSync() {
        guard passOn, aiAgreedHere, NetWatch.shared.online, let id = s.trip?.id else { return }
        Task { await PassStore.shared.refresh(for: id) }
    }

    /// AI 回了一句，後端順便講了這趟剩幾句。不是走後端的沒有，不動
    func passNoted(_ tripId: String?, _ left: ServerLeft?) {
        guard let id = tripId, let left else { return }
        PassStore.shared.note(id, left)
    }

    /// 後端說這一趟沒有句數了
    func passUsedUp(_ tripId: String?) {
        guard let id = tripId else { return }
        PassStore.shared.noteEmpty(id)
    }

    /// 請 AI 看這天的路線（地圖那一頁）。走後端的話送整理好的欄位、記下剩幾句；AI 有回才算一句
    func askRoute(
        _ prompt: String, _ trip: Trip, _ settings: Settings, _ day: Int, _ clock: ChatClock?, _ dest: AIDest
    ) async throws -> BrainOut {
        let ask: ServerAsk? = serverRouteAsk(trip, settings, day, clock, requestId: newRequestId())
        do {
            let out: BrainOut = try await askAI(prompt, dest, server: ask)
            passNoted(trip.id, out.left)
            countAISentence(trip.id)
            return out
        } catch {
            if let e = error as? AskError, e == AskError.quota { passUsedUp(trip.id) }
            throw error
        }
    }
}
