# 2026-12-20：手感修正七項（五包都提交推上，還沒編譯過，兩輪 CI 在跑）

規格 `.uiux/08-手感修正-2026-12-20/做法與分工.md`。分支 `work/update-notice-1220`，直接在 E:\蘿蔔旅行 做。多米的意思：七項做完跟更新提示 0.11.0 一起出一版，出 TestFlight 前先問，commit 不帶 `[testflight]`。

## ✅ 已提交
- 打底 a373d72：`RadishCore/TripMarks.swift`（規格寫 TripDiff.swift，但 `TripDiff` 這個型別 Chat.swift 用掉了）、AppStore 的 `marks`／`shufflePlan()`／`takeFlash(day)`、Motion.swift 加四列、DoneCard 搬出來。
- E 世界地圖 1d24725；C 今日那條路 1891322（規則在 RadishCore/TodaySteps.swift）；D 這趟的回顧 0670455（畫面 HarvestSheet.swift，開在 Sheets.swift 的 `.harvest`）；B 行李箱 f05d9e4（畫面 SuitcaseCard.swift）。
- 測試：8e78a51 是 FeelUITests 和場景 `path`、`world`；ios-check.yml 多了手動選項 `reduce_motion`（模擬器開著「減少動態效果」跑）。

- A 換一版、剛改、蘿蔔人 90af337：**主會話還沒讀過這份 diff**（只跑過 check-hardcoded）。0.11.0 的新功能、測試說明、README f56ca12。
- 工作區剩下的三個沒追蹤檔不是這次的，不要加也不要刪：`.claude/worktrees/`、`.vibe/handoff/archive/HANDOFF-2026-12-15.md`、`.vibe/handoff/archive/2026-12-20-update-notice.md`。

## ⏭️ 下一步
1. 看兩輪整個 FeelUITests（都在 f56ca12）：50573027703 一般、50573029944 開著減少動態效果。前面的舊三輪已取消；它們的 Linux 規則測試都過，含 C、D、E 的新測試。B、A 的測試第一次跑就在這兩輪。編譯錯先修。
2. 派一個沒看過的子代理讀 90af337（TripScreenParts.swift 加了 270 行），順便看 f05d9e4。
3. 補場景和截圖：行李箱「要先訂的都訂好了」「可以出發了」兩種還沒有場景；詞彙表補「行李箱」「放進 N 件」。
4. 兩輪都綠，推一筆不帶 `[skip ci]` 的跑整輪（約 65 到 70 分鐘）；截圖逐張看，含深色大字。
5. 照 `docs/handoff/HANDOFF.md`「遊戲化修正的驗收」逐條回報，再問多米一次要不要出 TestFlight。

## ⚠️ 要留意
- RadishCore 跟 app 編在同一個模組，兩邊檔名不能一樣。
- repo 第一次用、編譯要先看的：TodayPath 的 `anchorPreference`＋`backgroundPreferenceValue`、HarvestSheet 的 `AnyLayout`、SuitcaseCard 的 `phaseAnimator`＋`onScrollVisibilityChange`。
- 世界地圖的 `world-radish-seoul` 在 UI 測試可能找不到（MapKit 只露外層），改用「首爾，去過 N 趟」那句找。
- A 包自己說沒把握：`stopRow` 的 `AnyTransition.asymmetric`；`DayFixBanner` 用 `ViewThatFits` 加 `idealWidth` 260（估的），看「移到第 2 天晚上」有沒有截字；蘿蔔人一秒重畫 30 格，UI 測試會不會等不到畫面靜止。
- 系統圖示名字打錯只會空白，行李箱截圖要看每個圖示有沒有出來。

## 報告要寫的（跟規格不同、自己決定的）
- app 沒有自己的震動開關，震動跟系統設定走。換一版洗到一樣的最多重洗 6 次，還是一樣才講「這個條件排不出別的版本。」
- 詞彙表第 57 行：多米定過蘿蔔的比喻只留「拔起來」，所以畫面字不寫「收成」「籃子」「小路」，圖照畫。
- 時段過了又沒標去過的站不在今日那條路上，上面的下一站卡本來就有一行可以補標。
- 回顧開的是半頁，提示條的復原在裡面；按更多選單的「這趟不排了，收起來」不演。缺口：在回顧裡補了一句之後，開一趟那頁的「復原」會不見（資料都在去過的那一趟）。
- 世界地圖一律橘蘿蔔，下面一行「蘿蔔越大，去過越多趟。」
- 剛排好那張卡加了蘿蔔人，一般寬度放不進一行，改成字在上、兩顆按鈕在下，大約高 34 點。
- 換一版只翻正在看的那一天。AI 改到的站，清單還在螢幕下面時也會亮掉，只剩小標。
- 沒驗：真機動畫順不順、震動。

# 2026-12-20：更新提示模組，版號 0.11.0

- 分支 `work/update-notice-1220`（從 support-chat 的 6e29b23 開，已 push，沒併 swiftui，沒出 TestFlight）。照 `docs/handoff/HANDOFF.md`「更新提示模組」那節做的。
- 模組在 `ios/Packages/UpdateNotice/`，從白菜記帳搬來，程式和測試一字沒改，只有 README 改成蘿蔔旅行的路徑。要修就兩邊一起修。
- 接線：`ios/Radish/App/UpdateNoticeSetup.swift`（掛在外殼的 TabView）。新功能文字：`ios/Radish/App/WhatsNew.swift`。開關在「我」，測試開關在「我 → 開發測試用」，所以 App Store 版看不到（沿用那一頁原本的 AppTransaction 判斷）。
- 每次發版改兩處：`ios/project.yml` 的 `MARKETING_VERSION`、`WhatsNew.swift` 加同一個版本號的幾句（不想跳新功能頁就不加）。
- 沒有「上次打開的版本」紀錄、但手機裡有存檔的，當成從舊版更新上來，會看到新功能頁。
- App 還沒上架，2026-12-20 實際查 App Store 回 0 筆，所以「有新版本」只能用測試開關看。
- UI 測試預設不掛更新提示，要看帶 `-uitest-updates`；UI 測試一律不連 App Store。
- CI：1e82ec5 完整檢查 run 50564481492 全綠（73 條 UI 測試、規則引擎）；套件單元測試 33 條過；新畫面的截圖（含深色大字）看過。之後只把 WhatsNew.swift 第二句改短，那一筆沒跑 CI。
- 還沒驗：真機、飛航模式打開、Release 版看不到測試開關（只看程式）、往下滑關掉。
- 下一步：等多米說出 TestFlight，推一筆帶 `[testflight]` 的 commit 就會出，測試說明已經寫在 ios.yml。
- 交接文件的第 2 項（換一版洗牌、行李箱、AI 改到的站亮一下）還沒動工；第 3 項 Gamified 等多米選主題。

# 2026-12-20：支援對話，TestFlight 0.10.0（21）

- 分支 `support-chat`（從 work/ux-1215 的 4418200 開，已 push，沒併）。「我」多一列「支援對話」，程式在 `ios/Radish/SupportChat/`（跟豆鍵同一份，不要單獨改），接線在 `ios/Radish/App/SupportChatSetup.swift`。
- 編譯和截圖 run 50545519073 全過（淺色、深色、最大字級）。TestFlight run 50547484714，建置號 21，Apple 狀態 VALID，測試說明已填。其他功能跟 0.10.0（18）一樣。
- 還要真機測：送一則附截圖的、關掉 app 再開看清單還在不在、多米回覆後那一列有沒有寫「1 則新回覆」、飛航模式送一則再重試。雲端沒按過傳送，送出之後的畫面都沒看過。
- 沒跑：其餘 UI 測試（只跑了 test46）、iOS 18。

# Handoff: 0.10.0 實用與體驗九包做完，TestFlight 0.10.0 已推，等多米真機

> 產出時間：2026-12-16
> 分支 `work/ux-1215`（從 `work/travel-redesign-1210` 的 6fdcbf6 開，已 push，沒併 swiftui）

## ✅ 這次完成了什麼

- 九包（P1a、P1b、P2 到 P8）加整合用 Workflow 做完，照包分開提交：7e67551 P7、82d7145 P1b、84e8446 P1a、4e2b855 P2、9f235ab P3、86ca3d5 P4、64dbc00 P5、8029dbe P6、321f816 P8、44cc964 整合（版號 0.10.0、TESTFLIGHT_NOTES、FlowUITests）。
- CI 第一輪紅兩條測試（BookTests 頁尾、FirstOpen 量到安全區），1032021 修完第二輪全綠。
- 看 70 張截圖挑出 8 件修掉（95101d0、e1e8b76、3770a25、8cd18c3），第三輪 run 49820339369 全綠，改過的截圖都看過。
- 1204a7d 帶 `[testflight]` 推上，TestFlight 0.10.0（18）已上傳（run 49837319401），測試說明也填好了。
- 給多米的報告：`.uiux/07-實用與體驗-2026-12-15/0.10.0交付報告.md`（含我直接定的、要他決定的、沒修的小事）。

## 🚧 還沒做完

- 多米真機。
- K-ETA：多米 12/17 決定保留「台灣免申請到 2027/12/31」（官方頁沒點名台灣，他知道）。
- 截圖看到沒修的小事（報告最後一段）：今日頁頭兩種樣子、兩則提醒疊、地圖編號擠、換一版兩餐都排雞、右邊值折兩行、休館／公休混用、地區名斷行、問 AI 句子像機器、「還有 2 站」看不懂。
- 開發測試用頁上架前要藏；今日過敏說明少一句。

## 📌 關鍵決策（別再爭論）

- 定案全在 `.uiux/07-實用與體驗-2026-12-15/這次的定案.md`。
- 開一趟那頁不再放「平常的我」那一格（start-habit 拿掉），只留字鈕「先去改平常的我」。
- 換旅遊類型不動這趟已排的站，說明照實講。
- 「沒接 AI」是統一寫法。

## ⏭️ 下一步從哪繼續

1. 問多米真機回饋與 K-ETA、併不併 swiftui。
2. 沒問題就把 work/ux-1215 併進 swiftui（push 前先問）。下一版 0.10.1 或 0.11.0，從報告裡沒修的小事挑。

## 🗑️ 雜訊

- `ios/tools/watch-check.sh` 最多只等約 40 分鐘，macOS 一輪 65 到 70 分鐘，改用 `until gh run view <id> --json status ... completed` 迴圈。
- Git Bash 對 `git show 分支:路徑` 會轉壞冒號路徑，要 `MSYS_NO_PATHCONV=1`。


# 2026-12-09 晚：改版做進 SwiftUI，TestFlight 0.8.0（tf-10）

- 多米說「照你的傾向全選，開工」，13 件決定寫在報告第六節最後的表。`work/redesign-1209`（從 swiftui ef838e0 開）已快轉併進 swiftui（a3b3d1c），tf-10 打在 a3b3d1c。下一版標籤 tf-11。
- TestFlight 0.8.0（10）已上傳、測試說明已填。說明第一次被退（409：★☆ 是不准的字），ios.yml 加了 `notes_build` 輸入，只補填說明不重建：`gh workflow run ios.yml --ref swiftui -f notes_build=10`。
- 檢查線 run 48306525187 第一次就全綠（Linux 418 條、macOS 全部 UI 測試）；第一輪只掉一條「開到 隔天」多空格。
- 做了什麼：問 AI（R01 套用後卡留著寫改動、只有最新一則能復原、套用前試算、R03 同意卡三列、沒接 AI 的說法卡）、檢查這趟（R02 圓圈和站名分開可復原、照急迫排、旅途中出發前的事收一行）、這趟（下一站卡須知、出狀況時修法當主鈕、地圖號碼和住的地方、每天最後一行）、一站（開放照那天算 DayOpen.swift、怎麼訂第一屏、記一筆一列、只有今天的站給拔起來主鈕）、外殼（系統 TabView、提示條貼分頁列上方、淡出、次要鈕 controlBorder 框、觀光熱門星級）、詞彙表 13 列。
- seoul-checked.json 的 p6 昌德宮加了 `season`（11 月、12–1 月的開放與末場），照 docs/核對原始檔/r1.json 官方頁那句換算，對過。
- 已知問題：問 AI 空頁的說法卡，做不成的那張（例「第 1 天上午下午對調」上午已過）還是會出現，第二行照實寫做不成。下一版該藏起來。這趟頁黏住時 Screen 的淡出會蓋到地圖上緣 16 點，沒處理。MapKit 道路編號牌關不掉。
- 系統 TabView 換了以後，test42、FlowUITests test03 這輪有過，之後要再看穩不穩。
- 等多米：真機看 0.8.0；閘門 2（改版稿找沒看過的人測）還是沒過。

# 2026-12-09 早：Mobbin UI 改版研究做完

- 畫布：https://claude.ai/artifact/6aN16KY3KRMT8YM5QHas8Z （18 張畫板：總覽、這趟 A／B 與清單、一站、問 AI 空頁／套用後／同意卡、檢查這趟，每張改版旁邊有現況截圖和便利貼）
- 報告：`.uiux/06-改版研究/改版研究-2026-11-28.md`（Mobbin 參考與連結、33 條問題、9 個優化項目、前後差異、13 件要多米決定的事）、`.uiux/06-改版研究/準則對照.md`；`.uiux/審查紀錄.md` 與 `lessons.md` 各追加一段，已在 61e24a6 提交。
- 先修三條：R01 問 AI 套用後沒講站沒動、R02 檢查這趟點站名就勾成訂好了、R03 同意卡看不到送去哪。
- 沒做：改版畫板只在 Windows 字型下量過寬度，沒在畫布上逐張看過渲染；A／B 哪版好要找沒看過的人測（閘門 2）。
- 中間稿在會話暫存資料夾（research/40-improvements.md、41-design-spec.md），重開機可能消失，定稿內容已寫進報告。

# Handoff: TestFlight 0.7.0（9）已出（代購、星級、去過的往後排），等多米真機回饋

> 產出時間：2026-11-27（0.7.0 出版後更新；0.6.0 那晚的內容照舊留在下面）
> repo 根目錄的 `HANDOFF.md` 是產品開工依據，跟這份會話交接是兩回事。
> 這晚的細節看根目錄 `OVERNIGHT.md`。

## 分支現況

- `swiftui`：2026-11-27 快轉到 b96488a（work/tourist-first 加 0.7.0 版號），tf-9 打在 b96488a，run 45899186863 成功，建置號 9，測試說明已填。下一版是 tf-10。0.6.0 是 tf-8（58db54d）。
- `overnight-20261126-1105`、`work/qc-0013`：都已經包含在 swiftui 裡，可以不用了（沒刪）。
- 沒追蹤的 `docs/聯盟連結-排序規則-草案.md` 是 QC-0013 問題單會話寫的 #99 提案，等多米看，不要 add 也不要刪。
- `work/affiliate`（b394a0a，從 swiftui c03044c 開，QC-0013 問題單會話）：#99 Klook／KKday 聯盟連結的連結表與畫面，網址都還空著，畫面跟原本一樣。多米 2026-11-26 定的規則寫在 `docs/聯盟連結-排序規則-草案.md`（已經 commit 進這條分支）：官網 → Klook → KKday 固定順序、只放要先訂又不是吃的六站、分潤寫在平常的我的「排序和連結」（表裡有網址才出現）。`BuyLinksTests` 掃 RadishCore，除了 BuyLinks.swift 都不准讀連結表。CI 45825406475：swift test 綠、BuyLinksUITests 三條兩輪都過；沒全綠是 SceneUITests test42（兩輪分別高 5 點、低 52 點）和 FlowUITests test03（重跑才掉），都是這趟頁換天落點不穩，swiftui 58db54d 跑同一份程式剛好過。work/tourist-first 在試修（land() 校正 4 次）。沒併 swiftui。下一步：多米申請兩家聯盟帳號、確認條款（價格是否一樣、揭露要不要放在連結旁），拿到網址填 buy-links.json，並把 BuyLinksTests「表目前全空」那條改掉。
- `work/tourist-first`（b96488a，已經整條在 swiftui 裡，2026-11-26 晚上另一個會話做的）：多米要的三件，已出 0.7.0。這條分支是用暫存 index 加 commit-tree 寫進去的，沒有 checkout 過，HEAD 留給 work/affiliate。
  1. 代購清單：這趟頁「代購」入口，推進頁 ErrandsScreen，每列記誰託的、買什麼、幾個、買到了沒。加、改、勾、刪都能復原。重排、放一邊、收起來都會留著；「不要這一版」時先存在 AppState.errands，放進下一趟。畫布第 51 版三版總覽都補了代購。
  2. 星級：每個地點估 1 到 3 星，依據寫在 `docs/星級依據.md`。第一次來，三星 +1.5、二星 +0.5；去過首爾以後縮成三分之一。使用者自己的喜好永遠比星級重要。附近清單會顯示「估 ★★☆」；AddSheet 沒有候選清單，所以沒做。seoul.json 的 star 只加在 ios 這份，重新跑 export-seoul.ts 會被洗掉。
  3. 去過的往後排：用 visitedOf(baskets) 算，開一趟、三種重排都有傳進去，去過的要真的沒別的可排才會排，而且會講出來。問 AI 時候選會帶星級和「去過 N 次」。
  - CI：第 5 輪 run 45848639817 全綠（Linux 366 條、macOS 51 條 UI 測試）。land() 的校正試過改成 4 次，那一輪 test24 和 StopQC test02 在點的時候畫面還在捲，結果掉了，所以改回 2 次；最後只留 test42 點第 4 天之後多等一秒（pause 3）。test42 在 work/affiliate 也會兩個方向不穩，它併回去之前還會掉。2026-11-27 多米說併進去出版，已併 swiftui、出 0.7.0（9）。
  - 等多米：真機看代購頁和星級排出來的行程；要不要在 AddSheet 加熱門清單；export-seoul.ts 要不要也帶星級。

## ✅ 這晚做完

1. CI 修綠：點天數、旅途中打開捲到今天，那一天會停在地圖和分頁下面（TripScreen.swift 的 landing／land／settle，Scaffold.swift 回報看得到的高度；捲完量一次落點，差太多自己再捲）。一站頁測試避開黏頂那塊（StopQCUITests 的 pinBand）。
2. 旅途中移站：已經過了的時段灰掉不能選，規則層 moveItem 也擋，說法跟用講的同一句（Now.swift 的 slotPastWhy）。
3. 文字：吃的講「開放訂位」「訂位頁」；來源名不帶日期（日期搬到 date 欄位）；ios/ci/README.md 版號。
4. 補五間路邊和市場（全是二手資料），只吃路邊的人空晚上 63.5% → 32.4%，五天以內 0。掃描腳本 `ios/tools/scan-street-dinner.mjs`。
5. 根目錄 HANDOFF.md 7-2 補了 11-13 Google 地圖在韓國的消息。

## ❓ 等多米決定

- 下一版標籤是 tf-10，不要打在 `[skip ci]` 的 commit 上
- QC-0013 #101 去過的地圖、#102 旅行分頁、#103 總覽：設計稿各三版，要先測、選版（閘門 2）
- #97 邀請一起排（要後端）、#99 聯盟連結（跟「排序沒有私心」怎麼放）
- 定稿寫不做記帳，但 #106 已經能在一站記花費
- ❓49 表單多一格，#104 改月曆後還要不要
- 只吃路邊：要不要改成白天不排路邊的店（試算空晚上會再降到 11%），或再補十幾間

## ⚠️ 還沒驗

- 真機全部沒驗；真的打一次 Anthropic API 沒驗；❓29、閘門 1、2
- 五間新店的營業時間都是二手資料（明洞路邊攤只有一篇部落格）
- 官網讀不到：愛寶樂園、清溪川、樂天世界、Seoul Sky；兩支米其林電話沒打過；海盜船停駛、中央博物館展室整修、宮殿 2027 票價這幾件有時效
- 從已經過了的時段「移出來」沒擋（昨天沒去成的站還能挪到之後），要不要擋待定

## 🗑️ 雜訊

- 這個資料夾同時有別的會話在跑（11-26 QC-0013 問題單以為還在 work/qc-0013，commit 落到 overnight 分支）。切分支前先看有沒有別的會話在用這個資料夾。
- CI macOS 排不到機器 15 分鐘後 cancelled，`gh run rerun <id> --failed`；同一條分支推新 commit 會取消舊那輪。
- 這台沒有 Swift；排行程規則可以移植成 node 掃描比對（例：scan-street-dinner.mjs）。
- 提交要指定檔名，不准 commit -a。
