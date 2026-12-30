// 去哪個城市：開一趟第一步最上面那一列（去哪、現在選的城市、換城市），和點了打開的搜尋半頁。
// 一開始沒有選，沒選不能下一步。查城市在 IO/CitySearch.swift，選到的交給 TripForm 放進表單，按「開一趟」才寫進行程。
// 2026-12-24（介面重新規劃片 6）：原本是兩顆膠囊（首爾、其他城市），改成一列；首爾在半頁最上面那一列，沒有預選。
import SwiftUI

/// 選了沒資料的城市，那一列下面寫的那一句（跟 StartTrip 的 whole 同一個條件）。
/// 叫得到 AI：照實講 AI 會照他填的排、哪些是估的，不先講「沒有資料」，免得以為 app 不做這個城市（客群模擬第三輪 D7）。
/// 叫不到才講沒有資料、從空白開始
private func cityPickedNote(_ aiOn: Bool) -> String {
    if aiOn { return "AI 會照你填的排整趟。營業時間、路上多久是估的，排好隨時能改。" }
    return "\(NO_PACK_TEXT)，會從空白開始，站由你自己加。"
}

/// 搜尋半頁首爾那一列下面寫的：只列一列不代表只能去首爾，別的城市打名字就選得到
private func cityOthersNote(_ aiOn: Bool) -> String {
    if aiOn { return "別的城市在上面打名字就選得到，AI 一樣會照你填的排整趟。" }
    return "別的城市在上面打名字就選得到。現在沒接 AI，會從空白開始，站由你自己加。"
}

/// 開一趟「去哪」：一列白卡，寫現在選的城市（還沒選就寫還沒選），點了打開搜尋半頁
struct CityChoice: View {
    @Environment(AppStore.self) private var store
    /// 還沒選是 nil
    let city: CityInfo?
    let onPick: (CityInfo) -> Void
    @State private var open: Bool = false

    /// 選了，而且那裡沒有整理好的資料。還沒選不算（cityHasPack(nil) 是舊檔的意思，會回有）
    private var noPack: Bool {
        guard let city else { return false }
        return !cityHasPack(city.key)  // city-ok: 只決定要不要寫下面那句（AI 會照你填的排，或沒接 AI 從空白開始）
    }

    private var cityName: String {
        return city?.name ?? "還沒選"
    }

    private var actionName: String {
        return city == nil ? "選城市" : "換城市"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: T.Space.s2) {
            Button {
                open = true
            } label: {
                row
            }
            .buttonStyle(PressStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("去哪，\(cityName)")
            .accessibilityHint(actionName)
            .accessibilityAddTraits(.isButton)
            // 識別碼沿用原本「其他城市」那一顆：點了一樣是打開搜尋
            .accessibilityIdentifier("city-other")
            if noPack {
                DomyText(cityPickedNote(store.wholeOn), .footnote, tone: .secondary)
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
                DomyText(cityName, .headline, tone: city == nil ? .secondary : .primary)
            }
            .fillLeading()
            // 產品色的字，跟其他點得下去的小字同一個樣子（原本是灰字，看不出能按）
            DomyText(actionName, .subheadline, tone: .strong, weight: .semibold, lines: 1)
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
    /// 現在選的城市。還沒選是 nil，哪一列都不打勾
    let current: CityInfo?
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

    private var onSeoul: Bool {
        return current?.key == SEOUL_CITY.key  // city-ok: 首爾那一列打不打勾
    }

    var body: some View {
        SheetScaffold("去哪個城市", onClose: onClose) {
            DomyTextField(
                "城市", text: $text, placeholder: "打城市名，例如東京", submitLabel: .search, autoFocus: true
            )
            .accessibilityIdentifier("city-search")
            if blank {
                DomySection(footer: cityOthersNote(aiOn)) {
                    DomyListRow(
                        meta: "多了休館日和地鐵班表", title: SEOUL_CITY.name,  // city-ok: 首爾多了休館日和班表，放在搜尋最上面，沒有預選
                        selected: onSeoul, pick: true
                    ) {
                        onPick(SEOUL_CITY)  // city-ok: 點了首爾那一列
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
