# DD：介面改版規格，甲 像素當家（2026-12-24）

多米 12-24 說介面像兩個不搭的東西接在一起，看過三個方向選了甲。這份把甲寫成可以動工的規格。
設計稿：https://claude.ai/artifact/Xt9diwMfWyrUiZXWv3KvSc （甲一共二十四張：第一輪七張，12-24 補十七張）。稿子的產生程式與數字在 `DD-介面重新規劃/gen.mjs`，**尺寸、顏色以它為準**。
審查結論、三個方向的比較在 `DD-介面重新規劃/說明.md`。畫面上的字照 `CC-科技樹規格.md` 第 5、6 節與現有的 `Words*`，這份不另外發明規則。
**Swift 一行都還沒動。** 標「代決」的列在第 7 節，多米可以推翻。第 9 節兩題要多米選，選之前不影響的先做。

## 0. 一句話與範圍

介面跟部落用同一種畫法：線跟一個像素一樣粗，面板是羊皮紙，操作落在地面下那層土。

- 這一輪只換樣子與首頁的擺法，**規則、存檔、同步一行都不改**（`Core/`、`App/` 的 State、Sync、Machine、TribeBook 都不碰）。
- 不做：聚焦模式（ZenClock）、動態島（另一個 target `DouzhangLive/`）、沒掛的地圖與出門那些檔、icon、商店圖文。
- 鐵則照舊：不催、不用紅字、不寫還沒有的數字；畫面檔不准寫死顏色與字。

## 1. 設計代號（新檔 `Design/TokensPixel.swift`，顏色淺深各一個值）

| 代號 | 淺色 | 深色 | 用在哪 |
|---|---|---|---|
| `unit` | 3 點 | 3 點 | 一個像素。面板、按鈕、物資條的線寬 |
| `unitSmall` | 2 點 | 2 點 | 小東西的線：色塊、清單裡的小圖框、分頁沒選中的、進度條 |
| `line` | `#2B2329` | `#A8946F` | 線。深色改淺褐，黑線在深色的紙上對比只有 1.3（代決 1） |
| `ink` | `#2B2329` | `#F2E8DA` | 字 |
| `inkSub` | `#4A4048` | `#C4B59C` | 次要的字 |
| `parch` | `#F4E9CF` | `#2B241D` | 羊皮紙中階：整頁底、半頁、物資條、土層上的小鈕 |
| `parchHi` | `#FBF4E2` | `#3A3128` | 亮階：頁面上的面板、清單裡的小圖框、第二顆按鈕 |
| `parchLo` | `#E6D6AE` | `#1F1A15` | 暗階：分隔線、沒選中的分頁、按不下去的鈕、進度條的底 |
| `soil`／`soilHi` | `#5B4032`／`#7C5A44` | `#241A14`／`#3A2A20` | 土層與它上緣那一條亮線 |
| `main`／`mainHi`／`onMain` | `#49334F`／`#6A4E72`／`#FFFFFF` | `#CDB5D6`／`#E6D6EC`／`#2B1830` | 主按鈕、上緣亮線、上面的字。對到現在的 `accent`／`onAccent` |
| `gold`／`goldSoft` | `#E0A82E`／`#FFF1C2` | `#F2C94C`／`#3D3113` | 現在可以點的（樹的金框、選地那一條、換物資那顆）。沿用 `TokensTree` 的金色，兩邊對一次 |
| `dimGlyph`／`dimLabel` | `#6E6352`／`#5E5445` | `#8F8473`／`#A39884` | 還沒輪到的字 |
| `danger` | `#A8322B` | `#FF8A7E` | 只有「結束」與「清除所有資料」 |
| 物資五色 | 照 `TomatoTints`，不跟主題換 | 同左 | 色塊：穀子、石頭、顏料、木頭、獸皮（自訂標籤用標籤自己的顏色） |

共用的樣子（新檔 `UI/PixelFrame.swift`，其他畫面只准用這幾個，不准自己畫框）：

- **像素框 `PixelFrame`**：四邊各往外一格的實心線，四個角各缺一格。做法是一個十二個頂點的 `Shape`（長方形四角各切掉 `unit` 見方），先填底色、再往內描 `unit` 寬的線。沒有圓角、沒有陰影、沒有模糊。
- **凸起 `depth`**：按鈕下緣多一條 `line` 色，主按鈕與土層上的鈕 5 點、面板裡的鈕 3 到 4 點。按下去那條收掉、整顆往下移同樣的距離（取代現在 `PressStyle` 的縮小）。
- **主按鈕**：`main` 底、上緣一條 `mainHi`、字 `onMain`、粗字。一頁只出現一顆。
- **紙鈕**：`parchHi` 底的像素框，第二顆按鈕用。**灰鈕**：`parchLo` 底、`dimLabel` 字，按不下去時用，不用紅字。**字鈕**：沒有框，`inkSub` 字，最少 44 點高。
- **面板 `PixelPanel`**：`parchHi` 底的像素框，取代 `TribeCardLook`、`StatsCard`、`SettingsSection` 的白色圓角卡。裡面的分隔線是 2 點的 `parchLo`。
- **半頁**：`parch` 底、上緣一條 `line`、再一條 `parchHi`，沒有圓角、沒有把手。取代 `SheetCard` 的外殼。
- **土層操作列 `SoilDeck`**：貼著畫面最下面，高 144 點（含底部安全區 34），`soil` 底、上緣 `line` 與 `soilHi` 各一條。待機三顆（背景音、開始、標籤），專注中三顆一樣寬（背景音、記一筆、結束），休息一顆（回來了）。
- **物資條**：一條 `parch` 像素框，五格，每格上面是色塊加名字、下面是像素數字（一格 2 點）。取代現在的六顆膠囊。
- **色塊**：標籤色的正方形加 2 點的線，取代番茄與旗子當標籤的記號。
- **像素數字**：自己畫的點陣，用字形二（6×9 格，直的兩格、橫的一格）。大時間一格 6 點，「25:00」是 204×54 點。物資、份數、日期一格 2 或 3 點；放不下的地方用 1 點（科技樹分頁的「2/15」、紀錄天左邊的整點、月曆每月第一天前面的「12/」）。字只有 0 到 9、冒號、加號、斜線，「NT$」與中文用系統字。句子裡的數字照舊用系統字。
- **太陽的弧線**：一分鐘一格，走過的 `#E8A23A`、還沒走的淡藍（深色 `#41607C`），太陽停在走到的那一格。

## 2. 每個畫面對到哪些 Swift 檔（路徑從 `ios-native/Douzhang/` 算起）

| 稿子 | 主檔與元件 | 改什麼 |
|---|---|---|
| 待機 | `Screens/HomeScreen`、`HomeIdle`、`HomeIdleStack`、`HomeTribe`；`UI/TribeStockRow`、`RoundIcons`（`StartButton`、`RoundIconButton`）、`Buttons`（`SoftPill`）；`Screens/HomeLand.swift` 裡的 `LandPill` | 開始鈕那排搬進土層；物資膠囊換成物資條；時代與科技樹兩顆換成像素框；大時間換像素數字；多一行「專注 25 分，換穀子 25 份」 |
| 專注中 | `Screens/HomeScreen`（上下兩排鈕）、`HomeRings`（`FocusRing`）、`HomeTribeDawn`、`FocusScreen`；`UI/HomeFeel`、`PixelDawn`、`PixelFieldSky` | 環拿掉，換成太陽沿弧線走；三顆鈕進土層；多一行「走完換穀子 25 份」 |
| 收下這趟 | `Screens/BellScreen`；`UI/BellPull`、`BellReceipt`、`ReceiptPaper` | 場景往上推，下面一張半頁：這趟走完了、+25 穀子、收下這趟 |
| 休息 | `Screens/HomeRest`、`HomeRings`（`RestRing`）、`TribeGainCard` | 同一個場景，天空放休息的時間；換到什麼寫成時間下面那一行；土層一顆「回來了」 |
| 這塊地要蓋什麼、工地、蓋好的 | `UI/TribePlotSheet.swift`（`TribeMenu`、`TribeSiteBody`、`TribeDoneBody`）、`TribeSourceList`、`TribeParts` | 外殼換半頁；列的樣子照稿；蓋好的把「去樹上看」當主按鈕，「搬」「拆」兩顆紙鈕並排 |
| 選地模式 | `UI/TribeStockRow.swift` 的 `TribePlantBar`（`HomeTribe`、`TribeScreen` 各掛一次） | 那一條換成 `goldSoft` 底的像素框，蓋在時代與科技樹那一排的位置 |
| 換物資 | `Screens/TreeSwapSheet`、`TribeScreen`（入口） | 外殼換半頁；物資條右邊一顆「換」 |
| 科技樹、合 | `Screens/TreeScreen`、`TreeTabs`、`TreeGrid`（含 `TreeJoinGrid`）、`TreeRopes`、`TreeCard`；`UI/TreeNodeView`；`Design/TokensTree` | 圓角方塊換像素框，分頁換像素框，說明卡換面板；「合」那頁兩邊畫出要先蓋好的那兩棟 |
| 紀錄：天、週、月 | `Screens/RackScreen`；`UI/RackHeader`、`RackSideMenu`、`RackMonth`、`RackDayPanel`、`RackTimeGrid`、`TimelineBlock`、`RackStatsPart`、`StatsPanel`、`StatsJots`、`DayReceipt` | 卡片換面板；旗子換色塊；最上面那張卡多一格「換到」；每個標籤多「換到幾份」 |
| 設定 | `Screens/SettingsScreen` 與 `Settings*.swift`；`UI/SettingsParts`（`SettingsSection`、`SettingsRow`、`SettingsToggle`）、`AchievementsPage`、`AchievementStyle`；`Screens/SettingsThemeCard`、`ThemeScreen` | `SettingsSection` 換面板、開關換像素開關；成就那張是土色的面板 |
| 專注節奏 | `Screens/SettingsRhythmPage`、`SettingsRhythm`；`UI/RhythmPreview` | 示意圖的旗子換色塊，休息膠囊換小像素框 |
| 完整版 | `Screens/FullScreen`；`UI/FullOfferBlock`、`FullPreview` | 五樣前面一個像素勾；下面決定的那一塊是亮階的紙 |
| 新功能、更新提示 | `UpdateNotice/UpdateNoticeViews.swift`、`UpdateNoticeConfig.swift`、`App/UpdateNoticeSetup.swift` | 這個模組不用 `Tokens`，樣式從 `UpdateNoticeSetup` 傳進去；要看它收不收得下沒有圓角的外殼，沒確認 |
| 其他半頁 | `UI/SheetCard`（12 個檔在用）、`SoundSheet`、`DoingSheet`、`FocusSheets`、`TagSheets`、`NotebookSheet`；`Screens/TimeDialScreen` | `SheetCard` 一換，背景音、在做什麼、記一筆、結束、標籤都跟著變，稿子沒畫這幾張，照同一套樣子做 |

共用樣式被幾個檔用到（決定先後用）：`Tokens.Colors` 73、`Tokens.Fonts` 75、`Tokens.Shape` 55、`PressStyle` 23、`BigButton` 15、`TextButton` 12、`SheetCard` 12、`SettingsSection` 11、`TribeCardLook` 6。自己設半頁圓角、不走 `SheetCard` 的有四處：`HomeTribe`、`TribeScreen`（日記）、`ThingsPage`、`NotebookSheet`。

現況補一句：番茄圖 12-23 已經換成像素旗（`UI/FlagView.swift`），用到的有 14 個檔。甲把旗子再換成色塊，旗子的檔這一輪不刪（成就、收據可能還要），只是不掛在標籤上。

## 3. 分幾片、先後

每一片推上去 CI 綠了、截圖走查看過才做下一片。本機編不了 Swift，全靠 GitHub 的 macOS 機器。

| 片 | 內容 | 動到的檔 | 看得到什麼 |
|---|---|---|---|
| DD1 地基 | `TokensPixel`、`PixelFrame`（框、面板、三種按鈕、開關、色塊）、像素數字；加一頁只有開發版看得到的樣本頁 | 全是新檔 | 樣本頁 |
| DD2 首頁三態 | 土層操作列、物資條、上面兩顆、大時間、那一行換什麼、太陽弧線、休息 | `HomeScreen`、`HomeIdle`、`HomeIdleStack`、`HomeRest`、`HomeRings`、`HomeTribe`、`HomeTribeDawn`、`TribeStockRow`、`PixelDawn`、`PixelFieldSky` | 稿子的待機、專注中、休息 |
| DD3 半頁 | `SheetCard` 外殼、地塊三種半頁、選地那一條、換物資 | `SheetCard`、`TribePlotSheet`、`TribeParts`、`TribeStockRow`、`TreeSwapSheet` | 蓋什麼、工地、蓋好的、選地、換物資 |
| DD4 收下這趟 | 鈴響頁 | `BellScreen`、`BellPull`、`BellReceipt` | 收下這趟 |
| DD5 科技樹 | 節點、分頁、說明卡、合 | `Tree*.swift`、`TreeNodeView`、`TokensTree` | 科技樹、合 |
| DD6 設定 | `SettingsParts`、成就卡、主題卡、節奏、完整版、新功能頁 | `Settings*`、`SettingsParts`、`RhythmPreview`、`Full*`、`UpdateNoticeSetup` | 設定那幾張 |
| DD7 紀錄 | 面板、色塊、換到幾份 | `Rack*`、`StatsPanel`、`StatsJots`、`TimelineBlock`、`DayReceipt` | 紀錄天、週、月 |
| DD8 走查 | 深色、最大字級、讀屏、減少動態；`scripts/screens.sh` 補新畫面 | 各片補漏 | 深色四張、最大字級 |

先後的理由：DD1 不撞任何人，可以現在就做。DD2 是多米每天看的那一頁，也是最不搭的地方，排第二。DD3 的 `SheetCard` 影響 12 個檔，要在其他頁之前定下來。DD7 排後面，因為「換到幾份」要從部落的算法拿數字（`Tribe.hauls` 那一條），是這一輪唯一不只是換樣子的地方。

「整頁部落併回首頁」「拿掉用物資」是流程的改動，說明檔寫著還沒定。這一輪不做（代決 2），`TribeScreen` 留著、照同一套樣子換皮。

## 4. 跟科技樹（CC）撞的檔

科技樹第一輪已經 commit（`42a3396`、`f59602c`），12-24 查的時候 worktree 沒有還沒 commit 的 Swift。兩個 commit 的訊息都寫「macOS 還沒編」，**那一輪 CI 還沒綠之前，下面這些檔不要動**：

- DD2 會動、它改過的：`HomeIdle`、`HomeIdleStack`、`HomeRest`、`HomeScreen`、`HomeTribe`、`HomeTribeDawn`、`TribeStockRow`、`TokensTribe`。
- DD3 會動、它改過的：`TribePlotSheet`、`TribeStockRow`、`TribeScreen`；它新增的：`TreeSwapSheet`。
- DD5 會動、它新增的：`TreeScreen`、`TreeTabs`、`TreeGrid`、`TreeRopes`、`TreeCard`、`TreeNodeView`、`TokensTree`。
- DD6 會動、它改過的：`FullScreen`、`WordsFull`。
- 字：`Words`、`WordsTribeUI`、`WordsTree` 它都動過，DD 要加的字（第 6 節）等它定了再加。
- 不撞的：DD1 全部、DD4、DD7、DD6 的 `SettingsParts` 與節奏。

做法：DD1 現在就可以開；DD2 之後的每一片動工前先 `git log -3 -- <那幾個檔>`，確認科技樹那邊沒有新的改動在路上。`.vibe/HANDOFF.md` 是科技樹那個對話在用，這條線的交接寫在 `DD-介面重新規劃/說明.md`。

## 5. 風險

| # | 哪裡 | 會怎樣 | 怎麼避 |
|---|---|---|---|
| 1 | 本機編不了 | 一輪 CI 25 分鐘，樣式錯了要等 | DD1 的樣本頁先把框、按鈕、數字定下來，後面只是套用；每片附截圖走查 |
| 2 | `SheetCard`、`SettingsParts`、`PressStyle` 一改全部吃到 | 稿子沒畫的頁面（標籤半頁、日記、成就清單、主題頁）跟著變，可能有擠到的 | DD3、DD6 的截圖走查要把這幾頁都拍；擠到的當片修 |
| 3 | 像素框是整數點 | 寬度除不盡時，框與裡面的像素圖差半點，邊會糊 | 框的座標一律對到 `unit` 的倍數；場景本來就把一格對到整數個螢幕像素，照同一個做法 |
| 4 | 大時間換字 | 現在是系統字加等寬數字；換成不等寬的字，秒數會左右晃 | 見第 9 節第 2 題；不管哪一套都要等寬 |
| 5 | 最大字級 | 首頁的字級上限是 `accessibility1`；物資條一排放不下 | 稿子的做法：物資條變兩排（三加二），大時間不跟著放大，其他往下讓。稿子算過放得下，真機要看 |
| 6 | 深色的線改淺褐 | 淺色主按鈕外面一圈淺褐，對比低 | 主按鈕本身跟底夠分得開；真機看深色四張，不行就把主按鈕的線留黑 |
| 7 | 太陽弧線 | `HomeTribeDawn` 現在已經會讓太陽與天色跟著進度變；弧線是另外疊一層 | 弧線畫在場景那一層（`PixelFieldSky`），不要畫在 SwiftUI 那一層再對位置 |
| 8 | 手感 | 按鈕從縮小改成往下沉，回饋的時間點不能變慢 | 沿用 `PromptTouches` 的做法；「手感是最高標準」，真機覺得鈍就先量再改 |
| 9 | 新功能頁 | 那個模組不用 `Tokens`，可能收不下沒有圓角的外殼 | DD6 先讀 `UpdateNoticeConfig` 有哪些欄位；收不下就只換顏色與按鈕 |
| 10 | 主題 | 第 9 節第 1 題沒定之前，六套主題在甲底下長怎樣不知道 | DD1 到 DD5 只用藕紫做；`TokensPixel` 的顏色寫成可以依主題換的樣子，但只填藕紫 |

## 6. 新的字（要先進詞彙表，再進 `Words*`）

- 待機那一行：「專注 25 分，換穀子 25 份」（標籤名、長度、物資名、份數都是帶進來的）。超過每日上限時這一行怎麼寫，沒定，先不顯示。
- 專注中那一行：「走完換穀子 25 份」。
- 收下那張的說明：「收下之後倉庫有 150 份。麥田要 50 份，蓋得起。」
- 紀錄：「換到」（最上面那張卡的第三格）、「這天換到」。
- 合那一頁兩邊：「還沒蓋」。（「蓋好了」已經有。）
- 物資條右邊那顆：「換」（讀屏念「換物資」）。
- 其他都是現有的字：`WordsTree`、`WordsTribeUI`、`Words`、`WordsRhythm`、`WordsFull`、`WhatsNewNotes`。設定「一般」那一區的列名照 VeggieKit 現有的字，稿子上是我照截圖打的，動工時以程式為準。

## 7. 代決清單（可以推翻）

1. 深色的線改成淺褐 `#A8946F`，不用黑線。
2. 這一輪只換樣子，流程不動：整頁部落留著，「併回首頁」另外談。
3. 畫布上補的畫板排成三排（部落的其他狀態、紀錄與設定、深色與最大字級），不是一排，一排會有八千點寬。
4. 蓋好的房子那張畫的是「還沒學過它開出的東西」的樣子，所以有「拆掉」那一顆；學過之後那顆換成一句話，寫在畫布的便條上。
5. 工地那張的小圖：蓋好的幾成照顏色畫，還沒蓋的畫成淡灰。真的長高的畫法照 `PixelRise`。
6. 設定其餘只畫了節奏、一般、資料、購買；擋 app、手感、支援、關於是同一種列，沒有另外畫。
7. 完整版那頁的價錢寫 NT$290，是後台現在的數字。價錢還沒定。
8. 休息那張沒有另外畫一張卡：換到什麼寫成時間下面那一行，因為部落就在下面、可以直接點。
9. 選地那一條放在時代與科技樹那一排的位置（選地的時候那兩顆收起來）。
10. 最大字級那張：物資條變兩排、大時間不放大。
11. 旗子（`FlagView`）這一輪不刪檔，只是不當標籤的記號。
12. 聚焦模式與動態島這一輪不動。

## 8. 要多米真機看的

| 編號 | 做什麼 | 要看到 |
|---|---|---|
| DD-1 | 打開首頁 | 開始鈕在下面那層土上，沒有東西蓋住太陽、樹、田；整頁看起來是同一種畫法 |
| DD-2 | 按開始鈕、按背景音 | 按下去往下沉一下，跟以前一樣快，不鈍 |
| DD-3 | 開始一趟，看一分鐘 | 太陽沿弧線走一格；大時間的秒數在跳的時候不會左右晃 |
| DD-4 | 響了收下 | 場景往上推、面板上來的那一下順不順 |
| DD-5 | 點空地、點工地、點蓋好的房子 | 三種半頁都是羊皮紙，字沒有被切掉；選著的那塊地有金框 |
| DD-6 | 在樹上學一棟，按去部落選地 | 最上面那一條金色的字看得清楚，空地的＋變金色 |
| DD-7 | 滑到紀錄、設定 | 跟首頁是同一種紙；紀錄看得到換到幾份 |
| DD-8 | 換成深色 | 線看得到、字看得清楚；主按鈕不會太刺眼 |
| DD-9 | 字級拉到最大 | 物資那排變兩排，沒有字疊在一起或被切掉 |
| DD-10 | 開讀屏滑首頁 | 物資條念「穀子 125 份，專注」，像素數字念得出來 |
| DD-11 | 打開背景音、在做什麼、記一筆、標籤 | 稿子沒畫的這幾張半頁，樣子也對 |
| DD-12 | 專注中點大時間（記一筆） | 找得到、不會誤觸；這個手勢從畫面上看不出來 |
| DD-13 | 響了之後往下拖收下、按「再做 15 分」 | 手感跟以前一樣；「+25」跟休息頁寫的份數一致，延長後也對 |
| DD-14 | 在設定撥幾個開關、點主題的七個色塊 | 開關跟手；色塊不會點錯 |
| DD-15 | 紀錄頁上下捲、左右滑 | 跟以前一樣順；左邊整點的小數字看得清楚 |
| DD-16 | 在樹上點幾個節點 | 看圖就分得出蓋好、能點、還不能點；按下去有反應 |
| DD-17 | 改這趟的長度，慢慢拖刻度 | 大數字不會左右晃 |
| DD-18 | 完整版頁按購買、恢復購買 | 跳得出系統的購買視窗（樣子換了，流程沒動） |
| DD-19 | 祭典點過「鳥」「風箏」之後看首頁 | 鳥從樹頂飛過、風箏在左下，都沒有蓋到時間 |

## 9. 要多米決定的兩題

**多米 12-24 定了，並說動工：**

- **第 1 題選 B**：主題連羊皮紙三階一起換（主按鈕、選取框、羊皮紙亮中暗三階），場景的天、地、像素圖不換。`TokensPixel` 的顏色照主題給；先只填藕紫，其他六套最後一片配好、給比較頁再定。
- **第 2 題選自己畫點陣數字**，不包字型。他另外交代：**數字要畫清楚**，稿子上 Pixelify Sans 的「25:00」他看不出是哪幾個數字，2 和 5 尤其分不清。所以字形先出了三種樣張給他挑（2、5 不能像 S；0、8、6、9 的開口與封口要分明；1 跟 7 不要像；筆畫夠粗、格子不要太小）。**他 12-24 看過樣張點頭了，畫布上甲的畫板的數字都換過了**，可以接進計時。
- **字形：12-24 選了字形二**（6×9 格，直的兩格、橫的一格；大時間一格 6 點，「25:00」204×54 點）。資料在 `DD-介面重新規劃/digits.mjs`，Swift 那邊是 `UI/PixelDigitArt.swift`，兩邊要一起改。

下面兩張表是當時給他選的內容，留著備查。

### 第 1 題：六套主題在甲底下換什麼（跟完整版賣什麼有關）

現在一套主題換十二個顏色，介面整個變。甲的介面大部分是羊皮紙，主題色只剩主按鈕與選取框。

| 選項 | 換什麼 | 要注意 |
|---|---|---|
| A | 只換主按鈕與選取框，羊皮紙七套都一樣 | 最省工，整體最一致。但「另外六套主題」是完整版五樣賣點之一，換完幾乎看不出差別，等於少一樣可以賣的 |
| **B（建議）** | 主按鈕、選取框，加羊皮紙三階一起換（紅豆湯偏粉、青瓷偏青、水墨偏灰白…），場景的天、地、像素圖不換 | 換了看得出來，完整版那一樣賣點留得住。七套、淺深各一組，一共十四組羊皮紙色要逐套看線與字的對比，多一片工 |
| C | 連場景的天色、草地一起換 | 最明顯，但部落是照時代換天與地的，再疊主題會打架，不建議 |

建議 B：先用藕紫把 DD1 到 DD5 做完，其他六套的羊皮紙色最後一片再配，配好給多米看比較頁再定。選 A 的話要一起想完整版少了一樣賣點怎麼辦。

### 第 2 題：像素數字用哪一套

授權查過了（12-24，去官方來源看的）：

| 選項 | 授權 | 數字等寬 | 要注意 |
|---|---|---|---|
| **自己畫點陣數字（建議）** | 自己的，沒有授權問題 | 是，自己定 | 只要 0 到 9、冒號、加號、斜線、百分比，十四個字；app 本來就有像素圖的做法（`PixelSprite`），可以跟著主題換色、剛好對齊 3 點的格線。要畫兩輪、要補讀屏的字 |
| Jersey 15（Google Fonts） | SIL OFL 1.1，可以包進收費 app | 開等寬數字之後是 | 粗、好認。要在 app 裡放一頁授權（版權行、授權全文），字型檔不能單獨賣。等寬是用網頁版量的，包進 app 要真機再確認 |
| Tiny5（Google Fonts） | SIL OFL 1.1 | 是 | 粗，百分比與斜線長得比較怪 |
| Pixelify Sans（稿子現在用的） | SIL OFL 1.1 | **不是**，1 比較窄 | 計時在跳的時候會左右晃；25 看起來像 2S。不建議 |
| Press Start 2P | SIL OFL 1.1 | 是 | 太寬，25:00 大約 420 點，手機放不下 |
| Zpix 最像素 | 商用要買，單一商品英文版 US$1000 | 沒查到 | 不建議 |

建議自己畫：不用附授權頁、不會晃、跟 3 點的線對得齊。想直接用現成的字就選 Jersey 15。稿子上的數字（Pixelify Sans）只是先頂著，不管選哪個都會換掉。
