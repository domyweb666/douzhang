# Handoff：迷霧地圖＋湊東西寫完；規則與存檔層在 Linux 編過測過，畫面層等 macOS 機器

> 產出時間：2026-12-23 08:30，08:55 更新
> 新程式：`E:/豆帳/.claude/worktrees/mist`，分支 `feat-20261223-mist`（只在本機，沒推）
> 舊版：`E:/豆帳/.claude/worktrees/update-feel`，分支 `feat-20261222-village`（本機比遠端多，沒推）

## ✅ 這次完成了什麼

- 多米玩過正式版稀度的原型，選了首頁地圖不能拖、另開整張，說「想，動工」
- 規則、存檔同步、21 張新圖與地圖畫布、全部畫面、文字、測試、88 張截圖腳本都寫完
- 用 node／python 驗過：一萬張地圖跟原型每格一樣；24 樣都拿得齊；第一趟一定湊得成；12 個走查情境合法
- 遠端別的對話推的「支援對話草稿留著」已併進兩條分支

- 08:55 更新：macOS 排不到，改在 Linux 先驗（`Y-工具/linux/ci_linux.sh`，一輪約一分鐘）。SwiftFormat、SwiftLint 綠；規則、存檔、文字 113 個檔編過，593 條測試 0 紅（run 51212075231）。順手修掉兩條舊測試（第一棟降到 100 份、Live 沒有中文字）、`at` 改名 `time`（JSON 欄位名沒變）

## 🚧 還沒做完

- **畫面、像素圖、同步接頭還沒編過，截圖沒拍過**：Linux 編不了 SwiftUI，自訂 lint 規則 Linux 版也不跑（用同一組規則在本機掃過，0 條）。在排的 Intel 機器：
  - run 51208658887：`ci-intel-mist2`，93f5307 的樣子。格式與 lint 會紅（已修），看它編譯與截圖就好
  - run 51212141049：`ci-intel-mist3`，修好之後的樣子，看這個
- 舊版的 51202790022 是接手的對話 08:43 取消的，讓新版先排（要換掉的檔佔大多數）；51195140972（arm64）還在排，不用等
- 真機驗收表是規格 10.2 的 AA1–AA10，真機一條都沒驗
- 多米 12-23 答：玩原型時大多自己選方向。選方向的做法照現在的，不用做得更明顯

## 📌 關鍵決策

多米定的：玩法、首頁不能拖、正式稀度、動工。**沒說可以打 TestFlight、推 main、送審，不要做。** 1.1.0 (121) 不送審。
我代決、可以推翻的（規格第 11 節以外新增的）：
- 還沒出過門時先用只在這支手機的一張地圖（`draft`），第一次出門才寫進紀錄
- 地圖走完後，每收一顆照樣能湊兩次
- 首頁多一顆「有人找你」，村民有事問才出現
- 開始鈕改成底板上的長膠囊；部落關掉時維持大圓鈕
- 手機上的出門紀錄檔壞掉時，那支只收不傳，按「清除所有資料」才恢復；畫面沒提示。完整修法是換一個裝置編號，之後做
- 兩台走到同一格，後走的那趟照樣拿到抽到的東西；紮營也算一趟

## 📂 下個會話最重要的檔案（都在 mist 資料夾）

- `.vibe/安全標準.md`：**下一個會話必讀**
- `.vibe/update-feel-1220/AA-迷霧地圖規格.md`：玩法、驗收、代決
- `.vibe/update-feel-1220/AA-迷霧地圖介面.md`：名字、誰的檔在哪、格式與 lint 守則
- `.vibe/update-feel-1220/Z-迷霧地圖/logic.js`：規則的標準答案；`gen_swift.mjs` 產生四個不手改的 Swift 檔
- `.vibe/update-feel-1220/Y-工具/ci_intel.sh`：`bash ci_intel.sh <暫用分支名>`，把 HEAD 改成 Intel 機器推上去編
- `ios-native/scripts/check_trips.py`、`land_map.py`：改規則或情境後要跑

## ⏭️ 下一步從哪繼續

1. `git status`、`git fetch`、`git log -3`，兩個資料夾都看，確認沒有別的對話動過
2. `gh run view 51212141049`、`51208658887` 看新版編得怎樣。改了程式先跑 `ci_linux.sh ci-linux-mist -f`，綠了再推 Intel
3. 新版編到全綠：格式紅就下載 `swiftformat-patch` 套上。沒把握的地方：`LandMaker` 帶 `inout` 的閉包、`LandCanvas` 同時是 `View` 和 `Equatable`、`LandPlates` 的 `nonisolated static`、`LandScroll` 傳 `scenePhase`、`HomeDock` 的 `@ViewBuilder` 欄位
4. 下載 `screens`，看 01–88。特別看 86、87（最大字級）、64、65（整張）、35–38 與 51–58（部落改從整頁拍）
5. 綠了、截圖沒問題：`mist` 併回 `feat-20261222-village`，刪遠端暫用分支，給多米驗收表，問他要不要打 TestFlight（下一個 tag 是 `tfn-21`，單獨推，commit 不能帶 `[skip ci]`）

## ⚠️ 會踩到的

- 本機編不了 Swift；本機 commit 都帶 `[skip ci]`，要編的那個 commit 不能帶
- `TripBook.swift` 剛好 300 行，再加東西要先拆檔
- 4,000 筆重算的 16 毫秒沒量過，測試只擋 0.5 秒
- 首頁地圖不准掛拖曳手勢，會擋左右滑換頁
