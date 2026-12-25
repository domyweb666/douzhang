# Handoff：專注部落收費分法定了、橫放大時鐘換 logo 營火、小工具挑好方向還沒動工

> 產出時間：2026-12-25
> 位置：worktree `E:/豆帳/.claude/worktrees/update-feel`，分支 `feat-20261222-village`
> 上一份（科技樹寫完）：`.vibe/handoff/archive/HANDOFF-2026-12-24-科技樹-覆寫前.md`

## ✅ 這次完成了什麼

- **現況對過**：科技樹、介面改版八片、新 icon 都在 1.1.0 (124)（`tfn-23`，12-24 上 TestFlight）。支援對話的同意框（83ff823）在那之後才合進來，不在 124 裡。上一份交接寫「沒打 TestFlight、下一個 tfn-23」是舊的
- **橫放大時鐘（聚焦模式）**：多米說旗子跟畫風不合。中間換成 app 的 logo 營火（他先說火炬、後來更正是 logo），數字換成點陣數字，付費頁的預覽一起換。commit 720a29b、0900ccc，已推。新檔 `ios-native/Douzhang/UI/LogoFireView.swift`，改 `ZenClock.swift`、`FocusScreen.swift`、`FullPreview.swift`、`TokensPages.swift`，`FlagView.swift` 的 `GrowingFlag` 刪了
- **收費**：多米定買斷 290、七項功能的免費與完整版分法（`.vibe/update-feel-1220/EE-完整版分法.md`）。測試商品檔改成 290
- **小工具比較稿**：多米選了**小的丙（營火）、中的乙（部落）**。規格寫好在 `.vibe/update-feel-1220/EE-小工具/規格.md`，Swift 一行沒動

## 🚧 還沒做完／待決定

- **0900ccc 的雲端結果還沒看到**：run 51758621840（iOS Native CI），這份寫的時候還在編。先 `gh run view 51758621840`。紅了先修這個再做別的；第一版（720a29b）的 run 是我自己取消的，不算
- **本機有一個 commit 沒推**：0d3de2d（小工具比較稿，`[skip ci]`），加上這份交接與規格。等上面那輪跑完再推，免得打斷它
- **小工具還沒寫**：照規格做。最大的不確定有兩個，規格裡都寫了：App Group 要不要多米到後台手動建、`ImageRenderer` 畫不畫得出部落
- 橫放大時鐘我代決的四件，多米還沒回：營火照舊從小長到大、火固定紅橘黃（原本綠黃紅沒了）、火會晃（兩張輪流，第二張只動火尖與火星）、換秒直接換不滾動
- 真機都沒驗：CC1–CC19、DD-1–DD-19，加上這次的橫放大時鐘
- 多米還沒回的：Watch 要不要做（有沒有錶可以試）、先上架還是全做完才上、家人共享／控制中心一鍵開始／專注模式連動要不要
- 上一份留下來沒動的：截圖看到的四件事、拿不準的五句字、新功能頁沒提換介面、`.aso` 文案與截圖、技術與祭典的圖、地圖的程式沒刪

## 📌 關鍵決策

多米定的：
- 買斷 290。免費：桌面與鎖定畫面小工具、動態島、待機模式。完整版加：Apple Watch、週報月報、匯出表格檔、行事曆同步
- 橫放大時鐘中間是 logo 營火、數字是我們自己的點陣數字
- 小工具：小的丙、中的乙

我代決、可以推翻的：橫放大時鐘那四件（上面）、小工具規格裡「我代決的」五條

## 📂 下個會話最重要的檔案

- `.vibe/update-feel-1220/EE-小工具/規格.md`：小工具要做什麼、查到的現況、做法、測試清單
- `.vibe/update-feel-1220/EE-小工具/說明.md`、`gen.py`、`截圖/`：比較稿與怎麼改畫布
- `.vibe/update-feel-1220/EE-完整版分法.md`：收費分法與還沒定的
- `.vibe/安全標準.md`、`.vibe/規矩檔.md`：動工前必讀（講 douzhang/、Expo 的部分不適用 ios-native）
- 程式：`ios-native/project.yml`、`DouzhangLive/`、`Shared/`、`Douzhang/Core/LivePlan.swift`、`App/LiveIsland.swift`、`App/AppModel.swift` 的 `follow()`

## ⏭️ 下一步從哪繼續

1. `git status`、`git log -5`，看 run 51758621840 的結果；綠了就推本機那幾個 commit
2. 下載那一輪的截圖看付費頁（22、23）：聚焦預覽中間是營火、數字是點陣。聚焦模式本身是橫放的，截圖走查沒有，只能等多米真機
3. 照規格寫小工具。順序建議：先加 App Group 與 app 寫資料那一包（含測試）→ Shared 的畫面與樣本頁那一區 → 小工具本體 → 推上去編
4. 打 TestFlight 之前先跟多米講 App Group 的事。他沒說打包就不打；下一個 tag 是 `tfn-24`，打在不帶 `[skip ci]` 的 commit 上

## ⚠️ 會踩到的

- 本機編不了 Swift，全靠推分支跑 GitHub；一輪大約 40 分鐘
- 這台 Git Bash 的 heredoc 會吃反斜線：改檔用 Write 寫成 py 檔再跑。repo 裡有些檔是 CRLF，用字串取代時要先看換行
- 分支最新的 commit 帶 `[skip ci]` 推上去不會跑 CI
- 別的對話也會在這個分支 commit，動工前先看 log
- 上一份交接「會踩到的」那六條照舊（arm64 排不到改 Intel、不准用「顆」數東西等）

## 🗑️ 別再重新討論

- 價錢與分法：定了
- 小工具的方向：定了，甲不做
- 橫放大時鐘中間放什麼：logo 營火，不是旗子也不是火炬
