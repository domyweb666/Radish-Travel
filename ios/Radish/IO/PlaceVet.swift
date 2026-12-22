// AI 提的地點先查證：Apple 地圖查得到位置的才標「位置查得到」。
// AppStore.talkSend 在 AI 回來之後、改行程之前叫這一支。
// 現在只把 AI 自己寫的 _seen 拿掉，那個記號只有 app 能寫；跟地圖查證由資料包更新那一包接著填。
import Foundation

@MainActor
func vetPlaces(_ out: BrainOut) async -> BrainOut {
    var next: BrainOut = out
    next.ops = stripSeen(out.ops)
    return next
}
