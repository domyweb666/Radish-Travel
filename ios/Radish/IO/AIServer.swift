// 送去蘿蔔旅行的 AI 後端（server/）。每一句都帶 App Attest 簽章，後端才認得是真的 app 送的，不會被別人拿網址去刷。
// 這支手機第一次用的時候跟後端註冊一次。模擬器沒有 App Attest，走不了這條路。
import CryptoKit
import DeviceCheck
import Foundation

actor AIServer {
    static let shared: AIServer = AIServer()

    private static let keyId: String = "org.domyweb.radish.attest-key"
    private static let registered: String = "org.domyweb.radish.attest-registered"

    private struct AskBody: Encodable {
        let ts: Int
        let device: String
        let say: String
        let prompt: String
        let images: [String]
    }

    private struct RegisterBody: Encodable {
        let keyId: String
        let attestation: String
        let challenge: String
    }

    private struct Challenge: Decodable {
        let challenge: String
    }

    private struct ErrorBody: Decodable {
        let error: String?
    }

    /// 同一句話永遠是同一串，後端用它認斷線重送。只送雜湊，看不出原本的字
    static func sayId(_ parts: [String]) -> String {
        let joined: String = parts.joined(separator: "\u{1F}")
        return SHA256.hash(data: Data(joined.utf8)).map { (b: UInt8) -> String in String(format: "%02x", b) }.joined()
    }

    /// 這支手機走不走得了後端。沒放簽章的（UI 測試的假後端）不用驗，算可以
    static var supported: Bool {
        return AI_SIGNED_SEND == nil || DCAppAttestService.shared.isSupported
    }

    /// 排在最後面的那一句。actor 在 await 的時候別句會插進來，所以要自己排
    private var tail: Task<Void, Never>?

    /// 送一句，回內容和狀態碼。一次只送一句，後來的等前一句有結果才開始：
    /// 後端要計數器一直往前，後簽的先到，先簽的會被當成重放；註冊也才不會同時跑兩份。
    /// 網路斷了照丟 URLError，不自己重送（使用者按「再送一次」才送）
    func ask(_ prompt: String, _ images: [String], _ say: String) async throws -> (body: Data, status: Int) {
        let before: Task<Void, Never>? = tail
        let mine: Task<(body: Data, status: Int), Error> = Task {
            _ = await before?.value
            return try await self.send(prompt, images, say)
        }
        tail = Task { _ = await mine.result }
        return try await mine.value
    }

    private func send(_ prompt: String, _ images: [String], _ say: String) async throws -> (body: Data, status: Int) {
        guard let url = URL(string: AI_ENDPOINT) else { throw AskError.badURL }
        guard DCAppAttestService.shared.isSupported else { throw AskError.noAttest }
        let device: String = try Self.device()
        var last: (body: Data, status: Int) = (body: Data(), status: 0)
        // 後端不認得這把、或計數器對不上：重簽一次再送
        for attempt in 0..<2 {
            let ask: AskBody = AskBody(
                ts: Int(Date().timeIntervalSince1970), device: device, say: say, prompt: prompt, images: images)
            let body: Data = try JSONEncoder().encode(ask)
            let signed: (key: String, assertion: String) = try await sign(body, url)
            last = try await post(
                url, body, timeout: 120,
                headers: ["x-radish-key": signed.key, "x-radish-assertion": signed.assertion])
            guard last.status == 401 else { return last }
            let code: String? = (try? JSONDecoder().decode(ErrorBody.self, from: last.body))?.error
            // 重簽還是不過：這把丟掉，下次換新的
            if code == "not_registered" || attempt == 1 { forget(signed.key) }
        }
        return last
    }

    /// 算試用句數用的代號，存在鑰匙圈。存不進去就不送，不然每次都是新的一支
    private static func device() throws -> String {
        let old: String = SecretStore.load(.aiDevice)
        if !old.isEmpty { return old }
        let made: String = UUID().uuidString
        guard SecretStore.save(.aiDevice, made) else { throw AskError.attest }
        return made
    }

    /// 丟掉這把。現在存的已經是別把就不動
    private func forget(_ key: String) {
        guard UserDefaults.standard.string(forKey: Self.keyId) == key else { return }
        UserDefaults.standard.removeObject(forKey: Self.keyId)
        UserDefaults.standard.removeObject(forKey: Self.registered)
    }

    private func sign(_ body: Data, _ url: URL) async throws -> (key: String, assertion: String) {
        let hash: Data = Data(SHA256.hash(data: body))
        let key: String = try await registeredKey(url)
        do {
            let made: Data = try await DCAppAttestService.shared.generateAssertion(key, clientDataHash: hash)
            return (key: key, assertion: made.base64EncodedString())
        } catch {
            // 重裝、換手機還原之後，舊的那把不能用了：換一把再簽
            forget(key)
        }
        let fresh: String = try await registeredKey(url)
        do {
            let made: Data = try await DCAppAttestService.shared.generateAssertion(fresh, clientDataHash: hash)
            return (key: fresh, assertion: made.base64EncodedString())
        } catch {
            throw AskError.attest
        }
    }

    /// 已經在後端註冊過的那把。沒有就做一把，跟後端拿挑戰、請 Apple 證明、送去註冊
    private func registeredKey(_ url: URL) async throws -> String {
        let store: UserDefaults = UserDefaults.standard
        let service: DCAppAttestService = DCAppAttestService.shared
        if let id = store.string(forKey: Self.keyId), store.bool(forKey: Self.registered) { return id }

        guard let challengeURL = URL(string: "/v1/attest/challenge", relativeTo: url)?.absoluteURL,
            let registerURL = URL(string: "/v1/attest/register", relativeTo: url)?.absoluteURL
        else { throw AskError.badURL }
        let got: (body: Data, status: Int) = try await post(challengeURL, Data("{}".utf8), timeout: 30, headers: [:])
        guard got.status == 200, let given = try? JSONDecoder().decode(Challenge.self, from: got.body) else {
            throw got.status == 200 ? AskError.badReply : serverError(got.status, got.body)
        }

        let key: String
        if let id = store.string(forKey: Self.keyId) {
            key = id
        } else {
            do {
                key = try await service.generateKey()
            } catch {
                throw AskError.attest
            }
            store.set(key, forKey: Self.keyId)
        }

        let proof: Data
        do {
            proof = try await service.attestKey(key, clientDataHash: Data(SHA256.hash(data: Data(given.challenge.utf8))))
        } catch {
            // Apple 那邊暫時連不上的，同一把留著下次再試；其他的這把不能用了
            if (error as? DCError)?.code != DCError.Code.serverUnavailable { forget(key) }
            throw AskError.attest
        }
        let form: RegisterBody = RegisterBody(
            keyId: key, attestation: proof.base64EncodedString(), challenge: given.challenge)
        let done: (body: Data, status: Int)
        do {
            done = try await post(registerURL, try JSONEncoder().encode(form), timeout: 30, headers: [:])
        } catch {
            // 一把只能證明一次，沒送到就換一把
            forget(key)
            throw error
        }
        guard done.status == 200 else {
            forget(key)
            throw serverError(done.status, done.body)
        }
        store.set(true, forKey: Self.registered)
        return key
    }

    private func post(_ url: URL, _ body: Data, timeout: TimeInterval, headers: [String: String]) async throws -> (
        body: Data, status: Int
    ) {
        var req: URLRequest = URLRequest(url: url, timeoutInterval: timeout)
        req.httpMethod = "POST"
        req.httpBody = body
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (k, v) in headers {
            req.setValue(v, forHTTPHeaderField: k)
        }
        let got: (Data, URLResponse) = try await URLSession.shared.data(for: req)
        return (body: got.0, status: (got.1 as? HTTPURLResponse)?.statusCode ?? 0)
    }
}
