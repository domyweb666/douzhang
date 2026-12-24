# Handoff：專注部落退回「給物資蓋房子」＋科技樹，寫完、雲端全綠、已推分支，等多米真機試

> 產出時間：2026-12-24
> 位置：worktree `E:/豆帳/.claude/worktrees/update-feel`，分支 `feat-20261222-village`（已推）
> 上一份（動工中的即時進度，含每個子代理做了什麼）：`.vibe/handoff/archive/HANDOFF-2026-12-24-科技樹動工中-覆寫前.md`

## ✅ 這次完成了什麼

多米 12-23 試過 1.1.0 (123) 說不喜歡開拓地圖，喜歡舊的「給物資蓋房子、可以點科技樹」。原型他玩過說好玩，12-24 定了「樹與部落全免費」「名字改專注部落」。12-24 他在新對話只說「繼續」，我當成動工（他沒有明講「動工」兩個字）。

- 照 `CC-科技樹規格.md` 第 8 節派子代理寫完：規則與存檔、場景 22 種祭典、樹頁與字、首頁與退地圖、改名、付費頁剩五列、新功能頁、截圖腳本
- 補齊：新測試與答案工具、既有測試改新價錢、`make_state.py` 五個 tree 情境、擺法檔讀不懂先另存不傳不覆寫、介面新字口吻查過
- **雲端全綠**：Linux（格式、規矩、規則層）＋ macOS Intel run 51492736216（編譯、1410 條測試 0 紅、截圖）
- 程式 3436e7a；分支推到 origin（一般 push）；九個暫用分支 `ci-tree-*` 刪了
- 截圖總覽四張：`.vibe/update-feel-1220/CC-截圖/`

## 🚧 還沒做完／待決定

- **真機一條都沒驗**：CC1–CC19，在 `.vibe/update-feel-1220/CC-科技樹驗收.md`
- **沒打 TestFlight**。多米沒說可以打。下一個 tag 是 `tfn-23`
- 截圖看到的四件事（驗收表「看截圖看到的」）：天上的祭典壓到首頁的鈕、房子發光像黃色方塊、「用「專注」專注換穀子」、最大字級樹只剩兩排半。都沒修，等多米看過
- 換物資半頁的截圖：第一次沒拍到，是截圖腳本待機時沒開整頁部落。`HomeTribe.swift` 的 `openForShot` 加了 `LaunchOptions.tribeSwap`，補拍結果見本檔最下面
- 拿不準的五句字：驗收表「要你自己看的字」
- 要多米決定：要不要打 TestFlight；壞檔的手機只收不傳，畫面上要不要講一句；價錢 290 或 390
- 沒做：工地每滿四分之一村民拜一次；技術與祭典的圖（先用字）；地圖的程式還在（不掛、不刪）；icon、App Store 名稱副標、`.aso` 文案與截圖

## 📌 關鍵決策

多米定的：
- 退回蓋房子＋科技樹；樹與部落全免費；名字「專注部落」
- 原型（`CC-科技樹/index.html`）的玩法與數字

我代決、可以推翻的：
- 規格第 10 節 18 條
- 驗收表「這一輪做的決定」13 條（第 13 條：樹上的東西用「個」數，不用「顆」）

## 📂 下個會話最重要的檔案

- `.vibe/update-feel-1220/CC-科技樹驗收.md`：真機驗收表、最該先看的、代決、截圖看到的
- `.vibe/update-feel-1220/CC-科技樹規格.md`：唯一規格
- `.vibe/update-feel-1220/CC-截圖/`：這一輪的截圖總覽
- `.vibe/安全標準.md`、`.vibe/規矩檔.md`：動工前必讀
- 程式入口：`ios-native/Douzhang/Core/Tree*.swift`、`Screens/TreeScreen.swift`、`TreeDesk.swift`、`HomeTribe.swift`、`UI/PixelShow*.swift`、`Design/WordsTree*.swift`
- 工具：`.vibe/update-feel-1220/Y-工具/ci_snap.sh <分支>`（工作資料夾含沒 commit 的推到暫用分支，Linux 與 macOS 一起驗；`INTEL=1` 改 Intel 機器）

## ⏭️ 下一步從哪繼續

1. `git status`、`git log -5`。**別的對話也在這個分支上 commit**（12-24 的 e0970a4 是介面改版的畫布與規格），動工前先看
2. 等多米說要不要打 TestFlight。要打：tag `tfn-23` 打在不帶 `[skip ci]` 的 commit 上、單獨推；arm64 分不到機器就照 tfn-22 的做法改 Intel
3. 多米真機試完回報，對驗收表的編號修。同一個問題修第二次沒好就先量
4. 介面改版（甲 像素當家）是另一條線，規格在 `.vibe/update-feel-1220/DD-介面重新規劃` 那邊，跟這一批分開

## ⚠️ 會踩到的

- 本機編不了 Swift。Linux 先驗只看得到規則層，畫面層要 macOS
- Linux 的 SwiftLint 抓不到 `void_function_in_ternary`，macOS 才會紅
- 介面的字不准用「顆」數東西（`WordsOldThemeTests`），只有出門、地圖那幾個檔例外
- arm64 機器「not acquired by Runner」會排一小時才被取消；一開始就同時推 Intel 版
- 帳號同時只能跑 5 個 macOS 工作，別的 repo 的不要取消
- 分支最新的 commit 帶 `[skip ci]` 時推上去不會跑 CI

## 🗑️ 別再重新討論

- 地圖玩法：多米不要了
- 收費的線與名字：定了

## 補拍結果

（補拍那一輪 `ci-tree-snap6-intel` 跑完後寫在這裡）
