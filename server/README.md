# 蘿蔔旅行的 AI 後端

使用者在 app 裡用講的改行程，那句話會送到這裡，再由這裡去問 Claude。金鑰只放在這台，app 裡沒有。

跑在 Cloudflare Workers，資料庫用 D1。它管四件事：

- 只收真的從蘿蔔旅行送來的請求（Apple 的 App Attest）
- 每支手機試用共 20 句，刪掉 app 重裝也不會重算
- 全部人加起來，每月最多花 US$10，台灣時間每月一號重算
- 使用者打的字、行程、AI 的回答、IP 都不存，log 也不寫

## 第一次上線

要先有 Cloudflare 帳號、Anthropic Console 帳號（裡面要有餘額）、Apple Developer 帳號。下面的指令都在 `server/` 資料夾裡跑。

1. 裝套件：

   ```powershell
   npm ci
   ```

2. 登入 Cloudflare，會開瀏覽器：

   ```powershell
   npx wrangler login
   ```

3. 建資料庫：

   ```powershell
   npx wrangler d1 create radish-ai
   ```

   把印出來的 `database_id` 貼進 `wrangler.toml`，換掉那串 0。

4. 建資料表：

   ```powershell
   npx wrangler d1 execute radish-ai --remote --file=schema.sql
   ```

5. 到 developer.apple.com：
   - 帳號頁的 Membership details 找 Team ID，把 `wrangler.toml` 裡 `APP_ID` 的 `TEAMID` 換掉。
   - Identifiers 找到 `org.domyweb.radish`，勾 App Attest 後存檔。

6. 到 Anthropic Console 開一把只給這台用的金鑰，Limits 的每月上限也設 US$10。後端算錯的話，還有這一道擋著。

7. 部署：

   ```powershell
   npm run deploy
   ```

   清過期資料的排程、擋太快的限流都寫在 `wrangler.toml`，部署時會一起開好，不用去後台設。最後會印出網址，長得像 `https://radish-ai.你的名字.workers.dev`。

8. 放金鑰。跑下面這行，它會請你貼上，貼的時候畫面不會顯示：

   ```powershell
   npx wrangler secret put ANTHROPIC_API_KEY
   ```

9. 在 `ios/project.yml` 填網址，後面要接 `/v1/ask`：

   ```yaml
   RADISH_AI_ENDPOINT: "https://radish-ai.你的名字.workers.dev/v1/ask"
   ```

10. 出一版 TestFlight，用真機講一句改行程試試。模擬器沒有 App Attest，在模擬器上試不出通不通。

`APP_ID` 沒改、金鑰沒放，後端會一律回 503 `not_ready`，不會花到錢。

換 Anthropic 金鑰時重跑第 8 步就好。剛好在註冊的手機會失敗一次，再試就會過。

## 換模型之前先考 20 題

`eval/` 有 20 句題庫，會真的去問 Claude，要花錢，Haiku 跑一輪估不到 US$0.1。答對 18 句以上就用 Haiku，不到再考 Sonnet。Sonnet 的單價是 Haiku 的 20 倍，同樣 US$10 能問的句數會少很多。

```powershell
$env:ANTHROPIC_API_KEY = Read-Host "貼上金鑰"
```

```powershell
npm run eval -- claude-haiku-5-5
```

要換模型就改 `wrangler.toml` 的 `MODEL`，重新部署。`src/money.ts` 沒寫價錢的模型不能用。

題庫用的提示詞是 `eval/prompt.json`，由 app 真正的程式印出來。`Chat.swift` 的提示詞改過以後，到 GitHub Actions 的「規則引擎測試（Linux）」下載 `radish-core-log`，拿裡面的 `eval-prompt.json` 蓋過去。

## 平常會用到的

跑測試，不花錢也不連網：

```powershell
npm test
```

```powershell
npm run typecheck
```

看這個月花了多少美元：

```powershell
npx wrangler d1 execute radish-ai --remote --command "SELECT month, nano / 1e9 AS usd FROM spend"
```

看現在的 log：

```powershell
npx wrangler tail
```

要馬上停掉 AI，就把金鑰刪掉。app 會跟使用者說 AI 現在不能用，手機上的行程和本機指令照常：

```powershell
npx wrangler secret delete ANTHROPIC_API_KEY
```

改每月上限：改 `wrangler.toml` 的 `MONTHLY_USD` 再部署，Anthropic Console 那邊的上限也要一起改。

## 回應

成功是 `{ ok: true, reply, ops, left }`，`left` 是這支手機還剩幾句。失敗是 `{ ok: false, error }`，給使用者看的字寫在 app 裡。

同一句 24 小時內回好 3 次以內只算一句，第 4 次起每次都算。

| HTTP | error | 什麼時候 |
|---|---|---|
| 400 | bad_request | 格式不對 |
| 400 | clock | 手機時間跟後端差超過五分鐘 |
| 401 | not_registered | 這把鑰匙還沒註冊 |
| 401 | attest_failed | 驗證沒過，或這把鑰匙換了手機代號 |
| 402 | quota | 20 句真的用完 |
| 409 | busy | 剩的句子都被還沒回的請求佔著，等一下再送 |
| 413 | too_long | 內容太長 |
| 422 | refused | Claude 不回答這一句 |
| 429 | too_many | 同一天送超過 100 次，明天再問 |
| 429 | busy | 同一個網路一分鐘內送太多次，等一下再送 |
| 502 | ai_down、cut_off、bad_output | Claude 沒回、回到一半、回的讀不懂，這幾種都不算一句 |
| 503 | budget | 這個月的錢用完 |
| 503 | ai_down | 後端自己出錯，多半是資料庫，等一下再送 |
| 503 | not_ready | 後端還沒設定好 |
