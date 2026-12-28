// 付費頁：這趟通行證（.uiux/12-付費頁-2026-12-23 的方向 A，多米 2026-12-23 選的）。
// 怎麼開：store.openPass()（AppStore+Pass.swift）。問 AI 句數用完、這趟的設定那一列、排整趟的額度用完都走它。
// 由上到下：這趟現在還剩幾句、只算哪一趟、買了多什麼、不買也能做什麼；下緣釘著一行狀態、一顆主要按鈕、「先不用」。
// 只寫現在真的會給的：再問 AI 100 句一定寫；排整趟 1 次、重排 10 次要後端的排整趟接上了（store.wholeOn）才寫。
// 價格一律用 Apple 回的字（store.passPrice），不寫死。消耗型商品不能恢復購買，所以沒有那一顆。
// 付了還沒綁成（passOwed）的時候不放購買，只放「再綁一次」或「用在這趟」：不讓人在錢已經付了的時候又付一次。
import SwiftUI

/// 通行證可以請 AI 重排幾次（.vibe/排整趟規格.md 第 10 節）。算次數的是後端，這裡只是畫面上那個數字
private let PASS_REDO_TIMES: Int = 10
/// 使用條款、隱私權政策的網址。還沒有，先空著；空的那一列不畫（不放點了沒反應的連結）
private let PASS_TERMS_URL: String = ""
private let PASS_PRIVACY_URL: String = ""

/// 下緣那顆主要按鈕按了做什麼
private enum PassDo: Equatable {
    case buy
    /// 付了還沒綁成的再綁一次
    case rebind
    /// 不知道要用在哪一趟的那一張，用在這趟
    case claim
    /// 再跟 Apple 拿一次價格
    case reload
    /// 買好了，收掉
    case done
    /// 正在忙，不能按
    case wait
}

/// 下緣那一塊現在的樣子
private struct PassFoot {
    /// 按鈕上面那行字，空的就不畫
    var line: String
    /// 那行字是不是在講沒成的事（用紅字）
    var bad: Bool
    var button: String
    var act: PassDo
}

struct PassSheet: View {
    let tripId: String
    @Environment(AppStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.openURL) private var openURL
    /// 跟 Apple 拿過一次價格了（拿不拿得到都算）
    @State private var priceTried: Bool = false

    init(tripId: String) {
        self.tripId = tripId
    }

    /* ---------- 這趟現在怎樣 ---------- */

    /// 這趟的名字。付費頁開給的不是現在這趟（放一邊的）就拿不到，那一句改用不帶名字的寫法
    private var tripName: String? {
        guard let trip = store.s.trip, trip.id == tripId else { return nil }
        return tripTitle(trip)
    }

    /// 這趟還能問 AI 幾句。這趟還沒問過後端，就是剩的試用
    private var left: Int {
        if let info = store.passInfo(tripId) { return max(0, info.left) }
        return store.trialLeft ?? 0
    }

    private var passes: Int {
        return max(0, store.passInfo(tripId)?.passes ?? 0)
    }

    /// 剛剛買好、綁到這一趟了
    private var justBound: Bool {
        if case .bound(let id) = store.passStage { return id == tripId }
        return false
    }

    /// 付了、知道要綁哪一趟、還沒綁成的有幾筆
    private var owedKnown: Int {
        return max(0, store.passOwed - store.passUnclaimed)
    }

    /* ---------- 字 ---------- */

    /// 最上面那一行：這趟現在還剩幾句
    private var whyLine: String {
        if left <= 0 { return "這趟的 AI 句數用完了。" }
        if passes > 0 { return "這趟已經有通行證，還能問 AI \(left) 句。" }
        return "這趟還能問 AI \(left) 句。"
    }

    private var scopeLine: String {
        if let name = tripName { return "只算「\(name)」這一趟，改日期不用再買。" }
        return "只算這一趟，改日期不用再買。"
    }

    /// 沒成的原因。只講原因，不講有沒有扣款：同一個原因可能發生在付款前，也可能發生在付款後
    private func failWhy(_ f: PassFail) -> String {
        switch f {
        case .offline: return "現在沒有連上網路。"
        case .busy: return "現在太多人在用，等一下再試。"
        case .down: return "現在連不上，等一下再試。"
        case .verify: return "這支手機沒有通過檢查，等一下再試。"
        case .unsupported: return "這支手機不能用 Deckaway 的 AI，所以用不了通行證。"
        case .noProduct: return "現在買不到通行證，等一下再試。"
        case .notAllowed: return "這支手機關掉了 App 內購買。要到「設定」的「螢幕使用時間」打開。"
        case .rejected: return "付款沒有完成。"
        case .refunded: return "這張通行證已經退款，不能用了。"
        case .otherTrip: return "這張通行證已經用在別趟了。"
        case .otherPhone: return "這張通行證已經用在別支手機了。"
        case .noTrip: return "還不知道這張通行證要用在哪一趟。"
        }
    }

    private var buyTitle: String {
        guard let price = store.passPrice else { return "購買" }
        return "購買 \(price)"
    }

    /// 下緣那一塊。先看正在忙的，再看付了還沒綁成的，再看沒成的，最後才是平常的購買
    private var foot: PassFoot {
        let stage: PassStage = store.passStage
        if justBound {
            return PassFoot(line: "", bad: false, button: "好", act: .done)
        }
        switch stage {
        case .loading:
            return PassFoot(line: "", bad: false, button: "讀價格中…", act: .wait)
        case .buying:
            return PassFoot(line: "", bad: false, button: "付款中…", act: .wait)
        case .binding:
            return PassFoot(line: "付款成功了，正在開通這趟的通行證。", bad: false, button: "開通中…", act: .wait)
        case .pending:
            return PassFoot(line: "還沒扣款，等家長同意。同意之後這趟就能用。", bad: false, button: "等家長同意", act: .wait)
        case .idle, .bound, .cancelled, .failed:
            break
        }
        var why: String = ""
        if case .failed(let f, tripId: _) = stage { why = failWhy(f) }
        if owedKnown > 0 {
            return PassFoot(line: "有一張通行證付了錢，還沒開通。錢不會不見。" + why, bad: true, button: "再綁一次", act: .rebind)
        }
        if store.passUnclaimed > 0 {
            return PassFoot(
                line: "有一張買好的通行證，還沒決定用在哪一趟。用了就不能換到別趟。", bad: false, button: "用在這趟", act: .claim)
        }
        if case .failed(let f, tripId: _) = stage {
            let again: Bool = passFailCanRetry(f)
            return PassFoot(line: "這次沒有買成。" + why, bad: true, button: again ? "再試一次" : buyTitle, act: .buy)
        }
        if store.passPrice == nil {
            if !priceTried {
                return PassFoot(line: "", bad: false, button: "讀價格中…", act: .wait)
            }
            return PassFoot(line: "價格還沒讀到。連上網路再試一次。", bad: true, button: "再讀一次", act: .reload)
        }
        return PassFoot(line: "付一次，不會自動續扣。", bad: false, button: buyTitle, act: .buy)
    }

    /* ---------- 畫面 ---------- */

    var body: some View {
        let f: PassFoot = foot
        // 輔助大字時那行字放進上面可以捲的地方：釘在下緣會把整個畫面吃掉
        let lineOnTop: Bool = typeSize.isAccessibilitySize && !f.line.isEmpty
        return SheetScaffold("這趟通行證", onClose: { close() }) {
            if lineOnTop {
                statusLine(f)
            }
            if justBound {
                doneFace
            } else {
                buyFace
            }
            legalRow
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            footer(f, withLine: !lineOnTop)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .task {
            await readPrice()
        }
        .onChange(of: store.passStage) { (_: PassStage, now: PassStage) in
            // 自己按取消：什麼都不說，留在原頁
            if now == PassStage.cancelled { store.passDismiss() }
            if case .bound = now { Haptic.notify(.success) }
        }
        .onDisappear { settle() }
    }

    /// 還沒買：這趟剩幾句、只算哪一趟、買了多什麼、不買也能做什麼
    @ViewBuilder
    private var buyFace: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            DomyText(whyLine, .subheadline, tone: .secondary)
                .accessibilityIdentifier("pass-why")
            DomyText(scopeLine, .body)
                .accessibilityIdentifier("pass-scope")
        }
        DomySection {
            PassPerk(icon: "text.bubble", title: "可以再問 AI \(AI_PASS_SAYS) 句", note: "AI 有回答才算一句")
            // 後端的排整趟還沒接上的時候不寫：寫了就要做到
            if store.wholeOn {
                // 後端每一趟只給排整趟 1 次，買之前就排過的，買了之後再排一律算重排
                PassPerk(icon: "wand.and.stars", title: "可以請 AI 排整趟 1 次", note: "這趟已經排過的，再排就算重排")
                PassPerk(
                    icon: "arrow.triangle.2.circlepath", title: "可以請 AI 重排 \(PASS_REDO_TIMES) 次",
                    note: "鎖住的站和去過的站不會動")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pass-perks")
        DomyText("不買也可以照看、照改這趟，沒網路也看得到。", .subheadline, tone: .secondary)
            .accessibilityIdentifier("pass-free")
    }

    /// 買好了：講這趟現在還能問幾句
    private var doneFace: some View {
        Card(tone: .tint) {
            DomyText("買好了。", .headline)
            DomyText(doneLine, .body)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("pass-done")
    }

    private var doneLine: String {
        if let name = tripName { return "「\(name)」這趟還能問 AI \(left) 句。" }
        return "這趟還能問 AI \(left) 句。"
    }

    /// 條款和隱私權。網址還沒有的時候整列不畫
    @ViewBuilder
    private var legalRow: some View {
        let terms: URL? = PASS_TERMS_URL.isEmpty ? nil : URL(string: PASS_TERMS_URL)
        let privacy: URL? = PASS_PRIVACY_URL.isEmpty ? nil : URL(string: PASS_PRIVACY_URL)
        if terms != nil || privacy != nil {
            HStack(spacing: T.Space.s3) {
                if let terms {
                    DomyButton("使用條款", variant: .plain, size: .compact) { openURL(terms) }
                        .accessibilityIdentifier("pass-terms")
                }
                if let privacy {
                    DomyButton("隱私權政策", variant: .plain, size: .compact) { openURL(privacy) }
                        .accessibilityIdentifier("pass-privacy")
                }
            }
        }
    }

    private func statusLine(_ f: PassFoot) -> some View {
        DomyText(f.line, .subheadline, tone: f.bad ? .destructive : .secondary, align: .center)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("pass-line")
    }

    /// 釘在下緣：一行狀態、主要按鈕、還沒買的時候多一顆「先不用」
    private func footer(_ f: PassFoot, withLine: Bool) -> some View {
        VStack(spacing: 0) {
            Hairline()
            VStack(spacing: T.Space.s2) {
                if withLine && !f.line.isEmpty {
                    statusLine(f)
                }
                DomyButton(f.button, disabled: f.act == PassDo.wait, fullWidth: true) {
                    run(f.act)
                }
                .accessibilityIdentifier("pass-main")
                if f.act == PassDo.buy || f.act == PassDo.reload {
                    DomyButton("先不用", variant: .plain, fullWidth: true) {
                        close()
                    }
                    .accessibilityIdentifier("pass-later")
                }
            }
            .padding(.top, T.Space.s3)
            .padding(.horizontal, T.Size.screenMargin)
            .padding(.bottom, T.Space.s3)
        }
        .frame(maxWidth: .infinity)
        .background(C.canvas.ignoresSafeArea(edges: .bottom))
    }

    /* ---------- 動作 ---------- */

    private func readPrice() async {
        await store.loadPassWait()
        priceTried = true
    }

    private func run(_ act: PassDo) {
        switch act {
        case .buy:
            store.buyPass(for: tripId)
        case .rebind:
            store.retryPass()
        case .claim:
            store.claimPass(for: tripId)
        case .reload:
            priceTried = false
            Task { await readPrice() }
        case .done:
            close()
        case .wait:
            break
        }
    }

    private func close() {
        settle()
        store.closePass()
    }

    /// 結果看完了才把狀態收掉。等家長同意的那一筆留著：收掉的話再打開會以為沒買過，又買一次
    private func settle() {
        switch store.passStage {
        case .bound, .cancelled, .failed:
            store.passDismiss()
        case .idle, .loading, .buying, .pending, .binding:
            break
        }
    }
}

/// 買了多什麼的一列：左邊圖示，右邊一句、下面一行小字
private struct PassPerk: View {
    let icon: String
    let title: String
    let note: String

    var body: some View {
        HStack(spacing: T.Space.s3) {
            Image(systemName: icon)
                .font(T.TypeScale.body.font)
                // 方框大小固定，圖示不跟著字級放大，不然會凸出去
                .dynamicTypeSize(...DynamicTypeSize.large)
                .foregroundStyle(C.strong)
                .frame(width: T.Size.buttonCompact, height: T.Size.buttonCompact)
                .background(C.soft, in: RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(title, .headline)
                DomyText(note, .subheadline, tone: .secondary)
            }
            .fillLeading()
        }
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
        .accessibilityElement(children: .combine)
    }
}

/// 把付費頁掛上去。外殼掛一個（on 是「沒有別的半頁開著」），每張半頁裡再掛一個：
/// 半頁開著的時候從外殼升不起第二張，要從那張半頁裡面升
private struct PassHost: ViewModifier {
    let on: Bool
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @Environment(Nav.self) private var nav

    func body(content: Content) -> some View {
        // 在 body 裡讀，PassGate 變了這裡才會重畫
        let now: PassReq? = on ? PassGate.shared.req : nil
        let item: Binding<PassReq?> = Binding<PassReq?>(
            get: { now },
            set: { (next: PassReq?) in
                if on { PassGate.shared.req = next }
            }
        )
        return content.sheet(item: item) { (req: PassReq) in
            PassSheet(tripId: req.tripId)
                .environment(store)
                .environment(sheets)
                .environment(nav)
                .tint(C.accent)
        }
    }
}

extension View {
    /// 這裡可以升起付費頁。on 傳 false 就先不升（別的地方會升）
    func passSheet(on: Bool = true) -> some View {
        modifier(PassHost(on: on))
    }
}
