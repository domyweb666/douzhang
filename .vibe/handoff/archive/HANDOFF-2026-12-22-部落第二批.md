# Handoff：番茄小丸子部落第二批已上 TestFlight 1.1.0 (119)；第三批多米說做、方向問完、還沒動工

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

## 🟢 第三批：多米已經說做，還沒動工

多米 12-22 試過 1.1.0 (119) 說「好玩，做第三批」。上一個會話上下文快滿，只問完四個方向就交接，**程式一行都還沒寫**。多米的工作方式：照計畫一路做到完，最後一次交給他測；主對話當調度，工作拆給子代理。

多米選的（四題都選了推薦的）：
1. **正式的圖**：繼續用程式畫的像素圖，重畫得更精緻。不生圖檔。
2. **第四、第五個時代**：鐵器時代 200 小時、城邦時代 500 小時，地面各多開一排（現在 6 欄 4 排，石器 2、農耕 3、青銅 4）。
3. **第一次上架送部落版**：備好的 1.0.0 (115) 作廢。商店圖文（`.aso` 的中英描述、推廣文字、審查備註）與截圖照部落重做。**真的按送審之前要再跟多米確認一次**（發布上架是他說一定要停下來問的事）。
4. **支援對話一起合**：把 `support-chat` 分支（1.1.0 (116)，tfn-15）合進這一支。上次試算沒衝突是番茄堆刪掉之前，要重對。合完 `WhatsNewNotes.swift` 要填。

動工前要先想清楚、寫進第三批規格的：
- 多兩排地之後格子怎麼排：現在 `TribeRule.gridRows = 4`、`plotCount = 24`、`rowsAtEra = [2, 3, 4]`，地面 `fieldRows = 104` 格高。6 排放不放得下、要不要縮一塊地的高度，先算再定。`TribeWire` 讀檔的鍵範圍、`TribeLand.clean`、`PixelRoam.lane` 都跟 `plotCount` 有關。**已經存在手機與 iCloud 的擺法（index 0...23）不能壞。**
- 新時代的天空色（含清晨色 `dawnSky`、`dawnHaze`）、地平線上的東西、每位神第 4、5 棟要不要加（現在大房子 3 棟 300／900／2400）。這是我還沒問多米的，照「好玩優先」先提一版寫進代決。
- 像素圖重畫的範圍：18 棟房子、6 樣小東西、村民與姿勢、精怪、場景。`PixelArtTests` 會查每行一樣寬、色盤、寬度上限。
- 送審相關先讀記憶裡的上架經驗（`E:\茄記\上架經驗總整理.md`、`E:\豆鍵\.aso\上架經驗.md`）：Apple 2.1 要錄影、iPad、權限關掉的畫面、F3 飛航重開與 N10 iCloud 兩台真機沒走過不准送審（安全標準）。
- 商店文案是給人讀的稿，要先讀 `~/.claude/skills/domi-longform-to-notion/references/anti-ai-voice.md`。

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
