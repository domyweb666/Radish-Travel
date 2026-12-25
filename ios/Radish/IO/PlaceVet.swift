// AI 提的地點先查證：Apple 地圖查得到位置的才標「位置查得到」，查不到的不排，說不準的照排、標未核對。
// AppStore.talkSend 在 AI 回來之後、改行程之前叫 vetPlaces。規則在 RadishCore/PlaceVetRules.swift。
// 兩個入口：vetPlaces 是聊天等一句話時用的（最多 6 個、等 8 秒）；vetTrip 是 AI 排整趟之後背景一站一站查，沒有總數上限。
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

/// 查一個的結果。failed 是查不了（斷線、被限流、被取消、逾時），不是名字對不上的那種說不準；整趟那條路會晚點再試一次
private struct VetLook: Sendable {
    var answer: VetAnswer
    var failed: Bool
}

/// 查一個：先用韓文名（別的城市是當地名稱），沒有或查到別家再用中文名
@MainActor
private func vetLook(_ ask: VetAsk, _ city: CityInfo) async -> VetLook {
    var names: [String] = []
    if !ask.kr.isEmpty { names.append(ask.kr) }
    if !names.contains(ask.n) { names.append(ask.n) }
    var near: (lat: Double, lng: Double)? = nil
    if let lat = ask.lat, let lng = ask.lng { near = (lat: lat, lng: lng) }
    var best: VetAnswer = VetAnswer.missing
    for name in names {
        if Task.isCancelled { return VetLook(answer: VetAnswer.unsure, failed: true) }
        let hit: MapLookup = await lookupPlace(name, near: near, city: city)
        switch hit {
        case .failed:
            return VetLook(answer: VetAnswer.unsure, failed: true)
        case .none:
            continue
        case .found(let spot):
            let answer: VetAnswer = vetJudge(ask, name: spot.name, kr: spot.kr, lat: spot.lat, lng: spot.lng)
            if case .found = answer { return VetLook(answer: answer, failed: false) }
            if answer == VetAnswer.unsure { best = VetAnswer.unsure }
        }
    }
    return VetLook(answer: best, failed: false)
}

@MainActor
private func vetOne(_ ask: VetAsk, _ city: CityInfo) async -> VetAnswer {
    return await vetLook(ask, city).answer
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

/* ---------- 整趟：一站一站查，沒有總數上限（.vibe/排整趟規格.md 第 7 節） ---------- */

/// 一站的查詢跟計時器比誰先到。先到的算數，後到的不收
@MainActor
private final class VetRace {
    private var result: VetLook?
    private var waiter: CheckedContinuation<VetLook, Never>?

    func finish(_ look: VetLook) {
        if result != nil { return }
        result = look
        let waiting: CheckedContinuation<VetLook, Never>? = waiter
        waiter = nil
        waiting?.resume(returning: look)
    }

    func wait() async -> VetLook {
        if let result { return result }
        return await withCheckedContinuation { (next: CheckedContinuation<VetLook, Never>) -> Void in
            waiter = next
        }
    }
}

/// 查一站，最多等 seconds 秒。逾時、整趟被取消都當查不了。
/// 跟上面一樣不用 TaskGroup：查詢不理取消的話，TaskGroup 會一直等它
@MainActor
private func vetLookTimed(_ ask: VetAsk, _ city: CityInfo, _ seconds: Double) async -> VetLook {
    let race: VetRace = VetRace()
    let gaveUp: VetLook = VetLook(answer: VetAnswer.unsure, failed: true)
    let job: Task<Void, Never> = Task { @MainActor in
        let look: VetLook = await vetLook(ask, city)
        race.finish(look)
    }
    let timer: Task<Void, Never> = Task { @MainActor in
        try? await Task.sleep(for: .seconds(seconds))
        race.finish(gaveUp)
    }
    let look: VetLook = await withTaskCancellationHandler {
        await race.wait()
    } onCancel: {
        Task { @MainActor in
            race.finish(gaveUp)
        }
    }
    timer.cancel()
    job.cancel()
    return look
}

/// 現在查不查得了。UI 測試的假地圖不用網路
@MainActor
private func vetCanLook() -> Bool {
    #if DEBUG
        if MapFake.on { return true }
    #endif
    return NetWatch.shared.online
}

/// 查完一站歇一下再查下一站。UI 測試不歇
@MainActor
private func vetRest() async {
    #if DEBUG
        if MapFake.testing { return }
    #endif
    try? await Task.sleep(for: .seconds(VET_STOP_GAP))
}

/// 整趟的站一站一站拿去 Apple 地圖查，沒有總數上限。每查完一站叫一次 each（站的 id、結果），讓畫面把那一站換掉；
/// 查得到的結果裡有地圖上的座標，呼叫的人用 vetStopApply 改那一站。回來的是這一輪最後的進度。
/// - 一次只查一站，查完歇 VET_STOP_GAP 秒；一站最多等 VET_STOP_SECONDS 秒
/// - 查不了的（逾時、被限流）先跳過，全部查過一輪再試 VET_TRIP_RETRY 輪，還是不行才當說不準
/// - 沒網路：停下來，還沒查的不叫 each，回來的 over 是 true，那幾站的狀態是 notYet（不是查不到）
/// - 取消（包住它的 Task 被 cancel）：馬上回來，之後不再叫 each，回來的 over 是 false，呼叫的人把這一輪丟掉
@MainActor
func vetTrip(
    _ stops: [VetStop], city: CityInfo = SEOUL_CITY, each: @MainActor (String, VetAnswer) -> Void
) async -> VetRun {
    var run: VetRun = vetRunStart(stops)
    var todo: [VetStop] = vetTripOrder(stops)
    /// 同一個地方排了兩站只查一次
    var known: [VetAsk: VetAnswer] = [:]
    var round: Int = 0
    while !todo.isEmpty {
        let last: Bool = round >= VET_TRIP_RETRY
        var again: [VetStop] = []
        var stuck: Set<VetAsk> = []
        for stop in todo {
            if Task.isCancelled { return run }
            if let old = known[stop.ask] {
                run.put(stop.id, old)
                each(stop.id, old)
                continue
            }
            if stuck.contains(stop.ask) {
                again.append(stop)
                continue
            }
            if !vetCanLook() {
                run.over = true
                return run
            }
            let look: VetLook = await vetLookTimed(stop.ask, city, VET_STOP_SECONDS)
            if Task.isCancelled { return run }
            if look.failed && !last {
                stuck.insert(stop.ask)
                again.append(stop)
            } else {
                known[stop.ask] = look.answer
                run.put(stop.id, look.answer)
                each(stop.id, look.answer)
            }
            await vetRest()
        }
        todo = again
        round += 1
    }
    run.over = true
    return run
}
