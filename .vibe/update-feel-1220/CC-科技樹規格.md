# CC：退回「給物資蓋房子」＋可以點的科技樹，正式版規格（2026-12-23）

多米 12-23 說不喜歡迷霧地圖，要退回舊的給物資蓋房子、加一棵可以點的科技樹。看過方向草案說「對，做原型」，玩過原型說「好玩，寫規格」。
原型在 `CC-科技樹/`：`logic.js` 是規則的參考答案，`src.html` 是畫面，`sim.cjs` 是節奏試算。**數字、名字、狀態以 `logic.js` 為準**；它沒有的（標籤、同步、刪紀錄、每日上限）照這份。
蓋過 `AA-迷霧地圖規格.md`、`BB-部落接上地圖規格.md`；`W`、`X`、`Y` 沒被這份改到的照舊。格式、lint、分工守則照 `AA-迷霧地圖介面.md` 第 1 節與 `W` 第 6 節。
標「代決」的列在第 10 節，多米可以推翻。第 11 節兩題多米 12-24 定了：**樹與部落全免費（A）、名字改「專注部落」（丙）**，要動的檔寫在 11.3。**他沒說可以打 TestFlight、推 main、送審，不做。**

## 0. 一句話與鐵則

> 2026-12-28：收下那一刻改成開包，等級照骰子，下面「沒有隨機」對收下不再成立。規則看 `KK-開包規格.md`；其他幾條照舊。

專注 → 物資 → 在樹上學一樣（便宜、常常有）→ 學會了才能在地上蓋（貴、看得到）→ 蓋好開出旁邊兩顆與下一棟 → 再專注。

- 不催、不倒退、沒有連續天數、不賣物資、沒有要等時間的研究、沒有隨機。計時中不能互動（樹、部落都點不到）。
- `Core/State*`、`Core/Machine*`、`Core/Sync{Merge,Tags,Join,Limits}` 一行都不改。
- **已經存在手機與 iCloud 的東西不能壞**：地塊編號 0...35、`tier` 0...5 的意思不變；`tribe.v2.json`、雲端 `tribe.json`、備份的 `tribe` 欄只會多欄位；`trips.v1.json`、雲端 `trips.json`、備份的 `trips` 欄照樣讀、照樣帶、不刪。
- 錯誤方向固定選「少收使用者的」：算不出來的花費當沒花。
- 由工具產生的四個檔（`MixTable`、`WordsMixLines`、`WordsLandLines`、`LandAnswers`）不動。

## 1. 規則

> 2026-12-28：換成一棵樹，這一節（一個標籤一條線、學蓋法、技術、祭典、合、價錢）不再照做，看 `LL-一棵樹規格.md` 第 1 節。

### 1.1 一條線是一個標籤，不是一位神

現在的程式一條線就是一個標籤（`TribePlot.typeId`、`TribeLand.offers` 逐個 `TribeStock` 出）。預設五個標籤各一位神，**自訂標籤每一個都是一條無名之神的線**，各有自己的餘額。所以樹是「一個標籤一頁」，不一定剛好六頁（原型寫死六位神）。標籤沒有上限（`SettingsScreen` 只擋刪到剩一個）。

- 排：`row` 0...4，對到 `TribePlot.tier` 1...5（`tier = row + 1`）。
- 刪掉的標籤：沒有那一頁；點過的節點留在檔裡、效果照算（付過了不沒收）。

### 1.2 型別（新檔 `Core/TreeTypes.swift`；rawValue 與鍵的寫法寫進存檔，定了就不能改）

```swift
enum TreeBranch: String, CaseIterable, Sendable { case learn, tech, rite }     // 學蓋法、技術、祭典
struct TreeNode: Hashable, Sendable { var typeId: String; var branch: TreeBranch; var row: Int }
enum TreeJoinKind: String, CaseIterable, Sendable { case plow, almanac, feast }  // 犁、曆書、慶典
/// 鍵："learn:1:t2"、"tech:0:t1"、"rite:4:t1797…"（標籤編號放最後，裡面有冒號也拆得開）、"join:plow"
enum TreeKey: Hashable, Sendable { case node(TreeNode), join(TreeJoinKind); var text: String; init?(_ text: String) }
struct TreeBuy: Equatable, Sendable { var parts: [String: Int]; var time: Millis }        // 哪個標籤付幾份
struct TreeSwap: Equatable, Sendable { var from: String; var to: String; var gave: Int; var got: Int }
struct TreeLog: Equatable, Sendable { var nodes: [String: TreeBuy] = [:]; var swaps: [String: TreeSwap] = [:] }
enum TreeState: Equatable, Sendable { case locked, open, learned, site, built, done }
```

### 1.3 節點狀態（照 `logic.js` 的 `stateOf`）

| 欄 | 狀態 | 條件 |
|---|---|---|
| 主幹（房子） | `built` | 地上有這一棟而且付滿 |
| | `site` | 地上有這一棟、還沒付滿 |
| | `learned` | 會蓋了、地上還沒有 |
| | `open` | 第 1 棟，或上一棟蓋好了；還沒學 |
| | `locked` | 上一棟還沒蓋好 |
| 技術、祭典 | `done` | 點過了 |
| | `open` | 同一排的房子蓋好了 |
| | `locked` | 同一排的房子還沒蓋好 |

- **會蓋了**＝第 1 棟（`row` 0），或 `nodes` 裡有那顆 `learn`，或**這條線地上已經有這一棟或更後面的一棟**（升級來的人不用補學）。
- 動工：會蓋、這條線沒有別的工地、這一棟地上還沒有。順序照舊由小到大。可以先送一部分（照舊）。
- 「合」：兩條線的第 2 棟都蓋好才 `open`。犁＝`t1`＋`t2`，曆書＝`t3`＋`t4`，慶典＝`t5`＋**任何一個自訂標籤**（挑第 2 棟蓋好、餘額最多的那個，一樣多照設定順序）。兩邊各付 100。
- 點了不退、不能忘掉。點亮的條件裡沒有時代。
- 分頁上的「3/15」：蓋好的房子＋點過的技術＋點過的祭典（`logic.js` 的 `lit`）。

### 1.4 價錢

| 項目 | 第 1 排 | 2 | 3 | 4 | 5 | 放哪 |
|---|---|---|---|---|---|---|
| 蓋房子 | 100 | 300 | 600 | 900 | 1200 | `TribeRule.houseCosts`（改值） |
| 學蓋法 | 0 | 50 | 80 | 120 | 150 | `TreeRule.learnCosts` |
| 技術 | 40 | 120 | 220 | 320 | 400 | `TreeRule.techCosts` |
| 祭典 | 30 | 90 | 160 | 240 | 300 | `TreeRule.riteCosts` |

小東西 50（`TribeRule.smallCost` 不變）、合 200（`TreeRule.joinCost`）、折扣上限三成（`TreeRule.cutMost = 30`）。一條線全點完 5,420 份。

- 房子：`(原價 × (100 − 折扣) + 99) / 100`（整數算，等於無條件進位）。折扣＝自己這條線的＋所有線的＋「合」的，夾在 30。
- 學蓋法：有「這條線半價」或「所有線半價」就 `(原價 + 1) / 2`，兩個不疊。
- 小東西：自己那顆技術或「所有小東西」學了就是 30。
- **動工那一刻的價錢記在地塊上**（`TribePlot.cost`，新欄位，選填）。之後再學到折扣，這一棟不變；拆掉重蓋才是新價錢。沒有這一欄的舊地塊用原價。

### 1.5 效果怎麼加（新檔 `Core/TreeRule.swift`、`Core/TreeTable.swift`）

```swift
enum TreePerk: Equatable, Sendable {
    case small(Int), allSmall(Int)        // 小東西變幾份：自己的、所有的
    case cut(Int), allCut(Int), pairCut(Int)   // 房子便宜百分之幾：自己這條線、所有線、「合」的那兩條線
    case learnHalf, allLearnHalf          // 學蓋法半價
    case perTrip(Int), daily(Int)         // 每趟多幾份、每天第一趟多幾份
    case swap(Int), folk(Int)             // 幾份換一份、多幾個村民
}
enum TreeShow: String, CaseIterable, Sendable {
    case flowers, rain, cheer, smoke, visitors, bonfire, sparks, lanterns, glow, flags, fireflies
    case birds, kite, rainbow, stars, meteor, aurora, clouds, dance, runner, petals, fireworks
}
```

- 只對自己這條線的（`small`、`cut`、`learnHalf`、`perTrip`）：照標籤算，兩個自訂標籤各學各的。
- 對整個部落的（`allSmall`、`allCut`、`allLearnHalf`、`daily`、`swap`、`folk`）：**同一位神同一排只算一次**。三個自訂標籤都學了「炊煙」還是只多 10 份（代決 6；原型沒有這個情況）。
- 畫面（`TreeShow`）：有點過就開。`smoke`、`glow` 只畫在點過的那幾條線的房子上，其他是整個部落的。
- 村民：`min(TribeRule.folkMax, 1 + 蓋好的樣數 / 2 + folk 效果)`，照原型。現在的「第幾棟帶幾個人」是給地圖的第二隊用的，畫面不再用（代決 7）。

### 1.6 多出來的物資（新檔 `Core/TreeGain.swift`，跟 `Tribe.hauls` 同一種寫法）

全部從番茄紀錄與 `nodes` 重新算，**不存任何「今天領過了」的狀態**。

- 有資格的一趟：收下的、`Tribe.minutes(bean)` ≥ `TreeRule.bonusMinutes`（10）、那趟自己換到的份數 > 0（超過每日上限的沒有）。標籤的長度可以設成 1 分鐘，沒有這一條會變成刷短趟。
- 只算**收下時刻 ≥ 那顆節點點亮時刻**的趟。學會之前的不補發。
- 每趟多的（`perTrip`）：那趟的標籤自己那條線學了，＋3。
- 每天第一趟（`daily`）：`AppState.days` 的一格是一天（跟每日上限同一格）。那一格裡照 `keptAt` 排，**第一趟有資格的**拿：10 × 當時點亮的 `daily` 來源數（最多 5 個：大地、智慧、星辰、無名各一顆，加曆書）。進那一趟的標籤。
- `Tribe.earned` 加上這些；`TribeGain` 加 `var bonus: Int`（`amount` 含它），休息卡與那句話才講得出「多的 13 份是技術給的」。
- 刪掉、匯入、同步之後自然重算。合併只會讓節點的時刻變早，所以加成只會變多。

### 1.7 換物資

- 大地第 5 排「以物易物」點過才有。2 份換 1 份，一次換 10 份（給 20），照原型。
- 每換一次記一筆 `TreeSwap`，鍵是那一刻的整毫秒（同一台撞到就加 1）。`gave` 一定要等於 `got × 2`，不對的整筆不算。
- 最多 `TreeRule.swapsMax`（2,000）筆，滿了按鈕按不下去、寫一句。
- 餘額＝番茄算的＋加成＋以前地圖搬回來的（第 4 節）＋換進來的 − 地塊付的 − `nodes` 的 `parts` − 換出去的，不小於 0。跟現在一樣：差額記著，之後賺的先補洞。

### 1.8 拆、不蓋了、搬

- 工地：隨時可以不蓋了，全退（照舊）。小東西：可以拆，全退（照舊）。
- 蓋好的大房子：後面還有更高的一棟 → 要先拆後面的（照舊）。**它開出的東西（同一排的技術、祭典、下一棟的蓋法）只要點過一顆，就不能拆，只能搬到另一塊空地**，不花物資。一顆都沒點過的照舊可以拆、全退。這是補原型頁面寫的那個洞（蓋好、開出分支、拆掉拿回物資）。代決 3。
- `TribeBuilt` 加 `var isRooted: Bool`。`TribeFail` 加 `.rooted`、`.notOpen`、`.full`。

### 1.9 六條線（名字與效果照 `logic.js` 的 `GODS`；「番茄」照 app 現在的說法改成「趟」）

**大地 earth（預設標籤 `t1`「一般」，穀子，小東西麥田）**

| 排 | 房子（圖） | 技術 | 效果 | 代碼 | 祭典 | 畫面 | 代碼 |
|---|---|---|---|---|---|---|---|
| 1 | 農田 `field` | 輪耕 | 麥田只要 30 份 | `small(30)` | 播種祭 | 地上長出小花 | `flowers` |
| 2 | 水井 `well` | 引水 | 大地的房子便宜一成 | `cut(10)` | 祈雨 | 部落偶爾下一陣雨 | `rain` |
| 3 | 倉庫 `barn` | 存糧 | 每天第一趟多 10 份 | `daily(10)` | 豐收祭 | 村民不時舉手歡呼 | `cheer` |
| 4 | 水車磨坊 `mill` | 磨麵 | 用這個標籤專注，每趟多 3 份 | `perTrip(3)` | 麵包節 | 大地的房子冒炊煙 | `smoke` |
| 5 | 市集 `market` | 以物易物 | 物資 2 份可以換別種 1 份 | `swap(2)` | 趕集 | 多兩個外地人來逛 | `visitors` |

**鍛造 forge（`t2`「工作」，石頭，石堆）**

| 排 | 房子 | 技術 | 效果 | 代碼 | 祭典 | 畫面 | 代碼 |
|---|---|---|---|---|---|---|---|
| 1 | 石斧 `axe` | 磨利 | 石堆只要 30 份 | `small(30)` | 打火石 | 營火燒得更旺 | `bonfire` |
| 2 | 窯 `kiln` | 燒窯 | 鍛造的房子便宜一成 | `cut(10)` | 開窯 | 鍛造的房子冒煙 | `smoke` |
| 3 | 工坊 `workshop` | 模具 | 鍛造這條線學蓋法半價 | `learnHalf` | 打鐵聲 | 部落裡不時迸出火星 | `sparks` |
| 4 | 鐵匠鋪 `smithy` | 鼓風 | 用這個標籤專注，每趟多 3 份 | `perTrip(3)` | 鑄鐘 | 部落邊掛起一排燈籠 | `lanterns` |
| 5 | 大熔爐 `foundry` | 精鋼 | 所有線的房子再便宜半成 | `allCut(5)` | 熔爐之夜 | 鍛造的房子發亮 | `glow` |

**智慧 wisdom（`t3`「閱讀」，顏料，圖騰）**

| 排 | 房子 | 技術 | 效果 | 代碼 | 祭典 | 畫面 | 代碼 |
|---|---|---|---|---|---|---|---|
| 1 | 壁畫 `mural` | 調色 | 圖騰只要 30 份 | `small(30)` | 彩繪 | 部落邊插上彩旗 | `flags` |
| 2 | 結繩記事 `knots` | 記事 | 智慧的房子便宜一成 | `cut(10)` | 說書夜 | 地上飄著螢火 | `fireflies` |
| 3 | 文字石板 `tablet` | 講古 | 每天第一趟多 10 份 | `daily(10)` | 放鳥 | 天上有鳥飛過 | `birds` |
| 4 | 抄書房 `scriptorium` | 抄寫 | 用這個標籤專注，每趟多 3 份 | `perTrip(3)` | 放風箏 | 天上多一只風箏 | `kite` |
| 5 | 圖書館 `library` | 藏書 | 所有線學蓋法半價 | `allLearnHalf` | 開館 | 天邊掛一道彩虹 | `rainbow` |

**星辰 stars（`t4`「學習」，木頭，柴堆）**

| 排 | 房子 | 技術 | 效果 | 代碼 | 祭典 | 畫面 | 代碼 |
|---|---|---|---|---|---|---|---|
| 1 | 曆法石 `sunstone` | 劈柴 | 柴堆只要 30 份 | `small(30)` | 數星星 | 天上有星星在閃 | `stars` |
| 2 | 算數板 `abacus` | 曆法 | 星辰的房子便宜一成 | `cut(10)` | 流星 | 不時劃過一顆流星 | `meteor` |
| 3 | 觀星台 `observatory` | 晨星 | 每天第一趟多 10 份 | `daily(10)` | 觀星夜 | 天頂多一道極光 | `aurora` |
| 4 | 渾天儀 `armillary` | 算數 | 用這個標籤專注，每趟多 3 份 | `perTrip(3)` | 看雲 | 多兩朵雲慢慢飄 | `clouds` |
| 5 | 天文塔 `skytower` | 天文 | 所有線的房子再便宜半成 | `allCut(5)` | 點燈 | 星辰的房子發亮 | `glow` |

**力量 strength（`t5`「運動」，獸皮，皮帳）**

| 排 | 房子 | 技術 | 效果 | 代碼 | 祭典 | 畫面 | 代碼 |
|---|---|---|---|---|---|---|---|
| 1 | 狩獵場 `range` | 鞣皮 | 皮帳只要 30 份 | `small(30)` | 戰舞 | 村民不時跳起來 | `dance` |
| 2 | 馬廄 `stable` | 圍獵 | 力量的房子便宜一成 | `cut(10)` | 賽跑 | 有人在部落裡跑來跑去 | `runner` |
| 3 | 競技場 `arena` | 壯丁 | 多一個村民 | `folk(1)` | 競技 | 村民不時舉手歡呼 | `cheer` |
| 4 | 武器庫 `armory` | 操練 | 用這個標籤專注，每趟多 3 份 | `perTrip(3)` | 擊鼓 | 部落裡不時迸出火星 | `sparks` |
| 5 | 凱旋門 `arch` | 凱旋 | 再多兩個村民 | `folk(2)` | 遊行 | 部落邊插上彩旗 | `flags` |

**無名 nameless（每個自訂標籤一條，陶土，陶罐）**

| 排 | 房子 | 技術 | 效果 | 代碼 | 祭典 | 畫面 | 代碼 |
|---|---|---|---|---|---|---|---|
| 1 | 小屋 `hut` | 揉土 | 陶罐只要 30 份 | `small(30)` | 種花 | 地上長出小花 | `flowers` |
| 2 | 長屋 `longhouse` | 夯土 | 無名的房子便宜一成 | `cut(10)` | 喬遷 | 天上飄下花瓣 | `petals` |
| 3 | 石屋 `stonehouse` | 炊煙 | 每天第一趟多 10 份 | `daily(10)` | 上樑 | 蓋好房子時放煙火 | `fireworks` |
| 4 | 瓦房 `tilehouse` | 燒瓦 | 用這個標籤專注，每趟多 3 份 | `perTrip(3)` | 守夜 | 地上飄著螢火 | `fireflies` |
| 5 | 塔樓 `tower` | 巧手 | 所有小東西只要 30 份 | `allSmall(30)` | 塔頂點燈 | 部落邊掛起一排燈籠 | `lanterns` |

**合（三顆，各 200，兩邊各 100）**

| 編號 | 名字 | 要先蓋好 | 效果 | 代碼 |
|---|---|---|---|---|
| `plow` | 犁 | 水井、窯 | 大地與鍛造的房子再便宜半成 | `pairCut(5)` |
| `almanac` | 曆書 | 結繩記事、算數板 | 每天第一趟再多 10 份 | `daily(10)` |
| `feast` | 慶典 | 馬廄、長屋 | 多兩個村民，蓋好房子時放煙火 | `folk(2)`＋`fireworks` |

## 2. 樹的狀態存哪裡（最危險的一節，先讀 `.vibe/安全標準.md` 第一、二、五組）

> 2026-12-28：存檔升到第 4 版，看 `LL-一棵樹規格.md` 第 2 節。這裡寫的第 3 版還讀得進來。

**跟擺法放同一份**：`TribeSheet` 加 `var tree = TreeLog()`。不另開檔。理由：改價之後舊版本來就不該再讀擺法，版本號反正要升；同一份就沿用 `TribeBook`、`TribeWire`、`TribeJoin`、`BackupTribe`、`CloudLink+Land` 現成的路，少一整套會出錯的接頭（`trips` 那套有六個檔）。

### 2.1 格式

```json
{ "v": 3,
  "plots": { "3": { "typeId": "t1", "tier": 2, "paid": 270, "cost": 270, "startedAt": 1797000000000, "doneAt": 1797000000000 } },
  "marks": { "3": 1797000000000 },
  "nodes": { "learn:1:t1": { "parts": { "t1": 50 }, "time": 1797000000000 },
             "join:plow": { "parts": { "t1": 100, "t2": 100 }, "time": 1797000000000 } },
  "swaps": { "1797000000123": { "from": "t1", "to": "t2", "gave": 20, "got": 10 } } }
```

| 哪一份 | 改什麼 | 舊檔怎麼讀 |
|---|---|---|
| 雲端 `<編號>/tribe.json` | `TribeWire.formatVersion` 2 → 3，多 `nodes`、`swaps`、地塊的 `cost` | 1、2 照讀：沒有 `nodes`、`swaps` 當空的；地塊照第 3、4 節處理 |
| 備份的 `tribe` 欄 | `TribeWire.object` 多帶 `nodes`、`swaps`（一樣不帶 `marks`） | 同上 |
| 手機 `tribe.v2.json` | 檔名不變。`TribeSaved` 加 `nodes`、`swaps`（`decodeIfPresent`，少了當空的），`version` 寫 3 | 現在的檔照讀 |

- **舊版 app（1.1.0 (123) 以前）讀到 3**：`TribeWire.isKnown` 整檔不讀，雲端與備份都一樣。它保持自己那份，不會把新價錢的房子當成沒蓋完再送物資進去。新版照樣讀它寫的 2。這些版本只上過 TestFlight。
- `Params.cloudTribeBytes` 64 KB → 512 KB（換物資 2,000 筆約 140 KB）。
- 手機上的檔讀不懂還是當空的（現在的行為，`安全標準` N3 列的缺口 (2)）。樹的狀態也在裡面，這個缺口的代價變大，見風險 3。

### 2.2 合併（`TribeJoin`，新檔 `Core/TreeJoin.swift`；純函式）

| 東西 | 規則 |
|---|---|
| 地塊 | 照舊：逐塊後改的贏。比大小用的字（`words`）加上 `cost` |
| `nodes` | **聯集**。同一個鍵兩邊都有：`time` 早的贏，一樣早照內容的字比（`TripJoin.isEarlier` 的寫法）。兩台各點一次同一顆，合起來只算一次，另一台付的自動回來 |
| `swaps` | **聯集**。鍵一樣就是同一筆；同一毫秒兩台各換一筆（幾乎不會）留字小的那一筆，另一筆給的拿的都不算，物資沒少 |

- 三樣各合各的，都要過交換律、結合律、冪等。
- 合起來餘額不夠（兩台離線各花同一批物資）：跟現在蓋房子一樣，不沒收、餘額顯示 0、之後賺的先補。
- 節點在、它要的房子不在（另一台拆了、紀錄變少）：節點留著、效果照算。
- `TribeSheet.isEmpty` 要連 `tree` 一起看：沒蓋東西但點過節點的也要傳。

### 2.3 讀檔擋（一筆不對只丟那一筆；`TreeWire` 放 `Core/TreeWire.swift`，`TribeWire` 呼叫它）

- `nodes` 的鍵：`TreeKey(text)` 拆得開而且寫回去一字不差才算。拆不開的（比自己新的版本）**留著不丟、不算花費**。標籤編號 1...`Params.cloudTribeIdChars` 字，`row` 0...4。
- `parts`：過 `TribePurse.isSound`；加起來超過那一顆的原價就當沒花（節點照算點過）。時刻照 `Params.cloudTimes`、取整毫秒。
- `nodes` 最多 `TreeRule.nodesMax`（1,000）筆，多的丟最新的。
- `swaps`：鍵要是整毫秒的平常寫法、在 `Params.cloudTimes` 裡；`from` ≠ `to`、兩個編號長度都對；`got` 1...100,000；`gave == got × 2`。最多 2,000 筆，多的丟最新的。
- 地塊的 `cost`：要是整數，落在「原價打七折」到「原價」之間；不在就當沒有這一欄（用原價）。`paid` 夾在 0...`cost`。

### 2.4 匯入、清除

- 匯入：地塊照舊（使用者按「換掉」才換，`adoptHeld`）。`nodes`、`swaps` 跟現有的**合併**，不換掉：點過的不會因為匯入舊備份而消失。`TribeBook.held` 要從只拿地塊改成拿整份（`BackupTribe.plots(in:)` 旁邊加 `BackupTribe.sheet(in:)`）。
- `BackupTribe.spliced`：現在「地上是空的不插」，改成地塊與 `tree` 都空才不插；插完驗回來那一步連 `tree` 一起比。
- 清除所有資料：`TribeBook.reset` 連 `tree` 一起清（`安全標準` P5）。
- `安全標準.md` 的 S3、I8、I11、N3、N9、P5 要補這一版的寫法（規則組在回報裡列要改的字，調度的人改）。

## 3. 降價的搬家

先講現況：地塊**只存 `paid`，沒有存價錢**，價錢每次從 `TribeRule.cost(tier:)` 拿，`TribeLand.clean` 把 `paid` 夾到價錢、付滿而沒有 `doneAt` 的補上。12-23 第一棟 300 → 100 就是靠這個（`TribeRule.houseCosts` 的註解、`TribeCleanTests`）。所以這次不用寫搬家程式，改數字就會發生：

| 舊地塊 | 新價錢下變成 | 物資 |
|---|---|---|
| 第 2 棟蓋好，`paid` 900 | 蓋好，`paid` 300 | 600 回到餘額 |
| 第 3、4、5 棟蓋好（2400、4800、9600） | 蓋好（600、900、1200） | 各回 1800、3900、8400 |
| 第 3 棟工地，`paid` 500／2400 | 工地 500／600 | 不動 |
| 第 3 棟工地，`paid` 700／2400 | **直接蓋好**，`paid` 600 | 100 回到餘額 |
| 小東西、第 1 棟 | 不變 | 不變 |

- 多付的不用另外退：餘額＝累計 − `paid` 加總，`paid` 變小餘額就回來。
- 被改價蓋好的工地：`doneAt` 補 `startedAt`（現在的行為，日記會寫在動工那天）。
- 不蓋新的時刻（`marks` 不動）、不因此存檔：每台讀到同一份都算出同一個結果，不會兩台互相覆寫。之後有別的動作存檔時才寫進去。
- 舊地塊不補 `cost` 欄，沒有就是原價。
- 已經蓋了第 2 棟以上的人：前面的蓋法視為學會（1.3 的定義），不用寫進 `nodes`，不扣物資。
- 測試在 7.3。升級後餘額會一下子多很多（蓋到第 3 棟的人一條線回 2,400 份），可以一口氣點好幾顆，這是要的。

## 4. 地圖怎麼收

### 4.1 首頁換回部落（`git show fc60e84:<路徑>` 撈）

| 要撈回來的 | 從哪 | 現在的樣子 |
|---|---|---|
| `HomeTribeBack`（待機後面的整頁部落） | `fc60e84` 的 `Screens/HomeTribe.swift` | 已刪 |
| `TribeEraChip`（時代鈕，點了開日記） | 同上 | 已刪 |
| `HomeIdle` 的 `controls`（開始鈕那排＋`TribeStockRow`，框送給 `TribeSkylineKey`） | `fc60e84` 的 `Screens/HomeIdle.swift` | 換成 `HomeDock` |
| `Screens/TribeGainCard.swift`（休息卡：這趟換到什麼） | `fc60e84` | 整檔已刪 |
| `HomeScreen.content` 待機那段掛 `HomeTribeBack` | `fc60e84` 的 `Screens/HomeScreen.swift` | 掛 `HomeLand`（約 79 行） |

- 撈回來的是骨架，字要用現在的（`fc60e84` 之後才把「番茄」全換成「趟」、app 改名、合支援對話）。**不准整檔蓋回去**，逐段搬。
- 休息頁留現在的 `HomeRest`／`HomeRestStack`（12-23 修過最大字級），只把 `TripRestCard` 換成 `TribeGainCard`。
- 不再掛的：`HomeLand`、`HomeDock`、`HomeLandPills`、`HomeTrip`（整個 modifier）、`TripPanelHost`、整頁部落的「用物資」鈕與 `openCamp`、`TribeMenu` 裡的 `TribeCraftMenu`、`TribePlotSheet` 的 `TribeCraftBody`、`TribeYard.addTrip`／`addGuests`、`HomeTribeDawn` 的 `trek` 與 `leavingAt`（村民不出門了，傳 nil）、開始計時時記出門的那一步（`AppModel.sendOff`，由 `TripWatch` 叫；掛在哪沒確認，動工時 grep）。
- `TribeDesk.refresh` 不再算出門那一份，`desk.trips` 永遠是 nil；`greet` 直接用 `WordsTribeUI.gainFull`。

### 4.2 部落的算法不再吃地圖

- 掛著的程式一律不傳 `trip`。`Tribe.snapshot`、`TribeLand.stocks`、`TribeBook.start／give／clear` 的 `trip:` 參數**這一批留著**（有預設值、沒人傳），因為沒掛的地圖檔還在編、還在叫；下一批跟地圖檔一起刪。
- `Tribe.snapshot` 新增兩個有預設值的參數：`tree: TreeLog = TreeLog()`、`hauled: [String: Int] = [:]`。
- **以前地圖多搬回來的物資照留**：現在餘額裡有 `trip.hauled`，不吃 `trip` 會少掉。規則組加 `Trip.hauled(_ state: AppState, sheet: TripSheet, plots: [Int: TribePlot]) -> [String: Int]`，算法照現在 `Trip.snapshot` 的 `hauled` 那一欄；`TribeDesk.refresh` 拿 `TripBook.sheet` 算了傳進去。能不能不經過整份 `TripNow` 單獨算沒確認，做不到就整份算、只取這一欄。
- **花在據點、招待、乾糧的全部退回**：`buys` 的花費只有傳 `trip` 才會扣，不傳就等於退了，不用動存檔。
- **九種 `craft-*` 建築自動拆掉、全退**：`TribeLand.cost(_:tier:)` 對 `craft-` 開頭的回 nil，`TribeLand.clean` 就會丟掉那一塊；它的花費是 `parts`，丟掉就回到各自的標籤。那塊地的時刻留著（別台跟著拿掉）。`CraftKind`、`TribeLand.crafts` 等型別與函式留著給沒掛的檔編。
- `TribeSnapshot.craftOffers` 欄位留著、永遠是空的。
- 出門紀錄：`TripBook` 照樣接在 `AppModel`（`attach`），`trips.v1.json`、備份、iCloud 照讀照帶，不再寫新的一趟。

### 4.3 地圖的檔這一批刪不刪：**不掛、不刪，下一批刪**

理由：(1) 本機編不了，CI 一輪 25 分鐘，這一批已經同時改價錢、加存檔欄位、加一整頁；再刪 60 幾個檔與它們的測試，紅了分不出是哪一邊。(2) 多搬回來的物資還要靠它算。(3) 多米還沒在真機上確認不要地圖。
下一批刪之前要先把 4.2 的 `hauled` 凍結成擺法檔裡的一欄（各標籤取最大的合併），才拔得掉。

下一批的清單（現在都不動）：`Core/Land*`、`Core/Trip*`、`Core/Mix*`、`Core/Craft*`、`Core/GuestList.swift`、`Core/TribeLandCraft.swift`、`Core/TribePurse.swift`（`TreeWire` 還在用就留）；`App/TripBook*`、`TripFile`、`TripSaved`、`TripWatch`、`BackupTrips`、`CloudLink+Trip`、`AppModel+Trip`（存檔這幾個要不要留著讀另外決定）；`Screens/Land*`、`Mix*`、`Trip*`、`HomeLand`、`HomeDock`、`HomeTrip`、`SpendSheet`、`ThingsPage`、`TribeDeskSpend`；`UI/Land*`、`PixelArtCrafts*`、`PixelArtGoodies*`、`PixelArtFinds*`、`PixelArtKeeps`、`PixelArtMixes*`、`PixelArtPlaces`、`PixelArtTrek`、`PixelArtTrips`、`PixelAsk`、`PixelCraftIcon`、`PixelGuests`、`PixelOutingPaint`、`PixelTrek`、`PixelTripIcon`、`TribeCraftParts`；`Design/WordsLand*`、`WordsMix*`、`WordsTrip*`、`WordsGuest`、`WordsSpend`、`TokensLand`、`TokensTrip`、`TokensTribeTrip`；對應的測試與 `scripts/check_trips.py`、`land_*.py`。`LandPill` 定義在 `HomeLand.swift`，這一批還在用，刪檔前先搬走。

## 5. 畫面

### 5.1 入口

| 哪裡 | 做什麼 |
|---|---|
| 首頁待機 | 左上時代鈕（開日記）。**右上「科技樹」膠囊**（`LandPill` 的樣子）。有點得起的節點時後面帶一個數字，不是紅色、不閃、不震（代決 9） |
| 首頁休息 | 右上「科技樹」；休息卡點了開整頁部落（照 `fc60e84`） |
| 整頁部落 `TribeScreen` | 上面那排加「科技樹」；「用物資」那顆大鈕拿掉。有「以物易物」時物資列旁多一顆「換物資」 |
| 空地清單 `TribeMenu` | 下一棟還不會蓋、而且上一棟蓋好了：多一列「水井｜要先學會蓋法，穀子 50 份」，右邊膠囊「看樹」，點了開樹頁、停在那一顆。排在蓋得起的後面 |
| 蓋好的房子 `TribeDoneBody` | 加一行「它開出了：引水、祈雨、倉庫的蓋法」，一顆鈕「去樹上看」（停在那一排的技術）。小東西沒有 |
| 計時中、鈴響 | 沒有入口；開著的樹頁、選地模式跟著收（`HomeTribe.closeAll`） |

### 5.2 樹頁 `TreeScreen`（整頁，`fullScreenCover`；首頁與整頁部落各掛一個，不掛在同一個 View 上）

- 最上面：「‹ 部落」、標題「科技樹」、這條線的餘額「穀子 120」。
- 分頁列：一個標籤一顆（標籤色方塊、**標籤名**、小字「3/15」），最後一顆「合」（「0/3」）。有點得起的節點時右上一個小圓點。超過一排寬就左右捲。停在上次看的那一頁；第一次開停在現在選著的標籤。
- 分頁下一行小字：「用「工作」專注換石頭」｜「鍛造之神」。
- 格子：3 欄 5 排不捲。欄頭「技術｜房子｜祭典」。中間由上往下是五棟。
- 連線：房子往下一棟、房子往左右各一條。點亮的是實線；還沒的是虛線，那一排的房子蓋好了用金色、還沒用灰色。形狀與顏色都分。讀屏略過。
- 節點：圖示方塊＋名字＋一行小字。

| 狀態 | 方塊 | 小字 |
|---|---|---|
| `locked`，下一步就輪到 | 灰底灰框，圖是灰的 | 「50 份」 |
| `locked`，更後面 | 灰底，圖換成「?」，**名字照寫** | 「50 份」 |
| `open` | 金框淺金底；付得起的慢慢脈動（減少動態時不動） | 「50 份」 |
| `learned`／`site` | 白底、主題色框 | 「會蓋了」／「蓋到 40%」 |
| `built`／`done` | 標籤色底、右下一個勾 | 「蓋好了」／「學會了」 |
| 選著的 | 外面多一圈 | |

「更後面」＝主幹：上一棟也還 `locked`；分支：同一排的房子還 `locked` 或 `open`。

- 說明卡（最下面，固定高度）：名字、欄別、一句用處（房子寫「蓋好之後開出：…。蓋要 300 份穀子。」）、「穀子 120／50」、一顆鈕。沒選時寫「點一顆看看。金框的是現在可以點的。灰的要先把旁邊或上面那一棟蓋好。」

| 鈕的三種樣子 | 字 |
|---|---|
| 可以按 | 「學會蓋法（50 份）」「學會（120 份）」「去部落選一塊地蓋」「回部落送物資」 |
| 還不夠（灰） | 「還差 30 份」。**不用紅字、不掛牌子** |
| 還不能或做完了（灰） | 「要先蓋好 水井」「先把這條線的工地蓋完」「蓋好了」「學會了」 |

- 「合」那一頁：三顆排中間一欄；小字「穀子 100＋石頭 100」；卡片寫兩種各有多少。上面一行「兩位神各蓋到第二棟，這裡才會開」。
- 點亮那一下：節點上色、線變實線、輕震一次、村民拜（`TribeDesk` 的 `worship`：一般的節點前兩個人，「合」全部的人）、最上面一句話（「學會蓋水井了，回部落選地」「學會引水：大地的房子便宜一成」）。
- 換物資半頁（`SheetCard`）：先選要給的，再選要拿的，一次 10 份；不夠的那幾列按不下去。

### 5.3 從樹回部落選地

- 卡片按「去部落選一塊地蓋」：樹頁收掉，進選地模式（`TreeDesk.planting: TreeNode?`）。從首頁待機開的樹，就在首頁的部落選；從休息或整頁部落開的，在整頁部落選（休息時樹頁收好了才開整頁部落，照現在 `HomeTrip.wholeHost` 用 `onDismiss` 接的寫法）。
- 選地模式：空地的「＋」變金色；最上面一條不會自己消失的字「點一塊空地，蓋水井」，旁邊「取消」；點空地就動工（跟清單選同一條路 `TribeDesk.start`）；點到有東西的地不做事。
- 搬家（1.8）用同一個模式：蓋好的房子半頁按「搬到別塊地」→「點一塊空地，把水井搬過去」。

### 5.4 祭典的畫面（22 種，這一批全做）

原型 22 種都畫了。30 顆祭典全部買得到，少畫一種就是付了物資沒東西看，所以不延後；做法照原型的簡單版（幾個像素的點與線），精修留下一批。

| 畫在哪 | 哪幾種 |
|---|---|
| 天空 | `stars`、`meteor`、`aurora`、`clouds`、`birds`、`kite`、`rainbow` |
| 整個畫面 | `rain`（偶爾一陣）、`petals` |
| 地上 | `flowers`、`fireflies`、`sparks`、`flags`、`lanterns`、`bonfire`（營火變大） |
| 房子上 | `smoke`、`glow`（只有點過的那幾條線蓋好的大房子） |
| 村民 | `cheer`、`dance`（不時用舉手那一格）、`visitors`（多兩個人慢慢走）、`runner`（一個人跑得快） |
| 蓋好那一下 | `fireworks` |

- `PixelField` 加 `var shows: [TreeShow: [String]] = [:]`（值是標籤編號，`smoke`、`glow` 用）。
- 會動的照時間算（`TimelineView` 的時刻），不存狀態。`paused`、減少動態、計時中後面那個場景：只畫不動的那一格，`rain`、`meteor`、`petals`、`fireworks` 不畫。
- `visitors`、`runner` 不算進村民數，也不朝天空拜。

### 5.5 圖示

- 房子 30 顆：用現有的 `PixelIcon(god:tier:color:built:size:)`。
- 技術、祭典、合 63 顆：**這一批先用名字的第一個字**放在方塊裡，照原型。理由：多米是看著字說好玩的；63 張新圖要畫、要看兩輪，是這一批最大的一塊工，而且不擋玩法。下一批再畫（代決 10）。

### 5.6 深色、最大字級、讀屏

- 樹頁的顏色全部走 `Tokens`（新檔 `Design/TokensTree.swift`，金框是一組淺深兩個值）。狀態不只靠顏色：有勾、有「?」、有小字。
- 格子不捲，字級上限 `accessibility1`（跟首頁、整頁部落同一個做法）；說明卡不設上限，字太多卡片自己長高、格子讓位。
- 讀屏：節點念「水井，房子，可以學，50 份，穀子有 120」；分頁念「工作，點亮 3 顆，共 15 顆，有可以點的」；順序一排一排，每排先房子、再技術、祭典。點亮的那句話用 `TribeDesk.say`（會念）。選地模式的那條字進去時念一次。
- 天空上的字（首頁的大時間）在 `rainbow`、`aurora`、`clouds` 後面要看得清楚：截圖走查要看。

## 6. 用字（畫面檔不准寫死字）

- 新檔 `Design/WordsTree.swift`（樹頁、說明卡、選地、換物資的句子）與 `Design/WordsTreeNodes.swift`（60 顆技術與祭典、3 顆合的名字與那一句）。房子與小東西的名字用現有的 `WordsTribe.buildingName`、`smallName`。
- 效果句子裡的神名用 `WordsTribe.godName`、標籤名用實際的名字（「用「工作」專注，每趟多 3 份」）。
- **「番茄」一律寫「趟」**：`logic.js` 的句子是原型的說法，app 12-23 已經全換掉（`Words.keepThis`「收下這趟」）。
- `WordsTribeUI` 要加：空地清單「要先學會蓋法」「看樹」、蓋好的「它開出了：…」「去樹上看」、「搬到別塊地」、拆不掉時那一句、選地那一條、`gain` 帶加成的寫法（「石頭 +38（多的 13 份是技術給的）」）。
- `WordsTribeUI.madeOf` 現在用份數換算成專注時間（「專注 5 小時換來的」），有折扣、有加成之後不準：改成只寫「270 份穀子蓋的」。
- `UpdateNotice/WhatsNewNotes.swift` 的 `"1.1.0"` 四條要重寫（現在講的是 12-22 的部落；地圖沒上過架，不用提）。草稿由畫面的人寫，先讀 `~/.claude/skills/domi-longform-to-notion/references/anti-ai-voice.md`。
- `WordsFull.fullLand`、`fullLandNote` 與 `Words.appName`：12-24 定了，照 11.3 改。
- 名字不能撞：90 顆加 3 顆互不重複，也不跟現有的房子、小東西重複（「石屋」這種）；測試擋。

## 7. 測試

### 7.1 規則（`TreeRuleTests`、`TreeGainTests`、`TreeMoveTests`，改 `TribeRuleTests`、`TribeLandTests`、`TribeMoveTests`、`TribeGainTests`）

1. 六位神 × 三欄 × 五排的狀態，對 `logic.js`：新檔 `DouzhangTests/TreeAnswers.swift` 放幾組從 `logic.js` 跑出來的局面（調度的人用 node 產生，測試照抄答案）。
2. 價錢表每一格；折扣 10、15、20、25 的房子價錢；折扣夾在 30；學蓋法半價不疊；小東西 30。
3. 動工記下當時的價錢；之後學到折扣，那一棟的 `cost` 不變。
4. 還沒學會不能動工（`.notOffered`）；地上有後面的房子視為學會。
5. 「合」：兩邊第 2 棟蓋好才開；一邊不夠不扣任何一邊；慶典挑餘額最多的自訂標籤；沒有自訂標籤就不開。
6. 加成：學會之前的趟不補；不到 10 分鐘、超過每日上限的沒有；一天只有第一趟有資格的拿每天那一份；兩個自訂標籤都學「炊煙」只算一次；刪掉第一趟，第二趟接手。
7. 換物資：2 換 1、不夠不動、滿 2,000 筆回 `.full`、餘額算得對。
8. 拆：開出的東西點過 → `.rooted`；沒點過照舊全退；工地隨時可以放棄。搬：到空地、不扣物資、兩塊地都蓋時刻。
9. 每條線照順序玩到底，花掉的加起來是 5,420（沒有折扣時）；餘額從頭到尾不是負的。
10. 刪掉的標籤：節點留著、對整個部落的效果照算、沒有那一頁。

### 7.2 存檔與合併（`TreeWireTests`、`TreeJoinTests`，改 `TribeWireTests`、`TribeJoinLawsTests`、`TribeBookTests`、`TribeBookShareTests`、`BackupTribeTests`、`CloudTribeTests`）

1. `nodes`、`swaps` 合併的交換律、結合律、冪等（隨機 200 組）。
2. 兩台各點同一顆：只算一次，早的贏，另一台的物資回來。
3. 來回一樣（寫出去再讀回來）；1、2 讀得進；4 不讀；3 的檔丟給「只認到 2」的判斷整檔不讀。
4. 壞檔逐筆跳過；不認得的鍵留著、不算、再寫出去還在；`parts` 太多當沒花；`gave ≠ got × 2` 的不算。
5. 備份來回帶著 `nodes`、`swaps`；匯入舊備份，現有的節點留著。
6. 沒蓋東西但點過節點的也會上傳。清除之後全空。
7. 2,000 筆換物資＋1,000 顆節點的檔在 512 KB 內，重算在 0.5 秒內。

### 7.3 降價與退地圖（`TribeCleanTests`、新檔 `TreeMoveInTests`）

1. 第 3 節那張表每一列，餘額對。
2. 同一份舊檔清兩次結果一樣；兩台各自清再合併，結果一樣。
3. `craft-*` 的地塊被丟掉，`parts` 的物資回到各自的標籤；`buys` 的花費不扣；以前搬回來的還在餘額裡。
4. 掛著的路（`TribeDesk.refresh`）算出來的餘額不扣 `buys`。
5. 一份 1.1.0 (123) 的完整存檔（`make_state.py` 加一個情境：有地圖建築、據點、招待、第 3 棟蓋好）讀進來：不當、餘額不是負的、房子都在。

### 7.4 畫面與字（`TreeDeskTests`、`TreeWordsTests`、`PixelShowTests`，改 `TribeDeskTests`、`TribeUIWordsTests`、`HomeIdleSplitTests`、`PixelFieldTests`、`PixelFolkTests`）

- 93 個名字都有字、互不重複、沒有禁用字；每個 `TreeShow` 都有畫法；沒有 `shows` 時場景跟現在一模一樣（既有測試答案不改）。
- 截圖走查（`scripts/screens.sh`、`LaunchOptions` 加 `tree-` 開頭的頁名）：

| 名字 | 情境 |
|---|---|
| `tree-first` | 第一天、第一棟剛蓋好：兩顆金框、下一棟的蓋法 |
| `tree-mid` | 一條線到第 3 排，有工地、有還不夠的 |
| `tree-mid-dark`、`tree-mid-big` | 同上，深色、最大字級 |
| `tree-join` | 「合」那一頁，一顆開了 |
| `tree-card-short` | 選一顆還差幾份的 |
| `tribe-menu-learn` | 空地清單有「要先學會」那一列 |
| `tribe-done-opened` | 蓋好的房子寫它開出什麼 |
| `tribe-planting` | 選地模式 |
| `tribe-shows`、`tribe-shows-dark` | 祭典全部點過的部落 |
| `home-idle-tree`、`home-rest-tree` | 首頁兩態，右上有科技樹 |
| `swap-sheet` | 換物資半頁 |

## 8. 檔案分工（每個檔只屬於一個人；路徑從 `ios-native/` 算起）

| 人 | 新增 | 修改 |
|---|---|---|
| **甲 規則與存檔** | `Douzhang/Core/TreeTypes.swift`、`TreeRule.swift`、`TreeTable.swift`、`TreeState.swift`、`TreeGain.swift`、`TreeMoves.swift`、`TreeJoin.swift`、`TreeWire.swift`；7.1–7.3 的測試；`TreeAnswers.swift` | `Core/Tribe*.swift`（`TribeRule`、`Tribe`、`TribeLand*`、`TribeLandTypes`、`TribeTypes`、`TribeGain`、`TribeSheet`、`TribeWire`、`TribeJoin`、`TribeSource`）、`Core/Trip.swift`（只加 `hauled`）、`App/TribeBook*.swift`、`TribeSaved.swift`、`BackupTribe.swift`、`BackupFiles+Tribe.swift`、`Design/ParamsCloud.swift`、`scripts/make_state.py` |
| **乙 場景** | `Douzhang/UI/PixelShow.swift`、`PixelShowSky.swift`、`PixelShowGround.swift`；`Design/TokensTreeShow.swift`；`PixelShowTests` | `UI/PixelField*.swift`、`PixelFolk*.swift`、`PixelRise.swift`；`PixelFieldTests`、`PixelFolkTests` |
| **丙 樹頁與字** | `Douzhang/Screens/TreeScreen.swift`、`TreeTabs.swift`、`TreeGrid.swift`、`TreeCard.swift`、`TreeSwapSheet.swift`、`TreeDesk.swift`；`UI/TreeNodeView.swift`；`Design/WordsTree.swift`、`WordsTreeNodes.swift`、`TokensTree.swift`；`TreeDeskTests`、`TreeWordsTests` | 沒有 |
| **丁 首頁與退地圖** | `Douzhang/Screens/TribeGainCard.swift`（撈回來） | `Screens/HomeScreen`、`HomeIdle`、`HomeTribe`、`HomeRest`、`HomeTribeDawn`、`TribeScreen`、`TribeYard`、`TribeDesk`、`TribeDesk+More`、`TribeDiary`；`UI/TribePlotSheet`、`TribeParts`、`TribeStockRow`；`Design/WordsTribeUI`、`WordsTribe`、`TokensTribe`；`App/LaunchOptions.swift`、開始計時時記出門的那個接點（`App/DouzhangApp.swift:20` 的 `.modifier(TripWatch())`，拿掉這一行；`TripWatch.swift`、`AppModel+Trip.swift` 留著）；11.3 那張表的檔；`UpdateNotice/WhatsNewNotes.swift`；`scripts/screens.sh`；`TribeDeskTests`、`TribeUIWordsTests`、`HomeIdleSplitTests`、`UpdateNoticeTests` |
| **調度** | `.vibe/update-feel-1220/CC-*`、`TreeAnswers` 的產生工具 | `.vibe/HANDOFF.md`、`.vibe/安全標準.md`、合併與 commit |

跨人的名字（現在就照這個寫，不准各自改名）：

```swift
// 甲 → 丙、丁
struct TreeCell: Equatable, Identifiable {                  // 樹上的一格
    var node: TreeNode; var state: TreeState
    var cost: Int; var need: Int        // 這一顆要幾份、還差幾份（0＝付得起）
    var isFar: Bool                     // 更後面：圖換成「?」
    var share: Double?                  // 工地蓋到幾成
    var perk: TreePerk?; var show: TreeShow?
}
struct TreeLine: Equatable, Identifiable {                  // 一個標籤一頁
    var stock: TribeStock; var trunk: [TreeCell]; var tech: [TreeCell]; var rite: [TreeCell]
    var lit: Int; var isHot: Bool; var buildCosts: [Int]    // 五棟現在蓋要幾份
}
struct TreeJoinCell: Equatable, Identifiable { var kind: TreeJoinKind; var state: TreeState; var parts: [String: Int]; var need: [String: Int]; var waits: [TreeNode] }
struct TreeShot: Equatable { var lines: [TreeLine]; var joins: [TreeJoinCell]; var ready: Int; var swapRate: Int?; var shows: [TreeShow: [String]] }
struct TreeDone: Equatable { var key: TreeKey; var paid: [String: Int] }
// TribeSnapshot 加 var tree: TreeShot；TribeOffer 加 var gate: TreeNode?（有值＝要先學會，canStart 是 false）
// TribeBuilt 加 var isRooted: Bool、var opens: [TreeNode]（它開出的那幾顆）；TribeGain 加 var bonus: Int
// TribeBook：
//   func light(_ key: TreeKey, state: AppState, now: Millis) -> Result<TreeDone, TribeFail>
//   func swap(from: String, to: String, got: Int, state: AppState, now: Millis) -> Result<TreeDone, TribeFail>
//   func move(from: Int, to: Int, state: AppState, now: Millis) -> Result<TribeDone, TribeFail>
//   var tree: TreeLog { get }；TribeDeed 加 .moved

// 丙 → 丁（TribeDesk 加 let tree = TreeDesk()，TripDesk 的做法；refresh 完叫 tree.refresh(snapshot?.tree)）
@MainActor @Observable final class TreeDesk {
    var isOpen: Bool; var page: String?; var picked: TreeKey?   // 開著沒、哪一頁（標籤編號，nil＝合）、選著哪顆
    var planting: TreeNode?; var moving: Int?                   // 選地模式：要蓋哪一棟、要搬哪一塊
    func open(at key: TreeKey?); func closeAll()
}
// 乙 → 丁：PixelField.shows、PixelField.planting: Bool（空地的「＋」變金色）
// 丙 → 丁：WordsTree.pill(ready: Int)、TreeScreen()（讀 TribeDesk 與 TribeBook 的環境值）
```

要動到別人的檔：不要動，在回報裡寫「請誰改哪個檔哪一行、改成什麼」。收工前各自 grep 自己改名、刪掉的東西還有沒有人用（含測試、含沒掛的地圖檔）。

## 9. 風險與沒把握的地方

| # | 哪裡 | 會怎樣 | 怎麼避 |
|---|---|---|---|
| 1 | 節奏（`node sim.cjs`，12-23 跑的） | 新價錢下，一週 8 趟：只用一個標籤的人 26 週點亮 14 顆、蓋好 5 棟，最長 40 天沒有新東西；三個標籤 5:3:2 是 18 顆、9 棟、34 天；**五個標籤平均的人前 14 天只有 1 件事、第 11 天才蓋好第一棟、最長 80 天**；重度（一週 34 趟）55 顆、22 棟、22 天。草案的「每週至少一顆」沒達到。舊價錢是 84、40、136、45 天 | 試算只把「點亮」與「蓋好」算成一件事；空窗裡每趟還是能送物資、工地會長高。補空窗的建議（不改原型）：工地每滿四分之一村民拜一次、房子長一截（`PixelRise` 與 `TribeDesk.cheer` 現成）。價錢先照原型，真機玩兩週再調後兩排 |
| 2 | 四個人都編不了 | 介面對不上，CI 紅在編譯 | 名字照第 8 節；沒掛的地圖檔也要編得過，所以舊的 `trip:` 參數、`CraftKind` 這一批都留 |
| 3 | 手機上的擺法檔讀不懂當空的 | 以前只是房子不見（物資還在）；現在連點過的節點也不見，之後還會拿空的蓋掉自己在雲端那一份 | 照 `TripFile` 的做法補（讀不懂先另存、不傳）是對的，但那是另一塊工；這一批至少列進 `安全標準` N3，要不要一起做請調度的人決定 |
| 4 | `Trip.hauled` 單獨算 | 做不到就要每次整份重算地圖只為一個數字 | 現在本來就每次整份算，不會變慢；下一批刪檔前凍結成一欄 |
| 5 | 兩台離線各換一次物資 | 同一批物資換兩次，合起來那種餘額是 0、欠著 | 跟現在兩台各蓋一棟同一個行為；欠的之後先補，沒有憑空多 |
| 6 | 加成每次從頭算 | 多掃一輪全部的番茄 | `Tribe.hauls` 已經是這個寫法；跟 `powerByType` 併成一輪更好，由規則組決定 |
| 7 | 22 種畫面同時開 | 後期全部點過，`Canvas` 一格畫很多東西，掉格 | 每種只有幾十個點；計時中與 `paused` 只畫靜的；真機量畫格（`FrameMeter`），掉了先砍 `rain`、`petals` 的顆數 |
| 8 | 分頁很多 | 自訂標籤開十個就有十一頁 | 分頁列可以左右捲；每個自訂標籤都要自己學一輪無名線，這是現在一個標籤一條線的延伸 |
| 9 | 慶典要自訂標籤 | 只用五個預設標籤的人永遠開不了第三顆「合」 | 卡片寫清楚要哪兩棟；要不要改成別的配對見代決 5 |
| 10 | 選地模式疊三層 | 樹頁收掉、再開整頁部落，一個還沒收就開下一個會被系統丟掉 | 照 `HomeTrip.wholeHost` 的 `onDismiss` 接；截圖走查 `tribe-planting` 要從休息走一次 |
| 11 | 樹頁格子高度 | 小手機 5 排放不下 | 節點方塊最小 44 點；放不下時說明卡縮成兩行。截圖沒有 SE |
| 12 | `TribeSource`（這幾趟蓋的） | 用累計線推回去，有加成、有換物資之後對不準 | 加成算進那一趟佔的長度；換來的物資對不到趟，那一段不列。寫測試時定 |
| 13 | 升級那一刻 | 餘額一下子多很多，多米以為算錯 | 驗收 CC2 先講；新功能頁寫一條「房子降價了，多付的還你」 |

**12-24 調度的人查過的**：`TripWatch` 掛在 `App/DouzhangApp.swift:20`，只叫 `AppModel.sendOff`（`App/AppModel+Trip.swift:17`）。`hauled` 是 `Trip.snapshot` 最後才填的（`Core/Trip.swift:71`，`Tribe.hauls(state, asked: walk.hauls).byType`），要先把整趟走完才有，所以 `Trip.hauled` 就整份算、只取這一欄；出門那一刻的本事寫在那一趟裡，地圖建築被拆掉之後這個數字不該變，7.3 第 3 條要擋。
**風險 3 的決定**：這一批的第一輪不做，先讓四個人的東西編過、測過；綠了之後、打包之前補一輪（讀不懂先另存、不傳，照 `TripFile`），歸甲。

**還沒確認的**：`PixelField` 收到 `leavingAt` 而沒有 `trek` 時村民會不會照樣走出去；`TribeDiary` 有沒有畫 `TripDeed`；`.swiftlint.yml` 有沒有擋 `Tree` 開頭的名字跟既有的撞。

## 10. 代決清單（可以推翻）

1. 節點跟房子吃同一種物資，不另外發明點數（原型頁面第 1 條）。
2. 節點點了不退、不能忘掉（原型第 2 條）。
3. 拆房子：開出的東西點過就不能拆、只能搬；沒點過照舊全退；學過的不會忘（原型第 3 條的洞）。另外兩個做法：留著洞不管（拆了拿回物資，技術照用）；拆了技術與祭典先停、蓋回來恢復（等於倒退，沒選）。
4. 房子降價成 100／300／600／900／1200，其他價錢照原型（原型第 4 條）。已經多付的全部退回。
5. 「合」三顆照原型的配對；第三顆的無名那一邊收任何一個自訂標籤。
6. 對整個部落的效果，同一位神同一排只算一次（多個自訂標籤不疊）。
7. 畫面上的村民數照原型（1＋蓋好的樣數 ÷ 2＋技術給的，最多 8），不照 12-23 的「第幾棟帶幾個人」。
8. 加成要那一趟至少 10 分鐘、而且沒超過每日上限；學會之前的不補發。
9. 首頁「科技樹」膠囊帶點得起的顆數，照原型。跟 BB 規格「首頁不放數字」不一樣：原型比較新、多米玩過。不放原型那條「樹上有 2 顆點得起」的提示條。
10. 技術與祭典的圖這一批先用字，下一批再畫（原型第 6 條）。沒輪到的照樣畫，更後面的蓋成「?」、名字照寫（原型第 5 條）。
11. 祭典 22 種畫面這一批全做，簡單版。
12. 分頁上寫標籤名，不寫神名（兩個自訂標籤都是無名之神）。
13. 動工時的價錢記在地塊上，之後學到折扣不回頭退。
14. 樹的狀態跟擺法放同一份檔，版本號升 3；匯入時節點是合併、不是換掉。
15. 地圖的九種建築自動拆掉全退、花在據點／招待／乾糧的全退、以前多搬回來的物資留著。
16. 地圖的程式這一批不掛、不刪；存檔照讀照帶。
17. 換物資一次 10 份、最多記 2,000 筆。只用一個標籤的人想靠換的走完另一條線要按五百多次，嫌煩再加「一次 50 份」。
18. 不做的還是不做：等時間的研究、房子自己生產、抽獎、連續天數、付費買物資（原型第 7 條）。（2026-12-28：收下時的開包是多米後來定的，等級只會多給、不賣，看 `KK-開包規格.md`。）

## 11. 要多米決定、這份不代決的

### 11.1 收費的線（跟錢有關）

12-23 定的是「第一區免費、完整版 NT$390 含第二三區」，後台價錢還是 290。地圖沒了就沒有「區」。`WordsFull.fullLand`、`fullLandNote` 兩行與 `FullScreen` 那一列一定要改，改成什麼等你選。

| 選項 | 內容 | 要注意 |
|---|---|---|
| **A（建議）** | 樹與部落全部免費。完整版＝iCloud 同步、計時中擋 app、聚焦模式、另外六套主題、之後的背景音。付費頁拿掉地區那一列 | 最簡單，也守得住 `安全標準` F7「計時、部落不准鎖」。完整版少了一樣賣點，價錢 290 還是 390 你定 |
| B | 每條線前三排免費，第 4、5 排（鐵器、城邦那兩棟與旁邊四顆）要完整版 | 有東西可以賣；但玩到一半被擋，要改 F7，付費頁要重過閘門 4 |
| C | 房子與技術免費，祭典（只有畫面的 30 顆）要完整版 | 不擋進度；但樹上三分之一的節點是鎖的，第一天就看得到 |

建議 A，價錢你定。選 B 或 C 的話這份規格要加一節（鎖在哪、退款的人已經點過的怎麼算）。

### 11.2 app 名字

現在是「部落出門了」（`Words.appName`），村民不出門了。icon 還沒換過。改名要一起動：商店名稱與副標、icon、支援對話的 app 名、截圖。撞名都還沒查。

| 選項 | 理由 |
|---|---|
| 甲：不改 | 最省事；名字對不上玩法 |
| **乙（建議）：「部落長大了」** | 跟現在的名字同一個句型，講的是現在的玩法 |
| 丙：「專注部落」 | 搜尋「專注」找得到；比較像工具，不像遊戲 |

### 11.3 多米 12-24 定的，與要動的檔

- **收費的線：A，樹與部落全部免費。** 完整版＝iCloud 同步、計時中擋 app、聚焦模式、另外六套主題、之後的背景音。`FullFeature` 不加東西，`安全標準` F7 不用改。
- **名字：丙，「專注部落」。** 撞名用網路搜尋查過一輪，沒看到同名的 app；App Store Connect 改名那一刻才是準的。
- **價錢他還沒講。** 後台現在是 290，這一批不碰後台、不碰 `Full.storekit` 的價錢。

要動的檔（歸丁；名字那幾處照 `74692e9` 上次改名動過的同一批）：

| 檔 | 改什麼 |
|---|---|
| `Design/WordsFull.swift` | 刪 `fullLand`、`fullLandNote` |
| `Screens/FullScreen.swift` | 拿掉 `item(Words.fullLand, Words.fullLandNote)` 那一列，剩五列 |
| `Design/Words.swift` | `appName = "專注部落"` |
| `project.yml` | 兩處 `CFBundleDisplayName` |
| `DouzhangTests/Full.storekit` | `displayName`、`referenceName` 改成「專注部落完整版」，價錢不動 |
| `App/BackupFiles.swift`、`App/UpdateNoticeSetup.swift`、`UpdateNotice/UpdateNoticeConfig.swift`、`UpdateNotice/README.md` | 註解裡的舊名字 |
| `DouzhangTests/WordsOldThemeTests.swift` | 帶名字的那幾句測試照新名字過；有寫死舊名字的改掉 |

- 匯出檔名會變成「專注部落備份-日期.json」。匯入不看檔名，舊檔照樣讀得進。
- 這一批**不動**：icon、App Store 的名稱與副標、`.aso` 的上架文案與截圖。那些是送審前的事，要另外跟多米對。

## 12. 驗收

### 12.1 自動測試

第 7 節全部，加上：既有測試除了價錢相關的答案（`TribeRuleTests`、`TribeLandTests`、`TribeCleanTests`、`TribeBookTests` 裡寫著 900、2400、4800、9600 的）之外不改；地圖的測試照跑、照綠（程式沒刪）；部落關掉時不畫、不記、樹的入口不出現。

### 12.2 真機要多米看的

| 編號 | 做什麼 | 要看到 |
|---|---|---|
| CC1 | 更新後打開首頁 | 後面是部落不是地圖；右上有「科技樹」；沒有東西、看整張、用物資 |
| CC2 | 看物資列（原本蓋過第 2 棟以上） | 物資變多了（降價退的、地圖花的都回來）；房子都還在；地圖那幾棟不見了 |
| CC3 | 全新開始，收下四趟、蓋第一棟 | 100 份蓋得起；村民拜；樹上那一排亮起兩顆金框，下一棟可以學 |
| CC4 | 在樹上學下一棟，按「去部落選一塊地蓋」 | 回到部落，空地變金色，點一塊就動工 |
| CC5 | 點空地（下一棟還沒學） | 清單有「要先學會」那一列，按「看樹」停在那一顆 |
| CC6 | 物資不夠時點一顆 | 鈕是灰的，寫還差幾份，沒有紅字 |
| CC7 | 學一顆技術（便宜一成），再蓋下一棟 | 價錢真的變少；已經蓋好的不變 |
| CC8 | 學「每天第一趟多 10 份」，隔天收一趟 | 那句話寫多了 10 份；同一天第二趟沒有 |
| CC9 | 點一顆祭典 | 部落真的多了那個畫面；計時中後面的部落不會晃得讓人分心 |
| CC10 | 蓋好的房子、旁邊點過一顆之後按拆 | 不能拆，可以搬到別塊地 |
| CC11 | 兩位神都蓋到第二棟，開「合」那一頁 | 那一顆開了，兩種物資各扣 100 |
| CC12 | 學會以物易物，換一次 | 20 換 10，數字對 |
| CC13 | iPhone 與 iPad 各點一顆不同的、再各點同一顆 | 合起來都在；同一顆只扣一次 |
| CC14 | 匯出、清除、匯入 | 房子與點過的節點都回來 |
| CC15 | 深色、最大字級、讀屏各開一次樹頁 | 看得清楚、點得到、念得懂 |
| CC16 | 玩兩週 | 會不會為了點下一顆再專注一趟；哪一段覺得太久沒東西 |
