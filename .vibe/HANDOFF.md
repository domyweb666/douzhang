# Handoff：番茄小丸子部落第二批五項寫完、CI 全綠、1.1.0 (119) 已上 TestFlight（tfn-18）

> 產出時間：2026-12-22
> 工作位置：`E:/豆帳/.claude/worktrees/update-feel`，分支 `feat-20261222-village`（已推，程式是 82371c4）
> 上一份交接（部落第一批）在 `.vibe/handoff/archive/HANDOFF-2026-12-22-部落第一批.md`

## ✅ 這次完成了什麼

多米 12-22 試過 1.1.0 (118) 說「好玩，做第二批」，接著說「我要你一次做完，我最後再測試」。動存檔那條線、刪番茄堆這兩件開工前跟他講過，他回的就是「好玩，做第二批」。

五項合成 commit 46abd26，再加一個修正 82371c4（計時中的地面改矮，時間才不會壓在房子上）：

- **擺法進備份與 iCloud 同步**：匯出檔多一欄 `tribe`；匯入前的自動備份也帶；雲端每台一個 `編號/tribe.json`。合併是逐塊地後改的贏，拆掉留記號。番茄那條線只加十幾行。
- **番茄堆程式刪掉**：44 個檔。聲音搬到 `FeelSounds`、`AudioMode`，番茄大小搬到 `BeanSize`。存檔欄位 `settings.tilt` 留著。
- **點房子看是哪幾顆番茄蓋的**：半頁多一區，最多 5 列。
- **精怪走進部落**：還在出沒的在地面上來回走，點了開說明；學會的儀式照舊站地平線旁。
- **計時中後面也是部落**：不能點，太陽照進度升起，天空從清晨色變回平常。

## 🚧 還沒做完／待決定

- **CI 全綠**：兩輪都一次過，見最下面。
- **已上 TestFlight**：多米說「打 TestFlight」。`tfn-18` 打在 82371c4，run 50962869321 全過，上傳的是 1.1.0 (119)。下一個 tag `tfn-19`。
- **真機一條都沒驗**：第一批 W1–W21 與第二批 X1–X22，表在 `.vibe/update-feel-1220/X-部落第二批驗收.md`。
- **截圖看過了**：48、49、50（計時中，時間在天空上看得清楚；部落比待機小一號，圓鈕壓在地塊上）、51（兩隻精怪在地上）、44（來源那一區）、02（待機沒變）。
- **圓鈕那排要不要加底**：計時中最下面那排壓在地面上，先沒加，看截圖與真機。
- 物資膠囊壓到太陽與雲、1.0 上架先擱著、跟 `support-chat` 沒合、`WhatsNewNotes.swift` 是空的：跟上一份一樣。

## 📌 關鍵決策

多米定的：好玩優先、不怕重做；第二批一次做完再測。

我代決、可以推翻的（全文在驗收表最下面，十條）：合併規則逐塊後改的贏；舊備份沒有擺法就留現在的；`tilt` 欄位留著；app 打開就預載「咚」；來源用先進先出推算；精怪走的路線與速度；清晨色不做全黑；圓鈕先不加底。

## 📂 下個會話最重要的檔案

路徑都從 worktree 算起。

- `.vibe/安全標準.md`：必讀，這次補了 S3、I8、I11、N3、N9
- `.vibe/update-feel-1220/X-部落第二批規格.md`：五項的規格，第 1 節是存檔同步的設計
- `.vibe/update-feel-1220/X-部落第二批驗收.md`：真機驗收表、已知問題、代決
- 存檔同步：`ios-native/Douzhang/Core/TribeJoin.swift`、`TribeWire.swift`、`TribeSheet.swift`、`SyncFiles.swift`，`App/TribeBook+Share.swift`、`BackupTribe.swift`、`CloudLink+Land.swift`、`CloudLink+Transfer.swift`
- 畫面：`Screens/HomeTribeDawn.swift`、`TribeYard.swift`、`HomeTribe.swift`，`UI/TribeSourceList.swift`
- 像素圖：`UI/PixelRoam.swift`、`PixelDawn.swift`、`PixelFieldSky.swift`

## ⏭️ 下一步從哪繼續

1. `git status`、`git log -3`，確認在 `feat-20261222-village`、程式最上面是 82371c4
2. 等多米在手機上試 1.1.0 (119)
3. 多米測完說哪裡不順，先對驗收表的編號；同一個問題修第二次還沒好就先量再改
4. 第三批：第四、第五個時代，正式的圖，商店圖文重做，送審

## ⚠️ 會踩到的

- 本機編不了 Swift，全靠 GitHub。arm64 機器「not acquired by Runner」就重跑，或開暫用分支改 `macos-15-intel`（做法在上一份交接）
- 這批沒把握會不會編過的地方：`DouzhangApp.swift` 的 `.onAppear { _ = FeelSounds.shared }`（actor 隔離報錯就改 `.task`）；`HeftTests` 只在一條測試方法上掛 `@MainActor`；`PixelFieldSky.swift` 跨檔 extension 裡的 `private`；`TribeSheet: Sendable`（不過就補 `extension TribePlot: Sendable {}`）；`CloudLink+Transfer.swift` 的 `pull()` 約 37 行、extension 約 195 行，都貼著上限
- 測試可能紅的：`CloudTribeTests`（靠假雲端的時序）、`TribeBookShareTests`「存不進去」那條、`TribeDeskTests` 的「哪幾顆番茄蓋的直接問規則層」（預期 `amount == [50]`）、`TribeJoinLawsTests`（隨機）
- tag 要打在不帶 `[skip ci]` 的 commit 上，單獨推
- 改檔不要用 heredoc 的 python（Git Bash 會吃反斜線），這次有兩個子代理犯了，結果有檢查過

## 🗑️ 別再重新討論

- 合併規則為什麼不用「整份比誰新」：新手機晚開同步、先蓋一個小東西，會把舊手機整個部落蓋掉
- `Tokens.Home.pileShare`、`pileMin`、`HomeIdleStack` 名字裡的 pile 沒改：還在排首頁，改名要動測試，沒必要

## CI 結果

兩輪都全綠（格式、lint、編譯、單元測試、截圖）：
- run 50952451273（46abd26）：958 條測試 0 紅
- run 50957987911（82371c4）：全綠

TestFlight：run 50962869321（tfn-18，82371c4）全過，上傳 1.1.0 (119)。這個 build 沒有支援對話，新功能頁是空的。真機沒驗。
