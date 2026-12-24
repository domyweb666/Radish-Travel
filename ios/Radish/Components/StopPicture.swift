// 一站的圖（2026-12-25 多米選的 B，樣張 .uiux/13-介面重新規劃-2026-12-23/場景圖/放哪裡/index.html）：
// 這趟每天的清單、去過的那一趟，放在原本圓圖示的位置；一站頁放在站名下面、那幾行字的左邊。
// 自己放了照片就用第一張照片，沒有照片才用場景圖，同一站不會兩種都出現。
// 照片在 Stop.photos，讀檔和縮小照 IO/Photos.swift 的 PhotoThumb；場景圖照 SceneArt.swift。mobile/ 沒有對應的 TS。
import SwiftUI

/// 圓角方形的一張圖。沒有照片也配不到場景圖是 nil，外面照舊放圓圖示、或不放圖。
/// 圖是裝飾，VoiceOver 不念；圖示原本念得到種類的地方，外面要自己補上那個字
@MainActor
struct StopPicture: View {
    /// 清單裡的大小，跟原本的圓圖示（CatIcon）一樣大，有沒有圖列高都不變
    static let row: CGFloat = T.Size.iconButton
    /// 一站頁裡的大小：96
    static let page: CGFloat = T.Space.s12 * 2

    private let photo: String?
    private let art: SceneArt?
    private let edge: CGFloat

    init?(photos: [String]?, scene: String?, edge: CGFloat) {
        let first: String? = photos?.first
        let drawn: SceneArt? = first == nil ? SceneArt(scene: scene) : nil
        if first == nil && drawn == nil { return nil }
        self.photo = first
        self.art = drawn
        self.edge = edge
    }

    var body: some View {
        ZStack {
            if let photo {
                PhotoThumb(ref: photo, edge: edge)
            } else if let art {
                art
            }
        }
        .frame(width: edge, height: edge)
        .clipShape(RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous))
        // 有些圖的地面是米色，跟淺色的頁面一樣，沒有細線圖的下緣會看不見
        .overlay(RoundedRectangle(cornerRadius: T.Radius.md, style: .continuous).strokeBorder(C.separator, lineWidth: T.Size.hairline))
        .accessibilityHidden(true)
    }
}

/// 一站頁站名下面那一塊：左邊圖、右邊幾行字。沒有圖就只有字，靠左，跟原本一樣。
/// 字比圖矮時對著圖上下置中，比圖高時從圖的上緣往下長。輔助使用的大字並排會把字擠成一條，改成圖在上、字在下
@MainActor
struct StopSide<Lines: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize: DynamicTypeSize
    private let picture: StopPicture?
    private let lines: Lines

    init(_ picture: StopPicture?, @ViewBuilder lines: () -> Lines) {
        self.picture = picture
        self.lines = lines()
    }

    var body: some View {
        if let picture {
            Group {
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: T.Space.s3) {
                        picture
                        lines
                    }
                } else {
                    HStack(alignment: .top, spacing: T.Space.s4) {
                        picture
                        lines
                            .frame(maxWidth: .infinity, minHeight: StopPicture.page, alignment: .leading)
                    }
                }
            }
            // 站名到字是 8，到圖要 12
            .padding(.top, T.Space.s1)
        } else {
            lines
        }
    }
}
