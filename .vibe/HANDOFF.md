# Handoff：客群模擬兩輪都走完，第二批卡點快修完，接著編譯、測試、驗收

> 2026-12-29 凌晨。分支 `work/persona-fixes-1229`（從 work/whole-plan-1225 切出來），沒併 main。
> 較早的：`.vibe/handoff/archive/2026-12-29-客群第一批修完.md`、`2026-12-28-0.14.0上架後.md`。

## 多米要的（2026-12-28 晚到 29 凌晨）

「模擬成不同客群跑一次，看看卡在哪（假裝都買了通行證）」→「卡點全修」「開多個 subagent 修」→「修完後再模擬另外一群客群，再跑一次流程，看是否還有哪裡卡」。照計畫一路做完，最後一次交給他。

## 做到哪

- 第一輪 8 種客群：`.uiux/17-客群模擬-2026-12-29/總表.md`，19 個卡點。第一批修完，已提交推上（17cfdee），規則測試 1,332 條全過，macOS 編得過，開一趟三步的畫面測試 9 條過 8 條（紅的是元旦休館的舊問題，Q1 已修，還沒測）。
- 第二輪 8 種新客群＋19 條驗收：`.uiux/18-客群模擬第二輪-2026-12-29/`（0-驗收、1～8）。**總表還沒寫**。
- 第二批規格 `.claude/tmp/persona/修卡點-第二批規格.md`、`Q3-剩下.md`。進度：
  - Q1（不掉資料、重排、改天數）寫完。Q4（後端）寫完，132 條測試過，沒部署、沒提交。
  - Q3 前半寫完。Q3b（步驟、念出來、新功能頁）寫完。Q3a（站名、電話、相簿）的子代理在上一個對話還沒回報，直接改同一個資料夾。
    - 小尾巴：貼行程按「看看分得對不對」換頁時補一行 `sayAloud`（`PasteTripSheet.swift`）；`WhatsNew.swift` 等給店員看的輪椅、懷孕卡和打電話、官網接好再決定要不要寫；出版時 `project.yml` 要改 0.15.0。
  - **Q2 只寫好規則，畫面還沒接**，要開一個子代理接手：
    1. app 啟動和還原備份時設 `HomeFrom.phone`（手機地區）、`HomeFrom.picked = s.home`。沒設一律當台灣。
    2. `MeScreen` 加「從哪裡出發」一列：`HOME_CHOICES`、`HOME_OTHER`，在 act 裡同時改 `home` 和 `HomeFrom.picked`。
    3. `AllergyCardView`：蛋奶從 `@AppStorage` 改讀寫 `settings.vegEggs`，吃素改用 `tripVeg`，加 `bodyCard` 兩張（輪椅、懷孕），外文用 `cardSpeech` 設語言。
    4. `DriverView` 加 `driverWheelchair`。
    5. `PrepThere`：出現條件改 `tripHasCards`，入境改 `localForms(trip)`，加 `stayTaxLine`；不是台灣出發的藏掉外交部連結和領事局那句。
    6. `StopScreenParts.swift` 的 `StopTodayBlock` 的 `warned` 改用 `tripHasCards(trip, store.s.settings)`。
    7. 觀光稅只查了印尼、馬來西亞、紐西蘭；其他國家的消防和觀光稅沒逐國查，留空。
  - Q2 用腳本整檔寫回過幾個共用檔。我抽查了各包的關鍵函式都還在，編譯時再留意 `Chat`、`Server`、`Plan`、`PlanEdits`、`WholePlan`、`Models`、`StartTrip`、`StopScreenParts`。
- **第二批全部還沒提交**，在工作區裡，也還沒編譯過。

## 下一步

1. 看 `git status`、`git diff --stat`，對照規格確認 Q2、Q3a、Q3b 有沒有做完（各自的測試檔 `PersonaQ2Tests.swift`、`PersonaQ3Tests.swift` 在不在）。沒做完的開子代理接手。
2. 指定檔名提交（訊息帶 [skip ci]），推上分支。`gh workflow run ios-check.yml -R domyweb666/Radish-Travel --ref work/persona-fixes-1229 -f only_testing="RadishUITests/StartStepsUITests/test01首爾三步走完_第一趟"`：Linux 規則測試兩分鐘出來，先修它；macOS 編譯要排隊。交給一個子代理盯到過。
3. 碰到的畫面測試一輪約十條（開一趟三步、這趟的設定、貼行程、訂好了、今日、準備、東京須知、排整趟）。第一批的三輪 52350472762、52350490976、52350507868 測的是舊程式，還在排就取消。待修記在 `.claude/tmp/persona/畫面測試待修.md`。截圖一定要看新加的：人數「更多」、中途換住的地方、哪幾段沒空、貼上來的半頁、包車三選一、回住的地方、排順序的上下箭頭、給店員看的卡。
4. 編過之後，開一個沒參與的子代理照 `0-驗收.md` 和第二輪八份報告再對一次，只看有沒有修好、有沒有修出新的。小的修掉。
5. 寫 `.uiux/18-客群模擬第二輪-2026-12-29/總表.md`（先讀 `~/.claude/skills/domi-longform-to-notion/references/anti-ai-voice.md`），然後一次交給多米。

跑客群的方法：`.claude/tmp/persona/run.mjs`、`共用說明-第二輪.md`。電腦的 `claude` 指令每週用量用完，12/30 晚上 7 點恢復，之前都用子代理代答。Bitrise 的工具這次沒接上，編譯走 GitHub。

## 要一起問多米的

- 後端部署：`E:\app-servers\apps\radish-ai` 改了 `src/planPrompt.ts`、`src/prompt.ts`、`src/reply.ts` 和測試、README。部署前要先把 `eval/cases.ts` 的 `wrong` 加上 `order`、重考題庫、試排幾趟。「走的那天可以排主要景點」這類要部署才算修好。
- 要不要出 0.15.0。
- 不做、要他定方向的：兩人同步改同一趟、跨 150 公里以外的城市、超過 14 天、AI 做好但手機沒收到時要重排（後端不存回答）。
- 這次沒修的小事：花費不會除以人數、分享出去改了哪裡看不出來、貼進來的站要一站一站查位置、寵物和停車沒有選項、首爾以外花費只能記台幣。
- 要真機看的：Naver 開車路線的連結、等 AI 時切出去再回來、VoiceOver 焦點、過敏卡的發音。外文卡片沒有當地人核對過，畫面有寫。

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
