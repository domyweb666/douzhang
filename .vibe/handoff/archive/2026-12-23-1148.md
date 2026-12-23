# Handoff：部落接上地圖，正式版第一版寫完、還沒編過；三組子代理正在收尾

> 產出時間：2026-12-23 11:48
> 工作位置：`E:/豆帳/.claude/worktrees/mist`，分支 `feat-20261223-mist`（只在本機，沒推）
> 上一份交接（迷霧地圖全綠）：`.vibe/handoff/archive/HANDOFF-2026-12-23-迷霧地圖全綠-覆寫前.md`

## ✅ 這次完成了什麼

- 查出舊的迷霧版只閉環一半，做了可玩原型 `BB-部落接上地圖/`；多米要整頁部落、後段不能斷，都補了
- 多米 12-23 說「先寫正式版規格，做到完為止」。規格寫好（下面有路徑）
- 規則、存檔、23 張新圖、畫面與字的第一版都在 commit 12a893f，**從沒編過**

## 🚧 還沒做完

派了三組子代理，跑在原本那個對話裡，派出時間就在這份交接前幾分鐘。**它們的結果這份交接裡沒有**，接手先看檔案變更：
1. 規則測試：改舊測試、寫規格 12.1 的 1–12 與 14、推暫用分支 `ci-linux-bb` 驗到綠。會自己在本機 commit
2. 截圖情境：`ios-native/scripts/` 改五段格式、五個新情境 `link-hut`／`link-craft`／`link-team`／`link-guest`／`link-full`、`screens.sh` 加約 14 張。不 commit
3. 畫面核對：把 Screens、UI、字的呼叫對到 Core 的宣告，修與補畫面測試。不 commit

三組之後還要做：合起來 commit、macOS 編譯與測試、看截圖、修正、驗收表。

## 📌 關鍵決策

多米定的：
- 做到完為止；部落是整頁；給物資後村民要拜；自己選地、拆掉全退；收下之前不透露會遇到什麼
- **沒說可以打 TestFlight、推 main、送審，不要做。** 第二、第三區沒做完也不准送審（收費 NT$390 那條）

我代決、可以推翻的在規格第 11 節。最要緊的三條：
- 新的四種花費（據點、建築、招待、乾糧）任何標籤的物資都收，舊的五條線照舊只吃自己的
- 建築用現有地塊存（`typeId` 是 `craft-*`，擺法版本 2），其他花費存在 `TripSheet.buys`
- 據點的石屋改叫石頭屋，避免撞名

## 📂 下個會話最重要的檔案（都在 mist 資料夾）

- `.vibe/安全標準.md`：**下一個會話必讀**
- `.vibe/update-feel-1220/BB-部落接上地圖規格.md`：玩法、資料、名字、驗收、分工
- `.vibe/update-feel-1220/BB-部落接上地圖/`：原型（`說明.md`、`logic.js` 參考答案）
- `.vibe/update-feel-1220/AA-迷霧地圖介面.md` 第 1 節：格式與 lint 守則
- `.vibe/update-feel-1220/BB-截圖/圖總覽.png`：23 張新圖。推車棚的車輪偏小，看實際截圖再決定重畫
- `.vibe/update-feel-1220/Y-工具/linux/ci_linux.sh`、`Y-工具/ci_intel.sh`：雲端驗證

## ⏭️ 下一步從哪繼續

1. `git fetch`、`git status`、`git log -5`、`gh run list -L 5`。跟 12a893f 比，看三組各做到哪；原本的對話還在跑就先等它，不要同時改同一批檔
2. 三組都停了：`python ios-native/scripts/check_trips.py` 要過，然後把沒 commit 的存成本機 commit（帶 `[skip ci]`）
3. `bash .vibe/update-feel-1220/Y-工具/linux/ci_linux.sh ci-linux-bb -f`，一輪約一分半，綠了再往下
4. `bash .vibe/update-feel-1220/Y-工具/ci_intel.sh ci-intel-bb`，macOS 編譯、全部測試、截圖，約一小時。SwiftUI 畫面只有這裡編得到
5. 下載 `screens`，新的那幾張逐張看，也看舊的有沒有被弄壞。修到全綠
6. 派一個沒寫過這批的代理審一次 Core 與存檔的 diff（超花、合併、刪紀錄）
7. 規格 12.2 的 BB1–BB10 給多米驗收；刪遠端暫用分支；併回 `feat-20261222-village`；問他要不要打 TestFlight（下一個 tag 是 `tfn-21`）

## ⚠️ 會踩到的

- 本機編不了 Swift。Linux 只編 Core、App 的一部分與字，畫面層要 macOS
- 每次買、蓋、拆之後兩份快照都要重算，先 Trip 再 Tribe，不然會拿舊餘額超花
- 出門紀錄改成五段字串，`trips` 版本沿用 1，因為 tfn-20 沒有出門紀錄。打包前再查一次 tag
- 首頁地圖不准掛拖曳手勢；同一個 View 不掛兩個 sheet
- 子代理的上下文到約 40 萬會被攔，工作要切小

## 🗑️ 別再重新討論

- 機制有沒有閉環：原型模擬到第 200 趟不會斷，但客人與東西約第 102 趟後開始重複，要靠新地區
- 多米還沒回報原型玩 20 趟的感想，他選擇直接做正式版，不用再問
