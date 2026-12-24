// 去哪個城市：開一趟最上面那兩顆（首爾、其他城市），和點「其他城市」打開的搜尋半頁。
// 沒動過就是首爾。查城市在 IO/CitySearch.swift，選到的交給 TripForm 放進表單，按「開一趟」才寫進行程。
import SwiftUI

/// 沒資料的城市，選了之後下面那一行
let CITY_BLANK_NOTE: String = "\(NO_PACK_TEXT)，會從空白開始，站由你自己加。"

/// 開一趟「去哪」：首爾、其他城市。選了別的城市，那一顆換成它的名字，點了可以再換
struct CityChoice: View {
    let city: CityInfo
    let onPick: (CityInfo) -> Void
    @State private var open: Bool = false

    var body: some View {
        let pack: Bool = cityHasPack(city.key)
        VStack(alignment: .leading, spacing: T.Space.s2) {
            ChipRow {
                Chip(SEOUL_CITY.name, selected: pack) {
                    onPick(SEOUL_CITY)
                }
                .accessibilityIdentifier("city-seoul")
                Chip(pack ? "其他城市" : city.name, selected: !pack) {
                    open = true
                }
                .accessibilityHint(pack ? "打開搜尋" : "換一個城市")
                .accessibilityIdentifier("city-other")
            }
            if !pack {
                DomyText(CITY_BLANK_NOTE, .footnote, tone: .secondary)
                    .accessibilityIdentifier("city-note")
            }
        }
        .sheet(isPresented: $open) {
            CityPickSheet(
                onPick: { (c: CityInfo) -> Void in
                    onPick(c)
                    open = false
                },
                onClose: { open = false }
            )
            .tint(C.accent)
        }
    }
}

/// 搜尋半頁：打字、一列一個城市
private struct CityPickSheet: View {
    let onPick: (CityInfo) -> Void
    let onClose: () -> Void
    @State private var text: String = ""
    @State private var search: CitySearch = CitySearch()
    @State private var task: Task<Void, Never>?

    var body: some View {
        SheetScaffold("去哪個城市", onClose: onClose) {
            DomyTextField(
                "城市", text: $text, placeholder: "打城市名，例如東京", submitLabel: .search, autoFocus: true
            )
            .accessibilityIdentifier("city-search")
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
        case .searching: return "正在查…"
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
