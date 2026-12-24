// 牌面的場景圖：哪個地點用哪一張（介面重新規劃片 10）。mobile/ 沒有對應的 TS。
// 對照表在 Resources/scenes.json，是手寫的獨立一份：seoul.json 是 export-seoul.ts 轉出來的，重轉會被蓋掉，所以不放進去。
// 這裡只管「地點 → 場景代號」。哪幾張已經畫好、長什麼樣在 app 的 Components/SceneArt.swift，
// 還沒畫的、對不到的（別的城市、資料包之後新加的地點）牌面不放場景圖。
// 片 12 的「晚上適合」那幾站（evening）放同一個檔：選牌問晚上想做什麼時從這裡發（CardDeal.swift）。
import Foundation

struct CardScenes: Codable, Sendable {
    /// 場景代號 → 用這張圖的地點代號
    var scenes: [String: [String]]
    /// 晚上適合去的地點代號。舊的檔沒有這一欄
    var evening: [String]? = nil

    /// 跟著 app 打包的那一份
    static let bundled: CardScenes = load()

    /// 讀不到不擋 app：圖是裝飾，沒有就整份當空的，牌面照樣看得到名字。有沒有包進去由單元測試擋
    private static func load() -> CardScenes {
        #if SWIFT_PACKAGE
            let bundle = Bundle.module
        #else
            let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: "scenes", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let out = try? JSONDecoder().decode(CardScenes.self, from: data)
        else { return CardScenes(scenes: [:]) }
        return out
    }
}

/// 地點代號 → 場景代號。同一個地點寫在兩張圖底下的話，照場景代號的字母順序留前面那張（不該發生，測試會擋）
let CARD_SCENE: [String: String] = cardSceneTable(CardScenes.bundled)

func cardSceneTable(_ data: CardScenes) -> [String: String] {
    var out: [String: String] = [:]
    for scene in data.scenes.keys.sorted() {
        for id in data.scenes[scene] ?? [] where out[id] == nil {
            out[id] = scene
        }
    }
    return out
}

/// 這個地點的牌面用哪一張場景圖。對不到是 nil
func sceneOf(_ placeId: String) -> String? {
    return CARD_SCENE[placeId]
}
