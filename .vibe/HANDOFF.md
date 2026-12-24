# Handoff：33 題照推薦做完，736 張場景圖畫完，等新版測試和圖要放哪裡

> 2026-12-25。分支 `work/ui-rework-1224`（已推），直接在 E:\蘿蔔旅行 做，不開第二個資料夾。
> 上一份（這次改版的分工、要留意的坑）在 `.vibe/handoff/archive/2026-12-25-ui-rework-33題前.md`。
> commit 帶 `[skip ci]`，提交指定檔名。**主對話要省上下文**：讀改程式、看截圖交給子代理。

## ⏭️ 下一步從哪繼續

1. **新版畫面測試**（程式 22fc9bb，全用 `macos-26-intel`）。看：`gh run list --workflow ios-check.yml --branch work/ui-rework-1224`。看結果的小腳本：`C:\Users\fcharlie\AppData\Local\Temp\claude\s\203413596283\scratchpad\ghget.sh <run id>`（會下載到 C 槽，C 槽快滿，先複製一份改成下載到 E 槽）。紅的派子代理修，截圖派子代理看。
   51623051760 是機器斷線、等於沒測。用 f3aff5d 重排：51647104727、51647119476、51647133775（依序 CardPick｜DaySheet+FirstOpen｜TripAllDays+SwapCards）。下載腳本改成 `E:\蘿蔔旅行\.claude\tmp\shots\ghget.sh`（下載到 E 槽）。其餘 22fc9bb 的：51623069490 TripSettings/StopQC/Flow（全綠）｜51623103658 SwapCards/TripAllDays/UpdateNotice（24 條紅 2：天數列捲到頂貼著狀態列，是 app 錯，已修，要重跑確認停在 78）｜51623121210 TodayPage/AddStop/FormQC/Errands（全綠，新版編得過）｜51623138428 StartSteps/SceneStart/StopMenu（23 條全綠）｜51623155149 JourneyPrep/PrepHome（24 條全綠）｜51623174544 SceneStop/Trip/Today/Link｜51623195452 SceneMove/StopOnePage/Paste｜51623212606 Feel/Scene｜51623229078 是機器連不上網、沒跑到，改用 51649687689 TryCard/AnyCity/SceneShare/SceneLock｜51623246474 SceneAsk/Check/Hints/Backup｜51626729069、51626733876 只跑 FirstOpen（試別種機器，可取消）
2. 前兩份的截圖看完了，問題修在 4da726c 與下一筆。51639053665 是 be06e7f 的小測試（Linux 紅一條是測試多空格，14eb57b 修了）。畫面都改完後要用最新提交整輪重跑一次、再看截圖：⋯ 的右緣、提示條底色、天數列露半格、大字斷行。
3. 把「圖放哪裡」的樣張給多米選，選了才接進畫面。

## 🧩 剩下的工作

- [x] 33 題（多米：全部照推薦）｜53502df、28fec41、22fc9bb，靜態審查過，沒找到編譯錯
- [x] 首爾 76 站場景圖、其他國家種類圖 386 張、57 個城市地標圖 320 張｜192d3c1、9050758，都在 `.uiux/13-…/場景圖/`
- [x] P1：蓋名字猜地標、補粉紅與紫色、重畫看錯的｜`場景圖/其他國家/scenes_*.py`、`scenes.py` 的 INK
- [x] P2：736 張圖變成資料檔（680KB）＋`SceneBook.swift`、`ScenePick.swift`＋共用 `SceneArt(scene:)`。介面 `stopScene(it, trip)`。改圖後在 `場景圖/` 跑 `python export_app.py`，檢查 `python build.py --check`
- [x] P3：樣張已傳給多米（推薦 B：列表換 44 小圖、一站頁放 96），等他選｜`場景圖/放哪裡/index.html`
- [ ] P4：照多米選的方向接進畫面｜依賴 P2、P3 和多米回覆
- [ ] P5：新版測試修到綠、看新截圖（重點：天數那排切換會不會動、被狀態列蓋住時會不會捲回來 TripScreen.swift:178；一站頁「⋯」離右緣；膠囊小勾；StopQC 的鍵盤 b8f17f0）
- [ ] P6：更新 `.uiux/審查紀錄.md`、WhatsNew 0.13.0 補「檢查這趟改叫行李箱」和場景圖
- [ ] P7：出 TestFlight **先問多米**。改 `ios/project.yml` 到 0.13.0、`ios.yml` 的 `TESTFLIGHT_NOTES`

## 📌 多米這次定的

- 其他國家的圖一開始就全部先畫好，不做「有人查才畫」。照台灣人常去的城市排名列表，再畫每個城市的地標（`場景圖/其他國家/城市與地標.md`）。329 種種類圖也 OK。
- 太陽之塔、直島南瓜有著作權，我決定不畫，已跟他說。

## 🙋 等多米回

- 場景圖放哪裡：B 列表和一站頁都放（推薦）／A 只放一站頁／C 只在挑的時候出現。選 B 時，放了照片的站拿掉列表右邊那張小照片。
- C 槽 `%LOCALAPPDATA%\Temp\claude` 佔 152GB：刪超過 2 天沒動的（85GB，推薦）／超過 7 天（16GB）／不刪。**他沒點頭不要刪**，刪前重列一次清單。
- 「鐘路」（區名）和「鍾路」（站名）兩種寫法並存，建議都用韓國官方漢字「鍾路」。
- 小事，先維持現狀：自己加一站的灰字在名字上面；改這一站半頁偏空；記一筆小標和按鈕同名；第一天「中午前」最後一天「上午」；路線地圖號碼還是橘色。

## 🚧 刻意沒做

- 輸入列、問 AI 分頁退場、語音輸入：等 `work/ai-server-1223` 後端上線，**上線要先問**。
- 帶韓文的 9 張小卡：找懂韓文的人看過再加。
- 其他語言的比對字（泰、越、韓）是自己寫的，沒請懂的人看。

## ⚠️ 要留意

- **C 槽快滿**（12-25 01:37 剩 2GB）。暫存放 `E:\蘿蔔旅行\.claude\tmp\`，不要提交它。`.claude\tmp\l2\` 有 1.2MB 沒刪掉。
- Codemagic 免費額度用完，**不要開付費**，編譯靠 GitHub 測試。帳號所有專案同時只能跑 5 個 macOS 工作，排隊很久。
- Fable 額度 2026-12-26 14:00 才恢復。
- 不要動 `prototype/index.html`。`.uiux/10-選牌排行程-2026-12-23/build.py` 不要跑。
