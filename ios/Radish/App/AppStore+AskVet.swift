// 請 AI 給候選的那幾種：AI 回來之後先查地圖，拿到真的座標再算距離、再列出來。規則在 RadishCore/AskVet.swift。
//
// 用法，在 askOnce 的 done 裡：
//   return askVetThen(key, codes.back(raw.ops), city: trip.cityNow) { list in
//       let ops = askVetted(list, unsure: true)     查不到的、說不準的收不收自己決定
//       … 收好結果，回 .good、.empty、.changed
//   }
// 查的時候行程可能又改過，要比的話在裡面自己再比一次（askStill 或 askSameTrip）。
import Foundation

extension AppStore {
    /// 查地圖的時候畫面照舊在等，查完叫 then，照它回的收尾。回傳的直接當 askOnce 的 done 的結果
    func askVetThen(
        _ key: String, _ ops: [Any], city: CityInfo, then: @escaping @MainActor ([AskVetOp]) -> AskDone
    ) -> AskDone {
        var since: Date = Date()
        if case .waiting(let at) = askRun(key).stage { since = at }
        let start: Date = since
        // done 回去之後 askOnce 會把 stage 放回 idle，這個 Task 排在它後面，馬上接著等
        Task { @MainActor in
            self.askSet(key) { (r: inout AskRun) -> Void in r.stage = .waiting(since: start) }
            let list: [AskVetOp] = await askVet(ops, city: city)
            let got: AskDone = then(list)
            self.askSet(key) { (r: inout AskRun) -> Void in
                switch got {
                case .good: r.stage = .idle
                case .empty: r.stage = .empty
                case .changed: r.stage = .changed
                }
            }
        }
        return .good
    }
}

/// 每一步的地點查一次地圖，照原本的順序回。說不準的拿掉 AI 的座標再查一次
@MainActor
func askVet(_ ops: [Any], city: CityInfo) async -> [AskVetOp] {
    let steps: [[String: Any]] = ops.compactMap { (raw: Any) -> [String: Any]? in raw as? [String: Any] }
    var list: [AskVetOp] = askVetRead(steps, await askLookUp(askVetBatches(steps), city))
    let again: [Int] = list.indices.filter { (i: Int) -> Bool in list[i].look == .unsure }
    if again.isEmpty { return list }
    let rest: [[String: Any]] = again.map { (i: Int) -> [String: Any] in list[i].op }
    let more: [AskVetOp] = askVetRead(rest, await askLookUp(askVetBatches(rest, spots: false), city))
    // 第二次還是沒查到的維持說不準：第一次有查到像的，不能說地圖上沒有
    for (n, i) in again.enumerated() where more[n].look == .found { list[i] = more[n] }
    return list
}

@MainActor
private func askLookUp(_ batches: [[Any]], _ city: CityInfo) async -> [Any] {
    var out: [Any] = []
    for batch in batches {
        let got: BrainOut = await vetPlaces(BrainOut(reply: "", ops: batch), city: city)
        out += got.ops
    }
    return out
}
