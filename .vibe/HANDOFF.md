# Handoff：33 題與 736 張場景圖做完，等多米選圖放哪裡，再整輪重跑測試

> 2026-12-25。分支 `work/ui-rework-1224`（已推，最新 a193fbc 之後只有文件），直接在 E:\蘿蔔旅行 做，不開第二個資料夾。
> 更早的（這次改版的分工、要留意的坑）在 `.vibe/handoff/archive/2026-12-25-ui-rework-33題前.md`。
> commit 帶 `[skip ci]`，提交指定檔名。**主對話要省上下文**：讀改程式、看截圖交給子代理。

## 🙋 等多米回（12-25 凌晨問的）

1. **場景圖放哪裡**：B 列表和一站頁都放（推薦）／A 只放一站頁／C 只在挑的時候出現。樣張 `.uiux/13-介面重新規劃-2026-12-23/場景圖/放哪裡/index.html`。選 B 時，放了照片的站拿掉列表右邊那張小照片。
2. **C 槽暫存**：`%LOCALAPPDATA%\Temp\claude` 佔 152GB。刪超過 2 天沒動的（約 85GB，推薦）／超過 7 天（約 16GB）／不刪。**他沒點頭不要刪**；刪前重列一次，正在用的對話不碰。
3. 「鐘路」（區名）和「鍾路」（站名）並存，建議統一「鍾路」（韓國官方漢字）。

## ⏭️ 下一步從哪繼續

1. 看還在跑的測試（下面），紅的先分清楚是機器斷線、裝工具連不上網，還是真的紅。看結果：`bash .claude/tmp/shots/ghget.sh <run id>`（下載到 E 槽，印紅的和重試才過的，截圖在 `<id>/shots/`，看完清掉）。
2. 多米選了圖放哪裡 → 派子代理照樣張接進畫面：用 `stopScene(it, trip)` 拿代號、`SceneArt(scene:)` 畫，nil 就照舊用圓圖示。
3. 全部改完用最新提交**整輪重跑一次**（12 份左右，一份 20 到 25 條），再看新截圖。
4. 收尾：`.uiux/審查紀錄.md` 補一段、WhatsNew 0.13.0 補「檢查這趟改叫行李箱」和場景圖。
5. 出 TestFlight **先問多米**。改 `ios/project.yml` 到 0.13.0、`ios.yml` 的 `TESTFLIGHT_NOTES`（現在還是 0.12.0 的內容）。

## 🧪 測試狀態

全用 `macos-26-intel`。

| 內容 | run | 狀態 |
|---|---|---|
| TodayPage/AddStop/FormQC/Errands | 51623121210 | 全綠，截圖看過 |
| TripSettings/StopQC/Flow | 51623069490 | 全綠，截圖看過 |
| StartSteps/SceneStart/StopMenu | 51623138428 | 23 條全綠，截圖看過 |
| JourneyPrep/PrepHome | 51623155149 | 24 條全綠，截圖看過 |
| SwapCards/TripAllDays/UpdateNotice | 51623103658 | 紅 2 是 app 錯，3cc1e79 修了 |
| 重跑 TripAllDays/SwapCards（f3aff5d） | 51647133775 | 等結果，天數列捲到頂應停在 78 |
| CardPick（f3aff5d） | 51647104727 | 等結果（原本那份機器斷線，等於沒測） |
| DaySheet/FirstOpen（f3aff5d） | 51647119476 | 等結果 |
| TryCard/AnyCity/SceneShare/SceneLock | 51649687689 | 等結果（原本那份連不上網） |
| SceneStop/Trip/Today/Link | 51623174544 | 等結果，程式 22fc9bb |
| SceneMove/StopOnePage/Paste | 51623195452 | 等結果，程式 22fc9bb |
| Feel/Scene | 51623212606 | 等結果，程式 22fc9bb |
| SceneAsk/Check/Hints/Backup | 51623246474 | 等結果，程式 22fc9bb |

22fc9bb 之後改過很多畫面（4da726c、36af1d0、3cc1e79、7022903、9447943、a193fbc），那幾份只當參考，最後以整輪重跑為準。規則引擎測試（Linux）在 f3aff5d 全過。

重跑後截圖要特別看：一站頁「⋯」的右緣、提示條底色、天數多時露半格、大字斷行、選牌退一輪（還沒有截圖）、深色的開關、牌上的新場景圖、回來後的行李箱列。

## ✅ 這次完成的

- 33 題全部照多米選的推薦做（53502df、22fc9bb）；首爾 76 站場景圖。
- 其他國家種類圖 386 張、57 個城市地標圖 320 張，都蓋名字猜過、修過。地標表 `場景圖/其他國家/城市與地標.md`。
- 736 張變成資料檔（680KB）＋`SceneBook.swift`（解析）＋`ScenePick.swift`（照站名和城市挑圖，420 個地標配對 418）。改圖後在 `場景圖/` 跑 `python export_app.py`，檢查 `python build.py --check`。
- 裝 XcodeGen 失敗會重試三次（bf12c44）。

## 📌 多米這次定的

- 其他國家的圖一開始就全部先畫好，不做「有人查才畫」。照台灣人常去的城市排名列表，再一一畫地標。
- 太陽之塔、直島南瓜有著作權，不畫（我決定的，已跟他說）。

## 🚧 刻意沒做

- 輸入列、問 AI 分頁退場、語音輸入：等 `work/ai-server-1223` 後端上線，**上線要先問**。
- 帶韓文的 9 張小卡：找懂韓文的人看過再加。場景圖的泰、越、韓比對字也沒請懂的人看。
- 小事維持現狀：自己加一站的灰字在名字上面；改這一站半頁偏空；記一筆小標和按鈕同名；第一天「中午前」最後一天「上午」；路線地圖號碼還是橘色；`Chat.swift:738` 的「你說過不要動」。

## ⚠️ 要留意

- **C 槽快滿**（剩 2GB 左右）。暫存放 `E:\蘿蔔旅行\.claude\tmp\`，不要提交它。
- Codemagic 免費額度用完，**不要開付費**。GitHub 帳號所有專案同時只能跑 5 個 macOS 工作。
- Fable 額度 2026-12-26 14:00 才恢復。
- 給子代理的規矩：`C:\Users\fcharlie\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\side-session-notes\local_472fb208-b7ce-4679-877e-1bf05f2324f2\共用規矩.md`。
- 不要動 `prototype/index.html`。`.uiux/10-選牌排行程-2026-12-23/build.py` 不要跑。
