# Handoff：場景圖接進畫面、補到約 956 張（含台灣），整輪測試還在雲端跑

> 2026-12-25 早上。分支 `work/ui-rework-1224`，直接在 E:\蘿蔔旅行 做，不開第二個資料夾。
> 上一份在 `.vibe/handoff/archive/2026-12-25-場景圖選圖前.md`。
> commit 帶 `[skip ci]`，提交指定檔名。**主對話要省上下文**：讀改程式、看截圖交給子代理。

## ⏭️ 下一步從哪繼續

1. 看 `git status`：場景圖/、`Resources/scene*.json`、`RadishCoreTests/` 有沒提交的改動，就是「合併首爾專屬圖、補三張台灣」那包（見下）。確認 `python export_app.py`、`python build.py --check`（在 `.uiux/13-介面重新規劃-2026-12-23/場景圖/`）都過，再提交、推上去。
2. 收整輪測試：`cd .claude/tmp/round && PYTHONIOENCODING=utf8 python wait.py 99`（背景跑），代號清單在 `runs.json`，結束的在 `done.json`。每份結果 `bash .claude/tmp/shots/ghget.sh <run id>`。紅的先分清楚是機器斷線、逾時，還是真的紅。
3. 截圖派子代理看，特別看：一站頁「⋯」的右緣、提示條底色、天數多時露半格、大字斷行、選牌退一輪、深色的開關、牌上的場景圖、回來後的行李箱列。
4. 這輪測的是 3daf191。之後改了圖資料、比對字、`StopPicture.swift` 的細線，所以最後要用最新提交補跑：規則引擎測試（Linux）加 ScenePicture、SceneStop、CardPick、SwapCards、TryCard、AnyCity、SceneShare。派法照 `.claude/tmp/round/dispatch.py`（改 BATCHES）。
5. 全綠後 **先問多米** 要不要出 TestFlight 0.13.0。改 `ios/project.yml` 版本、`ios.yml` 的 `TESTFLIGHT_NOTES`（現在還是 0.12.0 的內容）。

## 🧪 整輪測試（程式 3daf191）

| 份 | 內容 | run |
|---|---|---|
| A | ScenePicture SceneStop StopQC | 51679429380，18 條全綠，場景圖截圖看過 |
| B～M | 其餘 33 組 | 見 `.claude/tmp/round/runs.json`，還在跑或排隊 |

## ✅ 這次完成的

- 場景圖照 B 放進每天的清單（44）和一站頁（96），自己的照片優先，配不到放圓圖示（3daf191）。加一條細線，淺色頁面看得到圖的下緣（f093903）。
- 「鐘路」統一成「鍾路」（4cb534b）。鐘閣站不動。
- C 槽暫存刪了 65.6GB，剩 69GB。16GB 沒刪：裡面有沒推的程式或被別的專案交接檔點名。
- 場景圖 736 → 930 張（96581ed）：台灣約 55 張、日本沒畫過的 30、歐洲 31、美加紐澳中國等 29、熱門城市街區 37、台灣小吃與一般教堂等 12。每批都蓋名字猜過、修過。
- 站名比對字大補。用全新的 126 個站名量，有圖的 76%（`.claude/tmp/round/fresh.py`）；`cover.py` 那 407 題有 9 成以上，但那份補字的人看過，偏高。
- 首爾 23 站的專屬圖畫好（昌德宮、各市場、各商圈等），正在合併。

## 📌 多米這次定的

- 場景圖選 B；刪超過 2 天的暫存；用「鍾路」。
- 場景圖先補比對字，再針對缺的畫約 150 張，不畫到 2000 張。台灣要有。

## 我自己定的小事（最後報告要講）

- 要先訂的站一屏放不下，測試放寬：訂票、填時間、開放在第一屏，最下面那列捲得到就好。
- 今日的小路、整趟一覽沒放圖。
- 「時代廣場」在紐約附近以外都配百貨；清澄白河配咖啡、下北澤配古著。

## 🚧 刻意沒做

- 輸入列、問 AI 分頁退場、語音輸入：等 `work/ai-server-1223` 後端上線，**上線要先問**。
- 帶韓文的 9 張小卡：找懂韓文的人看過再加。場景圖的泰、越、韓、日比對字也沒請懂的人看。
- 配圖規則不加「結尾是湖／寺就配」這種通則：要同時改 Swift 和 Python 的演算法，先不動。
- 小事維持現狀：自己加一站的灰字在名字上面；改這一站半頁偏空；記一筆小標和按鈕同名；第一天「中午前」最後一天「上午」；路線地圖號碼還是橘色；`Chat.swift:738` 的「你說過不要動」。

## ⚠️ 要留意

- 暫存放 `E:\蘿蔔旅行\.claude\tmp\`，不要提交它。
- Codemagic 免費額度用完，**不要開付費**。GitHub 帳號所有專案同時只能跑 5 個 macOS 工作。
- 給子代理的規矩：`C:\Users\fcharlie\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\side-session-notes\local_472fb208-b7ce-4679-877e-1bf05f2324f2\共用規矩.md`；畫圖的規矩 `.claude/tmp/round/畫圖規矩.md`。
- 不要動 `prototype/index.html`。`.uiux/10-選牌排行程-2026-12-23/build.py` 不要跑。
