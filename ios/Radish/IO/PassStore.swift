// 「這趟通行證」（消耗型內購）：載入商品、購買、把交易綁到指定的一趟、查這趟的狀態。沒有畫面，畫面讀 AppStore+Pass.swift。
// 順序：買之前先記住替哪一趟買（PassIntents）→ 付款 → 把交易的 JWS 送後端 /v1/pass/bind → 後端回成功才 finish()。
// 沒綁成的交易不 finish，Apple 會一直留著：開 app、回前景、Transaction.updates 來的時候再補綁，付了錢一定拿得到。
// 狀態（這趟幾張、還剩幾句、試用剩幾句）存在 UserDefaults，沒網路也看得到上次的。規則在 RadishCore/Server.swift。
// 這個檔不 import SwiftUI：SwiftUI 也有一個叫 Transaction 的型別。
import Foundation
import Observation
import StoreKit

/// 買通行證現在走到哪
enum PassStage: Equatable {
    case idle
    /// 跟 Apple 拿商品
    case loading
    /// 付款那一張開著
    case buying(tripId: String)
    /// 等家長同意（Ask to Buy）或銀行確認。還沒付成，之後 Apple 會自己通知，那時候自動綁
    case pending(tripId: String)
    /// 付了，正在綁到這一趟
    case binding(tripId: String)
    /// 綁好了
    case bound(tripId: String)
    /// 使用者自己按取消，沒有付
    case cancelled
    /// 沒成。付了但沒綁成的，錢不會不見：交易還留著，passOwed 會大於 0，之後會再補綁
    case failed(PassFail, tripId: String?)
}

/// 存在手機裡的那兩格。不綁主執行緒，UI 測試的場景也用它先寫好狀態
enum PassDisk {
    static let bookKey: String = "org.domyweb.radish.pass-book"
    static let intentsKey: String = "org.domyweb.radish.pass-intents"

    static func loadBook() -> PassBook {
        return passBookRead(UserDefaults.standard.data(forKey: bookKey), account: AIServer.account())
    }

    static func saveBook(_ book: PassBook) {
        guard let data = try? JSONEncoder().encode(book) else { return }
        UserDefaults.standard.set(data, forKey: bookKey)
    }

    static func loadIntents() -> PassIntents {
        guard let data = UserDefaults.standard.data(forKey: intentsKey),
            let got = try? JSONDecoder().decode(PassIntents.self, from: data)
        else { return PassIntents() }
        return got
    }

    static func saveIntents(_ x: PassIntents) {
        guard let data = try? JSONEncoder().encode(x) else { return }
        UserDefaults.standard.set(data, forKey: intentsKey)
    }
}

@MainActor
@Observable
final class PassStore {
    static let shared: PassStore = PassStore()

    /// 後端上次講的：每一趟幾張、剩幾句，試用剩幾句
    private(set) var book: PassBook = PassDisk.loadBook()
    /// Apple 給的商品。價格用 product.displayPrice（照使用者的地區和幣別），不寫死
    private(set) var product: Product?
    private(set) var stage: PassStage = .idle
    /// 付了、還沒綁成的有幾筆（含不知道要綁哪一趟的）
    private(set) var owed: Int = 0
    /// 裡面不知道要綁哪一趟的有幾筆，要使用者指定（claim）
    private(set) var unclaimed: Int = 0

    @ObservationIgnored private var intents: PassIntents = PassDisk.loadIntents()
    @ObservationIgnored private var watcher: Task<Void, Never>?
    @ObservationIgnored private var sweeping: Bool = false
    /// 正在綁的那幾筆交易，同一筆不同時綁兩次
    @ObservationIgnored private var inFlight: Set<UInt64> = []

    private init() {}

    /* ---------- 狀態 ---------- */

    func left(_ tripId: String?) -> Int {
        return passLeft(book, tripId)
    }

    /// 後端剛講了這一趟剩幾句
    func note(_ tripId: String, _ got: ServerLeft) {
        var next: PassBook = book
        next.account = AIServer.account()
        passNote(&next, tripId, got, at: Date().timeIntervalSince1970)
        book = next
        PassDisk.saveBook(next)
    }

    /// 後端說這一趟沒有句數了
    func noteEmpty(_ tripId: String) {
        var next: PassBook = book
        next.account = AIServer.account()
        passEmpty(&next, tripId, at: Date().timeIntervalSince1970)
        book = next
        PassDisk.saveBook(next)
    }

    /// 這支手機現在能不能跟後端講話。真的後端要 App Attest；假的後端（UI 測試）不用
    private var canReach: Bool {
        return AI_SERVER_SEND == nil || AIServer.supported
    }

    private var buyingNow: Bool {
        switch stage {
        case .loading, .buying, .binding:
            return true
        case .idle, .pending, .bound, .cancelled, .failed:
            return false
        }
    }

    /// 畫面看完結果了，收掉
    func clearStage() {
        if !buyingNow { stage = .idle }
    }

    #if DEBUG
        /* ---------- UI 測試用的假狀態（啟動參數 -uitest-pass，AppStore+Pass.swift 的 passFake） ---------- */

        /// true：買、補綁、指定都是假的，不碰 StoreKit、不連後端
        @ObservationIgnored private(set) var faked: Bool = false
        /// 假的價格字串。Apple 的 Product 做不出假的，AppStore.passPrice 先看這個
        @ObservationIgnored private(set) var fakePrice: String?

        /// 付費頁要截的那個狀態直接放好
        func fake(stage: PassStage, owed: Int, unclaimed: Int, price: String?) {
            faked = true
            fakePrice = price
            self.owed = owed
            self.unclaimed = unclaimed
            self.stage = stage
        }

        /// 假的買好了：這一趟多一張、多 AI_PASS_SAYS 句，沒結掉的都當成結掉了
        func fakeBound(_ tripId: String) {
            let trial: Int = passTrial(book)
            let had: Int = book.trips[tripId]?.left ?? trial
            let passes: Int = (book.trips[tripId]?.passes ?? 0) + 1
            note(tripId, ServerLeft(left: had + AI_PASS_SAYS, trialLeft: trial, passes: passes))
            owed = 0
            unclaimed = 0
            stage = .bound(tripId: tripId)
        }
    #endif

    /* ---------- 開 app、回前景 ---------- */

    /// 開 app 叫一次：開始聽 Apple 之後才送來的交易（家長同意了、別台裝置買的、退款），再補綁還沒綁成的
    func start() {
        if watcher == nil {
            watcher = Task { [weak self] in
                for await result in StoreKit.Transaction.updates {
                    await self?.deliver(result, live: false)
                    await self?.recount()
                }
            }
        }
        wake()
    }

    /// 回前景叫：補綁還沒綁成的
    func wake() {
        Task { [weak self] in
            await self?.sweep()
        }
    }

    private func sweep() async {
        if sweeping { return }
        sweeping = true
        var found: [VerificationResult<StoreKit.Transaction>] = []
        for await result in StoreKit.Transaction.unfinished {
            found.append(result)
        }
        for result in found {
            await deliver(result, live: false)
        }
        sweeping = false
        await recount()
    }

    /// 重新數一次還沒結掉的交易
    private func recount() async {
        var all: Int = 0
        var lost: Int = 0
        for await result in StoreKit.Transaction.unfinished {
            let tx: StoreKit.Transaction = result.unsafePayloadValue
            if tx.productID != PASS_PRODUCT_ID || tx.revocationDate != nil { continue }
            all += 1
            let token: String? = tx.appAccountToken?.uuidString
            if passIntentTrip(intents, token: token, tx: String(tx.id)) == nil { lost += 1 }
        }
        owed = all
        unclaimed = lost
    }

    /* ---------- 商品 ---------- */

    /// 跟 Apple 拿商品（拿過就不再拿）。拿不到是 nil：沒網路、商品還沒建好或還沒過審
    @discardableResult
    func loadProduct() async -> Product? {
        if let had = product { return had }
        let got: [Product]? = try? await Product.products(for: [PASS_PRODUCT_ID])
        let item: Product? = got?.first { (p: Product) -> Bool in p.id == PASS_PRODUCT_ID }
        product = item
        return item
    }

    /* ---------- 買 ---------- */

    /// 替這一趟買一張。結果看 stage：bound 綁好了、cancelled 取消、pending 等家長同意、failed 沒成
    func buy(for tripId: String) async {
        if buyingNow { return }
        guard serverIdOK(tripId) else {
            stage = .failed(.noTrip, tripId: tripId)
            return
        }
        guard canReach else {
            stage = .failed(.unsupported, tripId: tripId)
            return
        }
        stage = .loading
        guard let item = await loadProduct() else {
            stage = .failed(NetWatch.shared.online ? PassFail.noProduct : PassFail.offline, tripId: tripId)
            return
        }
        // 付款之前先問後端一次：連不上、手機驗證沒過就停在這裡，不扣錢。不然會付了才發現開通不了
        if let why = await refresh(for: tripId) {
            stage = .failed(why, tripId: tripId)
            return
        }
        // 付款之前先記住替哪一趟買：這一串會跟著交易回來，app 中途被關掉、家長隔天才同意都對得上
        let token: UUID = UUID()
        passIntentAdd(&intents, token: token.uuidString, tripId: tripId)
        PassDisk.saveIntents(intents)
        stage = .buying(tripId: tripId)
        do {
            let result: Product.PurchaseResult = try await item.purchase(options: [.appAccountToken(token)])
            switch result {
            case .success(let verification):
                await deliver(verification, live: true)
                await recount()
            case .pending:
                stage = .pending(tripId: tripId)
            case .userCancelled:
                dropIntent(token: token.uuidString, tx: nil)
                stage = .cancelled
            @unknown default:
                stage = .failed(.rejected, tripId: tripId)
            }
        } catch {
            dropIntent(token: token.uuidString, tx: nil)
            if let why = PassStore.buyFail(error) {
                stage = .failed(why, tripId: tripId)
            } else {
                stage = .cancelled
            }
        }
    }

    /// 付款那一步丟的錯是哪一種。nil 是使用者自己取消
    private static func buyFail(_ error: Error) -> PassFail? {
        if let e = error as? StoreKitError {
            if case .userCancelled = e { return nil }
            if case .networkError = e { return .offline }
            if case .notAvailableInStorefront = e { return .noProduct }
            return .down
        }
        if let e = error as? Product.PurchaseError {
            if case .purchaseNotAllowed = e { return .notAllowed }
            if case .productUnavailable = e { return .noProduct }
            return .rejected
        }
        if error is URLError { return .offline }
        return .down
    }

    private func dropIntent(token: String?, tx: String?) {
        passIntentDone(&intents, token: token, tx: tx)
        PassDisk.saveIntents(intents)
    }

    /// 不知道要綁哪一趟的那一筆（最舊的），綁到這一趟。綁了不能換，所以要使用者自己指定
    func claim(for tripId: String) async {
        if buyingNow { return }
        guard serverIdOK(tripId) else {
            stage = .failed(.noTrip, tripId: tripId)
            return
        }
        var pick: VerificationResult<StoreKit.Transaction>? = nil
        for await result in StoreKit.Transaction.unfinished {
            let tx: StoreKit.Transaction = result.unsafePayloadValue
            if tx.productID != PASS_PRODUCT_ID || tx.revocationDate != nil { continue }
            let token: String? = tx.appAccountToken?.uuidString
            if passIntentTrip(intents, token: token, tx: String(tx.id)) == nil {
                pick = result
                break
            }
        }
        guard let found = pick else {
            await recount()
            return
        }
        passIntentClaim(&intents, tx: String(found.unsafePayloadValue.id), tripId: tripId)
        PassDisk.saveIntents(intents)
        await deliver(found, live: true)
        await recount()
    }

    /// 一筆交易：知道是哪一趟的就送後端綁，後端回成功才結掉。
    /// live 是使用者正在等的那一筆（剛付完、剛指定）；不是的話是背景補綁，正在買別張的時候不動畫面上的狀態
    private func deliver(_ result: VerificationResult<StoreKit.Transaction>, live: Bool) async {
        // 驗不驗得過由後端決定（它會驗 Apple 的簽章），這裡只是把那一串送過去
        let tx: StoreKit.Transaction = result.unsafePayloadValue
        guard tx.productID == PASS_PRODUCT_ID else { return }
        let txId: String = String(tx.id)
        let token: String? = tx.appAccountToken?.uuidString
        if inFlight.contains(tx.id) { return }
        inFlight.insert(tx.id)
        defer { inFlight.remove(tx.id) }
        let show: Bool = live || !buyingNow

        // 退款了：這一張不能用了，結掉。這趟剩幾句下次問後端會更新
        if tx.revocationDate != nil {
            await tx.finish()
            dropIntent(token: token, tx: txId)
            return
        }
        guard let tripId = passIntentTrip(intents, token: token, tx: txId) else {
            // 不知道替哪一趟買的（別台裝置買的、紀錄不見了）：不亂綁，留著等使用者指定
            if live { stage = .failed(.noTrip, tripId: nil) }
            return
        }
        if show { stage = .binding(tripId: tripId) }
        if let why = await bind(tripId, result.jwsRepresentation) {
            if passFailFinishes(why) {
                await tx.finish()
                dropIntent(token: token, tx: txId)
            }
            if show { stage = .failed(why, tripId: tripId) }
            return
        }
        await tx.finish()
        dropIntent(token: token, tx: txId)
        if show { stage = .bound(tripId: tripId) }
    }

    /// 送 /v1/pass/bind。成了回 nil，順便記下這趟的狀態；沒成回原因
    private func bind(_ tripId: String, _ jws: String) async -> PassFail? {
        guard canReach else { return .unsupported }
        do {
            let fields: Data = try serverPassFields(tripId, jws: jws)
            let got: (body: Data, status: Int) = try await serverSend("/v1/pass/bind", fields)
            guard got.status >= 200 && got.status < 300 else { return passFailOf(got.status, got.body) }
            if let left = serverLeft(got.body) { note(tripId, left) }
            return nil
        } catch {
            return PassStore.sendFail(error)
        }
    }

    private static func sendFail(_ error: Error) -> PassFail {
        if let e = error as? AskError {
            if e == AskError.notServed { return .unsupported }
            if e == AskError.attest || e == AskError.clock { return .verify }
            // AskError.busy 連後端壞掉也算在內，看狀態碼才分得出真的是人多
            if case .busy(let status) = e, status == 429 || status == 529 { return .busy }
            return .down
        }
        if error is URLError { return .offline }
        return .down
    }

    /* ---------- 查狀態 ---------- */

    /// 問後端這一趟的狀態（幾張、剩幾句），記進 book。成了回 nil；沒成回原因，book 留著上次的
    @discardableResult
    func refresh(for tripId: String) async -> PassFail? {
        guard serverIdOK(tripId) else { return .noTrip }
        guard canReach else { return .unsupported }
        do {
            let fields: Data = try serverPassFields(tripId)
            let got: (body: Data, status: Int) = try await serverSend("/v1/pass/status", fields)
            guard got.status >= 200 && got.status < 300 else { return passFailOf(got.status, got.body) }
            if let left = serverLeft(got.body) { note(tripId, left) }
            return nil
        } catch {
            return PassStore.sendFail(error)
        }
    }
}
