// 去哪個城市：開一趟第一步最上面那一列（去哪、現在選的城市、換城市），和點了打開的搜尋半頁。
// 沒動過就是首爾。查城市在 IO/CitySearch.swift，選到的交給 TripForm 放進表單，按「開一趟」才寫進行程。
// 2026-12-24（介面重新規劃片 6）：原本是兩顆膠囊（首爾、其他城市），改成一列；要換回首爾，在半頁最上面那一列。
import SwiftUI

/// 沒資料的城市接下來會怎樣。叫得到 AI 是請 AI 排，叫不到才從空白開始（跟 StartTrip 的 whole 同一個條件）
private func cityBlankNote(_ aiOn: Bool) -> String {
    return aiOn ? "AI 會幫你排，排好隨時能改。" : "會從空白開始，站由你自己加。"
}

/// 開一趟「去哪」：一列白卡，寫現在選的城市，點了打開搜尋半頁換城市
struct CityChoice: View {
    @Environment(AppStore.self) private var store
    let city: CityInfo
    let onPick: (CityInfo) -> Void
    @State private var open: Bool = false

    var body: some View {
        let pack: Bool = cityHasPack(city.key)
        VStack(alignment: .leading, spacing: T.Space.s2) {
            Button {
                open = true
            } label: {
                row
            }
            .buttonStyle(PressStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("去哪，\(city.name)")
            .accessibilityHint("換城市")
            .accessibilityAddTraits(.isButton)
            // 識別碼沿用原本「其他城市」那一顆：點了一樣是打開搜尋
            .accessibilityIdentifier("city-other")
            if !pack {
                DomyText("\(NO_PACK_TEXT)，\(cityBlankNote(store.wholeOn))", .footnote, tone: .secondary)
                    .accessibilityIdentifier("city-note")
            }
        }
        .sheet(isPresented: $open) {
            CityPickSheet(
                current: city,
                aiOn: store.wholeOn,
                onPick: { (c: CityInfo) -> Void in
                    onPick(c)
                    open = false
                },
                onClose: { open = false }
            )
            .tint(C.accent)
        }
    }

    private var row: some View {
        HStack(spacing: T.Space.s3) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText("去哪", .caption, tone: .secondary)
                DomyText(city.name, .headline)
            }
            .fillLeading()
            // 產品色的字，跟其他點得下去的小字同一個樣子（原本是灰字，看不出能按）
            DomyText("換城市", .subheadline, tone: .strong, weight: .semibold, lines: 1)
            Chevron()
        }
        .padding(.horizontal, T.Space.s4)
        .padding(.vertical, T.Space.s3)
        .frame(minHeight: T.Size.row)
        .background(C.surface, in: RoundedRectangle(cornerRadius: T.Radius.xl, style: .continuous))
        .contentShape(Rectangle())
    }
}

/// 搜尋半頁：最上面是有整理好資料的城市，下面打字查別的，一列一個城市
private struct CityPickSheet: View {
    /// 現在選的城市
    let current: CityInfo
    /// 叫不叫得到 AI 排整趟，決定別的城市那句怎麼寫
    let aiOn: Bool
    let onPick: (CityInfo) -> Void
    let onClose: () -> Void
    @State private var text: String = ""
    @State private var search: CitySearch = CitySearch()
    @State private var task: Task<Void, Never>?

    /// 還沒打字才放整理好資料的那一列，打了字就讓給查到的結果
    private var blank: Bool {
        return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        SheetScaffold("去哪個城市", onClose: onClose) {
            DomyTextField(
                "城市", text: $text, placeholder: "打城市名，例如東京", submitLabel: .search, autoFocus: true
            )
            .accessibilityIdentifier("city-search")
            if blank {
                DomySection(footer: "其他城市還沒有整理好的資料，\(cityBlankNote(aiOn))") {
                    DomyListRow(
                        meta: "資料整理好了，可以幫你排", title: SEOUL_CITY.name,
                        selected: cityHasPack(current.key), pick: true
                    ) {
                        onPick(SEOUL_CITY)
                    }
                    .accessibilityIdentifier("city-seoul")
                }
            }
            if !search.hits.isEmpty {
                DomySection {
                    ForEach(Array(search.hits.enumerated()), id: \.element.id) { index, hit in
                        CityRow(hit: hit, busy: search.choosing == hit.id) {
                            choose(hit)
                        }
                        .accessibilityIdentifier("city-row-\(index)")
                    }
                }
            }
            if let line {
                DomyText(line, .footnote, tone: .secondary)
                    .accessibilityIdentifier("city-status")
            }
        }
        .presentationDetents([.large])
        .onChange(of: text) { (_: String, now: String) in
            search.ask(now)
        }
        // 網路回來了：剛剛那個字自己再查一次
        .onChange(of: NetWatch.shared.online) { (_: Bool, now: Bool) in
            if now && search.stage == .offline {
                search.ask(text, again: true)
            }
        }
        .onDisappear {
            task?.cancel()
            search.stop()
        }
    }

    private var line: String? {
        switch search.stage {
        case .idle, .listed: return nil
        case .searching: return "查詢中…"
        case .empty: return "找不到這個城市，換個寫法再試。"
        case .offline: return "現在沒有網路，連上再查城市。"
        case .failed: return "現在查不了，等一下再試。"
        }
    }

    private func choose(_ hit: CityHit) {
        if search.choosing != nil { return }
        task = Task { @MainActor in
            guard let city = await search.choose(hit), !Task.isCancelled else { return }
            Haptic.select()
            onPick(city)
        }
    }
}

/// 一個城市：名字，第二行寫國家
private struct CityRow: View {
    let hit: CityHit
    let busy: Bool
    let action: () -> Void

    private var note: String {
        return busy ? "查位置中…" : hit.note
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: T.Space.s1) {
                DomyText(hit.name, .body)
                if !note.isEmpty {
                    DomyText(note, .footnote, tone: .secondary)
                }
            }
            .fillLeading()
            .padding(.vertical, T.Space.s3)
            .frame(minHeight: T.Size.row)
            .padding(.horizontal, T.Space.s4)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .padding(.horizontal, -T.Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(note.isEmpty ? hit.name : "\(hit.name)，\(note)")
        .accessibilityAddTraits(.isButton)
    }
}
