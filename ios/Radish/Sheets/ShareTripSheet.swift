// 傳給旅伴看（這趟的設定 → 傳給旅伴看，SheetReq.shareTrip）。三顆：
// 整趟（一個網頁檔）、大字版（A4 的 PDF，給長輩印出來看）、用文字傳（貼在聊天裡的純文字）。
// 三種放哪些欄位都由 RadishCore/ShareTrip.swift 的 sharePlan 挑。住的地方預設不放，每次打開都是關的。
// 訂好的站自己記的時間會放，三種都一樣（多米 2026-12-24 定）。
// 整趟的每一站有地圖連結；沒打開「放上住的地方」時，住處和旁邊的站沒有連結（2026-12-29）。
import SwiftUI

struct ShareTripSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(Sheets.self) private var sheets
    @State private var share: ShareItem?
    /// 放上住的地方。不記住上次的選擇：每次都要自己打開
    @State private var withStay: Bool = false
    /// 放上我的備註。備註裡常寫誰過敏、付了多少，所以每次都要自己打開
    @State private var withMemo: Bool = false
    /// 正在排 PDF
    @State private var busy: Bool = false

    private let privacy: String = "整趟裡的站可以點開地圖，點了才會連網路。你寫的幾點到、訂的時間會放，寫明是你自己記的。AI 寫的須知也會放在整趟和大字版，標著 AI 寫的，裡面可能提到誰不能吃什麼。照片、那一句、花費、「平常的我」的過敏、「這趟要先知道的事」都不會放。"

    /// 住處也排成一站時，開關沒開會寫成什麼先講
    private func stayFooter(_ stay: Bool, _ stayStop: Bool, _ memo: Bool) -> String {
        let said: String = memo ? (withMemo ? "你的備註也會放。" : "你的備註不會放。") + privacy : privacy
        if !stay || withStay { return said }
        let near: String = "住處和旁邊的站不放地圖連結，免得看得出你住哪。"
        return (stayStop ? "這趟的飯店、民宿會寫成「\(STAY_WORD)」。" : "") + near + said
    }

    /// 這趟有沒有寫過備註。沒有就不畫開關
    private func hasMemo(_ trip: Trip) -> Bool {
        return allItems(trip).contains { (x: Found) -> Bool in !(x.it.memo ?? "").isEmpty }
    }

    var body: some View {
        SheetScaffold("傳給旅伴看", onClose: { sheets.close() }) {
            if let trip = store.s.trip {
                DomySection {
                    ShareWayRow("整趟", note: "一個檔，旅伴用手機或電腦打開就能看", disabled: busy) {
                        sendFile(trip)
                    }
                    .accessibilityIdentifier("share-file")
                    ShareWayRow(
                        "大字版，可以列印", note: busy ? "處理中…" : "給爸媽看的 A4，每天從新的一頁開始", disabled: busy
                    ) {
                        sendBig(trip)
                    }
                    .accessibilityIdentifier("share-big")
                    ShareWayRow("用文字傳", note: nil, disabled: busy) {
                        share = ShareItem(items: [sharePlanText(plan(trip))])
                    }
                    .accessibilityIdentifier("share-text")
                }
                // 沒填住宿、也沒有把住處排成一站，就沒有東西可以放，開關不畫
                let stayStop: Bool = tripHasStayStop(trip)
                let stay: Bool = shareHasStay(trip) || stayStop
                let memo: Bool = hasMemo(trip)
                if stay || memo {
                    DomySection(footer: stayFooter(stay, stayStop, memo)) {
                        if stay {
                            ToggleRow("放上住的地方", isOn: $withStay, disabled: busy)
                                .accessibilityIdentifier("share-stay")
                        }
                        if memo {
                            ToggleRow("放上我的備註", isOn: $withMemo, disabled: busy)
                                .accessibilityIdentifier("share-memo")
                        }
                    }
                } else {
                    DomyText(privacy, .footnote, tone: .secondary)
                        .padding(.horizontal, T.Space.s4)
                }
            } else {
                DomyText("現在沒有這趟，沒有東西可以傳。", .body, tone: .secondary)
            }
        }
        .sheet(item: $share) { (item: ShareItem) in
            ShareSheet(items: item.items)
        }
    }

    private func plan(_ trip: Trip) -> SharePlan {
        return sharePlan(
            trip, store.s.settings, made: todayISO(), withStay: withStay, withMemo: withMemo, checks: store.s.checks)
    }

    private func sendFile(_ trip: Trip) {
        let html: String = sharePlanHtml(plan(trip))
        let name: String = shareFileName(tripTitle(trip)) + "-行程.html"
        guard let url = PhotoStore.writeTemp(name, html) else {
            store.say("行程檔沒做成功，等一下再試一次。")
            return
        }
        share = ShareItem(items: [url])
    }

    private func sendBig(_ trip: Trip) {
        if busy { return }
        busy = true
        let days: [String] = bigPrintHtml(plan(trip))
        let name: String = shareFileName(tripTitle(trip)) + "-大字版.pdf"
        Task { @MainActor in
            // 排版會卡住主執行緒一下，先讓「處理中…」畫出來
            try? await Task.sleep(nanoseconds: 80_000_000)
            var url: URL? = nil
            if let data = tripPdf(days) {
                url = writeTripPdf(name, data)
            }
            busy = false
            if let url {
                share = ShareItem(items: [url])
            } else {
                store.say("大字版沒做成功，等一下再試一次。")
            }
        }
    }
}

/// 一種傳法：上面是名字，下面一行小字講會拿到什麼。按下整列變灰，跟 SettingsRow 一樣
private struct ShareWayRow: View {
    let title: String
    let note: String?
    let disabled: Bool
    let action: () -> Void

    init(_ title: String, note: String?, disabled: Bool, action: @escaping () -> Void) {
        self.title = title
        self.note = note
        self.disabled = disabled
        self.action = action
    }

    private var spoken: String {
        guard let note else { return title }
        return "\(title)，\(note)"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: T.Space.s3) {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText(title, .body, tone: disabled ? .disabled : .primary)
                    if let note {
                        DomyText(note, .footnote, tone: .secondary)
                    }
                }
                .fillLeading()
                Chevron()
            }
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .disabled(disabled)
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isButton)
    }
}
