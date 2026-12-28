# Handoff：改名黑桃旅行做完，成就正在改成行李箱貼紙，做好就出 0.14.0 到 TestFlight

> 2026-12-28 晚上。分支 `work/whole-plan-1225`，全部已推，沒併 main，沒出 TestFlight。
> 較早的細節（測試紀錄、2026-12-27 改了什麼、後端、更早的交接）在 `.vibe/handoff/archive/2026-12-28-改名與貼紙前.md`。

## 下一步從哪繼續

1. 成就那包 Swift 已提交（09722d8），**還沒編譯過**。測試已派：A1 52277658746（SceneUITests test46、test51）。背景跑 `bash .claude/tmp/shots/w.sh A1` 等結果。沒編過先看：`AchievementsScreen.swift` 的 `@GestureState(resetTransaction:)`／`.updating` 型別、`AppStore.swift` 的 `syncStickers(&…, lost: &…)`。
2. 也看 Z2 52270906965（`w.sh Z2`，跑的是貼紙之前的版本）：外觀、使用說明、新功能那幾列；成就那段不用管。看截圖：成就頁上半、往下捲、詳情、橫幅、「我」那一列、外觀深色、使用說明、新功能。
3. 過了、截圖沒問題就**直接出 TestFlight，不用再問**（多米 2026-12-28：「跑完就出 TestFlight」，之後他說成就要重做，我講了等成就做好一起出）。紅了或畫面不對就先停下來跟他說。
   - 做法：推一筆 commit 訊息帶 `[testflight]`（不要帶 `[skip ci]`），或推標籤。跑 `ios.yml`，上次約 1 小時 40 分。
   - `TESTFLIGHT_NOTES` 和 `WhatsNew.swift` 0.14.0 都已改成貼紙的說法，不用再動。
4. 上傳成功後更新這份和記憶檔 `radish-travel-ios-2026-11.md`、`MEMORY.md` 那一行。

## 進行中（程式寫完，等編譯和測試）

**成就改成行李箱貼紙**（多米選甲）。
- 樣張 `.uiux/16-成就重做-2026-12-28/樣張.png` 最左邊、清單 `成就清單.md`（22 個，2 個秘密）、貼紙 `貼紙總覽.png`、畫法 `stickers.py`（`python stickers.py export` 重新輸出到 app）。
- 圖已放進 `ios/Radish/Assets.xcassets/Stickers/`（43 張，5c5594e），用 `Image("Stickers/<id>")`，沒拿到的是 `<id>-locked`，秘密是 `secret-locked`。
- Swift：`RadishCore/Achievements.swift`、`Components/StickerCase.swift`（箱子和版位表）、`Components/StickerBanner.swift`、`Screens/AchievementsScreen.swift`。存檔多一個可選欄位 `AppState.stickers`（日期、順序、看過沒）。成就頁（大行李箱＋分類）、詳情可拖著轉、拿到時上方橫幅、「我」那列寫「7 張」。更新上來的人已達成的安靜補記，不跳一堆橫幅、不編日期。
- 鐵則：不做排行、稀有、連續天數、限時，不寫總共幾張，不發系統通知，花錢不給貼紙。
- 要檢查：沒拿到的貼紙底是淺米色，深色模式下會不會太亮。

## 這次做完的

- **改名黑桃旅行**（f559dea）：app 裡約 40 處、手機桌面名稱、圖示、牌背、圖釘。App Store 後台名字也改了（`ios.yml` 手動工作 `store_name`，填 `list` 只看、填名字就改；腳本 `ios/ci/store_name.mjs`）。bundle id、程式裡的 Radish 名稱不改。
- **蘿蔔換成「翻牌，收進行李箱」**（b1e44bc）：到站動畫、世界地圖圖釘、回顧、今日小路和字。`pulled` 欄位不改名。Y2 52256121272 五條一次全過，截圖看過。
- **黑桃版**：Z1 52265629909 四條一次全過，截圖看過（牌背、圖釘、到站箱子、新功能頁）。
- **「我」補齊**（ebcb7e7，照豆鍵的設定頁）：成就、外觀（跟著手機／淺色／深色）、使用說明、新功能。Z2 52270906965 三條派出時還在跑，成就那段會被新版蓋掉，看其他列就好。
- 沒加的：恢復購買（通行證是消耗型，Apple 不給恢復，沒生效的重開 app 會自動補）；評分、分享、隱私權政策（要上架或有網址）。

## 測試的規矩（多米 2026-12-28 定）

- 改完只跑直接碰到的那幾條，一輪，20 分鐘內。純文字、間距不單獨跑。機器逾時不重跑、記一行。同一件事最多兩輪，還不行就停下來跟他講。截圖只看改到的畫面。
- 出版前那次全測，這版他說不跑。試試看卡剩 8 條沒跑過，已告訴他。
- `only_testing` 整串太長（約 330 字）那輪會直接失敗、沒有任何工作，一次最多五條。
- 派法：`gh workflow run ios-check.yml -R domyweb666/Radish-Travel --ref work/whole-plan-1225 -f only_testing="RadishUITests/類別/test名,…"`，記一行 `<組名> <run id> <commit> 說明` 到 `.claude/tmp/shots/sent.txt`，再背景跑 `bash .claude/tmp/shots/w.sh <組名>`。

## 定案，別再問

- 名字黑桃旅行；圖示是牌做的行李箱加黑桃；成就是行李箱貼紙。
- 都走 AI，首爾也一樣。過敏和絕對不吃四套共用；維持四套平常的我。
- app 上的字自己定，不要做對照表請他逐句看。

## 等多米（不急，出版不用等）

- **商標**：旅行類（039）沒有有效的「黑桃」；軟體類（009、042）有撲克遊戲「黑桃A ACE OF SPADES」（2026-12-01 註冊）。要申請先申請 039，送件前問商標代理人。美國沒查。買網域、申請商標都先問他。
- **後端提示詞**：`E:\app-servers\apps\radish-ai\src` 的 `prompt.ts`、`promptV1.ts` 還寫舊名字和「拔起來了」，改了要重新部署，先問。
- 併 main。
- 地圖查不到的站要不要改寫「距離不明」，和約 6% 路段時間太短一起定。
- 「AI 加的」紅色小標換灰底；東京記日圓、標要先訂。
- AI 花費上限（每月 10 美元）；付費上架缺的：條款與隱私權網址、換手機怎麼拿回通行證、商品說明、審核截圖。
- 真機要驗：桌面圖示、翻牌動畫快慢、旅行牌順不順與耗電、震動、買一次通行證、叫 AI 排整趟、「附近還有什麼」按著往上拉、排順序上下拖、外觀切深色時旅行牌收掉那一下的顏色。

## 不要動

`prototype/index.html`、`.uiux/10-選牌排行程-2026-12-23/build.py`（別跑）。不提交 `.claude/tmp/`、`.claude/worktrees/`、`server/`、`.uiux/08-手感修正-2026-12-20/手感短片.mp4`、archive 裡那兩個沒追蹤的舊檔。commit 指定檔名，不准 `-a`。
