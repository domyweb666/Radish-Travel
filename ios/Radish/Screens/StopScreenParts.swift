// 一站（StopScreen.swift）的每一塊：最上面那一行（下面一行講資料核對到哪裡，一頁只講這一次）、
// 今天這站（從上一站怎麼來、找路、收起來）、建議停留／須知／預估花費（沒資料的列不畫）、過敏、去過之後的那一句、
// （照片和在這裡花的在 StopScreenMine.swift）
// （開放、怎麼訂、來源在 Components/StopFacts.swift）
// 韓文名、別的找路方式，還有換一個、不去這一站兩張半頁的內容（外框在 Sheets/StopMenuSheet.swift）。
// 原本在 mobile/src/sheets/StopSheet.tsx（SwiftUI 版的 Sheets/StopSheetParts.swift），字照搬，版面照線框 A5。
// 2026-12-24（介面重新規劃片 7，.uiux/13-介面重新規劃-2026-12-23/畫面規格.md 的 Stop）：還沒去的站第一屏收成五塊，
// 多了三列的白卡（StopBriefCard）、兩顆並排（StopActionPair）、推進第二層的那一列（StopMoreRow）；
// 「想改這一站」那一組拿掉，鎖住和這站不去在右上角「改」打開的改這一站。
import SwiftUI
import UIKit

// MARK: - 最上面那一行

/// 資料核對到哪裡，一頁只講一次（字在 StopFacts.swift 的 stopCheckedText）。下面各列跟整頁同一個狀態的不再各自標，
/// 不一樣的（例：須知是資料包那句、還沒核對）才自己標；最下面「來源」那一列照留
struct StopCheckedLine: View {
    let it: Stop

    var body: some View {
        if let text = stopCheckedText(it) {
            DomyText(text, .footnote, tone: .secondary)
                .accessibilityIdentifier("stop-checked")
        }
    }
}

/// 大標題下面：當地名稱、第幾天哪天哪個時段、哪一帶哪一種，和狀態小標籤。
/// 2026-12-25（多米選的 B）：左邊放這一站的圖（自己的照片或場景圖，Components/StopPicture.swift），配不到就只有字。
/// 2026-12-24（介面重新規劃片 7）：前面的種類小圖拿掉，多一行當地名稱；這幾行合成一個元素，
/// 識別碼 stop-title，UI 測試拿它認「進到一站頁了」（大標題是外框畫的，識別碼是每頁共用的 screen-title）
struct StopHeader: View {
    @Environment(AppStore.self) private var store
    let it: Stop
    let trip: Trip
    let slot: Slot
    /// 這一站那天去不了（休館、歇業）。去得了是 nil
    let shut: StopShut?
    /// 排的這個時段不開。開、或那天整天不開是 nil
    let partShut: String?
    /// 那天要注意、但不算不開的。沒有是 nil
    let caution: String?
    /// 下面有修法那一塊（FixBlock）：不開的那句寫在那裡，這裡不再講一次
    var fixed: Bool = false
    /// 下面有要先訂那張卡（StopBookCard）：「要先訂」和核對到哪裡寫在卡上，這裡不再講一次
    var booking: Bool = false

    /// 當地名稱（韓文名）。沒有、或跟站名一樣就不寫
    private var localName: String? {
        return otherName(it.kr, than: it.n)
    }

    /// 哪天哪個時段一行，哪一帶、哪一種一行：擠在同一行會從地名中間斷開
    private var dayLine: String {
        let date: String = fmtDay(addDays(trip.start, slot.day - 1))
        return "第 \(slot.day) 天・\(date)\(PART[need: slot.part])"
    }

    /// 自己加的站下面有「自己加的」小標籤，這裡只寫哪一帶；不知道哪一帶就不畫這行，不重複講
    private var placeLine: String? {
        if it.mine == true { return it.a == nil ? nil : areaOf(it) }
        // 不知道哪一帶的 AI 加的站，下面小標已經寫「AI 加的・未核對」，這裡只寫哪一種
        if it.a == nil && it.ai == true { return kindName(it) }
        return "\(areaOf(it))・\(kindName(it))"
    }

    var body: some View {
        StopSide(StopPicture(photos: it.photos, scene: stopScene(it, trip), edge: StopPicture.page)) {
            lines
        }
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                if let localName {
                    DomyText(localName, .subheadline, tone: .secondary)
                }
                DomyText(dayLine, .subheadline, tone: .secondary)
                if let placeLine {
                    DomyText(placeLine, .subheadline, tone: .secondary)
                }
            }
            .fillLeading()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("stop-title")
            if !fixed {
                if let warn {
                    WarnTag(warn)
                        .accessibilityIdentifier("stop-closed")
                } else if let partShut {
                    WarnTag(partShut)
                        .accessibilityIdentifier("stop-part-closed")
                }
            }
            if let caution {
                WarnTag("這天要注意：\(caution)")
                    .accessibilityIdentifier("stop-caution")
            }
            // AI 加的、地圖上查不到的：跟清單那一列（TripStopRow）講同一句
            if let lost = vetStopNote(it) {
                WarnTag(lost)
                    .accessibilityIdentifier("stop-vet-lost")
            }
            tags
            if !booking {
                StopCheckedLine(it: it)
            }
        }
    }

    /// 那天去不了，原因寫在這裡，下面「開放」那一列不再講一次
    private var warn: String? {
        guard let shut else { return nil }
        if shut.gone { return shut.why }
        return "這天\(kindWords(it.c).shut)：\(shut.why)"
    }

    /// 只放一眼要看到的狀態。「主要景點／小地方」不放了（多的字，使用者用不到）；一個都沒有就整排不畫，不留空行
    @ViewBuilder
    private var tags: some View {
        let st: Settings = tripSettings(store.s.settings, trip.tweaks)
        // 下面那張卡的標題就是「要先訂」
        let book: Bool = needsBook(it) && !booking
        let stairs: Bool = it.up == true && st.body.contains(.stairs)
        if book || it.ai == true || it.mine == true || it.status == .pulled || stairs {
            TagRow {
                if book {
                    Tag("要先訂", tone: .accent)
                }
                // 還在查地圖的寫「查地圖中」，跟清單那一列同一個小標（PlaceVetTrip.swift）
                if let word = vetStopTag(it, store.vetRun) {
                    Tag(word, tone: .warn)
                        .accessibilityIdentifier("stop-ai-tag")
                }
                if it.mine == true {
                    Tag("自己加的")
                }
                if it.status == .pulled {
                    Tag("去過了", tone: .accent)
                }
                if stairs {
                    Tag("坡多或階梯多", tone: .warn)
                }
            }
        }
    }
}

// MARK: - 今天這站

/// 從上一站（第一站是從住的地方）過來怎麼去、大概多久：「從仁寺洞街・3 號線 2 站，約 20 分（估）」，跟下一站卡同一句。
/// 手機算的，一律帶（估）。搭地鐵的整行能按，點開看哪站上、哪站轉、哪站下；下面收著也看得到末班（晚上、回住處才有）。
/// 規則在 RadishCore/StopWay.swift
struct StopWayRow: View {
    let way: StopWay
    var tone: TextTone = .primary
    /// 那一行的字級。「今天這站」裡是 subheadline；第一屏三列裡的「怎麼去」跟另外兩列一樣用 body
    var variant: TextVariant = .subheadline
    @State private var open: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s1) {
            if way.steps.isEmpty {
                DomyText(wayGlued(way.line), variant, tone: tone)
                    .accessibilityLabel(way.line)
                    .accessibilityIdentifier(way.home ? "stop-back" : "stop-leg")
            } else {
                head
            }
            ForEach(way.tips, id: \.self) { (tip: String) in
                DomyText(sentenceGlued(tip), .footnote, tone: .secondary)
                    .accessibilityLabel(tip)
            }
            if open {
                ForEach(Array(way.steps.enumerated()), id: \.offset) { i, step in
                    // 大字時「（估）」不會自己掉到下一行，做法同上面那一行。念的照原字
                    DomyText(legGlued(step), .footnote, tone: .secondary)
                        .accessibilityLabel(step)
                        .accessibilityIdentifier("\(way.home ? "stop-back" : "stop-leg")-step-\(i)")
                }
            }
        }
        .fillLeading()
    }

    private var head: some View {
        Button {
            if TouchTravel.dragged { return }
            withAnimation(Motion.expand) {
                open.toggle()
            }
        } label: {
            HStack(spacing: T.Space.s3) {
                // 「約 22 分（估）」黏成一段，「（估）」不會自己掉到下一行。念的照原字
                DomyText(wayGlued(way.line), variant, tone: tone)
                    .fillLeading()
                DomyText(open ? "收起" : "怎麼搭", .subheadline, tone: .strong, lines: 1)
                    .fixedSize()
            }
            .frame(minHeight: T.Size.touch)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(way.line)
        .accessibilityValue(open ? "已展開" : "收起來了")
        .accessibilityHint(open ? "收起來" : "看哪站上、哪站轉、哪站下")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(way.home ? "stop-back" : "stop-leg")
    }
}

/// 排在今天、還沒去的站，最上面那一行下面先放這一塊：一行交通、給司機看、用 Naver 找路、去過了收起來、記一筆；
/// 吃的站有設過敏多一顆過敏告知卡。從下一站卡點進來，第一屏就按得到。
/// 上面有修法那一塊（今天不開、這個時段不開）時，收起來退成次要樣子，跟下一站卡同一條規則（多米 2026-12-09 決定 1）
struct StopTodayBlock: View {
    @Environment(AppStore.self) private var store
    let trip: Trip
    let found: Found
    /// 上面有修法那一塊
    let fixed: Bool
    let onDriver: () -> Void
    let onAllergy: () -> Void
    let onPull: () -> Void

    /// 記一筆那一張開著
    @State private var spend: Bool = false

    var body: some View {
        let it: Stop = found.it
        let warned: Bool = !tripAllergyWords(trip, store.s.settings).isEmpty || eatsVeg(store.s.settings)
        let eats: Bool = it.c == .eat || it.c == .cafe
        Card {
            FieldLabel("今天這站")
            StopWayRows(trip: trip, found: found)
            if !it.kr.isEmpty || (it.lat != nil && it.lng != nil) {
                StopRouteButtons(it: it, onDriver: onDriver)
            }
            if eats && warned {
                DomyButton("給店員看的卡", variant: .secondary, size: .compact, fullWidth: true, action: onAllergy)
                    .accessibilityIdentifier("stop-allergy")
            }
            DomyButton(
                "去過了，收起來", variant: fixed ? .secondary : .primary, fullWidth: true, haptic: false, action: onPull
            )
            .accessibilityIdentifier("stop-pull")
            // 人在這一站的時候最常記花的，不用進第二層找（2026-12-25 新手走查）。能復原。
            // 今天的站第二層不再放同一個入口（2026-12-26）
            // 排在收起來下面：收起來照舊不用捲就按得到
            DomyButton("記一筆", variant: .secondary, size: .compact, fullWidth: true) {
                spend = true
            }
            .accessibilityIdentifier("stop-today-spend")
        }
        .modifier(StopSpendSheet(open: $spend, id: it.id, it: it, trip: trip, day: found.s.day))
    }
}

/// 怎麼來；這天最後一站再一行搭地鐵回住的地方。沒有位置的站什麼都不畫
struct StopWayRows: View {
    @Environment(AppStore.self) private var store
    let trip: Trip
    let found: Found
    var tone: TextTone = .primary
    var variant: TextVariant = .subheadline

    /// 讀 subwayReady：地鐵班表在背景讀好了要重畫
    private var ways: [StopWay] {
        _ = store.subwayReady
        return stopWays(trip, store.s.settings, found)
    }

    var body: some View {
        ForEach(ways, id: \.home) { (way: StopWay) in
            StopWayRow(way: way, tone: tone, variant: variant)
        }
    }
}

// MARK: - 建議停留、須知、預估花費

struct StopInfoSection: View {
    @Environment(AppStore.self) private var store
    let it: Stop
    /// 下面有「開放」那組。沒有的話，這一組底下要講營業時間得自己查
    let hasOpen: Bool
    /// 要先訂但沒查到怎麼訂
    let noBook: Bool
    /// 建議停留放在這一組。還沒去的站放在第一屏跟開放同一張（StopBriefCard），這裡不放
    var withStay: Bool = true

    /// 建議停留多久，後面帶（估）。資料裡沒有停留時間，是照大站小站、種類估的（RadishCore/Stay.swift）。
    /// 自己加的站估不出來，是 nil，那一列不畫
    private var stayText: String? {
        return withStay ? stopStayText(it) : nil
    }

    /// 整頁核對到哪裡（最上面講過一次）。下面各列跟它一樣的就不再標
    private var pageLabel: String {
        return factLabel(factOf(it.id))
    }

    /// 這一站排的那天。不在這趟裡是 nil，須知就不看有沒有過期
    private var visit: String? {
        guard let trip = store.s.trip, let x = findItem(trip, it.id) else { return nil }
        return addDays(trip.start, x.s.day - 1)
    }

    /// 須知那一列的小標籤：跟整頁同一個狀態就不標；不一樣（資料包那句、還沒核對）才標
    private var tipTag: String? {
        guard let tip = tipOf(it, on: visit) else { return nil }
        let label: String = tip.status == FactStatus.none ? factLabel(nil) : pageLabel
        return label == pageLabel ? nil : label
    }

    /// 核對過的須知優先，沒有才用資料包那句
    private var tipText: String? {
        guard let tip = tipOf(it, on: visit) else { return nil }
        return fullStop(tip.text)
    }

    /// 資料包那句還沒核對的，跟核對過的分開放
    private var extraText: String? {
        guard let tip = tipOf(it, on: visit), let extra = tip.extra, !extra.isEmpty else { return nil }
        return fullStop(extra)
    }

    /// 票價（有查到才有；核對到哪裡跟整頁一樣，最上面講過了）和手機估的，各一行。估的一律寫（估）
    private var feeText: String? {
        var parts: [String] = []
        if let f = factOf(it.id), let price = f.price, !price.isEmpty {
            parts.append("\(kindWords(it.c).price)：\(price)")
        }
        if let fee = it.fee, fee != 0 {
            parts.append("每人約 \(money(fee))（估）")
        }
        return parts.isEmpty ? nil : parts.joined(separator: "\n")
    }

    /// 去過的站不用再提醒去之前要查什麼
    private var footer: String? {
        if it.status == .pulled { return nil }
        if noBook {
            return hasOpen ? "怎麼訂還沒查到，去之前自己查一下。" : "怎麼訂、營業時間都還沒查到，去之前自己查一下。"
        }
        if hasOpen { return nil }
        return "營業時間還沒查到，去之前自己查。"
    }

    var body: some View {
        let tip: String? = tipText
        let extra: String? = extraText
        let fee: String? = feeText
        let stay: String? = stayText
        let extraTag: String? = pageLabel == factLabel(nil) ? nil : factLabel(nil)
        // 沒資料的列不畫（不寫「還沒有須知」「還沒有資料」）；一列都沒有，整塊不畫，只留要自己查的那一句
        if stay != nil || tip != nil || extra != nil || fee != nil {
            DomySection(footer: footer) {
                // 「為什麼排」不放在這一頁了（QC-0013 #96）。資料 it.why 還在，這趟的列表和 AI 會用
                if let stay {
                    StopInfoRow(label: "建議停留", text: stay)
                        .accessibilityIdentifier("stop-stay")
                }
                if let tip {
                    StopInfoRow(label: "須知", text: tip, tag: tipTag)
                }
                if let extra {
                    StopInfoRow(label: "另一句須知", text: extra, tag: extraTag)
                }
                // 這是門票、餐費的預估；實際花的記在下面「在這裡花的」
                if let fee {
                    StopInfoRow(label: "預估花費", text: fee)
                }
            }
        } else if let footer {
            DomyText(footer, .footnote, tone: .secondary)
                .padding(.horizontal, T.Space.s4)
        }
    }
}

/// 卡片裡的一列：上面小標（後面可以跟一個核對到哪裡的小標籤），下面內容
struct StopInfoRow: View {
    let label: String
    let text: String
    var tag: String? = nil
    var muted: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
            HStack(spacing: T.Space.s2) {
                FieldLabel(label)
                if let tag {
                    Tag(tag)
                }
            }
            DomyText(sentenceGlued(text), .body, tone: muted ? .secondary : .primary)
                .accessibilityLabel(text)
        }
        .padding(.vertical, T.Space.s3)
        .fillLeading()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 過敏

/// 吃的站，而且設了過敏：說清楚 app 幫不了什麼，給一個打開告知卡的入口（S15）
struct StopAllergyEntry: View {
    @Environment(AppStore.self) private var store
    let it: Stop
    let trip: Trip
    let onOpen: () -> Void

    var body: some View {
        let eats: Bool = it.c == .eat || it.c == .cafe
        let warn: String? = eatWarnText(trip, store.s.settings)
        if eats && tripHasCards(trip, store.s.settings) {
            Card {
                FieldLabel(warn ?? "給店員看的卡")
                sentenceText(
                    warn == nil
                        ? "入口有沒有階梯、有沒有電梯，app 沒查過。可以拿卡給店員看，先問。"
                        : "這一站我不知道店裡用了哪些食材，沒辦法幫你排除。點餐前把卡拿給店員看，自己確認。", .body)
                DomyButton(
                    tripAllergyWords(trip, store.s.settings).isEmpty ? "打開給店員看的卡" : "打開過敏告知卡", variant: .secondary, size: .compact, action: onOpen
                )
                .accessibilityIdentifier("stop-allergy")
            }
        }
    }
}

// MARK: - 去過之後：那一句

struct StopVisitBlock: View {
    @Environment(AppStore.self) private var store
    let id: String
    let it: Stop
    /// 這一塊畫的是哪一趟。換了一趟，框裡打到一半的是上一趟的
    let tripId: String?

    private var patch: StopPatch {
        StopPatch(store: store, id: id, tripId: tripId)
    }

    var body: some View {
        if it.status == .pulled {
            VStack(alignment: .leading, spacing: T.Space.s4) {
                // 照片去沒去過都能加，在 StopPhotoBlock（StopScreenMine.swift）
                VisitNote(
                    say: it.say,
                    photos: it.photos ?? [],
                    onSay: { (say: String) -> Void in saveSay(say) },
                    onAdd: { (_: String) -> Void in },
                    onRemove: { (_: String) -> Void in },
                    withPhotos: false)
            }
            // 換了一趟就換一個新的框，上一趟打的字不會帶到這一趟
            .id(tripId ?? "")
        }
    }

    private func saveSay(_ say: String) {
        // 沒有存的話把那一句寫在提示條上，還來得及抄
        if patch.moved {
            if !say.isEmpty { store.say("剛剛換到別趟了，這一句沒有存：「\(say)」") }
            return
        }
        guard let stop = patch.now else {
            if !say.isEmpty { store.say("這一站不在這趟裡了，這一句沒有存：「\(say)」") }
            return
        }
        // 沒有變就不留一步
        if (stop.say ?? "") == say { return }
        patch.change(say.isEmpty ? "那一句清掉了。" : "那一句記下來了。") { (x: inout Stop) -> Void in
            x.say = say
        }
    }
}

// MARK: - 當地名稱、找路

/// 有當地名稱：當地名稱大字，下面給司機看、用 Naver 找路。沒有當地名稱（挑一間、自己加的）就講清楚為什麼沒有，也不出現給司機看。
/// 去過的站、不在這趟裡的地方用這張；還沒去的站當地名稱寫在標題下面，找路兩顆（StopRouteButtons）
/// 排在今天的放「今天這站」、其他天的接在第一屏「怎麼去」下面
struct StopPlaceCard: View {
    @Environment(AppStore.self) private var store
    let it: Stop
    let onDriver: () -> Void

    /// 看得出是當地文字才寫「當地名稱」。沒有這趟就不知道是哪裡的字，只寫「名稱」
    private var nameWord: String {
        return localNameWord(it.kr, store.s.trip?.cityNow ?? NO_CITY)
    }

    var body: some View {
        if !it.kr.isEmpty {
            Card {
                FieldLabel("\(nameWord)（給司機或路人看）")
                DomyText(it.kr, .title2)
                StopRouteButtons(it: it, onDriver: onDriver)
            }
        } else if it.lat != nil && it.lng != nil {
            // 有位置、沒查到韓文地址：沒有韓文可以給人看，只留找路
            StopRouteButtons(it: it, onDriver: onDriver)
        } else {
            StopNoPlace(it: it)
        }
    }
}

/// 找路那一顆：首爾用 Naver，沒資料的城市用 Apple 地圖。下一站卡和一站頁共用。
/// 目的地的名稱：首爾有韓文就用韓文，其他用站名
struct FindRouteButton: View {
    let it: Stop
    let pack: Bool
    /// 首爾那顆的識別碼，兩個地方不一樣
    let naverId: String
    /// 其他城市那顆的識別碼。回住的地方那張用自己的，跟下一站那顆分得開
    var appleId: String = "apple-route"
    @Environment(AppStore.self) private var store

    var body: some View {
        // 這趟自己開車就開開車路線，不然照舊開大眾運輸
        let drive: Bool = store.s.trip?.drive == true
        if pack {
            // 有座標就直接開從現在的位置過去的路線，沒有才開搜尋（IO/System.swift）
            DomyButton("用 Naver 找路", variant: .secondary, size: .compact, fullWidth: true) {
                openNaver(it.kr.isEmpty ? it.n : it.kr, lat: it.lat, lng: it.lng, drive: drive)
            }
            .accessibilityIdentifier(naverId)
        } else {
            DomyButton("用 Apple 地圖找路", variant: .secondary, size: .compact, fullWidth: true) {
                openAppleRoute(it.n, lat: it.lat, lng: it.lng, drive: drive)
            }
            .accessibilityIdentifier(appleId)
        }
    }
}

/// 找路兩顆：給司機看在左、用 Naver 找路在右（跟下一站卡同一個順序）。字級放大時兩顆放不下，改成一顆一列。
/// 下面接打電話、官網（StopContactButtons），Apple 地圖有給的才有
struct StopRouteButtons: View {
    @Environment(AppStore.self) private var store
    let it: Stop
    let onDriver: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            routes
            StopContactButtons(it: it)
        }
    }

    @ViewBuilder
    private var routes: some View {
        let pack: Bool = store.s.trip?.hasPack ?? false  // city-ok: 找路都有，只差開 Naver 還是 Apple 地圖
        if it.kr.isEmpty {
            // 有位置、沒查到韓文地址的站（自己加的）：沒有韓文可以給司機看，只留找路，目的地的名稱用站名
            FindRouteButton(it: it, pack: pack, naverId: "stop-naver")
        } else {
            PairLayout(spacing: T.Space.s2) {
                DomyButton("給司機看", variant: .secondary, size: .compact, fullWidth: true, action: onDriver)
                    .accessibilityIdentifier("stop-show")
                FindRouteButton(it: it, pack: pack, naverId: "stop-naver")
            }
        }
    }
}

/// 打電話、官網：Apple 地圖上這個地方有的才放，兩個都沒有就整塊不畫
struct StopContactButtons: View {
    let it: Stop

    var body: some View {
        let tel: URL? = telLink(it.phone).flatMap { (link: String) -> URL? in URL(string: link) }
        let web: String? = bookHost(it.web) == nil ? nil : it.web
        if tel != nil || web != nil {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                PairLayout(spacing: T.Space.s2) {
                    if let tel {
                        DomyButton("打電話", variant: .secondary, size: .compact, fullWidth: true, label: "打電話給\(it.n)") {
                            UIApplication.shared.open(tel)
                        }
                        .accessibilityIdentifier("stop-call")
                    }
                    if let web {
                        DomyButton("官網", variant: .secondary, size: .compact, fullWidth: true, label: "開\(it.n)的官網") {
                            openWeb(web)
                        }
                        .accessibilityIdentifier("stop-web")
                    }
                }
                DomyText(tel != nil && web != nil ? "電話和官網是 Apple 地圖給的。" : "這是 Apple 地圖給的。", .footnote, tone: .secondary)
            }
        }
    }
}

/// 沒有當地名稱的站，找路和給司機看用不了。自己加的站給一顆「查它在哪」，開自己加一站那張半頁替它補位置（Sheets 的 .locate）；
/// 只排到哪一帶、還沒指定店家的講一句
struct StopNoPlace: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let it: Stop

    var body: some View {
        // AI 加的站也可以查，每個城市都一樣
        if it.mine == true || it.ai == true || store.s.trip?.hasPack == false {  // city-ok: 只多放給別的城市，沒有擋
            DomyButton("查它在哪", variant: .secondary, size: .compact, fullWidth: true) {
                sheets.open(.locate(id: it.id))
            }
            .accessibilityIdentifier("stop-locate")
        } else {
            Card {
                DomyText("這一站目前只排到「哪一帶、吃哪一種」，還沒有指定店家。", .subheadline, tone: .secondary)
            }
        }
    }
}

/// 最下面一列「用別的地圖開」，點了跳選單：複製當地名稱、Google 地圖、Apple 地圖。線框 A5 只畫了 Naver，這三個收在這裡
struct StopOtherMaps: View {
    @Environment(AppStore.self) private var store
    let it: Stop
    @State private var copied: Bool = false

    private var pack: Bool {
        return store.s.trip?.hasPack ?? false  // city-ok: 只多一句沒有門牌地址，選單每個城市都有
    }

    /// 看得出是當地文字才寫「當地名稱」。沒有這趟就不知道是哪裡的字，只寫「名稱」
    private var nameWord: String {
        return localNameWord(it.kr, store.s.trip?.cityNow ?? NO_CITY)
    }

    /// 查到韓文地址的站，地址在「給司機看」
    private var footer: String? {
        if !pack { return nil }
        if factOf(it.id)?.addr != nil { return nil }
        return "這一站只有當地名稱，沒有門牌地址。"
    }

    var body: some View {
        if !it.kr.isEmpty {
            DomySection(footer: footer) {
                Menu {
                    Button("複製\(nameWord)") {
                        UIPasteboard.general.string = it.kr
                        copied = true
                    }
                    Button("用 Google 地圖開") { openGoogle(it.kr) }
                    // 沒資料的城市，上面找路那顆就是 Apple 地圖
                    if pack {
                        Button("用 Apple 地圖開") { openApple(it.kr) }
                    }
                } label: {
                    HStack(spacing: T.Space.s3) {
                        DomyText("用別的地圖開", .body)
                            .fillLeading()
                        if copied {
                            DomyText("\(nameWord)複製了", .body, tone: .secondary, align: .trailing)
                        }
                        Image(systemName: "chevron.up.chevron.down")
                            .font(T.TypeScale.footnote.font.weight(.semibold))
                            .foregroundStyle(C.chevron)
                            .accessibilityHidden(true)
                    }
                    .padding(.vertical, T.Space.s2)
                    .frame(minHeight: T.Size.row)
                    .contentShape(Rectangle())
                }
                // 沒指定樣式的選單，系統會自己加灰底、把字擠成刪節號（準則 4-6）
                .buttonStyle(.plain)
                .accessibilityLabel("用別的地圖開")
                .accessibilityIdentifier("stop-other-maps")
            }
        }
    }
}

// MARK: - 還沒去的站：第一屏的三列、兩顆並排、推進第二層的那一列

/// 還沒去的站第一屏的白卡三列：開放（這站排的那天）、建議停留、怎麼去。沒資料的列不畫，一列都沒有就整張不畫。
/// 開放那一列沒查到會講要自己查；整年的規則在第二層（StopMoreScreen）。
/// 開放那一列沿用識別碼 stop-open，建議停留 stop-stay，怎麼去那一行 stop-leg（搭地鐵的點了看哪站上下）
struct StopBriefCard: View {
    @Environment(AppStore.self) private var store
    let trip: Trip
    let found: Found
    /// 這一站那天去不了（休館、歇業）。去得了是 nil
    let shut: StopShut?
    /// 這站排的那天，YYYY-MM-DD
    let visit: String
    /// 標題下面有「這天要注意」（例：展望台限制使用）。開放那一列查到的是平常的時間，要講清楚
    var cautioned: Bool = false
    /// 放「怎麼去」那一列。排在今天的站，交通寫在上面「今天這站」那一塊，這裡不再放
    var withWay: Bool = true

    /// 這一站有位置、算得出怎麼去。讀 subwayReady：地鐵班表在背景讀好了要重畫
    private var hasWay: Bool {
        _ = store.subwayReady
        return withWay && !stopWays(trip, store.s.settings, found).isEmpty
    }

    var body: some View {
        let it: Stop = found.it
        let open: StopOpenBrief? = stopOpenBrief(it, shut, visit)
        let stay: String? = stopStayText(it)
        let way: Bool = hasWay
        if open != nil || stay != nil || way {
            DomySection {
                if let open {
                    let usual: Bool = cautioned && !open.muted
                    StopInfoRow(
                        label: open.label, text: usual ? "這是平常的時間，這天先看上面的提醒。\n\(open.text)" : open.text,
                        muted: open.muted)
                        .accessibilityIdentifier("stop-open")
                }
                if let stay {
                    StopInfoRow(label: "建議停留", text: stay)
                        .accessibilityIdentifier("stop-stay")
                }
                if way {
                    VStack(alignment: .leading, spacing: T.Space.s1 / 2) {
                        FieldLabel("怎麼去")
                        // 過來一條、回住的地方一條：隔得比行距開，才看得出是兩條。跟「今天這站」那一塊一樣隔 12
                        VStack(alignment: .leading, spacing: T.Space.s3) {
                            StopWayRows(trip: trip, found: found, variant: .body)
                        }
                    }
                    .padding(.vertical, T.Space.s3)
                    .fillLeading()
                }
            }
        }
    }
}

/// 還沒去的站第一屏的兩顆並排：換一個、移到別天。開的是跟改這一站半頁同一張（Sheets 的 .stopSwap、.move），都能復原。
/// 換一個每個城市都有，叫不到 AI 也在（打開講原因，首爾改發牌）；住的地方沒有。
/// 出發之後、不是今天的站，下面多一顆「去過了，收起來」：不照順序走、忘記按、回來才補，都從這裡
/// （排在今天的站，收起來是「今天這站」那一塊的實心主鈕）。收一張牌那一下（PullMoment）由一站頁開，這裡只叫 onPull。
/// 鎖住、這站不去在右上角「改」打開的改這一站
struct StopActionPair: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    let id: String
    let trip: Trip
    /// 這站排在今天（旅途中）
    var today: Bool = false
    let onPull: () -> Void

    private var canSwap: Bool {
        guard let it = findItem(trip, id)?.it else { return false }
        return swapAskable(trip, it)
    }

    /// 出發之後每一站都可以標成去過
    private var started: Bool {
        guard let phase = store.phase else { return false }
        switch phase {
        case .plan: return false
        case .trip: return true
        case .done: return true
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            if canSwap {
                PairLayout(spacing: T.Space.s2) {
                    DomyButton("換一個", variant: .secondary, size: .compact, fullWidth: true) {
                        sheets.open(.stopSwap(id: id))
                    }
                    .accessibilityIdentifier("stop-swap")
                    moveButton
                }
            } else {
                moveButton
            }
            if started && !today {
                DomyButton(
                    "去過了，收起來", variant: .secondary, size: .compact, fullWidth: true, haptic: false,
                    action: onPull
                )
                .accessibilityIdentifier("stop-pull")
            }
        }
    }

    private var moveButton: some View {
        DomyButton(
            "移到別天", variant: .secondary, size: .compact, fullWidth: true, label: "移到別天或別的時段"
        ) {
            sheets.open(.move(id: id))
        }
        .accessibilityIdentifier("stop-move")
    }
}

/// 第一屏最下面那一列和第二層的大標題用同一句。沒有來源可以看的站（自己加的、AI 加的、沒資料的城市）不寫「來源」。
/// today 是排在今天、還沒去的站：「今天這站」那張卡上已經有記一筆，第二層不放，也不寫
func stopMoreTitle(_ it: Stop, today: Bool) -> String {
    let sourced: Bool = factOf(it.id).map { (f: PlaceFact) -> Bool in !f.src.isEmpty } ?? false
    let rest: String = sourced ? "照片、來源" : "照片"
    return today ? rest : "記一筆、" + rest
}

/// 還沒去的站第一屏最下面那一列：推進第二層（Screens/StopMoreScreen.swift）
struct StopMoreRow: View {
    @Environment(Nav.self) private var nav
    let it: Stop
    /// 這站排在今天（旅途中）
    let today: Bool

    var body: some View {
        DomySection {
            SettingsRow(stopMoreTitle(it, today: today)) {
                nav.push(.stopMore(id: it.id))
            }
            .accessibilityIdentifier("stop-detail")
        }
    }
}

// MARK: - 去過的站：按錯了改回來

/// 去過的站最下面那一顆：按錯了，改回還沒去。寫的那一句和照片都留著，能復原
struct StopUnpullButton: View {
    @Environment(AppStore.self) private var store
    let id: String
    let it: Stop

    var body: some View {
        DomyButton("按錯了，這站還沒去", variant: .plain, fullWidth: true) {
            unpull()
        }
        .accessibilityIdentifier("stop-unpull")
    }

    private func unpull() {
        let stopId: String = id
        let msg: String = "「\(it.n)」改回還沒去。寫的那一句和照片都還在。"
        store.act(undoable: true) { (d: inout AppState) -> String? in
            guard var trip = d.trip else { return nil }
            guard let x = findItem(trip, stopId) else { return nil }
            trip.slots[x.si].items[x.ii].status = .kept
            d.trip = trip
            return msg
        }
    }
}

// MARK: - 換一個（半頁）

/// 換一個半頁平常的高度，佔整張的幾成。StopSwapPane、StopSwapElsePane、StopSwapAskPane 用同一個，換內容時半頁不會跳。
/// 牌名三行、說明卡六行（站名兩行）加按鈕要不用捲就看完
let SWAP_SHEET_FRACTION: CGFloat = 0.92  // domy-ignore: 402 × 874 的手機上 0.84 差大約 40，量截圖算的

/// 選中那張牌要先知道的事：要不要先訂、花費。放在說明卡的站名下面，大字時才不會落到切口底下。
/// 只寫資料裡有的：沒標要先訂的不寫成「不用先訂」（那是沒標，不是查過不用）。都沒有是 nil
func swapCostLine(_ p: Place) -> String? {
    var parts: [String] = []
    if p.b == true { parts.append("要先訂") }
    if let fee = p.fee, fee != 0 { parts.append("花費約 " + money(fee) + "（估）") }
    return parts.isEmpty ? nil : parts.joined(separator: "・")
}

/// 發牌時的排法，StopSwapPane 和 StopSwapElsePane（Sheets/StopMenuSheet.swift）共用：牌和說明在上面，放不下就捲；
/// 按鈕和「換了可以復原」接在下面、不跟著捲，牌名再長、字再大都看得到最下面那一行。放得下時按鈕緊接在說明下面，跟一般的排法一樣。
/// 外面的 SheetScaffold 要給 scroll: false
struct SwapHandLayout<Cards: View, Actions: View>: View {
    @ViewBuilder var cards: Cards
    @ViewBuilder var actions: Actions
    /// 上面那一塊全部攤開多高。捲動區最多這麼高，不會把按鈕推到半頁最底
    @State private var cardsH: CGFloat = 0
    /// 下面還有沒露出來的。有的話捲動區下緣淡出，不會像卡片到那裡就沒了
    @State private var hasMore: Bool = false

    init(@ViewBuilder cards: () -> Cards, @ViewBuilder actions: () -> Actions) {
        self.cards = cards()
        self.actions = actions()
    }

    var body: some View {
        VStack(spacing: T.Space.s4) {
            ScrollView {
                VStack(alignment: .leading, spacing: T.Space.s4) {
                    cards
                }
                .padding(.horizontal, T.Size.screenMargin)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { (g: GeometryProxy) -> CGFloat in g.size.height } action: { (h: CGFloat) in
                    cardsH = h
                }
            }
            // 放不下時捲軸閃一下，看得出可以捲
            .scrollIndicatorsFlash(onAppear: true)
            .scrollBounceBehavior(.basedOnSize)
            .onScrollGeometryChange(for: Bool.self) { (g: ScrollGeometry) -> Bool in
                g.contentSize.height - g.visibleRect.maxY > T.Space.s1
            } action: { (_: Bool, now: Bool) in
                hasMore = now
            }
            .frame(maxHeight: cardsH > 0 ? cardsH : nil)
            .overlay(alignment: .bottom) {
                if hasMore {
                    LinearGradient(colors: [C.canvas.opacity(0), C.canvas], startPoint: .top, endPoint: .bottom)
                        .frame(height: T.Space.s8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            // 捲動區拉到半頁左右的邊，選中那張牌的陰影才不會被切掉
            .padding(.horizontal, -T.Size.screenMargin)
            VStack(spacing: T.Space.s1) {
                actions
            }
        }
    }
}

/// 換一個：三張牌（介面重新規劃片 10，畫面規格的 CardSwap）。一次發三張，先選中第一張；點別張只是換選中的，
/// 按「換成這張」才真的換（onPick，外面走 store.act(undoable: true)）。「都不要，再發三張」照同一個順序往下發。
/// 牌的順序就是引擎給的順序（RadishCore 的 alternativesAll），這裡不重排、不加權重；
/// 發完了照實講沒有別的了，不繞回前面假裝還有。想重看前面的，按「從第一張再看一次」。
/// 一張都發不出來的不會進到這裡：StopSwapSheet（Sheets/StopMenuSheet.swift）改放 StopSwapElsePane，那句只寫在那邊。
/// 牌下面那張卡只寫算得出來的：離上一站多久（估）、在哪一帶、建議停留（估）、要不要先訂、花費（估）
struct StopSwapPane: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 前面已經發過幾張
    @State private var dealt: Int = 0
    /// 自己點的那一張（地點代號）。還沒點、或那張不在這一手裡，選中的就是這一手第一張
    @State private var picked: String? = nil
    let it: Stop
    let trip: Trip
    let onPick: (Place) -> Void
    /// 「自己加一站」：換過三輪、不再發牌的時候放
    let onOwn: () -> Void
    let onClose: () -> Void

    init(
        it: Stop, trip: Trip, onPick: @escaping (Place) -> Void, onOwn: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.it = it
        self.trip = trip
        self.onPick = onPick
        self.onOwn = onOwn
        self.onClose = onClose
    }

    /// 三張牌（牌名三行）、下面那張卡、兩顆按鈕要不用捲就看完。輔助使用的大字一開就是整張高
    private var detents: Set<PresentationDetent> {
        if typeSize.isAccessibilitySize { return [.large] }
        return [.fraction(SWAP_SHEET_FRACTION), .large]
    }

    var body: some View {
        let all: [Place] = alternativesAll(trip, store.s.settings, it)
        // 發過頭了（候選在半頁開著的時候變少）就從頭發，不留一手空的
        let skip: Int = dealt < all.count ? dealt : 0
        let hand: [Place] = alternatives(trip, store.s.settings, it, skip: skip)
        let chosen: Place? = hand.first(where: { (p: Place) -> Bool in p.id == picked }) ?? hand.first
        SheetScaffold("換掉\(it.n)", scroll: it.swaps >= 3 || chosen == nil, onClose: onClose) {
            if it.swaps >= 3 {
                Card {
                    DomyText("這一站已經換過三輪了，不能再換。想去別的地方，可以自己加一站。")
                }
                .accessibilityIdentifier("stop-swap-limit")
                SwapPhoneLine(cards: false)
                DomyButton("自己加一站", variant: .secondary, fullWidth: true, action: onOwn)
                    .accessibilityIdentifier("stop-swap-own")
            } else if let chosen {
                SwapHandLayout {
                    DomyText(whenGlued, .subheadline, tone: .secondary)
                        .accessibilityLabel(whenLine)
                        // 接在標題下面。不能往上縮：這是捲動區第一塊，負的留白會被捲動區的上緣切掉
                        .accessibilityIdentifier("stop-swap-when")
                    SwapPhoneLine()
                    PlaceCardHand(hand, selected: chosen.id, idPrefix: "stop-swap") { (p: Place) -> Void in
                        Haptic.select()
                        picked = p.id
                    }
                    infoCard(chosen)
                } actions: {
                    DomyButton("換成這張", fullWidth: true) {
                        onPick(chosen)
                    }
                    .accessibilityIdentifier("stop-swap-confirm")
                    moreControl(total: all.count, skip: skip, shown: hand.count)
                    DomyText(undoLine, .footnote, tone: .secondary, align: .center)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .sheetHeights(detents)
    }

    /// 標題下面那一行：「第 3 天下午・挑一張這一帶或隔壁的」。規格寫「挑一張順路的」，
    /// 但詞彙表把「順路」留給順路清單，這裡照引擎真的做的事寫：同一帶和隔壁。
    /// 自己加的、AI 加的站沒有記在哪一帶，牌是從整個城市挑的，照實寫
    private var whenLine: String {
        let how: String =
            it.a == nil ? "這一站沒有記在哪一帶，從全\(trip.cityNow.name)挑差不多大小的" : "挑一張這一帶或隔壁的"
        guard let at = findItem(trip, it.id)?.s else { return how }
        return "第 \(at.day) 天\(PART[need: at.part])・\(how)"
    }

    /// 畫面上那一行：句尾的詞各自黏住，不會斷成「隔／壁的」「差不／多大小的」
    private var whenGlued: String {
        return ["隔壁的", "差不多", "大小的"].reduce(whenLine) { (line: String, word: String) -> String in
            return line.replacingOccurrences(of: word, with: nameGlued(word))
        }
    }

    /// 「最多換三輪」只在最後一輪講
    private var undoLine: String {
        return it.swaps == 2 ? "換了可以復原。一站最多換三輪，這是最後一輪。" : "換了可以復原"
    }

    /// 主要按鈕下面那一顆。後面還有牌：再發一手（剩不到三張就寫剩幾張）。
    /// 沒有了：照實講，不繞回去；發過不只一手的，給一顆從頭再看
    @ViewBuilder
    private func moreControl(total: Int, skip: Int, shown: Int) -> some View {
        let left: Int = total - skip - shown
        if left > 0 {
            DomyButton("都不要，再發\(handCount(min(left, SWAP_HAND)))張", variant: .plain, fullWidth: true) {
                deal(skip + shown)
            }
            .accessibilityIdentifier("stop-swap-more")
        } else {
            DomyText(
                skip > 0 ? "\(total) 張都發完了，沒有別的了。" : "可以換的就這 \(total) 張，沒有別的了。",
                .subheadline, tone: .secondary, align: .center
            )
            .frame(maxWidth: .infinity)
            .padding(.vertical, T.Space.s2)
            .accessibilityIdentifier("stop-swap-end")
            if skip > 0 {
                DomyButton("從第一張再看一次", variant: .plain, fullWidth: true) {
                    deal(0)
                }
                .accessibilityIdentifier("stop-swap-again")
            }
        }
    }

    /// 按鈕上的張數用國字：一張、兩張、三張
    private func handCount(_ n: Int) -> String {
        switch n {
        case 1: return "一"
        case 2: return "兩"
        case 3: return "三"
        default: return " \(n) "
        }
    }

    /// 發下一手（或從頭發）。選中的回到那一手的第一張
    private func deal(_ from: Int) {
        withAnimation(Motion.change) {
            dealt = from
            picked = nil
        }
    }

    /// 選中那張牌的說明：全名（牌面放不下的在這裡看得到）、要先訂和花費、離上一站多久、哪一帶和停留多久
    private func infoCard(_ p: Place) -> some View {
        return Card {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(nameGlued(p.n), .headline)
                    .accessibilityLabel(p.n)
                if let cost = swapCostLine(p) {
                    DomyText(sentenceGlued(cost), .subheadline, tone: .strong)
                        .accessibilityLabel(cost)
                }
                if let near = fromPrev(p) {
                    DomyText(legGlued(near), .subheadline)
                        .accessibilityLabel(near)
                }
                DomyText(sentenceGlued(detail(p)), .subheadline, tone: .secondary)
                    .accessibilityLabel(detail(p))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stop-swap-info")
    }

    /// 候選離上一站（這天第一站是離住的地方）怎麼去、大概多久，手機算的，一律帶（估）。算不出來（沒有位置）是 nil
    private func fromPrev(_ p: Place) -> String? {
        let stopId: String = it.id
        guard let at = findItem(trip, stopId)?.s else { return nil }
        let all: [Found] = dayStops(trip, at.day)
        guard let index = all.firstIndex(where: { (x: Found) -> Bool in x.it.id == stopId }) else { return nil }
        let st: Settings = tripSettings(store.s.settings, trip.tweaks)
        let from: GeoPt = index == 0 ? homePtAt(st, trip, at.day, .start) : GeoPt(all[index - 1].it)
        guard let way = tripLeg(trip, st, at.day, at.part, from, GeoPt(p)) else { return nil }
        let origin: String = index == 0 ? "住的地方" : "上一站"
        if way.mode == LEG_BESIDE { return "就在\(origin)旁邊（估）" }
        if way.mode == LEG_ROLL { return "離\(origin)\(rollText(way))" }
        // Leg.mode 是引擎寫的那幾個字（走路、地鐵、地鐵或公車、計程車、火車或巴士），走路、開車以外前面補「搭」
        let by: String = way.mode == "走路" || way.mode == LEG_DRIVE ? way.mode : "搭\(way.mode)"
        return "離\(origin)\(by)約 \(way.min) 分鐘（估）"
    }

    /// 哪一帶、建議停留。要先訂和花費在 swapCostLine
    private func detail(_ p: Place) -> String {
        let name: String = AREA[need: p.a]
        var place: String = name
        if let mine = it.a {
            // 「首爾近郊（當日來回）」自己帶括號，外面不再包一層
            let same: String = name.contains("（") ? "同一帶\(name)" : "同一帶（\(name)）"
            place = p.a == mine ? same : "隔壁的\(name)"
        }
        return "\(place)，建議停留\(suggestedStay(p))（估）。"
    }
}

// MARK: - 不去這一站（半頁）

/// 是這次不想去，還是以後都不要排。choice 傳 nil 是只這次
struct StopDropPane: View {
    let it: Stop
    let choices: [LearnChoice]
    let onPick: (LearnChoice?) -> Void
    let onClose: () -> Void

    var body: some View {
        SheetScaffold("不去「\(it.n)」", onClose: onClose) {
            DomyText("是這次不想去，還是以後都不要排？")
            DomyButton("只是這次不想，放到下次再來", fullWidth: true) {
                onPick(nil)
            }
            .accessibilityIdentifier("stop-drop-once")
            ForEach(choices, id: \.kind) { (c: LearnChoice) in
                DomyButton(
                    c.kind == .place ? "以後不排這一站" : "以後不排「\(c.n)」",
                    variant: .secondary, fullWidth: true
                ) {
                    onPick(c)
                }
                .accessibilityIdentifier("stop-drop-\(c.kind.rawValue)")
            }
            DomyButton("算了，留著", variant: .plain, fullWidth: true, action: onClose)
                .accessibilityIdentifier("stop-drop-cancel")
            DomyText("「以後不排」記在「平常的我」，隨時可以拿掉。", .footnote, tone: .secondary)
        }
        .sheetHeights([.medium, .large])
    }
}
