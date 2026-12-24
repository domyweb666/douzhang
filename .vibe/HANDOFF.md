# Handoff：退回「給物資蓋房子」＋科技樹；規格審過、兩題多米定了，等他說動工

> 產出時間：2026-12-24
> 位置：worktree `E:/豆帳/.claude/worktrees/update-feel`，分支 `feat-20261222-village`（Swift 還是 ea36284，1.1.0 (123) 的內容）
> 上一份（地圖上 TestFlight）：`.vibe/handoff/archive/HANDOFF-2026-12-23-地圖上TestFlight-覆寫前.md`

## 🧩 12-24 動工中（多米在新對話說「繼續」，照規格第 8 節派了四個子代理；這段是即時進度）

- [x] 甲：規則與存檔的程式寫完（沒編譯）。多拆兩個檔：`Core/TreeEffects.swift`、`App/TribeBook+Tree.swift`。測試沒寫，分給戊、己
- [x] 乙：場景 22 種寫完（沒編譯）。多拆 `UI/PixelShowFolk.swift`
- [x] 丙：樹頁與字寫完。多拆 `Screens/TreeRopes.swift`；多給 `TreeBench`（動作要的四樣包一份）
- **第一輪 commit 42a3396（本機，沒推）：Linux 的格式、規矩、規則層測試全綠（暫用分支 `ci-tree-snap3-intel` 的 Linux 先驗）。macOS 還沒編過：12-24 早上 arm64 與 Intel 兩邊都一直排隊分不到機器（`ci-tree-snap3`、`ci-tree-snap3-intel`）。**
- 推快照的新工具：`Y-工具/ci_snap.sh <分支>`（含沒 commit 的；`INTEL=1` 改 Intel 機器）。暫用分支 `ci-tree-snap1`、`-snap1-intel`、`-snap2`、`-snap3`、`-snap3-intel` 用完要刪
- [x] 丁：首頁與退地圖、改名、付費頁剩五列、新功能頁、截圖腳本寫完（沒編譯）。`TribeDesk(mapped:)`：首頁給 false
- [x] 戊：`CC-科技樹/gen_answers.mjs`、`TreeAnswers*.swift`、新測試檔（Linux 綠）
- [x] 己：既有測試改成新價錢／學會才能蓋／版本 3／村民數；`TripBuyWireTests` 三條照規格 4.2 改寫
- [x] 庚：`make_state.py` 五個 tree 情境（本機跑過）、`TribeSource`（風險 12，已接上）、`安全標準` 補字
- [x] 辛：規矩檢查四條「太長」修掉
- [x] 壬：擺法檔讀不懂先另存、不傳、不覆寫（commit f59602c，Linux 綠）
- [x] 癸：介面新字照 `anti-ai-voice` 自查，改兩句（commit 13d4b3b，Linux 綠）；拿不準的五句在驗收表「要你自己看的字」
- [x] **macOS 第一輪**（`ci-tree-snap4`，run 51469839437，內容是 f59602c）：**編譯過、1406 條測試過**；紅兩處：SwiftLint `void_function_in_ternary`（`TreeDesk.swift`）、`WordsOldThemeTests`「計數不用顆」擋下樹上四句字。截圖那一步因為測試紅沒跑
- [x] 兩處修好：commit 3436e7a（本機，沒推正式分支）。樹上改用「個」數。Linux 綠（`ci-tree-snap5`）
- [ ] **macOS 第二輪還沒結果**：`ci-tree-snap5` 的 arm64 run 51482677338 排了一小時「not acquired by Runner」被 GitHub 取消，已重跑；同時推了 Intel 版 `ci-tree-snap5-intel`（run 51492736216）。哪個先跑完看哪個。要看：測試全綠、截圖有出來
- [ ] macOS 綠了：推正式分支 `feat-20261222-village`（一般 push）、刪暫用分支 `ci-tree-snap*` 與 `ci-tree-linux5`、把結果寫進 `CC-科技樹驗收.md` 最下面
- 12-24 別的對話在這個分支加了 e0970a4（介面改版的畫布與規格，只有文件）；動工前先 `git log`
- 調度已改：`App/AppModel+Tribe.swift:21` 備份帶整份擺法（含樹）；`TreeScreen` 點亮後村民拜
- 驗收表與這一輪新增的決定：`.vibe/update-feel-1220/CC-科技樹驗收.md`
- [ ] 四人回來：對名字、合成一個 commit、`Y-工具/linux/ci_linux.sh` 先驗、再推分支跑 macOS
- [ ] 綠了之後補「擺法檔讀不懂先另存、不傳」（歸甲，規格風險 3）
- 子代理都不 commit；工作資料夾裡沒 commit 的 Swift 改動就是他們寫到一半的東西，不要 `git checkout`／`reset` 掉。
- `linux.yml` 已加上 `Tree` 開頭的測試不准被拿掉。
- 沒排進這一輪：工地每滿四分之一村民拜一次（規格風險 1 的建議，多米沒定）。

## 完成

- 多米 12-23 試過 1.1.0 (123) 說：不喜歡開拓地圖，喜歡舊的「給物資搭建房子、可以點科技樹」。
- GamRef 查了 16 款、18 張圖：`.vibe/update-feel-1220/CC-科技樹研究/GamRef筆記.md`
- 方向草案：`.vibe/update-feel-1220/CC-科技樹/CC-方向草案.md`（多米說「對，做原型」）
- 可玩原型：同資料夾 `index.html`（改 `src.html`、`logic.js` 後跑 `python build.py`；試算 `node sim.cjs`，舊價錢加 `old`）。多米玩過說「**好玩，寫規格**」。
- 正式規格：`.vibe/update-feel-1220/CC-科技樹規格.md`。子代理讀程式寫的；12-24 主對話逐行讀過一遍，沒編譯。
- **多米 12-24 定了兩題**（規格 11.3）：
  - 收費的線：**樹與部落全免費**。完整版＝同步、擋 app、聚焦、六套主題、之後的背景音。
  - 名字：**「專注部落」**。網路搜尋沒看到同名的 app。
- 草案、原型、筆記、規格 12-24 已 commit（只在本機，沒推）。

## 還沒做

- **多米還沒說動工。Swift 一行都沒動。** 兩題他答了，但「照規格動工」這句還沒講；12-24 問過他要在原對話動工還是開新對話。
- 價錢 290 還是 390 他沒講。後台現在是 290，這一批不碰後台。
- icon、App Store 的名稱與副標、`.aso` 上架文案與截圖：送審前的事，沒動。

## 代決裡最該讓多米知道的（規格第 10 節共 18 條，他都還沒推翻）

- 房子降價：100／300／600／900／1200（app 現在是 100／900／2400／4800／9600）。多付的全退。
- 蓋好的大房子，它開出的東西點過一顆就不能拆、只能搬。
- 九種地圖建築自動拆掉全退；花在據點、招待、乾糧的全退。
- 地圖的程式這一批不掛、不刪，存檔留著讀。
- 祭典 22 種畫面這批做簡單版；技術與祭典的圖先用字。

## 讀程式發現的（規格已處理或列風險）

- 一條線是一個標籤，不是一位神：每個自訂標籤各一條無名線，樹不是固定六頁。
- 地塊只存 `paid`、沒存 `cost`，降價大半是現成行為。
- 餘額裡有 `trip.hauled`（地圖多搬回來的），要整份算地圖、只取這一欄（`Core/Trip.swift:71`）。
- `TripWatch` 掛在 `App/DouzhangApp.swift:20`，拿掉那一行就不再記出門。
- 標籤長度可以設 1 分鐘，「每趟多 3 份」要擋刷短趟（規格定至少 10 分鐘）。
- 第三顆「合」要自訂標籤，只用五個預設標籤的人開不了。
- 改名要動的檔跟 `74692e9` 上次改名是同一批，列在規格 11.3。匯出檔名會跟著變，匯入不看檔名。

## 最沒把握的

1. 沒掛的地圖檔還要編得過，四個人改完很可能紅在這裡。
2. 本機 `tribe.v2.json` 讀不懂會當空的，現在連點過的節點一起丟、還會蓋掉雲端那份。決定：第一輪不做，綠了之後、打包之前補一輪，歸甲（規格第 9 節）。
3. 節奏：新價錢下只用一個標籤的人最長 40 天沒東西可點，五個標籤平均的人 80 天。規格建議工地每滿四分之一村民拜一次，還沒排進分工。
4. 還沒查：`PixelField` 收到 `leavingAt` 而沒有 `trek` 時村民會不會照樣走出去；`TribeDiary` 有沒有畫 `TripDeed`；`.swiftlint.yml` 會不會擋 `Tree` 開頭的名字。

## 下一步

1. 多米說動工 → 照規格第 8 節分工派四個子代理（甲規則與存檔、乙場景、丙樹頁與字、丁首頁與退地圖＋11.3 的改名與付費頁），主對話只調度。跨人的名字照第 8 節那段程式，不准各自改名。
2. 本機編不了 Swift，靠 `Y-工具/linux/ci_linux.sh` 與推分支跑 GitHub macOS。
3. 第一輪綠了，補「擺法檔讀不懂先另存、不傳」。
4. 沒說可以就不打 TestFlight、不推 main、不送審。下一個打包 tag 還是 `tfn-23`。
