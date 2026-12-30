// 復原紀錄存到手機裡：關掉 app 再開還能退（2026-12-30，客群模擬第三輪：釜山那位過一夜復原就沒了）。
// 另外存一個檔，不放進行程存檔：備份、匯出不會帶著二十份舊行程，舊版的存檔也不用改。
// 讀不回來（壞了、格式換了、跟現在的存檔對不上）就當沒有復原紀錄，不能讓 app 開不起來。
// 純函式，不碰檔案；什麼時候讀寫在 app 的 AppStore.swift。
import Foundation

/// 存在手機裡的那一份
struct UndoKept: Codable, Sendable {
    /// 存的時候現在這趟的代號（沒有這趟是 nil）。讀回來時跟存檔裡的對不上，就是存檔被別的東西換過了，整份不用
    var of: String?
    /// 舊的在前，最後一筆是最近的那一步
    var steps: [UndoSnap]
}

/// 復原紀錄的檔名：跟行程存檔放一起、同一個開頭。
/// 開頭不能改：PhotoStore.sweepRemoved 會保護 radish-travel-v1 開頭的檔裡提到的照片，復原拿得回來的照片才不會被刪
func undoKeptName(_ saveName: String) -> String {
    let stem: String = (saveName as NSString).deletingPathExtension
    return stem + ".undo.json"
}

/// 要寫進檔案的那一份。最多留 max 步（留最近的）；轉不出來是 nil
func undoKeptData(_ steps: [UndoSnap], of tripId: String?, max: Int) -> Data? {
    let kept: UndoKept = UndoKept(of: tripId, steps: Array(steps.suffix(Swift.max(0, max))))
    return try? JSONEncoder().encode(kept)
}

/// 檔案讀回來的復原紀錄。沒有檔、讀不懂、跟現在這趟對不上，都回空的；超過 max 步只留最近的
func undoKeptRead(_ data: Data?, of tripId: String?, max: Int) -> [UndoSnap] {
    guard let data, let kept = try? JSONDecoder().decode(UndoKept.self, from: data) else { return [] }
    if kept.of != tripId { return [] }
    return Array(kept.steps.suffix(Swift.max(0, max)))
}
