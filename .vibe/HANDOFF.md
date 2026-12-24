# Handoff：新介面全部寫完，第一次編譯就過，接著跑整輪畫面測試

> 2026-12-24。分支 `work/ui-rework-1224`（已推），直接在 E:\蘿蔔旅行 做，不開第二個資料夾。
> 上一份（0.12.0、任何城市、AI 後端三條線的細節）在 `.vibe/handoff/archive/HANDOFF-2026-12-23-任何城市與AI後端.md`，那三條線的事照它。
> commit 帶 `[skip ci]`。**主對話要省上下文**：讀改程式、看截圖交給子代理。

## ⏭️ 下一步從哪繼續

1. 整輪畫面測試在 GitHub 跑，全用 `macos-26-intel`（新款 `macos-15`、`macos-26` 排五小時會被 GitHub 放棄）。看結果：`gh run list --workflow ios-check.yml --branch work/ui-rework-1224`。紅的派子代理修，截圖下載後派子代理看。
   - **過了**：Flow、StopQC、FormQC（8 條，新查法一次全過）、StartSteps（9）、JourneyPrep、PrepHome（24）、Feel、FirstOpen、Errands、AddStop（25）、SwapCards、TodayPage（25 條紅 1，測試誤判，458a595 改了）、Scene、StopMenu、SceneStart、SceneShare、SceneLock（24 條紅 2，見第 2 點）。
   - TripAllDays、TripSettings、UpdateNotice 24 條紅 2（TripSettings test06、test10，機器慢加測試寫法，都改了，要重跑）。
   - **在跑或排隊**：51595190087 CardPick/DaySheet｜51595202701 SceneMove/StopOnePage/Paste｜51595214264 SceneStop/Trip/Today/Link｜51595225842 SceneAsk/Check/Hints/Backup｜51595238073 TryCard/AnyCity
   - 用 b8f17f0 重跑改過的：51604648718 StopQC/TripSettings/StopMenu｜51604659149 SwapCards/TodayPage/TripAllDays。JourneyPrep、PrepHome、StartSteps 改過畫面，全綠後要再重拍一次。
   - 51586202785 是別的對話推送觸發的一次全跑，3 小時內跑不完，不用等。
2. StopMenu test02「從列上移到別天」：確認是舊查法的問題，51592978647 用新查法一次就過（3 分鐘），app 沒事。
3. 編譯：4bbb76a 之前都過。Codemagic 免費額度 2026-12-24 21:20 用完（402，要開付費，**不要開**），之後靠 GitHub 測試一起編。
4. 截圖看完的都修了（4a5732a、458a595、9f066aa、c7bcb5e、aad99f5、fa8148a），要用新截圖確認。

看截圖時記下、要一起問多米的：
- 號碼圓、月曆頭尾兩天、「產品更新」開關用了主色，規格寫不用。
- 選項膠囊沒框、選中沒小勾，只靠顏色分。
- 整趟和單天切換時天數列上下跳約 68 點（單天上面多一條「2 站要先訂」），要不要移到天數列下面。
- 牌沒有場景圖時三張都是種類圖示，偏空。
- 「這一帶沒有可以換的。」下面整片空白，要不要加下一步。
- 往右箭頭比規格 #85817A 淡，深色更不明顯，要不要全 app 調深。
- 回來後一站都沒標去過，今日只剩一句話沒有按鈕，要不要換內容。
- 今日按鈕「看回程須知」點進去叫「回程和退稅」，要不要同名。
- 須知一般字級已放寬到三行，一站頁那張卡同樣。
- 一站頁右上「⋯」是 52×44 橢圓，規格 44 圓。今日「之後」標題在上日期在下，規格是左日期右事情。
- 剛把這趟收起來，開一趟最下面的按鈕寫「不排了，回 1/3 那趟」，要不要換字。
- 這趟的設定「住的地方」「幾個人」開同一張半頁，最上面都是「第一天幾點到」。順路清單的「拿掉」比別列箭頭內縮約 16 點。日期有的用「到」有的用「–」。
- 「記一筆、照片、來源」頁的「看過官方頁」沒帶日期，詞彙表說要帶。住宿偏好寫「（粗估）」，詞彙表是「（估）」。
- 「行程沒有照它改」「整份行程」「下次排行程」指整趟，詞彙表叫「這趟」，要不要改。

## 🟢 多米 2026-12-25 回：33 題全部照推薦（都選 A）

題目在 `.uiux/13-介面重新規劃-2026-12-23/要多米定的/index.html`。分六包，都不准 commit，回來由主對話合起來提交：
- [x] G1：1、2、16、25、28（今日、這趟、準備）
- [x] G2：3、4、5、26（換一個、選牌退一輪、設定拆三列）
- [x] G3：7、9、10、11、12（膠囊、號碼、月曆、開關、箭頭、⋯）
- [x] G4：8、27、29、30、33（分享帶訂的時間、用字、產品定稿那一句）
- [x] G5：6（場景圖 27 種）
- [x] G6：24（標題改「行李箱」，牽涉很多檔，等 G1 到 G5 回來才做）
- 其餘題的推薦是維持現狀，不用動。
- [ ] 整輪重跑（提交 22fc9bb，12-25 00:18 送出，十一份）：51623051760 CardPick/DaySheet/FirstOpen｜51623069490 TripSettings/StopQC/Flow｜51623103658 SwapCards/TripAllDays/UpdateNotice｜51623121210 TodayPage/AddStop/FormQC/Errands｜51623138428 StartSteps/SceneStart/StopMenu｜51623155149 JourneyPrep/PrepHome｜51623174544 SceneStop/Trip/Today/Link｜51623195452 SceneMove/StopOnePage/Paste｜51623212606 Feel/Scene｜51623229078 TryCard/AnyCity/SceneShare/SceneLock｜51623246474 SceneAsk/Check/Hints/Backup。前面列的舊 run 都不用看了。
- 截圖要特別看：天數那排在整趟／單天切換和被狀態列蓋住時會不會捲回來（TripScreen.swift:178）；一站頁「⋯」離右緣的距離；牌上的新場景圖。

## 🟢 多米 2026-12-25：其他國家的場景圖也要先畫

- 他說 app 是通用型的，先從台灣人常去的畫：日本、韓國、泰國、越南、中國等。照「種類」畫，不照單一景點。
- 圖和預覽在 `.uiux/13-…/場景圖/其他國家/`，畫完給他看。**還沒進 app**：別的城市沒有牌，圖要放哪裡、怎麼照站名對到種類還沒做。
- 他問過「有人查才畫、畫完回傳共用」：回他建議先畫好種類、不即時畫，等他回。

## 🧩 剩下的工作

- [x] A：修到編得過｜Codemagic `finished`｜`ios/Radish`、`ios/RadishUITests`｜無
- [ ] B：整輪畫面測試修到綠｜全部類別過｜同上｜A
- [ ] C：看截圖（深色、大字、每個新畫面）｜列出問題並修｜`ios/Radish`｜B
- [x] D：33 題已整理成 `.uiux/13-介面重新規劃-2026-12-23/要多米定的/index.html`（12-24 深夜傳給多米，等他回；他可能只回「1A 2B，其他照推薦」，推薦都是 A）｜他回完｜無｜C
- [x] E：更新 `.uiux/審查紀錄.md` 記這次改版｜有一條紀錄｜該檔｜C
- [ ] F：出 TestFlight **要先問多米**。出版前改 `ios/project.yml` 版本號到 0.13.0、`ios.yml` 的 `TESTFLIGHT_NOTES`（現在還是 0.12.0 的內容，寫著「更多」）

整輪拆份：`gh workflow run ios-check.yml --ref work/ui-rework-1224 -f only_testing="RadishUITests/A,RadishUITests/B"`。一份四到五個類別，六個類別曾經跑滿 180 分鐘被砍。紅的會自動重跑兩次，三次都紅才算紅。`runner` 可選 `macos-26-intel`（預設）、`macos-15`、`macos-26`，哪種先輪到用哪種。帳號所有專案合起來同時只能跑 5 個 macOS 工作。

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
- any-city 沒有完整全綠紀錄。Flow test01、StopQC test02 之前的紅是雲端機器慢加測試寫法太急，55cc7f4 改了寫法，等 51555398395 驗證。
- 提交用 `git commit -- <檔名>`，免得把別人剛 `git add` 的帶進去（aa53267 混進了 TripSettingsUITests）。
- 不要動 `prototype/index.html`。`.uiux/10-選牌排行程-2026-12-23/build.py` 不要跑，會改到 index.html。
