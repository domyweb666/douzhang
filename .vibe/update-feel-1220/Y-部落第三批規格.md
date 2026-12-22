# Y：部落第三批實作規格（2026-12-22）

分支 `feat-20261222-village`，worktree `E:/豆帳/.claude/worktrees/update-feel`。接在 `X-部落第二批規格.md` 後面，X、W 沒被這份改到的地方照舊。
多米 12-22 試過 1.1.0 (119) 說「好玩，做第三批」，四個方向都選了推薦的。

四件事：
1. 第四、第五個時代：鐵器 200 小時、城邦 500 小時，地面各多開一排（第 1、3 節）
2. 像素圖重畫得更精緻，繼續用程式畫（第 2 節）
3. 合 `support-chat`、填 `WhatsNewNotes.swift`（第 4 節；合併已經做完，commit 63037ce，只有 `.vibe/HANDOFF.md` 衝突）
4. 上架準備：1.0.0 (115) 作廢，改送部落版（第 5 節）

本機編不了 Swift，CI 一輪約 25 分鐘。**W 規格第 6 節的坑全部適用**：SwiftFormat `--lint`（多行集合結尾逗號、一行 ≤ 100 字）、SwiftLint `--strict`（檔 ≤ 300 行、函式 ≤ 40 行、型別 ≤ 200 行、識別字至少 3 個字、不准 force unwrap）、畫面檔不准寫死數值、字只准來自 `Words*`、`Int(Double)` 走 `TribeRule.whole`。
**每個檔只屬於一個人**，分工在第 6 節。跨人介面照這份的名字，不准各自改名。改檔只用 Edit／Write，不准用 heredoc 的 python 改檔（這台 Git Bash 會吃反斜線）。不准 commit、不准 push、不准切分支、不准 stash。

## 0. 鐵則

- 不做：抽卡、連續天數、倒退、付費買物資、排行、催促的字。
- 番茄那條線（`Core/State*.swift`、`Sync*.swift`、`Machine*.swift`）一行都不改。
- **已經存在手機與 iCloud 的擺法不能壞**：地塊編號 0...23 的意思不變（`row * 6 + col`），`tribe.v2.json`、雲端 `tribe.json`、備份檔 `tribe` 欄的格式與 `formatVersion = 1` 不變。新的兩排是編號 24...35，新的兩棟是 `tier` 4、5，都只是「多收」。
- 既有測試的答案不變，除了第 1.4 節列的（數字本來就寫著 24、3、6 的那幾條）。
- 圖全部用程式畫，不生圖檔。

## 1. 規則層：兩個新時代

### 1.1 數字

| 項目 | 現在 | 改成 |
|---|---|---|
| `TribeEra` | stone, farming, bronze | 後面加 `iron`、`city`（rawValue 3、4） |
| `TribeRule.eraHours` | [0, 20, 80] | [0, 20, 80, 200, 500] |
| `TribeRule.gridRows` | 4 | 6（`plotCount` 自然變 36） |
| `TribeRule.rowsAtEra` | [2, 3, 4] | [2, 3, 4, 5, 6] |
| `TribeRule.houseCosts` | [300, 900, 2400] | [300, 900, 2400, 4800, 9600]（`tiers` 自然變 5） |
| `TribeRule.folkMax` | 6 | 8 |

- 第 4、5 棟不看時代，只看那條線的順序（跟第 1–3 棟同一條規則）。
- `TribeRule.eraOpening(row:)` 找不到時回最後一個時代（現在寫死 `.bronze`，改 `TribeEra.allCases.last ?? .stone`）。
- 註解裡寫「0...23」「1...3」「24 塊」的一併改掉。

### 1.2 畫面上排幾排（新）

地面的高度不變（`fieldRows` 104 格），所以排數變多時一排變矮。不是每個人都看到六排：

```swift
extension TribeRule {
    /// 畫面最少排幾排（還沒到青銅的人看到的跟以前一樣）
    static let shownRowsMin = 4
    /// 這個時代畫面上排幾排：開了的那幾排再多一排（下一個時代要開的），至少 shownRowsMin、最多 gridRows
    static func shownRows(_ era: TribeEra) -> Int   // 石器 4、農耕 4、青銅 5、鐵器 6、城邦 6
}

extension TribeLand {
    /// 畫面真的要排幾排：shownRows(era)，但有東西的地塊一定要排得到
    /// （別台同步來的擺法先到、番茄後到時，時代還沒跟上）
    static func shownRows(era: TribeEra, plots: [TribePlotState]) -> Int
}
```

`TribeLand.shownRows`：`max(TribeRule.shownRows(era), 最後一塊 .site／.done 所在的排 + 1)`，夾在 `shownRowsMin...gridRows`。放 `Core/TribeLand.swift`（那個檔 182 行；會超過就放新檔 `Core/TribeLandRows.swift`）。

### 1.3 讀檔

- `TribeWire`、`TribeJoin.settled`、`TribeLand.clean`、`TribeBook` 都是拿 `TribeRule.plotCount` 與 `TribeRule.cost(tier:)` 當範圍，數字改了自然跟著收 0...35、tier 0...5。**逐一確認沒有哪裡寫死 24 或 3**。
- 舊版（TestFlight 1.1.0 (119) 以前）讀到編號 24 以上或 tier 4、5 的地塊會「那一塊連時刻跳過」，自己那份不受影響、也不會把別台那幾塊刪掉（每台只寫自己的檔）。這是可以接受的：那些版本沒上架過。
- `TribeUpgrade.plots(fromBuiltAt:)`：v1 檔一條線最多 3 棟。把 `prefix(TribeRule.tiers)` 改成寫死的舊上限 `TribeUpgrade.oldTiers = 3`，壞檔才不會憑空多出第 4、5 棟。

### 1.4 測試（規則層的人）

改既有的：`TribeRuleTests`（時代界線加 200／500、`openRows`、`eraOpening`、`cost(tier: 4／5)`、`cost(tier: 6)` 是 nil、`folk` 上限 8）、`TribeLandTests`、`TribeMoveTests`、`TribeWireTests`（鍵 `"24"` 現在要收、`"36"` 不收；`tier 4` 要收、`tier 6` 不收）、`TribeUpgradeTests`（v1 給 5 筆也只放 3 棟）、`TribeJoin*Tests` 裡寫死 24 的。

新加：
1. 200 小時整到鐵器、500 小時整到城邦、499.9 還是鐵器；`hoursToNext(.city)` 是 nil。
2. `shownRows`：五個時代是 4、4、5、6、6。
3. `TribeLand.shownRows`：石器但第 5 排有蓋好的 → 5；第 6 排有工地 → 6；只有 locked／empty → 照時代。
4. 鐵器時代第 5 排（編號 24...29）可以動工、第 6 排回 `.locked(.city)`；城邦第 6 排可以動工。
5. 一條線蓋完 3 棟之後 offers 出現第 4 棟（4800 份），再來第 5 棟（9600 份），蓋完 5 棟只剩小東西。
6. **舊存檔不壞**：一份只有 0...23 的 `TribeSheet` 過 `TribeWire.text → sheet` 來回一樣；跟一份有 24...35 的合併後兩邊都在。
7. `TribeGain.era`：跨過 200 小時那顆帶 `.iron`。

## 2. 像素圖重畫

### 2.1 怎樣算「更精緻」

現在的圖是平塗、沒有外框、大多兩個色階（總覽見 `python .vibe/update-feel-1220/Y-工具/sprite_sheet.py out.png`）。重畫的標準：

- **外框**：每樣東西外緣一圈深色（墨色 `k` 或那個材質的深色），落地那一排可以不框。
- **三個色階**：亮面、本色、暗面。光從左上來，右邊與下面暗。
- **材質看得出來**：石頭有縫、木頭有紋、稻草有層、瓦有一排一排、金屬有一點高光。
- **每棟有一個會讓人多看一眼的細節**：窗裡的光、門口的東西、煙、旗、晾的東西。
- 每棟一定要有標籤色 `T`（屋頂、旗、布、繩其中一樣），`t` 是它的暗面。
- 輪廓要一眼分得出是哪一棟：同一條線五棟由小到大、由簡到繁；不同線的同一階不能撞形狀。
- 深色外觀色盤是另一組值，圖是同一張：畫完用 `--dark` 也看一次。

畫完**一定要**跑 `sprite_sheet.py` 存 PNG，用 Read 親眼看，不好看就改，至少看兩輪。

### 2.2 尺寸

`Tokens.TribeArt.spriteSide`（16）拿掉，換成：

```swift
/// 一樣東西最多幾格寬、幾格高
static let spriteWide = 18
static let spriteTall = 20
```

| 種類 | 寬上限 | 高上限 |
|---|---|---|
| 小東西（tier 0） | 16 | 12 |
| 第 1–3 棟 | 18 | 16 |
| 第 4 棟 | 18 | 18 |
| 第 5 棟 | 18 | 20 |
| 村民 | 8（四格姿勢同寬） | 走 10、舉手 12、彎腰 7（跟現在一樣，`PixelFolk` 靠腳對齊） |
| 精怪 | 14 | 12（兩格動作同寬同高） |
| 儀式（樹洞、守門人） | 16 | 16 |
| 地平線上的東西（樹、塔、山） | 不限，但 ≤ 40 寬 | ≤ 24 |
| 鋪滿的那一條（tile） | 8–16 | ≤ 10 |
| 太陽 | ≤ 12 | ≤ 12 |

地塊 19 格寬，所以 18 是極限。城邦時代一排只有 13 格高（第 3 節），高的房子會蓋到後面那一排的下緣，這是要的（有前後）。

### 2.3 色盤（美術二的人加進 `TokensTribeArt.swift`，值照這張表）

原有的 23 個字不改值、不改意思。新加 13 個：

| 字 | 意思 | 淺色 | 深色 |
|---|---|---|---|
| `i` | 鐵、淺 | 9AA7B4 | 7F8B97 |
| `I` | 鐵、深 | 5C6975 | 4A5560 |
| `a` | 白石、淺 | F1ECE0 | CFCABF |
| `A` | 白石、暗 | CFC6B4 | A8A092 |
| `e` | 瓦、淺 | C96F4A | A85C3D |
| `E` | 瓦、深 | 9A4E33 | 7E402A |
| `q` | 水、淺 | 6FC3D8 | 5AA0B2 |
| `Q` | 水、深 | 3F93B0 | 337A93 |
| `d` | 金 | F2C14E | CFA542 |
| `M` | 青銅、深 | 9A6C2E | 805A26 |
| `h` | 頭髮、棕 | 6B4A32 | 573C28 |
| `S` | 皮膚、暗 | D9A87C | B58C67 |
| `R` | 深紅（固定的旗、不跟標籤色） | B8342C | 982B25 |

兩位美術都只能用這 36 個字加 `.`。真的不夠用，跟調度說，不要自己加。

### 2.4 建築：每條線五棟

| 神（標籤） | 第 1 棟 | 第 2 棟 | 第 3 棟 | 第 4 棟（新） | 第 5 棟（新） |
|---|---|---|---|---|---|
| forge 鍛造（工作） | 石斧 `axe` | 窯 `kiln` | 工坊 `workshop` | 鐵匠鋪 `smithy` | 大熔爐 `foundry` |
| wisdom 智慧（閱讀） | 壁畫 `mural` | 結繩記事 `knots` | 文字石板 `tablet` | 抄書房 `scriptorium` | 圖書館 `library` |
| stars 星辰（學習） | 曆法石 `sunstone` | 算數板 `abacus` | 觀星台 `observatory` | 渾天儀 `armillary` | 天文塔 `skytower` |
| strength 力量（運動） | 狩獵場 `range` | 馬廄 `stable` | 競技場 `arena` | 武器庫 `armory` | 凱旋門 `arch` |
| earth 大地（一般） | 農田 `field` | 水井 `well` | 倉庫 `barn` | 水車磨坊 `mill` | 市集 `market` |
| nameless 無名（自訂） | 小屋 `hut` | 長屋 `longhouse` | 石屋 `stonehouse` | 瓦房 `tilehouse` | 塔樓 `tower` |

- enum 名字不變：`PixelArtForge`、`PixelArtWisdom`、`PixelArtStars`、`PixelArtStrength`、`PixelArtEarth`、`PixelArtNameless`；static 名字照上表。
- 30 棟全部重畫（舊的 18 棟照 2.1 的標準重畫，題材不變）。
- 一個檔 ≤ 300 行：現在兩個檔（`PixelArtBuildingsA.swift` 放 forge、wisdom、stars；`B` 放 strength、earth、nameless），30 棟放不下。改成六個檔，一位神一個：`PixelArtForge.swift`、`PixelArtWisdom.swift`、`PixelArtStars.swift`、`PixelArtStrength.swift`、`PixelArtEarth.swift`、`PixelArtNameless.swift`，刪掉 `PixelArtBuildingsA.swift`、`PixelArtBuildingsB.swift`（專案檔由 XcodeGen 從資料夾產生，不用改別的）。
- 每個 enum 加 `static let all: [PixelSprite]`（照第 1 到第 5 棟的順序）。

### 2.5 其他的圖（美術二）

全部重畫，名字不變的照舊名：

- **小東西**：`PixelArtScenery.wheat`（麥田）、`PixelArtScenery.rock`（石堆）、`PixelArtSmalls.totem`、`woodpile`、`tent`、`pot`、`spark`。
- **村民**：四種長相（現在兩種），每種四格：走路兩格（兩腳交替）、舉手、彎腰。
  - `PixelArtSpirits.villager`、`farmer` 留著（當第 0、1 種的走路第一格）；新檔 `PixelArtFolk.swift` 放其餘的：`villagerStep`、`farmerStep`、第 2 種 `smith`（鐵匠：圍裙）、第 3 種 `scholar`（長袍）各自的 walk／step／raise／bow。`PixelArtPoses` 現有的四張重畫。
  - 第 2、3 種只在鐵器、城邦出現：見下面 `PixelArt.folk`。
- **精怪**：`chatter`、`knocker` 重畫，各加一格動作 `chatterAlt`（拍翅）、`knockerAlt`（舉手敲）；儀式 `hollow`、`gatekeeper` 重畫。
- **場景**：`tree`、`bareTree`、`campfire`、`campfireAlt`、`fence`、`wall`、`flag`、`standard`、`sun`、`cloud` 重畫。新加：
  - 鐵器：`palisade`（鋪滿的木柵，尖頭）、`watchtower`（瞭望塔）、`mountain`（遠山，寬一點）、`pine`（松樹）、`anvil`（右下角：鐵砧）、`anvilAlt`（敲出火星）
  - 城邦：`rampart`（鋪滿的城牆，有垛口）、`gatehouse`（城樓）、`spire`（尖塔帶旗）、`cypress`（柏樹）、`fountain`、`fountainAlt`（右下角：噴泉兩格）
- **佈景**：`PixelArtScenery.decors` 加 `.iron`、`.city` 兩組（`PixelDecor`）。`villagers` 欄位鐵器與城邦放四種。
- **天地的顏色**：`Tokens.TribeArt.looks` 加 `ironLook`、`cityLook`，建議值（可以調，先求天空上的主題色字看得清楚，亮度跟前三個時代同一級）：

| 時代 | sky | haze | dawnSky | dawnHaze | ground | ridge | speck（寬） |
|---|---|---|---|---|---|---|---|
| 鐵器 | B8C4E8／1E2440 | D6DCF2／2C3458 | DCC0C4／1A1E34 | ECD2CC／2A2E4A | 8FB07A／38503A | 76965F／2C402E | 6F7F86／55606A（2） |
| 城邦 | 9FD4F5／18284A | D4ECFA／28406A | E6CBBE／162038 | F2DCC8／263252 | D9CDB0／4E4A40 | BDB092／3E3A32 | C4B694／605A4C（4） |

  鐵器：偏冷的天、深一點的草地、地上是鐵渣碎石。城邦：晴空、石板廣場（地面是米色石板，小點是石板縫）。

### 2.6 總表 `PixelArt.swift`（美術二）

```swift
/// 每位神五棟
static let buildings: [TribeGod: [PixelSprite]] = [
    .forge: PixelArtForge.all, .wisdom: PixelArtWisdom.all, .stars: PixelArtStars.all,
    .strength: PixelArtStrength.all, .earth: PixelArtEarth.all, .nameless: PixelArtNameless.all,
]
static let homes = PixelArtNameless.all

/// 第幾個村民、什麼姿勢。looks 是這個時代有幾種長相（石器 1、農耕與青銅 2、鐵器與城邦 4）
/// step＝走路的第二格（另一隻腳）；舉手、彎腰不看它
static func folk(_ index: Int, pose: PixelPose, step: Bool = false, looks: Int = 2) -> PixelSprite

/// 精怪。step＝另一格動作；兩格同寬同高
static func spirit(_ kind: TribeSpiritKind, step: Bool = false) -> PixelSprite?

/// 這個時代村民有幾種長相
static func folkLooks(_ era: TribeEra) -> Int
```

- `folk`：`index % max(1, min(looks, 4))` 決定長相。`looks: 2` 時跟現在一樣（雙數 villager、單數 farmer）。
- `PixelArt.all` 要含全部新圖（測試逐張查）。
- `building(_:tier:)`、`thing(_:tier:)` 的簽名不變；註解的「1 到 3」改掉。

### 2.7 測試（美術二改 `PixelArtTests.swift`）

- 尺寸：每張圖寬 ≤ `spriteWide`、高 ≤ `spriteTall` 的檢查只套在「地塊上的東西」（30 棟＋6 樣小東西）；另外查 2.2 那張表的分級（第 1–3 棟 ≤ 16 高、第 4 棟 ≤ 18、小東西 ≤ 12 高）。全部的圖都查每行一樣寬、字在色盤裡。
- 「六位神各五棟三十棟都不一樣」；每棟都帶標籤色；`building(.forge, tier: 9)` 回 `foundry`。
- 五個時代都有佈景與天地的顏色。
- `folk`：`looks: 4` 時四個人四張不同的圖；同一個人 walk 與 step 不同張、同寬同高；每種長相的 raise 是 12 高、bow 是 7 高、寬都是 8。
- 精怪兩格同寬同高、不同張。
- 新色盤 13 個字都在。

## 3. 場景：地面排五排、六排

`fieldRows`（104）、`plotWide`（19）、`plotTop`、`frontFoot` 不變，地面要的高度不變。排數由 `PixelField` 自己算：`TribeLand.shownRows(era: era, plots: plots)`，畫面的人不用傳。

### 3.1 格子 `PixelFieldGrid`（場景的人）

```swift
init(size: CGSize, horizonY: CGFloat, displayScale: CGFloat, rows: Int = TribeRule.shownRowsMin)

/// 畫面上排幾排（夾在 shownRowsMin...gridRows）
let rows: Int
/// 一排幾格高：4 排 20、5 排 16、6 排 13
var pitch: Int   // min(Art.plotTall, Art.plotsTall / rows)
```

- 新代號放新檔 `Design/TokensTribeField.swift`（`extension Tokens.TribeArt`）：`plotsTall = 80`（全部的排加起來幾格高）。`plotTall`（20）留著當上限。
- **最後一排的腳不動**（離底邊 `fieldRows - plotTop - 3 * plotTall` = 19 格，前面留給營火與村民），往上一排一排疊：
  `foot(row:) = heightPx - (frontRoom + (rows - 1 - row) * pitch) * unit`，`frontRoom = Art.fieldRows - Art.plotTop - (TribeRule.shownRowsMin - 1) * Art.plotTall`。
  **rows 是 4 時每個數字都要跟現在一模一樣**（既有的 `PixelFieldTests` 不改答案就要過）。
- `frame(of:)`、`plot(at:)`、選著的框、還沒開墾的淡色塊：高度都用 `pitch`（淡色塊 `min(Art.lockedRows, pitch - 1)`）。`plot(at:)` 只認 `0..<rows` 排；`frame(of:)` 對畫面上沒有的排回 `.zero`。
- 精怪走的縫（`roamFoot`）照舊算法，用新的 `foot(row:)`。
- `PixelFieldPainter`：只畫 `rows * gridColumns` 塊，照編號由小到大（後面的排先畫，前面的房子會蓋到後面那排的下緣）。
- `PixelField`：註解與 `spokenPlots` 的範圍跟著 `rows`；`onTap` 的註解「0...23」改掉。

### 3.2 村民與精怪 `PixelFolk.swift`（場景的人）

- 走路時交替兩格：`PixelArt.folk(index, pose:, step: 那一拍是單數, looks: PixelArt.folkLooks(era))`。`PixelFolkPainter` 要多收 `era`（`PixelField` 傳）。停著（減少動態）時 `step` 固定 false。
- 精怪走的時候交替 `PixelArt.spirit(kind, step:)`；量框還是用第一格。
- `PixelFolk.swift` 現在 231 行，會超過 300 就拆（自己的檔自己決定）。
- `TribeRule.folkMax` 變 8：確認 `riteGap`（0.085）乘 8 個人不會排出畫面（0.68，可以）。

### 3.3 其他要跟著改的（場景的人）

- `UI/PixelIcon.swift`、`UI/PixelDawn.swift` 用到 `spriteSide`：圖示的一格用 `max(spriteWide, spriteTall)` 算；太陽的上限改 `spriteTall`。對應測試 `PixelDawnTests` 一起改。
- `UI/PixelRise.swift`（在蓋的由下往上長）：確認 20 高的圖沒問題。

### 3.4 測試（場景的人）

`PixelFieldTests` 加：
1. `rows: 4` 時 `foot(row:)`、`frame(of:)`、`plot(at:)` 跟不傳 rows 一樣（既有測試不改）。
2. `rows: 5` pitch 是 16、`rows: 6` 是 13；`rows: 9` 夾成 6、`rows: 0` 夾成 4。
3. 六排時 36 塊的框互不重疊、都在地平線以下、最後一排的腳跟四排時同一個位置。
4. 六排時點每一塊框的中心，`plot(at:)` 回那一塊；四排時點第 5 排的位置回 nil。
5. 五排時編號 30 的 `frame(of:)` 是 `.zero`。

`PixelFolkTests`、`PixelRoamTests`：跟著新簽名改，答案不變。

## 4. 畫面、用字、支援對話、新功能頁（畫面的人）

### 4.1 用字

- `WordsTribe.eraName`：`.iron`「鐵器時代」、`.city`「城邦時代」。
- `WordsTribe.buildings(_:)`：每條線五個名字，照 2.4 的表。註解的「三棟」「1 到 3」改掉。
- `eraLast`「之後還有更多時代」不改。
- 其他 `switch era` 的地方（grep `.bronze`、`TribeEra`）補齊。
- 新加的時代進日記的部落史、時代鈕、「進了○○時代，多開了一排地」都是現成的句子，確認五個時代都講得通。

### 4.2 畫面

- `PixelField` 的介面沒變，`TribeYard` 不用多傳。確認 `TribeDesk`、`TribePlotSheet`、`TribeDiary`、`TribeGainCard` 沒有哪裡寫死 24、3 棟、三個時代。
- 第 4、5 棟的圖比較高（18、20 格）：半頁最上面那個圖示（`PixelIcon`，場景的人改算法）在畫面上的框如果是寫死的正方形，確認不會被切。
- 讀屏：`WordsTribeUI` 講「第 N 排」的句子到第 6 排都對。

### 4.3 截圖走查（`scripts/screens.sh`、`scripts/make_state.py`、`LaunchOptions`）

先讀現有的 `tribe`、`tribe-v2`、`tribe-dawn` 怎麼做的，照樣加：

| 名字 | 情境 | 看什麼 |
|---|---|---|
| `52-tribe-iron` | 鐵器時代（約 230 小時），五排都有蓋東西、含兩棟第 4 棟，第 6 排還沒開 | 六排排得下、鐵器的天地與地平線、四種村民 |
| `53-tribe-iron-dark` | 同上，深色 | 深色看得清楚 |
| `54-tribe-city` | 城邦時代（約 520 小時），六排蓋到八成滿，含三棟第 5 棟、每位神至少一棟 | 城邦的樣子、高房子蓋到後面那排好不好看 |
| `55-tribe-city-dark` | 同上，深色 | |
| `56-tribe-city-menu` | 城邦、點一塊空地（半頁） | 選單裡第 4、5 棟的名字與價錢 |
| `57-tribe-tall` | 城邦、點一棟蓋好的第 5 棟（半頁） | 圖示沒被切、來源那一區 |
| `58-focus-city` | 城邦、計時中（進度約 0.5） | 城邦的清晨色、字看得清楚 |
| `59-support-chat` | 設定 → 支援對話的清單頁（空的） | 合進來之後畫面正常。做不到（要連網）就拍設定頁支援那一區 |

- `make_state.py` 的番茄量要真的到 230／520 小時，而且各標籤的物資要夠付那些房子（不然 `TribeLand.clean` 不會丟，但餘額會是 0，沒關係；重點是時代要到）。地塊直接寫 `tribe.v2.json`，鍵名照現有的。
- 既有的 02、35–51 不動（石器、農耕、青銅的人畫面應該跟以前幾乎一樣，只是圖變漂亮；青銅多出一排還沒開墾的）。

### 4.4 支援對話

- 已經合進來（63037ce）。`Douzhang/SupportChat/` 整包不手改（從豆鍵複製的共用包）。
- `App/SupportChatSetup.swift` 的 `appName: "豆帳"`：app 現在叫「番茄小丸子」。先看 `SupportChatConfig.appName` 用在哪（畫面上的字還是送出去的欄位）；是畫面上的字就改成「番茄小丸子」，是送給官網的欄位就不動並回報。
- `PagerMotion`、`RootView`、`SettingsScreen`、`SettingsSupport`、`KeyboardRoom` 是合併帶進來的，確認跟第二批刪番茄堆之後的程式對得上（沒有用到已經刪掉的型別）。

### 4.5 新功能頁 `UpdateNotice/WhatsNewNotes.swift`

鍵 `"1.1.0"`，四條以內，一條講一件看得到的事。這是給人讀的字，照 `~/.claude/skills/domi-longform-to-notion/references/anti-ai-voice.md`。草稿：

```swift
"1.1.0": [
    "首頁換成一個部落：專注的每一分鐘換成物資，自己選地蓋房子",
    "專注滿 200、500 小時會進鐵器時代、城邦時代，各多一排地、多一種大房子",
    "部落的擺法會跟著備份與 iCloud 同步",
    "設定裡多了支援對話，可以直接跟我說哪裡怪",
],
```

`UpdateNoticeTests` 如果有查「這一版沒寫」的，跟著改。

### 4.6 測試（畫面的人）

`TribeUIWordsTests`、`TribeMoreWordsTests`、`TribeStoryTests`：五個時代都有名字且互不相同；每條線五個名字互不相同、30 個名字互不相同；`buildingName(god, tier: 6)` 是空字串。

## 5. 上架準備（上架的人，只動 `.aso/` 與 `.vibe/安全標準.md`）

**不准推任何 `asc-*` 分支、不准跑會寫後台的 workflow、不准送審。** 只把稿子與欄位檔備好。

先讀：`E:\茄記\上架經驗總整理.md`、`E:\豆鍵\.aso\上架經驗.md`、`.aso/_ASO文案交接.md`、`.aso/後台現況.md`、`.aso/1.0-送審稿.md`、`.aso/審查地雷檢查.md`、`~/.claude/skills/domi-longform-to-notion/references/anti-ai-voice.md`。

要做的：
1. **中英描述、推廣文字、副標、關鍵字**（`.aso/04-metadata.md`、`04-英國英文.md`、`05-素材文案.md`、`asc-fields.json`；有 `build_fields.py`、`check_copy.py`、`check_metadata.py` 就照它們的流程產生與檢查）：首頁是部落，不是罐子。講看得到的事：專注換物資、自己選地蓋、五個時代、村民會拜、精怪。不寫「遊戲化」這種詞，不催、不講連續天數。
2. **隱私相關的字**：這版有支援對話（使用者自己按傳送時，字與截圖送到 domyweb.org）。`support-chat` 交接列的那張表（`git show origin/support-chat:.vibe/HANDOFF.md` 的「1.1.0 送審前要改的字」）裡屬於 `.aso/` 的全部改掉；「番茄存在你的手機裡，我看不到」要補支援對話是例外。App 隱私標籤要重答的四項寫進送審稿當待辦（多米在網頁上答）。官網 repo 的隱私頁與支援頁不在這個 repo，列成多米的待辦。
3. **審查備註**（英文）：首頁是部落、怎麼在一分鐘內看到玩法（審查員沒有番茄：講清楚先按開始、或用哪個入口看得到）、內購、iCloud、螢幕使用時間、背景音訊、支援對話會連到 domyweb.org。舊的 `No server of our own`、`Only Apple services` 拿掉。
4. **新的送審稿** `.aso/1.1-送審稿.md`：版本號用 1.1.0（後台那筆 1.0.0 的版本紀錄要改成 1.1.0，寫清楚怎麼改）、build 用哪一個（等 tfn-19）、送審當天清單、**送審前一定要過的**：F3 飛航重開、N10 iCloud 兩台真機、支援對話真機送一則、作廢這顆會不會卡死（`support-chat` 交接寫的，模擬器四次都卡，真機沒試過）、審查錄影要重錄（舊的是番茄堆）。
5. **商店截圖計畫** `.aso/截圖/`：先讀現在的截圖是怎麼做的（`asc_screenshots.py`、現有的圖與文案）。列出新的 5–6 張各用哪一張 CI 截圖、上面的字。CI 截圖要等調度跑完才有，先把字與對應寫好；能自動合成的腳本先備好。
6. **安全標準** `.vibe/安全標準.md`：開頭那段、P4、第五組開頭「app 自己不發請求」從這版起不成立，照實改寫，加一組「七、支援對話」列出要守的（只有使用者按傳送才連網、送什麼、不送番茄紀錄、代碼存 Keychain、失敗要講）；I8、I11 的「0–23」「第幾棟 0–3」改成 0–35、0–5。支援對話這條連線**沒有照安全標準逐條查過**，照實寫。

## 6. 檔案分工（每個檔只屬於一個人）

路徑從 `ios-native/` 算起，除非另外寫。

| 人 | 檔 |
|---|---|
| **規則** | `Douzhang/Core/Tribe*.swift`（全部）；`DouzhangTests/TribeRuleTests`、`TribeLandTests`、`TribeMoveTests`、`TribeWireTests`、`TribeUpgradeTests`、`TribeJoinTests`、`TribeJoinLawsTests`、`TribeSourceTests`、`TribeGainTests`、`TribeBookTests`、`TribeBookShareTests`、`SyncTribeFilesTests`、`BackupTribeTests`、`CloudTribeTests`、`AppModelTribeTests`；`Douzhang/App/TribeBook*.swift`、`TribeSaved.swift`（只有寫死數字要改時） |
| **美術一（建築）** | `Douzhang/UI/PixelArtForge.swift`、`PixelArtWisdom.swift`、`PixelArtStars.swift`、`PixelArtStrength.swift`、`PixelArtEarth.swift`、`PixelArtNameless.swift`（新）；刪 `PixelArtBuildingsA.swift`、`PixelArtBuildingsB.swift` |
| **美術二（其他的圖）** | `Douzhang/UI/PixelArt.swift`、`PixelArtScenery.swift`、`PixelArtSmalls.swift`、`PixelArtSpirits.swift`、`PixelArtPoses.swift`、新檔 `PixelArtFolk.swift`、`PixelArtSceneryMore.swift`（放不下時）；`Douzhang/Design/TokensTribeArt.swift`；`DouzhangTests/PixelArtTests.swift` |
| **場景** | `Douzhang/UI/PixelField.swift`、`PixelFieldLayout.swift`、`PixelFieldPaint.swift`、`PixelFieldSky.swift`、`PixelFolk.swift`、`PixelRoam.swift`、`PixelRise.swift`、`PixelDawn.swift`、`PixelIcon.swift`、`PixelSprite.swift`；新檔 `Douzhang/Design/TokensTribeField.swift`；`DouzhangTests/PixelFieldTests`、`PixelFolkTests`、`PixelRoamTests`、`PixelDawnTests` |
| **畫面** | `Douzhang/Screens/*`、`Douzhang/UI/Tribe*.swift`、`Douzhang/Design/Words*.swift`、`TokensTribe.swift`、`Douzhang/App/SupportChatSetup.swift`、`Douzhang/UpdateNotice/WhatsNewNotes.swift`、`Douzhang/App/LaunchOptions*`（或它實際在的檔）、`scripts/*`；`DouzhangTests/TribeUIWordsTests`、`TribeMoreWordsTests`、`TribeStoryTests`、`TribeDeskTests`、`UpdateNoticeTests` |
| **上架** | repo 根目錄的 `.aso/**`、`.vibe/安全標準.md` |
| **調度** | `.vibe/update-feel-1220/Y-*`、`.vibe/HANDOFF.md`、`.github/workflows/*`、合併與 commit |

要動到別人的檔：不要動，在回報裡寫「請○○改哪個檔哪一行、改成什麼」。

跨人會用到、**現在就可以照這份的名字寫**的介面：
- 規則 → 場景：`TribeLand.shownRows(era:plots:)`、`TribeRule.shownRowsMin`、`TribeRule.gridRows`
- 美術二 → 場景：`PixelArt.folk(_:pose:step:looks:)`、`PixelArt.spirit(_:step:)`、`PixelArt.folkLooks(_:)`、`Tokens.TribeArt.spriteWide`／`spriteTall`
- 美術一 → 美術二：六個 enum 的 `all` 與 2.4 表上的 static 名字
- 規則 → 畫面、美術二：`TribeEra.iron`、`.city`

## 7. 風險

| # | 哪裡 | 會怎樣 | 怎麼避 |
|---|---|---|---|
| 1 | 六個人都編不了 | 介面對不上，CI 紅在編譯 | 介面照第 6 節的名字；收工前各自 grep 自己刪掉、改名的東西還有沒有人用（含測試） |
| 2 | `switch` 沒補齊 | `TribeEra` 多兩個 case，沒有 `default` 的 switch 全部編不過 | 每個人 grep 自己的檔裡 `case .bronze`、`.stone:` |
| 3 | `PixelFieldGrid` 四排時的數字 | 現在的使用者畫面跳一下 | rows 4 的既有測試答案不准改 |
| 4 | 一排 13 格高 | 點得到的高度約 39 點，比 44 小 | 先接受（第一批 SE 也是這個大小）；真機不好點再調 |
| 5 | 高房子蓋到後面那排 | 後面那排的小東西被擋到看不見 | 看 54、55 兩張；真的擋太多就把第 5 棟壓回 18 高 |
| 6 | 天空色 | 主題色的字在鐵器、城邦的天空上看不清楚 | 看 52–55、58；不清楚先調天空色 |
| 7 | 像素圖的字數 | 某一行多一個少一個字，整張歪掉 | `sprite_sheet.py` 會報；測試也會查 |
| 8 | 檔太長 | 30 棟、四種村民，一個檔超過 300 行 | 一位神一個檔；村民另開檔 |
| 9 | 舊版讀新檔 | TestFlight 1.1.0 (119) 讀到編號 24 以上的地塊會跳過 | 可以接受，寫進驗收表 |
| 10 | 支援對話的字 | 商店與隱私標籤寫「不收集資料」，實際會送 | 上架的人照實改；隱私標籤多米要在網頁重答 |

## 8. 代決清單（可以推翻）

1. 第 4、5 棟要加，每位神各兩棟，4800、9600 份。一條線蓋完五棟要 305 小時。不加的話新開的兩排只能放小東西，沒有新目標。
2. 第 4、5 棟不鎖時代，只照順序。鎖的話會出現「物資夠了卻不能蓋」。
3. 畫面上的排數跟著時代變（4、4、5、6、6），一排的高度跟著縮（20、16、13 格）。地面總高度不變，所以還沒到青銅的人版面跟以前一樣；到了青銅會多看到一排「鐵器時代才會開墾」。
4. 村民上限 6 → 8；鐵器起有四種長相（多鐵匠、書生）。
5. 鐵器：偏冷的天、木柵與瞭望塔、遠山、右下角鐵砧。城邦：晴空、石板廣場、城牆與城樓、右下角噴泉。
6. 12 棟新房子的名字見 2.4。
7. 版本號維持 1.1.0 當第一次上架（TestFlight 已經是 1.1.0，退回 1.0.0 會被擋）。
8. 新功能頁的四條字見 4.5。
