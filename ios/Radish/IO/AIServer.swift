// 送去蘿蔔旅行的 AI 後端（radish-ai）。每個請求都帶 App Attest 簽章，後端才認得是真的 app 送的，不會被別人拿網址去刷。
// 這支手機第一次用的時候跟後端註冊一次（/v1/attest/challenge → attestKey → /v1/attest/register），
// 之後每個請求簽整包 body（x-radish-key、x-radish-assertion）。
// 模擬器和少數機型沒有 App Attest：走不了這條路，RadishApp 啟動時就把後端當成沒接（AI_SERVER_OK）。
// 送什麼欄位、回的怎麼讀在 RadishCore/Server.swift。
import CryptoKit
import DeviceCheck
import Foundation

actor AIServer {
    static let shared: AIServer = AIServer()

    private struct RegisterBody: Encodable {
        let keyId: String
        let attestation: String
        let challenge: String
    }

    private struct Challenge: Decodable {
        let challenge: String
    }

    /// 這支手機有沒有 App Attest。沒有的後端永遠認不得
    nonisolated static var supported: Bool {
        return DCAppAttestService.shared.isSupported
    }

    /// 算句數、綁通行證用的代號（隨機 UUID，存在鑰匙圈，刪掉重裝還在）。還沒送過是空字串
    nonisolated static func account() -> String {
        #if DEBUG
            if let fake = UITestScenes.aiAccount { return fake }
        #endif
        return SecretStore.load(.aiAccount)
    }

    /// 沒有就做一個。存不進鑰匙圈就不送，不然每次都是新的一支、試用會一直重來
    nonisolated private static func accountOrMake() throws -> String {
        let old: String = account()
        if !old.isEmpty { return old }
        let made: String = UUID().uuidString.lowercased()
        guard SecretStore.save(.aiAccount, made) else { throw AskError.attest }
        return made
    }

    /// 排在最後面的那一個請求。actor 在 await 的時候別的會插進來，所以要自己排
    private var tail: Task<Void, Never>?
    /// 後端的時間減手機的時間（秒）。後端說手機時間不準的時候記下來，之後的 ts 都補上
    private var skew: Int = 0

    /// 送一個請求，回內容和狀態碼。一次只送一個，後來的等前一個有結果才開始：
    /// 後端要計數器一直往前，後簽的先到，先簽的會被當成重放；註冊也才不會同時跑兩份。
    /// fields 是還沒補 ts、account 的欄位。網路斷了照丟 URLError，不自己重送
    func send(_ path: String, _ fields: Data) async throws -> (body: Data, status: Int) {
        let before: Task<Void, Never>? = tail
        let mine: Task<(body: Data, status: Int), Error> = Task {
            _ = await before?.value
            return try await self.sendNow(path, fields)
        }
        tail = Task { _ = await mine.result }
        return try await mine.value
    }

    private func sendNow(_ path: String, _ fields: Data) async throws -> (body: Data, status: Int) {
        guard let url = serverURL(path) else { throw AskError.badURL }
        guard DCAppAttestService.shared.isSupported else { throw AskError.notServed }
        let account: String = try Self.accountOrMake()
        var last: (body: Data, status: Int) = (body: Data(), status: 0)
        // 最多送三次：時間補正一次、重新簽或重新註冊一次。句子本身沒回好不在這裡重送
        for attempt in 0..<3 {
            let ts: Int = Int(Date().timeIntervalSince1970) + skew
            let body: Data = try serverBody(fields, ts: ts, account: account)
            let signed: (key: String, assertion: String) = try await sign(body)
            last = try await post(
                url, body, timeout: serverTimeout(path),
                headers: ["x-radish-key": signed.key, "x-radish-assertion": signed.assertion])
            if last.status >= 200 && last.status < 300 { return last }
            let code: (error: String, reason: String, now: Int?) = serverCode(last.body)
            if attempt == 2 { break }
            if code.error == "clock", let now = code.now {
                // 後端附了它的時間：算出差多少，補正後重簽
                skew = now - Int(Date().timeIntervalSince1970)
                continue
            }
            if code.error == "not_registered" {
                // 這把太久沒用被清掉了：換一把重新註冊
                forget(signed.key)
                continue
            }
            if code.error == "attest_failed" {
                // 第一次多半是計數器晚到，重簽就好；重簽還是不過，這把丟掉換新的
                if attempt == 1 { forget(signed.key) }
                continue
            }
            break
        }
        return last
    }

    /// 丟掉這把。現在存的已經是別把就不動
    private func forget(_ key: String) {
        guard SecretStore.load(.attestKey) == key else { return }
        SecretStore.clear(.attestKey)
    }

    private func sign(_ body: Data) async throws -> (key: String, assertion: String) {
        let hash: Data = Data(SHA256.hash(data: body))
        let key: String = try await registeredKey()
        do {
            let made: Data = try await DCAppAttestService.shared.generateAssertion(key, clientDataHash: hash)
            return (key: key, assertion: made.base64EncodedString())
        } catch {
            // 重裝、從備份還原之後，鑰匙圈裡的代號還在、那把金鑰已經不在了：換一把再簽
            forget(key)
        }
        let fresh: String = try await registeredKey()
        do {
            let made: Data = try await DCAppAttestService.shared.generateAssertion(fresh, clientDataHash: hash)
            return (key: fresh, assertion: made.base64EncodedString())
        } catch {
            throw AskError.attest
        }
    }

    /// 已經在後端註冊過的那把（代號存在鑰匙圈）。沒有就做一把，跟後端拿挑戰、請 Apple 證明、送去註冊。
    /// 註冊成功才存：一把只能證明一次，中途失敗的下次直接換一把
    private func registeredKey() async throws -> String {
        let saved: String = SecretStore.load(.attestKey)
        if !saved.isEmpty { return saved }
        let service: DCAppAttestService = DCAppAttestService.shared
        guard let challengeURL = serverURL("/v1/attest/challenge"), let registerURL = serverURL("/v1/attest/register")
        else { throw AskError.badURL }

        let got: (body: Data, status: Int) = try await post(challengeURL, Data("{}".utf8), timeout: 30, headers: [:])
        guard got.status == 200 else { throw serverError(got.status, got.body) }
        guard let given = try? JSONDecoder().decode(Challenge.self, from: got.body) else { throw AskError.badReply }

        let key: String
        let proof: Data
        do {
            key = try await service.generateKey()
            // 後端驗的是 SHA256(challenge 的 UTF-8)
            proof = try await service.attestKey(key, clientDataHash: Data(SHA256.hash(data: Data(given.challenge.utf8))))
        } catch {
            throw AskError.attest
        }
        let form: RegisterBody = RegisterBody(
            keyId: key, attestation: proof.base64EncodedString(), challenge: given.challenge)
        let done: (body: Data, status: Int) = try await post(
            registerURL, try JSONEncoder().encode(form), timeout: 30, headers: [:])
        guard done.status == 200 else { throw serverError(done.status, done.body) }
        guard SecretStore.save(.attestKey, key) else { throw AskError.attest }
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
