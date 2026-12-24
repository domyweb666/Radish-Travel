// 牌（介面重新規劃片 10，畫面規格「牌的長相」）：白底、上面一張場景圖、下面牌名和分類；選中的有外框、往上浮。
// 換一個的三張牌（Screens/StopScreenParts.swift 的 StopSwapPane）先用，片 12 開一趟選牌也用同一份。
// PlaceCard 是一張牌，只吃一個地點和幾個顯示用的旗標，不知道自己在哪個流程裡；PlaceCardHand 是並排的一手牌。
// 牌沒有等級，牌面不印星級；牌的順序是外面給的順序，這裡不重排。
// 首爾每一站都有場景圖（Components/SceneArt.swift）；別的城市的地點沒有圖，放種類圖示，不拿別張圖頂。
import SwiftUI

struct PlaceCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let place: Place
    /// 選中：外框加往上浮
    var selected: Bool
    /// 選中時要不要往上浮。並排、上面留了空才浮（PlaceCardHand 會留）；直排、放在格子裡的不浮
    var lifts: Bool
    /// 橫的：圖在左、字在右，一張佔一列。輔助使用的大字並排放不下時用
    var wide: Bool
    /// 分類那一行寫什麼。沒給就寫地點的種類（古蹟地標、市場…，Kit/Icons.swift 的 kindName）
    var caption: String?
    let onTap: () -> Void

    init(
        _ place: Place, selected: Bool = false, lifts: Bool = true, wide: Bool = false, caption: String? = nil,
        onTap: @escaping () -> Void
    ) {
        self.place = place
        self.selected = selected
        self.lifts = lifts
        self.wide = wide
        self.caption = caption
        self.onTap = onTap
    }

    private var kind: String {
        return caption ?? kindName(place)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: T.Radius.lg, style: .continuous)
        let lifted: Bool = selected && lifts
        Button(action: onTap) {
            face
                .padding(T.Space.s1)
                .frame(maxWidth: .infinity, alignment: .leading)
                // 陰影只給白底這一塊。掛在整張牌上，裡面的圖也會投影，牌名後面會多一片灰（2026-12-25 截圖看到）
                .background {
                    shape
                        .fill(C.surface)
                        .shadow(
                            color: C.shadow.opacity(lifted ? T.Elevation.level2.opacity : 0),
                            radius: lifted ? T.Elevation.level2.radius : 0, x: 0,
                            y: lifted ? T.Elevation.level2.y : 0
                        )
                }
                // 框畫在裡面，選中前後牌一樣大，旁邊的不會被推開
                .overlay {
                    if selected {
                        shape.strokeBorder(C.textPrimary, lineWidth: T.Size.hairline * 2)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(PressStyle())
        .offset(y: lifted ? -T.Space.s2 : 0)
        .animation(reduceMotion ? nil : Motion.change, value: selected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(place.n)，\(kind)")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : [.isButton])
    }

    @ViewBuilder
    private var face: some View {
        if wide {
            HStack(alignment: .center, spacing: T.Space.s3) {
                art
                    .frame(width: T.Size.emptyIcon, height: T.Size.emptyIcon)
                words(nameLines: nil)
                    .fillLeading()
            }
            .padding(.trailing, T.Space.s2)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                art
                // 牌名最多三行，放不下的尾巴收掉：全名由用牌的畫面在別處寫（換一個是牌下面那張卡）
                words(nameLines: 3)
                    .padding(.vertical, T.Space.s1 + T.Space.s1 / 2)
                    .padding(.horizontal, T.Space.s2)
            }
        }
    }

    private func words(nameLines: Int?) -> some View {
        return VStack(alignment: .leading, spacing: 0) {
            // 一行只放得下五六個字：短的一段各自黏住，不會斷成「明／洞劇場」。整張牌另外念，這裡不影響
            DomyText(sentenceGlued(place.n), .subheadline, weight: .semibold, lines: nameLines)
            DomyText(kind, .caption, tone: .secondary, lines: nameLines == nil ? nil : 2)
        }
    }

    /// 近正方形的圖。整張牌念的是牌名和分類，圖不另外念
    private var art: some View {
        ZStack {
            if let scene = SceneArt(scene: sceneOf(place.id)) {
                scene
            } else {
                C.surfaceMuted
                CatIcon(place)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
        .accessibilityHidden(true)
    }
}

/// 一手牌：最多三張並排，每張佔三分之一寬；不到三張的靠左，空的位置留著，牌不會變大。
/// 輔助使用的大字並排放不下，改成一張一列的橫牌。
/// 每張牌的識別碼是 idPrefix 加地點代號（例：stop-swap-p8）；選中的那張帶 isSelected。
/// 點了只回報點到哪一張（onPick），選中哪張、要不要換下一手都由外面管
struct PlaceCardHand: View {
    /// 一手最多幾張並排
    static let columns: Int = 3
    @Environment(\.dynamicTypeSize) private var typeSize
    let places: [Place]
    /// 選中那張的地點代號。沒有選中的給 nil
    let selected: String?
    let idPrefix: String
    /// 分類那一行要自己寫的話給這個。沒給照地點的種類
    var caption: ((Place) -> String)?
    let onPick: (Place) -> Void

    init(
        _ places: [Place], selected: String?, idPrefix: String, caption: ((Place) -> String)? = nil,
        onPick: @escaping (Place) -> Void
    ) {
        self.places = places
        self.selected = selected
        self.idPrefix = idPrefix
        self.caption = caption
        self.onPick = onPick
    }

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: T.Space.s2) {
                ForEach(places, id: \.id) { (p: Place) in
                    card(p, wide: true)
                }
            }
        } else {
            let shown: [Place] = Array(places.prefix(PlaceCardHand.columns))
            let blanks: Int = PlaceCardHand.columns - shown.count
            HStack(alignment: .top, spacing: T.Space.s2) {
                ForEach(shown, id: \.id) { (p: Place) in
                    card(p, wide: false)
                }
                ForEach(0..<blanks, id: \.self) { (_: Int) in
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .frame(height: 0)
                        .accessibilityHidden(true)
                }
            }
            // 選中的那張往上浮 8，上面先讓出來，才不會疊到上一塊
            .padding(.top, T.Space.s2)
        }
    }

    private func card(_ p: Place, wide: Bool) -> some View {
        let line: String? = caption.map { (f: (Place) -> String) -> String in f(p) }
        return PlaceCard(p, selected: p.id == selected, lifts: !wide, wide: wide, caption: line) {
            onPick(p)
        }
        .accessibilityIdentifier("\(idPrefix)-\(p.id)")
    }
}
