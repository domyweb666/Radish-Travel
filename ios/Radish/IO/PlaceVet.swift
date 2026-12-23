// AI 提的地點先查證：Apple 地圖查得到位置的才標「位置查得到」，查不到的不排，說不準的照排、標未核對。
// AppStore.talkSend 在 AI 回來之後、改行程之前叫 vetPlaces。規則在 RadishCore/PlaceVetRules.swift。
// 送去 Apple 地圖的只有 AI 提的店名，不帶使用者說的話和行程。
// UI 測試沒帶 -uitest-places 時 lookupPlace 一律回查不了，所以地點照排、維持未核對。
import Foundation

/// 收每一個的結果。全部到齊、或時間到，就放行；放行之後才到的不收
@MainActor
private final class VetBoard {
    private(set) var answers: [VetAsk: VetAnswer] = [:]
    private let total: Int
    private var closed: Bool = false
    private var waiter: CheckedContinuation<Void, Never>?

    init(_ total: Int) {
        self.total = total
    }

    func put(_ ask: VetAsk, _ answer: VetAnswer) {
        if closed { return }
        answers[ask] = answer
        if answers.count >= total { close() }
    }

    func close() {
        closed = true
        let waiting: CheckedContinuation<Void, Never>? = waiter
        waiter = nil
        waiting?.resume()
    }

    func wait() async {
        if closed { return }
        await withCheckedContinuation { (next: CheckedContinuation<Void, Never>) -> Void in
            waiter = next
        }
    }
}

/// 查一個：先用韓文名（別的城市是當地名稱），沒有或查到別家再用中文名
@MainActor
private func vetOne(_ ask: VetAsk, _ city: CityInfo) async -> VetAnswer {
    var names: [String] = []
    if !ask.kr.isEmpty { names.append(ask.kr) }
    if !names.contains(ask.n) { names.append(ask.n) }
    var near: (lat: Double, lng: Double)? = nil
    if let lat = ask.lat, let lng = ask.lng { near = (lat: lat, lng: lng) }
    var best: VetAnswer = VetAnswer.missing
    for name in names {
        if Task.isCancelled { return VetAnswer.unsure }
        let hit: MapLookup = await lookupPlace(name, near: near, city: city)
        switch hit {
        case .failed:
            return VetAnswer.unsure
        case .none:
            continue
        case .found(let spot):
            let answer: VetAnswer = vetJudge(ask, name: spot.name, kr: spot.kr, lat: spot.lat, lng: spot.lng)
            if case .found = answer { return answer }
            if answer == VetAnswer.unsure { best = VetAnswer.unsure }
        }
    }
    return best
}

/// 最多等 VET_SECONDS 秒。用各自獨立的 Task，不用 TaskGroup：TaskGroup 會等每一個都停下來才放行，
/// 有一個查詢不理取消，整句就會卡住
@MainActor
func vetPlaces(_ out: BrainOut, city: CityInfo = SEOUL_CITY) async -> BrainOut {
    let plan: (ops: [Any], asks: [VetAsk]) = vetPlan(out.ops, city: city)
    var next: BrainOut = out
    next.ops = plan.ops
    if plan.asks.isEmpty { return next }
    let board: VetBoard = VetBoard(plan.asks.count)
    let jobs: [Task<Void, Never>] = plan.asks.map { (ask: VetAsk) -> Task<Void, Never> in
        return Task { @MainActor in
            let answer: VetAnswer = await vetOne(ask, city)
            board.put(ask, answer)
        }
    }
    let timer: Task<Void, Never> = Task { @MainActor in
        try? await Task.sleep(for: .seconds(VET_SECONDS))
        board.close()
    }
    await board.wait()
    timer.cancel()
    for job in jobs { job.cancel() }
    return vetApply(next, board.answers, city: city)
}
