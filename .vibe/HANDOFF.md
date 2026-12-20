# Handoff：QC-0008 與效能前三項在 1.0.0 (106) 上 TestFlight 了，等多米真機驗

## 2026-12-20（最新）：支援對話上 TestFlight，1.1.0（116）

分支 `support-chat`（worktree `.claude/worktrees/support-chat`），tag `tfn-15` 打在 `ce12b84`，run https://github.com/domyweb666/douzhang/actions/runs/50560454843 。一次成功，Apple 處理狀態 VALID（2026-12-20 查，run 50561650445）。
沒推過 `asc-*` 分支，1.0.0（115）的後台資料沒有動。下一個 tag 是 `tfn-16`。

**1.0.0 其實還沒送出審查**：2026-12-20 查後台，版本狀態是 `PREPARE_FOR_SUBMISSION`，提交單 c5e1cd4d 寫「沒送」，裡面只有一個項目；內購是 `READY_TO_SUBMIT`。12-16 22:17 那次查（run 49817587724）也一模一樣。大家以為 12-16 送審了，請多米到網頁確認。查狀態用 `gh workflow run asc-status.yml --ref support-chat`，只讀不寫，不用推 `asc-status` 分支。

### 這版多了什麼
- 設定 → 支援 → 支援對話：「我的回報」清單、回報新問題、跟多米一來一往。程式在 `Douzhang/SupportChat/`，各款 app 共用同一份，不在這裡手改。
- 左右滑三頁擋住了系統的鍵盤避讓，輸入列原本會整條被鍵盤蓋住。`UI/KeyboardRoom.swift` 自己抬，要跟 `RootView.swift` 的 `ignoresSafeArea(.keyboard)` 一起用，兩處都只在 `pager.supportOpen` 時生效。
- 三頁其他輸入處都在系統半頁裡。在做什麼（待機）、新標籤、記一筆、改這顆的字、專注筆記、設定的標籤名字，跟 1.0.0 在模擬器比過，輸入框位置完全相同。

### 真機要測
| # | 做什麼 | 應該看到 |
|---|---|---|
| 1 | 設定 → 支援對話 → 回報新問題，打幾行字 | 輸入列整條在鍵盤上面，換注音、英文、表情鍵盤都一樣 |
| 2 | 往下拖對話收鍵盤，再點輸入框 | 輸入列跟著下去再上來，不停在半空中 |
| 3 | 送一則字、一則附截圖（會真的開工單、寄信給多米） | 顯示已送出，回到清單看得到這張 |
| 4 | 多米回覆後，把 app 切到背景再回來 | 設定那列右邊出現幾則新回覆，點進去看完就消失 |
| 5 | 在清單和對話裡左右滑 | 不會換到主畫面；從左緣滑是返回 |
| 6 | 返回設定後左右滑、上下捲 | 跟原本一樣 |
| 7 | 關掉網路再送 | 寫著沒送出去，恢復網路後點一下能重試 |
| 8 | 計時滿 5 分鐘 → 結束 → 作廢這顆 | 看下一節，重點是會不會卡死 |

雲端只驗過 iPhone 17 模擬器（iOS 26）的淺色、深色、最大字級，而且沒有按傳送。3、4、7 從來沒在這款 app 上跑過。

### 還沒修：按「作廢這顆」整個 app 卡死（1.0.0 就有）
**重現**：計時滿 5 分鐘 → 右上「結束」→「作廢這顆」。原因半頁沒出來，倒數停住。
- 模擬器測四次、四次都卡：1.1.0 兩次（`12397d8`、`0c2606c`），1.0.0（`tfn-14`）兩次。超過一分鐘沒恢復，CPU 一直在 98–100%。
- 真機還沒試過。多米先用 TestFlight 的 115 或 116 試，結果出來才決定修不修。1.0.0 還沒送出，真機也會卡的話，可以先修好再送。
- 紀錄：run 50553877364（錄影）、50557464475（四份堆疊）的附件 `support-shots`，只留 3 天。

**堆疊重點**（主執行緒，新舊版相同）：
`UIPresentationController runTransition…` → `UISheetPresentationController _transitionWillBegin` → `_sheetLayoutInfoLayout` → `layoutBelowIfNeeded` → `_UIHostingView.layoutSubviews` → `ViewGraphRootValueUpdater.render` → `GraphHost.flushTransactions`，一直出不來。往下是根畫面的 ZStack、橫向 ScrollView 和 `LazyHVStack.lengthAndSpacing`；自家程式只出現 `RackMonthView.block(_:)` 裡量位置的那段。

**推測（未證實）**：`VoidSheet` 的 `LineInput` 一出現就搶游標，半頁還在出場時鍵盤就改了根畫面的高度。番茄架月檢視（`UI/RackMonth.swift`，跟主畫面同在三頁裡）靠 `onGeometryChange` 回報哪幾週露出來，高度一變就重算，又觸發下一次排版，停不下來。
- 旁證：「記一筆」不會自動拿游標，同樣在計時中打開，沒有卡。
- 反證：待機時的「在做什麼」也會自動拿游標，沒有卡。所以可能還跟「結束」半頁換成「作廢」半頁這一下有關。
- 要查可以分開試：拿掉自動拿游標、番茄架換成天檢視、先關掉結束半頁再開作廢。

### 1.1.0 送審前要改的字（支援對話會把字和截圖送到 domyweb.org）
現在寫的「沒有伺服器、不收集資料」從 1.1.0 起不成立。1.0.0 沒有支援對話，先送 1.0.0 的話，線上的字等 1.1.0 送審前再一起換；直接改送 1.1.0 的話，現在就要換。
| 哪裡 | 現在的意思 |
|---|---|
| App Store Connect 網頁 → App 隱私標籤 | 照「不收集資料」答的要重答；要跟 `PrivacyInfo.xcprivacy` 已填的四項一致（客戶支援、照片、其他使用者內容、其他診斷資料；連結身分、不追蹤） |
| `.aso/asc-fields.json:72` reviewNotes，原稿 `.aso/1.0-送審稿.md:45` | `No server of our own`、`Only Apple services` |
| `.aso/asc-fields.json:12`、`.aso/05-素材文案.md:51` | 「番茄存在你的手機裡，我看不到」：番茄仍然成立，要補支援對話是例外 |
| `.aso/asc-fields.json:19`、`.aso/04-英國英文.md:82` | `I can't see them`：同上 |
| `.aso/05-素材文案.md:106、136、155`、`.aso/閘門紀錄.md:12` | 「沒有伺服器」「建議不收集資料」 |
| 官網 repo `src/pages/tools/fanqie/privacy.astro:39、50、83、104、105、120` | 沒有自己的伺服器、只有那幾種情況會送出資料、不收集個人資料 |
| 官網 repo `src/pages/tools/fanqie/support.astro:24、67` | 只有 iCloud 同步和購買要連網、沒有自己的伺服器 |
| `PrivacyInfo.xcprivacy:4`（註解） | 「不收集任何資料」，第 14 行已補說明 |
| `.vibe/安全標準.md:7、86、102`、`.vibe/安全檢查報告.md:60` | app 不發請求、P4「不蒐集資料」；支援對話這條連線還沒照安全標準查過 |

「沒有帳號」「沒有廣告、分析、追蹤」「番茄紀錄不會送給我」都還成立，不用改。

---

> 2026-11-28：多米 11/27 給七項（icon、番茄架方塊改標籤名＋展開在做什麼與筆記、「寫一句給自己」改「專注筆記」可寫 2000 字、鈴響震動、番茄堆一週一堆、番茄動畫不順、鎖定畫面＋動態島）。全做在分支 `feat-20261127-seven`（從 `feat-20261126-four` 長出，worktree `.claude/worktrees/four`），已推、CI 編譯＋測試過。1.0.0 (108) 已上 TestFlight（tag `tfn-8`，下一個 `tfn-9`），手機沒驗。真機驗收在操作清單最上面 S1–S18 與代決。番茄動畫有 DEBUG 量測（Console 篩 org.domyweb.douzhang 的 jar 分類）；手感要真機看，不對先量再改。Live Activity 截圖在 `.vibe/seven/截圖/`。

> 2026-11-26：多米說「先出一版testflight」，分支已推、tag `tfn-6` run 45743704312 全綠，**1.0.0 (106) 已上傳**。下一個 tag `tfn-7`。v1.1 分支還沒合進 QC-0008 與效能這兩個 commit。

> 2026-11-26 補：QC-0008 之後做了效能審查（`.vibe/效能審查-2026-11-26.md`），多米說「先修前三項」：存檔搬背景＋鈴響頁打字停手才存、罐子回待機不重建、計時中只重算時鐘。625 條測試 0 紅，另一個 commit，沒 push、沒打包。真機驗收：操作清單最上面 P1–P13；代決 176–180。表 4–8 列還沒動。

> 更新：2026-11-26。分支 `overnight-20261121-2033`，QC-0008 一個 commit（沒 push、沒打包）。limrun 608 passed 0 failed、lint 全過、截圖在 `.vibe/QC-0008/截圖/`；真機驗收在 `操作清單-待驗.md` 最上面，代決 163–175 在切片帳本。下面「進行中／剩下」兩節是 commit 前的紀錄，已完成。前一版（1.0.0 (105) 等真機驗、1.1 在 worktree v1.1）在 `handoff/archive/2026-11-26-*.md`，那份的「等多米」清單照舊有效。

## 這次在做
多米貼芹查單 QC-0008（`celery_get_ticket QC-0008`；芹查說「資料夾不認得」是誤報，程式就在這裡）。單子要求：全部改完一起 commit，訊息寫 QC-0008，再逐筆說改了什麼。
規格、根因、分包都在 `.vibe/QC-0008/規格.md`（先讀）。

## ✅ 做完（程式都寫了，還沒編譯過）
- 包 A（筆 1 休息那行拿掉、2 長度滾輪字 28 改 UIPickerView、3 月檢視下面改「選中那天」、6 點日子停在月檢視、7 記一筆拿掉結束、8 好→打勾）。新檔 `Core/MonthBoard`、`UI/MonthDayCard`、`MonthBoardTests`；刪 `MonthDone`、`MonthDoneList`、`MonthDoneTests`。
- 包 B（筆 10 掛藤晃一晃再掉、11 底部摩擦改滾動＋固定步 1/120＋120Hz 內插、13 音訊排序列佇列＋音效與 CMMotionManager 共用）。模擬數字：選每步 0.993＋固定扣 15pt/s²，斜 5° 滾 400pt 7.3 秒、15° 2.7 秒、200pt/s 約 1.8 秒停。新檔 `Design/JarHang`、`UI/JarVine`、`JarVineArt`、`JarQuiet`、`JarTilt`、`JarScene+Tilt`，測試 `JarVineTests`、`JarRollTests`、`SoundscapeTests`。
- 包 C（筆 4、5 三天／週有字：短的往下推不並排、空鐘頭收窄；12 收據今天那排同大；9 先做了 A 便條）。範本頁 https://claude.ai/artifact/72nCxSw37KYNXUeuJ3cjK8 （本機 `.uiux/03-線框/2026-11-26-QC0008-範本.html`），筆 9 畫布 https://claude.ai/artifact/Fg8ykVHzkmtVwE6z9bbTrH 。
- **多米 2026-11-26 選筆 9 的 C 版**（「收據記下的事，選C」）：左邊淡紫圓＋燈泡／對話框線條圖示，右邊上行種類名（粗、產品色）下行那句。已交給驗證代理改。
- 乾淨審查做完：必修 2（第一顆以前的日子不准寫葉子那句；別時區收的整顆在 24 點後會排成 6 欄）＋建議 7＋測試補實 4 條，全部已交給驗證代理一起修。

## ⏳ 進行中（上一個對話派的背景代理，可能已完成）
驗證代理：limrun 編譯、修錯、跑測試到全綠、截圖存 `.vibe/QC-0008/截圖/`、量結束回待機卡多久（改前改後各三次）、40 顆 seed Release 時間；另外做：天檢視改回左右並排（單子只要 3 天、週）、刪 `Tokens.Motion.dropVelY／dropVelXSpread`、審查清單、筆 9 改 C。
**新對話先做**：`git status` 看工作區；`.vibe/QC-0008/截圖/` 有沒有東西；limrun 有沒有留機器（自己開的要刪，別的 session 的不動）。代理沒做完的部分照上面清單補。

## ⏭️ 剩下
1. 編譯＋測試全綠、截圖逐張看過（筆 2 滾輪、筆 10 掛藤最沒把握）。
2. 文件：`黃金行為.md` 218、258、260–262；`.uiux/05-設計代號/詞彙表-暫定.md` 214、219、224、225；切片帳本加 QC-0008 一片；代決清單（接 162 往下）；操作清單最上面加一節真機驗收。
3. 一次 commit（訊息含 QC-0008），不 push、不打包（沒開口不打 tfn-6）。
4. 逐筆回報給多米（13 筆＋代決＋沒驗的）。

## 要寫進代決（可推翻）
- 筆 2 滾輪字重一般；筆 3 今天沒選中只剩產品色字；換月：回這個月選今天、以前的月選最後一個有番茄的日子；分析的換月也跟著。
- 筆 4、5：1 分、5 分方塊長到 42–46pt（放得下字）、空鐘頭收窄；3 天、週時刻字級上限；時刻折行時整點線位置順手修正（不在單子，報給他）。
- 筆 10 晃的時間 0.3＋0.9＋0.3 秒、擺幅 12→33pt；筆 11 多一個 `rollStop`、睡著判斷加「半秒淨移動 < 1pt」。
- 筆 13 嗒晚到 0.1 秒以上就不播。

## 看到但不在單子（只報不改）
- 第二張收據「1 分」「05:29–05:30」字被縮小（`ReceiptLine` minimumScaleFactor）。
- 20 顆以上約 1–2% 的堆會微抖不睡（舊數字也一樣）。
- `Core/LoopWheelRules.swift` 註解「輪數越多…」已不準。
