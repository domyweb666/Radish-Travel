// 一站頁的小提醒列：從哪出來、電梯、現場怎麼排（PlaceFact 的 exit、lift、queue）。
// 緊接在 StopInfoSection 下面，自己一塊，外面沒有卡片底。不在這趟裡的站（StopPreview）也會畫到這裡，哪一天要自己用 findItem 查。
// 現在是空殼，什麼都不畫：外面已經放好了，內容填在這個檔就會出現。
import SwiftUI

struct StopHintRows: View {
    let it: Stop

    var body: some View {
        EmptyView()
    }
}
