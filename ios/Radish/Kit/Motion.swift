// 動作代號表：全 app 的動畫曲線只從這裡取值，不准在畫面裡自己寫 .easeInOut(duration:)。
// 照 ios/手感指南.md 第四節：曲線用系統內建的 .snappy、.smooth、.bouncy。
// 收一張牌那一段（PullMoment.swift）的節奏自己定，不走這張表。
//
// | 情境                                     | 動畫       | 震動                    |
// |------------------------------------------|------------|-------------------------|
// | 按壓可點元件                             | press      | 無                      |
// | 切分頁、切每天                           | 無         | Haptic.select()         |
// | 排好一趟、記一筆、存好設定               | change     | Haptic.notify(.success) |
// | 拿掉一站、刪一筆                         | change     | Haptic.impact(.light)   |
// | 其他資料變化（換一個、移動、打勾）       | change     | 無                      |
// | 出錯                                     | 無位移     | Haptic.notify(.error)   |
// | 提示條、浮層、捲到某一塊、地圖鏡頭       | transition | 無                      |
// | 數字變化                                 | change     | 無。DomyText 加 numeric: true |
// | 展開收合（會推動下面一整片內容）         | expand     | 無                      |
// | 開關、選單                               | 系統自己的 | 不加，加了會重複        |
// | 換一版：換掉的站翻一下再攤開             | flip       | Haptic.select() 一次    |
// | AI 改到的站亮一下再退掉                  | glowIn、glowOut | 無                 |
// | 東西放進行李箱，箱子彈一下               | settle     | 沿用打勾原本的，不多加  |
// | 回顧：牌一張張插進行李箱                 | fall       | 全部落完 Haptic.notify(.success) 一次 |
// | 新貼紙第一次點開，啪一聲貼上去           | celebrate  | 貼到的那一刻 Haptic.impact(.medium) 一次 |
// | 大貼紙轉一轉，放手回正                   | settle     | 無                      |
//
// 換一版到回顧那四列是 2026-12-20 手感修正加的，最下面兩列是 2026-12-28 成就的貼紙。開著「減少動態效果」時都不演，直接換成最後的樣子，也不多震；
// 畫面上的結果（小標、箱子裡的東西、回顧的數字）照樣看得到。
// app 沒有自己的震動開關，震動跟著系統設定走。
import SwiftUI

enum Motion {
    // 秒數是準則 3-41 的起始值（2026-12-15）。原本用系統預設的半秒，點天數、打勾都要等。真機跟系統 app 並排比過再定
    /// 按下、放開。0.15 秒
    static let press = Animation.snappy(duration: 0.15)
    /// 資料變了：列表增減、數字換值、打勾。0.25 秒
    static let change = Animation.snappy(duration: 0.25)
    /// 提示條、浮層進出、捲到某一塊、地圖鏡頭。0.3 秒
    static let transition = Animation.smooth(duration: 0.3)
    /// 完成的那一下。0.4 秒
    static let celebrate = Animation.bouncy(duration: 0.4)
    /// 展開收合：會推動下面一整片內容的（例：「展開」出發前的事）。不彈，下面的內容才不會晃（準則 3-41）。0.25 秒
    static let expand = Animation.smooth(duration: T.Motion.transition)

    /// 換一版：翻起來、攤開各用一次，加起來 0.4 秒
    static let flip = Animation.smooth(duration: 0.2)
    /// 翻到一半要換內容的時間點，跟 flip 的秒數一樣
    static let flipHalf: Double = 0.2
    /// AI 改到的站亮起來。0.2 秒
    static let glowIn = Animation.smooth(duration: 0.2)
    /// 亮了之後停多久才退
    static let glowHold: Double = 0.5
    /// 退掉。0.6 秒
    static let glowOut = Animation.smooth(duration: 0.6)
    /// 行李箱彈一下。0.3 秒
    static let settle = Animation.bouncy(duration: 0.3)
    /// 回顧：一張牌插進行李箱。0.35 秒
    static let fall = Animation.bouncy(duration: fallSeconds)
    static let fallSeconds: Double = 0.35
    /// 第一張到最後一張開始落，前後差多久。加上 fallSeconds 在 1 秒內
    static let fallSpread: Double = 0.55
}
