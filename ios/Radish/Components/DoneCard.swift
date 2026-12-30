// 這趟分頁最上面，回來後那張卡（S01 回來後，線框 .uiux/03-線框/線框/A9-Done.dc.html）。2026-12-20 從 TripCards.swift 搬出來。
import SwiftUI

/* ---------- 回來後那張 ---------- */

/// 這趟走完了：去了幾站，看這趟去過的站（推進），做成地圖網頁傳給朋友。
/// 「收起來，開新的一趟」放在卡片外面，可以復原；收好之後升起這趟的回顧（HarvestSheet.swift）。只在 phase == .done 時放進來
struct DoneCard: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets
    @State private var busy: Bool = false
    @State private var share: ShareItem? = nil
    private let trip: Trip

    init(trip: Trip) {
        self.trip = trip
    }

    var body: some View {
        let pulled: Int = visitedOf(trip).count
        VStack(alignment: .leading, spacing: T.Space.s1) {
            Card {
                VStack(alignment: .leading, spacing: T.Space.s1) {
                    DomyText("這趟走完了", .title2)
                        .accessibilityAddTraits(.isHeader)
                    DomyText(countLine(pulled), .subheadline, tone: .secondary)
                }
                if pulled > 0 {
                    actions
                }
            }
            // 跟上面那張卡隔 12，外面這一層只留 4
            NextTimeCard()
                .padding(.top, T.Space.s2)
            archiveLink
        }
        .sheet(item: $share) { (item: ShareItem) in
            ShareSheet(items: item.items)
        }
    }

    private func countLine(_ pulled: Int) -> String {
        if pulled > 0 { return "去了 \(pulled) 站。" }
        return "這趟沒有按過「去過了」的站。有去過但沒按到的，點那一站可以補。"
    }

    private var actions: some View {
        VStack(spacing: T.Space.s4) {
            DomyButton("看這趟去過的站", fullWidth: true) {
                nav.push(.visited(.current))
            }
            .accessibilityIdentifier("done-visited")
            DomyButton(
                busy ? "正在做網頁檔…" : "做成地圖網頁，傳給朋友", variant: .secondary, disabled: busy, fullWidth: true
            ) {
                makeShare()
            }
            .accessibilityIdentifier("done-share")
        }
    }

    private var archiveLink: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            DomyButton("收起來，開新的一趟", variant: .plain, size: .compact) {
                archive()
            }
            .padding(.trailing, -T.Space.s4)
            .accessibilityIdentifier("trip-archive")
        }
    }

    /// 先收好再開回顧，演到一半關掉 app 也不會掉。一站都沒去過的照原本收起來，沒有回顧。
    /// 跟「我」、我的旅行、回來後的今日那幾顆同一條（TripsScreen.swift 的 AppStore.startNewTrip）；已經在這趟分頁，不用換
    private func archive() {
        store.startNewTrip(sheets, go: {})
    }

    private func makeShare() {
        if busy { return }
        guard let v = visitedTrip(store.s, .current), !v.items.isEmpty else { return }
        busy = true
        Task { @MainActor in
            let url: URL? = await makeAlbumFile(v)
            busy = false
            if let url {
                share = ShareItem(items: [url])
            } else {
                store.say("網頁檔沒做成功，等一下再試一次。")
            }
        }
    }
}

/* ---------- 回來後的今日：開下一趟 ---------- */

/// 今日「這趟已經回來了」那張卡裡的「開下一趟」（2026-12-30 客群模擬第三輪）。隔一陣子打開停在今日，不用自己找哪裡開。
/// 跟這趟走完那張卡的「收起來，開新的一趟」同一條：這趟收進去過的地方（可以復原）、切到這趟分頁就是開一趟、升起回顧
struct NextTripButton: View {
    @Environment(AppStore.self) private var store
    @Environment(Nav.self) private var nav
    @Environment(Sheets.self) private var sheets

    var body: some View {
        DomyButton("開下一趟", fullWidth: true) {
            store.startNewTrip(sheets, go: { nav.show(.trip) })
        }
        .accessibilityIdentifier("today-next-trip")
    }
}

/* ---------- 下次要記得 ---------- */

/// 「下次排的時候，要記得什麼？」：點一顆就好，不答也沒關係。答過剩一行，寫改了什麼、去哪裡改。
/// 一站都沒去過、沒有東西可以改就不出現。選項和改哪一套的規則在 RadishCore 的 NextTime.swift
private struct NextTimeCard: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        let options: [NextTime] = nextTimeOptions(store.s)
        if let line = nextTimeDone(store.s) {
            Card {
                DomyText(line, .subheadline, tone: .secondary)
                    .accessibilityIdentifier("next-time-done")
            }
        } else if !options.isEmpty {
            Card {
                DomyText(NEXT_TIME_ASK, .headline)
                    .accessibilityAddTraits(.isHeader)
                ChipRow {
                    ForEach(options, id: \.self) { (pick: NextTime) in
                        Chip(nextTimeLabel(pick), onSurface: true) {
                            answer(pick)
                        }
                        .accessibilityIdentifier("next-time-\(pick.rawValue)")
                    }
                }
            }
        }
    }

    private func answer(_ pick: NextTime) {
        Haptic.select()
        store.act(undoable: true) { (d: inout AppState) -> String? in
            return answerNextTime(&d, pick)
        }
    }
}
