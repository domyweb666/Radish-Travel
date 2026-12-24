# Handoff：新介面全部寫完，第一次編譯就過，接著跑整輪畫面測試

> 2026-12-24。分支 `work/ui-rework-1224`（已推），直接在 E:\蘿蔔旅行 做，不開第二個資料夾。
> 上一份（0.12.0、任何城市、AI 後端三條線的細節）在 `.vibe/handoff/archive/HANDOFF-2026-12-23-任何城市與AI後端.md`，那三條線的事照它。
> commit 帶 `[skip ci]`。**主對話要省上下文**：讀改程式、看截圖交給子代理。

## ⏭️ 下一步從哪繼續

1. **編譯已經過了**（Codemagic 6b2cd7702ec2fb6a1d442890，7016a8e，app 和畫面測試都編得過，1 分 40 秒）。直接從工作包 B 開始：把全部測試類別拆份丟 GitHub。
2. 紅了派子代理修。每次改完先用 Codemagic 確認編得過：`bash ios/tools/codemagic.sh start` 拿 id，再 `bash ios/tools/codemagic.sh wait <id>`（`finished` 是過）。錯誤在編譯那一步的紀錄：`GET /api/v3/builds/<id>/actions`、`/actions/<action_id>/log`。
   - token 在使用者環境變數 `CM_API_TOKEN`，**不要印出來**。免費每月 500 分鐘。

GitHub 那邊同一份程式排了三份，只跑 `FlowUITests`、`StartStepsUITests`：51533774786（Intel，跑很久了）、51543008719（macos-15）、51543025445（macos-26）。Codemagic 已經編出結果的話，還在排隊的可以取消。

## 🧩 剩下的工作

- [x] A：修到編得過｜Codemagic `finished`｜`ios/Radish`、`ios/RadishUITests`｜無
- [ ] B：整輪畫面測試修到綠｜全部類別過｜同上｜A
- [ ] C：看截圖（深色、大字、每個新畫面）｜列出問題並修｜`ios/Radish`｜B
- [ ] D：請多米看下面那批要定的事，連同截圖一起給｜他回完｜無｜C
- [ ] E：更新 `.uiux/審查紀錄.md` 記這次改版｜有一條紀錄｜該檔｜C
- [ ] F：出 TestFlight **要先問多米**。出版前改 `ios/project.yml` 版本號到 0.13.0、`ios.yml` 的 `TESTFLIGHT_NOTES`（現在還是 0.12.0 的內容，寫著「更多」）

整輪拆份：`gh workflow run ios-check.yml --ref work/ui-rework-1224 -f only_testing="RadishUITests/A,RadishUITests/B" -f runner=macos-15`。一份四到五個類別，六個類別曾經跑滿 180 分鐘被砍。紅的會自動重跑兩次，三次都紅才算紅。`runner` 可選 `macos-26-intel`（預設）、`macos-15`、`macos-26`，哪種先輪到用哪種。帳號所有專案合起來同時只能跑 5 個 macOS 工作。

## ✅ 這次完成的

規格與分工在 `.uiux/13-介面重新規劃-2026-12-23/`（`畫面規格.md`、`實作分工.md`）。

- 片 0 到 8、10 到 12 的畫面和測試全部提交，`work/next-trip-1223` 併進來了。Linux 規則引擎測試在 e5bb29f 全過。
- 「更多」退場，東西分到：調整這天、這趟的設定、改這一站、準備。
- 新測試類別 11 個：StartSteps、PrepHome、TodayPage、SceneStopOnePage、StopMenu、SwapCards、DaySheet、TripSettings、TripAllDays、TryCard、CardPick（都接 `UITests`），共用走法在 `SceneShared.swift`。
- 順手修的：排輕一點不再拿掉訂好的站；選牌沒問過就不記成答過；沒留的牌換一版不會排回來；選到一半開別趟會清掉選牌進度。
- 編譯前靜態審查過一次，沒找到確定的編譯錯。
- 詞彙表補了新詞，0.13.0 更新說明寫好「東西搬去哪」。

## 🙋 要多米定的（子代理先選了保守做法，都不難改）

- 準備：行李箱那列點進去，標題還叫「檢查這趟」。先辦這幾件裡「要辦的事、行李」打勾不進復原，再點一次退回。
- 改這一站：訂的時間用打字。傳給旅伴的那份不帶訂的時間。
- 開一趟：分頁列沒藏（藏了沒有這趟的人進不去「我」）。幾個人沿用三顆膠囊。
- 選牌：格子表要捲一下才看完。沒有「回上一輪」。選牌版不問跟誰去、步調、吃。
- 一站頁：標題下三行，設計稿是兩行。要先訂的站可能超過一屏。
- 今日：「今晚」18 點後才出現，設計稿畫下午 2 點就有。
- 換一個：設計稿寫「挑一張順路的」，詞彙表把「順路」留給順路清單，現在寫「挑一張這一帶或隔壁的」。
- 場景圖只畫了三張樣張（老街、韓屋、市場），76 站只有 9 站有圖，看過樣張才畫剩的。
- 今天試試看：帶韓文的 9 張沒核對，不出。五句新文案待看。
- 產品定稿「不做分鐘級時間軸」旁邊要補一句「訂好的站可以記自己訂的時間」，**改之前先給他看**，還沒改。

## 🚧 刻意沒做

- 片 9（輸入列、問 AI 分頁退場）和片 9b（語音輸入，他要做）：等 `work/ai-server-1223` 的後端上線，**上線要先問**。現在分頁還是五格。

## 📌 定下來的

- 多米 2026-12-24：「繼續往下做，直到做完，最後再編譯」。不用每片停下來問。
- 測試預設跑使用者看得到的選牌版，膠囊版要帶 `-uitest-no-cards`，只留兩條。
- 不要在 Windows 裝 macOS 虛擬機。Xcode Cloud 第一次設定要 Mac，先不弄。

## ⚠️ 要留意

- Fable 額度 2026-12-26 14:00 才恢復。用 SendMessage 叫回舊的子代理會沿用舊模型而失敗，要開新的。
- 每片的識別碼、會壞的測試、沒把握的地方：`C:\Users\fcharlie\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\side-session-notes\local_472fb208-b7ce-4679-877e-1bf05f2324f2\` 的 `測試筆記-片N.md`；給子代理的規矩是同資料夾的 `共用規矩.md`。
- 跑起來最可能壞的：站列點和長按並存會不會擋捲動（`TripScreenParts.swift` 的 `TripStopRow`）；半頁直接換另一張半頁會不會閃；在一站頁按「這站不去」時兩層一起退。
- any-city 沒有完整全綠紀錄。`FlowUITests` test01（拔蘿蔔動畫）和 `StopQCUITests` test02 在 45f86d2 三次都紅，前一晚同樣的 app 程式過過，要看是機器慢還是真的壞。
- 提交用 `git commit -- <檔名>`，免得把別人剛 `git add` 的帶進去（aa53267 混進了 TripSettingsUITests）。
- 不要動 `prototype/index.html`。`.uiux/10-選牌排行程-2026-12-23/build.py` 不要跑，會改到 index.html。
