# Handoff：小工具做完，1.1.0 (125) 已上 TestFlight（tfn-24），等真機驗

> **12-25 晚的現況（下面舊的段落跟這裡不一樣時，以這裡為準）**
> - run 51767247197（c417131）全綠：格式、規矩、編譯、測試、截圖。截圖 108、109 對過比較稿，淺色深色都對，窗裡有自己的部落
> - 多米說 App Group 在 Apple 後台建好了、全綠就打包。`tfn-24` 打在 c417131，打包 run 51773983288 成功，**1.1.0 (125)** 已上傳（12-25 19:48），App Group 簽進 app 與擴充兩邊
> - 下一個 tag 是 `tfn-25`
> - 太陽頂端被切掉：修好了（`Tokens.WidgetArt` 的 sunTop 6、sunTopFocus 5、sunShareFocus 0.56，`WidgetShelfTests` 查每款手機），**不在 125 裡**，要下一次打包（tfn-25）才有；雲端結果看最新一輪 iOS Native CI
> - 修過一個：剛開 app 部落還沒算好時會先刪掉上次畫好的部落小圖（`HomeTribe.paintWidget`）
> - 安全標準補了 P8、P1 改對；詞彙表補了小工具那一節
> - macOS 排不到時：`git show 12c62dbb:.github/workflows/linux.yml` 放進暫用分支、拿掉 `ios-native-ci.yml`，兩分鐘驗完格式與規矩，用完刪分支
> - **優化三項（多米 12-25 說三項都做）**：
>   - 紀錄頁一打開先看到今天做的：寫完（9bd9c9a，`RackCalendar.startHour`，最多往回 7 小時是代決）。跟太陽同一輪雲端 run **51782122621**，寫這份時在排隊；綠了看截圖 07、108、109
>   - 新手前兩趟、鈴響頁：多米 12-25 選了**題一甲、題二丙**，兩個子代理在同一個 worktree 寫 Swift（新手一塊、鈴響一塊），還沒合、沒編過；沒 commit 的 Swift 改動就是它們的。在 `.vibe/update-feel-1220/FF-新手與鈴響/`（先讀 `說明.md`；`index.html` 沒進 git，`python gen.py` 重畫）。推薦題一甲（村民帶路）、題二丙（跟首頁同一個畫面）
>   - 題一甲動工必做：小東西付的份數低於 30 讀檔時會被當壞資料清掉，範圍要放寬到 1，備份與 iCloud 一起測。題二丙動工前先畫最大字級、青銅以後房子很多的樣子
>   - 後面排著、還沒說要做的：換物資一次換多一點、祭典特效（房子發光像選取框）、刪地圖舊程式約 6,800 行、送審稿改名與補科技樹和小工具、真機必測濃縮成一張 10 條以內的表
> - **接下來等多米真機驗** EE-1～EE-18（規格裡），加上之前的 CC、DD 兩份

> 產出時間：2026-12-25
> 位置：worktree `E:/豆帳/.claude/worktrees/update-feel`，分支 `feat-20261222-village`
> 上一份（收費分法、橫放大時鐘、小工具規格）：`.vibe/handoff/archive/HANDOFF-2026-12-25-小工具動工前.md`

## ✅ 這次完成了什麼

- run 51758621840（橫放大時鐘換 logo 營火，0900ccc）全綠。本機那兩個 commit（0d3de2d、62ddadd）已經在遠端
- **小工具照規格寫完**，commit fbbc82d，已推。桌面小的（丙：營火）、中的（乙：部落的窗）、鎖定畫面圓的／長的／時間上面那一行，都在擴充 `DouzhangLive` 裡
- `project.yml`：app 與擴充都加了 App Group `group.org.domyweb.douzhang`
- app 端：`Core/WidgetPlan`（算那一包）、`App/WidgetShelf`（寫檔、叫系統重畫），接在 `AppModel` 三個 `live.sync` 旁邊；測試 `WidgetPlanTests`、`WidgetShelfTests`
- 營火格子（`Shared/LogoFireGrid`）與點陣數字（`Shared/PixelDigitArt`，從 UI 搬來）兩邊共用，app 改讀同一份
- 畫面寫在 `Shared/Widget*.swift`；樣本頁最下面加了「小工具」一區（`Screens/PixelSampleWidgets`），截圖 108、109
- 規格補了「寫完之後」那一節與編號的真機測試清單 EE-1～EE-18：`.vibe/update-feel-1220/EE-小工具/規格.md`

## 🚧 還沒做完／待決定

- **macOS 上一次都沒編過**。run **51767247197** 寫這份時還在排隊。整批是在 Windows 上盲寫的，可能有編譯錯
- **本機有沒推的 commit**（這份交接與規格，`[skip ci]`）。**等 51767247197 跑完再推**：上一個對話就是怕推了會打斷正在跑的那一輪
- CI 綠了之後下載 `screens` 那一包看 108、109：兩張小的、兩張中的、鎖定畫面四張有沒有照樣子畫出來；中的那張窗裡有沒有部落（沒有＝`ImageRenderer` 沒畫出來，或半頁拿不到 `AppModel`／`TribeBook`，窗裡只會是天、地、營火）
- 真機都沒驗：EE-1～EE-18，加上之前的 CC1–CC19、DD-1–DD-19、橫放大時鐘

## 📌 關鍵決策

多米定的：小的丙、中的乙，鎖定畫面與待機模式跟著來，全部免費；沒說打包不准打 TestFlight。

我代決、可以推翻的（全文在規格「寫完之後」）：
- 中的那張的部落小圖**不是把整頁部落縮小**，是照比較稿另外排一張 128×44 格的小圖（蓋好的前 5 樣站一排、營火與最多 4 個村民在前面），一樣由 app 畫好存起來
- 「在做什麼」在鎖定畫面長的那張與時間上面那一行加了系統的遮蔽（手機鎖著時照系統設定遮）
- 專注超過 4 小時只排最後 240 分鐘的時間軸；排完不再自己要，靠 app 叫系統重畫
- 讀不到資料時的字與色碼寫在 `Shared/WidgetTokens.swift`，測試會比對跟 Tokens 一樣

## ❓ 要多米決定的

- **App Group 可能要他到 Apple 後台手動建**：developer.apple.com 建 `group.org.domyweb.douzhang`，勾進 `org.domyweb.douzhang` 與 `org.domyweb.douzhang.Live` 兩個 App ID（iCloud 容器 11-24 就是他手動建的）。平常的 CI 不簽章不受影響；打 TestFlight 那一步會不會自己建不確定。**不要自己試簽章**，打包前先問他
- 要不要打 TestFlight（下一個 tag `tfn-24`，打在不帶 `[skip ci]` 的 commit 上）

## 📂 下個會話最重要的檔案

- `.vibe/update-feel-1220/EE-小工具/規格.md`：要做什麼、寫完之後的差異、真機測試清單
- `ios-native/Shared/Widget*.swift`、`ios-native/DouzhangLive/TribeWidgets.swift`
- `ios-native/Douzhang/Core/WidgetPlan.swift`、`App/WidgetShelf.swift`、`UI/WidgetScenePaint.swift`、`Screens/PixelSampleWidgets.swift`
- `ios-native/DouzhangTests/WidgetPlanTests.swift`、`WidgetShelfTests.swift`
- `.vibe/安全標準.md`、`.vibe/規矩檔.md`

## ⏭️ 下一步從哪繼續

1. `git status`、`git log -5`；`gh run view 51767247197`
2. 紅了：先看哪一步。格式紅就 `gh run download 51767247197 -n swiftformat-patch` 再 `git apply`；編譯、lint、測試紅就照訊息修。同一輪四步都會跑完，一次修完再推
3. 推之前把本機沒推的 commit 一起帶上（最後一個 commit 不能帶 `[skip ci]`，不然不會跑）
4. 綠了下載截圖看 108、109，對比較稿（`EE-小工具/截圖/`）
5. 更新這份交接
6. 回報多米：App Group 的事、要不要打包

## ⚠️ 會踩到的

- 本機編不了 Swift；一輪約 40 分鐘，排不到 macOS 機器時更久
- SwiftLint 是 `--strict`：一行最多 100 字、檔案 300 行、函式 40 行、名字最少 3 個字
- 這台 Git Bash 的 heredoc 會吃反斜線：改檔用 Write 或寫成 py 檔再跑（這次用 `$TEMP/*.py`，字串比對到才寫）
- 樣本頁那一區用 `@Environment(AppModel.self)` 的選填寫法：半頁拿不到就只是不畫部落，不會當掉
- 別的對話也會在這個分支 commit，動工前先看 log

## 🗑️ 別再重新討論

- 小工具的方向（小丙、中乙）、價錢與分法：定了
- 整頁部落直接縮小放進小工具：算過，房子只剩十幾點，不做
