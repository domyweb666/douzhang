# W：部落第一批「能玩」實作規格（2026-12-22）

分支 `feat-20261222-village`，worktree `E:/豆帳/.claude/worktrees/update-feel`。
玩法唯一依據：`W-重新規劃/play.html`（多米玩過，說「對，動工」）。跟 `T-遊戲層規格.md`、`V-村子第一批驗收.md` 衝突的地方以這份為準。
三個人（規則層／像素圖／畫面）同時開工，**只准改自己那一欄的檔**，介面照第 3 節的名字，不准各自改名。本機編不了 Swift，CI 一次 20–50 分鐘，第 6 節的坑先看。

## 0. 鐵則與範圍

- 不做：抽卡、連續天數、倒退、付費買物資、排行、催促的字、房子壞掉。很久沒來部落照常。
- `Core/State*.swift`、`Sync*.swift`、`Machine*.swift` 一行都不改。`App/AppModel*.swift` 這一批也**不改**（見 1.4）。
- 現有測試答案不變，除了第 5.4 節列的 Tribe／Pixel 測試。
- 計時中（focus）、鈴響（bell）畫面上沒有部落、不能互動。設定關掉部落後，首頁沒有場景、物資列、時代鈕、休息卡。
- 地塊擺法只存本機 `tribe.v2.json`，不進備份、不進同步。
- 番茄堆只「從首頁拿下來」。`Jar*` 檔、Jar 測試、`Tokens.Home.pile*`、`settings.tilt`、`Words.tiltRow`、`AppModel.jar*` 全部留著。
- 圖全部用程式畫（`PixelSprite`），不生圖。
- 「村子」在使用者看得到的字、讀屏的字全部改回「部落」（「村民」不改）。註解順手改，不強求。

## 1. 現況摘要

### 1.1 規則層

| 檔 | 現在做什麼 | 這次 |
|---|---|---|
| `Core/Tribe.swift` | `snapshot(state, built:, builtAt:, now:)`、`minutes`、`owner`、`sortedBeans`、`lines`、`next`、`spirits` | 改：`snapshot` 換簽名；`lines`、`next` 刪；其他沿用 |
| `Core/TribePower.swift` | `powerByType`（每日上限 360 全額／600 減半）、`dayPower` | 沿用不改（物資累計就用它） |
| `Core/TribeSite.swift` | `TribeLine` 的進度、`TribeStep`、`site(typeId:)`、`lastStep`、`hasFire` | **刪檔**（自動蓋的概念沒了）；`hasFire` 變成 snapshot 的欄位 |
| `Core/TribeHistory.swift` | 部落史；`builtEvents` 吃 `builtAt` | 改：蓋好的事件改從地塊來 |
| `Core/TribeOracleWeek.swift` | 每週神諭 | 不改 |
| `Core/TribeTypes.swift` | 時代、神、精怪、`TribeNext`、`TribeLine`、神諭、部落史型別、`TribeSnapshot`、`TribeRule` | 改：刪 `TribeNext`、`TribeLine`；`TribeRaise`、`TribeSnapshot` 換欄位；`TribeRule` 搬去新檔 |
| `App/TribeBook.swift` | 存 `tribe.v1.json`（`builtAt`、看過的卡、神諭週）、開關在 UserDefaults `tribe.isOn` | 重寫成 v2：存地塊；開關、看過的卡、神諭週的介面不變 |
| `Design/WordsTribe.swift` | 神、時代、建築、精怪、部落史、神諭的字 | 改：加物資名、小東西名；「村子進了…」改「部落進了…」 |

### 1.2 像素圖

| 檔 | 現在做什麼 | 這次 |
|---|---|---|
| `UI/PixelSprite.swift` | `PixelSprite`、`PixelInks`、`PixelSpot`、`PixelPainter` | 沿用不改 |
| `UI/PixelArt.swift` | 18 棟＋精怪＋儀式的總表、`building(god, tier:)` | 改：加小東西表、`thing(_:tier:)`、村民姿勢 |
| `UI/PixelArtBuildingsA/B.swift` | 18 棟的圖 | 不改 |
| `UI/PixelArtScenery.swift` | 樹、石頭 `rock`、營火、柵欄、麥田 `wheat`、石牆、旗、大旗 `standard`、太陽、雲；三個時代的 `PixelDecor` | 沿用；`rock`、`wheat` 直接當石堆、麥田 |
| `UI/PixelArtSpirits.swift` | 精怪、儀式、`villager`、`farmer` | 不改（新姿勢放新檔） |
| `UI/PixelIcon.swift` | 單一棟小圖 | 改：`tier` 收 0（小東西） |
| `UI/PixelRise.swift` | 蓋到幾成的小圖（吃 `TribeLine`）、`PixelFire` | 改：不再吃 `TribeLine` |
| `UI/PixelScene.swift`、`PixelSceneLayout.swift`、`PixelScenePaint.swift` | 舊的村子頁場景：建築自動排開 | **刪三檔**。`PixelStage` 與天地、地平線的畫法搬進新的 `PixelFieldPaint.swift` |
| `Design/TokensTribeArt.swift` | 色盤、三個時代的天地色、舊場景尺寸 | 改：加格子尺寸、走動與崇拜的數字；舊場景獨用的常數可刪（刪前 grep） |

### 1.3 畫面

| 檔 | 現在做什麼 | 這次 |
|---|---|---|
| `Screens/HomeScreen.swift` | 三態；待機掛 `HomeIdle`＋背景 `JarView`；右上 `TribeDoor`；休息掛 `TribeRiseCard` | 改：拿掉 `jar(start:)`、`TribeDoor`、`inVillage`；掛 `HomeTribe` |
| `Screens/HomeIdle.swift` | 待機的字、大時間、開始鈕那排；開始鈕發 `JarStartKey` | 改：拿掉 `JarStartKey`；開始鈕那排下面加物資列，整塊發 `TribeSkylineKey` |
| `Screens/HomeIdleStack.swift` | 上下怎麼分（`pileShare` 0.42、`pileMin`） | **算法不改**（只改註解）；`HomeIdleSplitTests` 答案不變 |
| `Screens/TribeDoor.swift` | 右上帳篷鈕＋開整頁 | **刪檔**（換成時代鈕） |
| `Screens/TribeRiseCard.swift` | 休息畫面房子長高卡 | **刪檔**，換 `TribeGainCard.swift` |
| `Screens/TribeScreen.swift` | 獨立村子頁 | 重寫：休息時開的整頁部落（同一個 `TribeYard`） |
| `Screens/TribeDiary.swift` | 日記（推進來的） | 小改：改成半頁開，自己帶關閉鈕 |
| `UI/TribeParts.swift` | 日記的卡 | 沿用；`TribeBar`、`TribeNote` 搬進來 |
| `UI/TribeSiteCard.swift` | 「正在蓋」卡與半頁 | **刪檔**（`TribeBar`、`TribeNote` 先搬走） |
| `Screens/SettingsScreen.swift` | 「手感」區：傾斜列＋村子開關 | 改：拿掉傾斜列 |
| `Design/WordsTribeUI.swift`、`Design/TokensTribe.swift` | 村子頁的字與尺寸 | 改 |
| `App/LaunchOptions.swift`、`scripts/screens.sh`、`scripts/make_state.py` | 截圖場景 `tribe`、`tribe-diary` | 改（第 5.5 節） |

### 1.4 番茄堆拿下來之後

- `AppModel` 的 `jarSeen`、`jarFresh`、`jarScene`、`jarBeans`、`jarSeenAfter` **原樣留著、照樣寫入**，沒人讀而已。`AppModelJarTests` 不動。理由：動 `AppModel*` 就會碰到同步與備份那幾條路，風險大於留三個沒人看的欄位。
- CI 的 lint 是 `swiftlint lint --strict`，不跑 `analyze`，所以 `unused_declaration` 不會擋；Swift 編譯器不會為沒人用的型別或 private 成員報錯。
- `JarStartKey`（在 Jar 檔裡）留著；`HomeIdle` 不再發它。
- `HomeFeel.swift` 不改。鈴響頁放手的那顆在休息畫面照樣往下掉出去。
- 「收下後直接回待機」（響了很久才收）原本番茄掉進番茄堆，現在改成：首頁物資列那一種的數字跳一下＋最上面一句話（3.3 的 `TribeToast`）。
- `HomeRings.swift` 的 `JarSounds.thud`、`BellPull.swift` 的 `JarWorld` 不動。

### 1.5 專案設定

`project.yml` 的 target 用資料夾當來源（`Douzhang`、`DouzhangTests`），XcodeGen 每次 CI 重新產生，**新檔、刪檔都自動生效，不用改 `project.yml`**。

## 2. 檔案分工（每個檔只屬於一個人）

### 規則層

| 動作 | 檔 |
|---|---|
| 改 | `Core/Tribe.swift`、`Core/TribeHistory.swift`、`Core/TribeTypes.swift`、`App/TribeBook.swift`、`Design/WordsTribe.swift` |
| 新 | `Core/TribeRule.swift`（數字，從 TribeTypes 搬出來再加）、`Core/TribeLandTypes.swift`（物資、地塊、選單、結果的型別）、`Core/TribeLand.swift`（清理、每塊地狀態、可蓋清單、村民數）、`Core/TribeLandMoves.swift`（動工、送、拆）、`Core/TribeGain.swift`（剛收下那顆換到什麼）、`Core/TribeUpgrade.swift`（v1 → 地塊） |
| 刪 | `Core/TribeSite.swift` |
| 測試 | 改 `TribeRuleTests.swift`、`TribeStoryTests.swift`、`TribeBookTests.swift`；刪 `TribeSiteTests.swift`；新 `TribeLandTests.swift`、`TribeMoveTests.swift`、`TribeGainTests.swift`、`TribeUpgradeTests.swift` |

### 像素圖

| 動作 | 檔 |
|---|---|
| 改 | `UI/PixelArt.swift`、`UI/PixelIcon.swift`、`UI/PixelRise.swift`、`Design/TokensTribeArt.swift` |
| 新 | `UI/PixelArtSmalls.swift`（圖騰、柴堆、皮帳、陶罐）、`UI/PixelArtPoses.swift`（兩種村民的舉手、彎腰）、`UI/PixelField.swift`（整頁場景 View）、`UI/PixelFieldLayout.swift`（格子換算，純算）、`UI/PixelFieldPaint.swift`（畫天地、地平線、地塊）、`UI/PixelFolk.swift`（村民走動與崇拜，純算＋畫最前面那一排） |
| 刪 | `UI/PixelScene.swift`、`UI/PixelSceneLayout.swift`、`UI/PixelScenePaint.swift` |
| 測試 | 改 `PixelArtTests.swift`；新 `PixelFieldTests.swift`、`PixelFolkTests.swift` |

### 畫面

| 動作 | 檔 |
|---|---|
| 改 | `Screens/HomeScreen.swift`、`Screens/HomeIdle.swift`、`Screens/HomeIdleStack.swift`（只改註解）、`Screens/TribeScreen.swift`、`Screens/TribeDiary.swift`、`Screens/SettingsScreen.swift`、`UI/TribeParts.swift`、`Design/WordsTribeUI.swift`、`Design/TokensTribe.swift`、`App/LaunchOptions.swift`、`scripts/screens.sh`、`scripts/make_state.py` |
| 新 | `Screens/TribeDesk.swift`（畫面共用的狀態）、`Screens/HomeTribe.swift`（首頁疊法：背景場景、時代鈕、日記、整頁）、`Screens/TribeYard.swift`（場景＋點地＋半頁＋那句話）、`Screens/TribeGainCard.swift`（休息卡）、`UI/TribePlotSheet.swift`（半頁三種內容）、`UI/TribeStockRow.swift`（物資列、那句話） |
| 刪 | `Screens/TribeDoor.swift`、`Screens/TribeRiseCard.swift`、`UI/TribeSiteCard.swift` |
| 測試 | 新 `TribeUIWordsTests.swift`、`TribeDeskTests.swift`；`HomeIdleSplitTests.swift` 不動 |

沒有人改的檔：`App/AppModel*.swift`、`App/DouzhangApp.swift`、`Screens/SettingsWipe.swift`（照舊叫 `tribe?.reset()`）、`UI/HomeFeel.swift`、所有 `Jar*`、`Design/Words.swift`、`Design/TokensPages.swift`。

## 3. 跨人介面

### 3.1 規則層（另外兩人照這個接）

`Core/TribeRule.swift`：原本 `TribeRule` 的東西全部搬過來，改這幾樣。

```swift
enum TribeRule {
    // 原有：minutesPerHour、eraHours、dailyFullMinutes、dailyCapMinutes、overRate、
    // spiritPerDay、spiritNeed、historyMax、presetGods、partStarts、god(_:)、part(hour:)、
    // eraMinutes(_:)、era(minutes:) 照舊
    // 刪掉：buildCosts（累計的 300／1200／3600）

    /// 一條線第 1、2、3 棟各要幾份（不是累計）
    static let houseCosts = [300, 900, 2400]
    /// 小東西一律幾份，要付滿
    static let smallCost = 50
    /// 地面格子
    static let gridColumns = 6
    static let gridRows = 4
    /// 石器、農耕、青銅各開幾排，跟 TribeEra 的順序對齊
    static let rowsAtEra = [2, 3, 4]
    /// 村民：1 個起跳，每蓋好幾樣多一個，最多幾個
    static let folkPerDone = 2
    static let folkMax = 6
    /// 物資的上限（壞資料不能讓 Int 轉換當掉）
    static let goodsMax = 1_000_000_000.0

    static var tiers: Int { houseCosts.count }
    static var plotCount: Int { gridColumns * gridRows }

    static func goods(_ god: TribeGod) -> TribeGoods
    /// tier 0 是小東西；1...3 是大房子；其他回 nil
    static func cost(tier: Int) -> Int?
    static func openRows(_ era: TribeEra) -> Int
    /// 第 row 排（0 起）到哪個時代才開
    static func eraOpening(row: Int) -> TribeEra
    /// 分鐘（或份）取整數：無條件捨去；NaN、負的當 0；超過 goodsMax 夾住
    static func whole(_ value: Double) -> Int
    static func folk(done: Int) -> Int          // min(folkMax, 1 + done / folkPerDone)
}
```

對照表：earth→grain、forge→stone、wisdom→pigment、stars→wood、strength→hide、nameless→clay。

`Core/TribeLandTypes.swift`：

```swift
/// 物資。每個標籤一種；自訂標籤都是陶土，但每個標籤各自一份餘額
enum TribeGoods: String, CaseIterable {
    case grain, stone, pigment, wood, hide, clay
}

/// 存在手機上的一塊地。index 是字典的鍵：row * gridColumns + col，0...23
struct TribePlot: Equatable, Codable {
    var typeId: String
    /// 0＝小東西；1...3＝那條線的第幾棟
    var tier: Int
    /// 已經投進來幾份
    var paid: Int
    var startedAt: Millis
    /// 付滿那一刻；還在蓋是 nil
    var doneAt: Millis?
}

/// 地上的一樣東西（畫面與像素圖看的）
struct TribeBuilt: Equatable {
    var typeId: String
    var god: TribeGod
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    var tier: Int
    var paid: Int
    var cost: Int
    /// 現在按「送」會送幾份：min(餘額, cost - paid)；蓋好的是 0
    var canGive: Int
    /// 蓋好的大房子，同一條線後面還有更高的一棟（蓋好或在蓋）：要先拆後面的
    var laterFirst: Bool

    var isDone: Bool { paid >= cost }
    var share: Double { cost > 0 ? min(1, Double(paid) / Double(cost)) : 1 }
}

enum TribePlotState: Equatable {
    /// 空地，這一排要到這個時代才開
    case locked(TribeEra)
    case empty
    /// 蓋到一半（只有大房子會）
    case site(TribeBuilt)
    case done(TribeBuilt)
}

/// 一個標籤的倉庫
struct TribeStock: Equatable, Identifiable {
    var id: String              // typeId
    var god: TribeGod
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    /// 從番茄算出來的累計（已套每日上限，取整數）
    var earned: Int
    /// 已經投進地塊的
    var spent: Int
    /// max(0, earned - spent)。紀錄變少（匯入、同步）時不會是負的
    var balance: Int
}

/// 空地選單的一列。每塊空地看到的都一樣
struct TribeOffer: Equatable, Identifiable {
    var typeId: String
    var god: TribeGod
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    var tier: Int
    var cost: Int
    var balance: Int
    /// 大房子：balance > 0；小東西：balance >= cost
    var canStart: Bool

    var id: String { "\(typeId)-\(tier)" }
}

/// 最後收下的那顆換到什麼
struct TribeGain: Equatable {
    /// 那顆的編號（跟 TribeGift.key 同一個算法）
    var key: String
    var time: Millis            // keptAt
    var typeId: String
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    var minutes: Double
    /// 進倉庫幾份；今天超過上限是 0
    var amount: Int
    /// 有史以來第一顆：點起營火
    var isFirst: Bool
    /// 這顆讓部落到了新時代（多開一排地）；沒有是 nil
    var era: TribeEra?
}

enum TribeDeed: Equatable { case started, gave, cleared }

/// 動作成功的結果。畫面靠它決定講哪句、要不要震、怎麼拜
struct TribeDone: Equatable {
    var deed: TribeDeed
    var plot: Int
    /// 動作之後這塊地上的東西；cleared 是拆掉之前的樣子
    var built: TribeBuilt
    /// 這次動了幾份（送出去或退回來）
    var moved: Int
    /// started／gave 之後付滿了。cleared 一律 false
    var finished: Bool
}

enum TribeFail: Error, Equatable {
    case noFire                 // 還沒收過番茄
    case locked(TribeEra)       // 這一排還沒開
    case outOfRange             // index 不在 0...23
    case taken                  // 動工：這塊地有東西了
    case notOffered             // 動工：這條線現在不能蓋這個（順序不對、已有工地、標籤不在）
    case short(need: Int)       // 動工：小東西沒付滿的量；大房子餘額是 0
    case nothingHere            // 送、拆：這塊是空的
    case alreadyDone            // 送：已經蓋好
    case nothingToGive          // 送：餘額是 0
    case laterFirst             // 拆：要先拆後面那一棟
}
```

`Core/TribeTypes.swift` 改的兩個：

```swift
/// 部落史：蓋好的一樣。tier 0 是小東西
struct TribeRaise: Equatable {
    var time: Millis
    var typeId: String
    var god: TribeGod
    var tagName: String
    var tier: Int
    var plot: Int
}
// TribeEvent.built 的 id 改成 "built-\(raise.plot)-\(raise.typeId)-\(raise.tier)"

struct TribeSnapshot: Equatable {
    var era: TribeEra
    var totalHours: Double
    var hoursToNextEra: Double?
    /// 收過番茄了：有營火、可以蓋
    var hasFire: Bool
    /// 照 settings.types 的順序；刪掉的標籤不列
    var stocks: [TribeStock]
    /// 固定 plotCount 個，照 index
    var plots: [TribePlotState]
    /// 全部可能蓋的，照 stocks 的順序，每條線先大房子（有的話）再小東西
    var offers: [TribeOffer]
    var openRows: Int
    var folk: Int
    var lastGain: TribeGain?
    var spirits: [TribeSpirit]
    var oracle: TribeOracle?
    var history: [TribeEvent]
}
```

`Core/Tribe.swift`、`TribeLand.swift`、`TribeLandMoves.swift`、`TribeGain.swift`、`TribeUpgrade.swift`：

```swift
extension Tribe {
    /// plots 是 TribeBook.plots（已清理過）
    static func snapshot(_ state: AppState, plots: [Int: TribePlot], now: Millis) -> TribeSnapshot

    /// 每個標籤累計幾份：whole(powerByType)
    static func earned(_ state: AppState) -> [String: Int]
    static func lastGain(_ state: AppState) -> TribeGain?
}

enum TribeLand {
    /// 讀進來的地塊先過這一關（3.1.3）
    static func clean(_ plots: [Int: TribePlot]) -> [Int: TribePlot]
    static func spent(_ plots: [Int: TribePlot]) -> [String: Int]
    static func stocks(_ state: AppState, plots: [Int: TribePlot]) -> [TribeStock]
    static func states(_ state: AppState, plots: [Int: TribePlot], stocks: [TribeStock], era: TribeEra) -> [TribePlotState]
    static func offers(stocks: [TribeStock], plots: [Int: TribePlot]) -> [TribeOffer]

    // 三個動作：純函式，回新的整份地塊與結果。snapshot 要是用同一份 plots 剛算的
    static func start(_ offer: TribeOffer, at plot: Int, plots: [Int: TribePlot], snapshot: TribeSnapshot, now: Millis)
        -> Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail>
    static func give(at plot: Int, plots: [Int: TribePlot], snapshot: TribeSnapshot, now: Millis)
        -> Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail>
    static func clear(at plot: Int, plots: [Int: TribePlot], snapshot: TribeSnapshot)
        -> Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail>
}

enum TribeUpgrade {
    /// v1 的 builtAt → 地塊。照 typeId 排序（t1…t5 在前），每條線照先後，依序放進 index 0、1、2…
    /// 每棟 paid＝那一棟的價錢、startedAt＝doneAt＝v1 記的時刻。放不下（超過 24）的不放
    static func plots(fromBuiltAt builtAt: [String: [Millis]]) -> [Int: TribePlot]
}
```

（`Result` 的成功型別寫成具名 tuple 過不了 100 字一行的話，定一個 `struct TribeMoved { var plots: [Int: TribePlot]; var done: TribeDone }`，名字就用 `TribeMoved`。）

`App/TribeBook.swift`：

```swift
@MainActor @Observable
final class TribeBook {
    static let fileName = "tribe.v2.json"
    static let oldFileName = "tribe.v1.json"
    static let onKey = "tribe.isOn"

    /// 清理過的地塊。畫面看到它變了就重算 snapshot
    private(set) var plots: [Int: TribePlot]
    var isOn: Bool                                        // 照舊
    init(folder: URL?, defaults: UserDefaults? = .standard)
    static func standard() -> TribeBook                   // 照舊

    /// 三個動作：自己用 state 與現在的 plots 算一次 snapshot 驗過才動，成功就存檔
    @discardableResult
    func start(_ offer: TribeOffer, at plot: Int, state: AppState, now: Millis) -> Result<TribeDone, TribeFail>
    @discardableResult
    func give(at plot: Int, state: AppState, now: Millis) -> Result<TribeDone, TribeFail>
    @discardableResult
    func clear(at plot: Int, state: AppState, now: Millis) -> Result<TribeDone, TribeFail>

    func hasSeenCard(_ kind: TribeSpiritKind) -> Bool     // 以下照舊
    func markCardSeen(_ kind: TribeSpiritKind)
    func isOracleNew(_ oracle: TribeOracle?) -> Bool
    func markOracleSeen(_ weekKey: String)
    /// 清除所有資料：地塊、看過的都清，存一份空的 v2，並刪掉 v1 檔。開關不動
    func reset()
}
```

刪掉的：`built`、`builtAt`、`build(_:now:)` 兩個。

#### 3.1.1 存檔格式（`make_state.py` 也照這個寫）

```json
{
  "v": 2,
  "plots": {
    "0": { "typeId": "t2", "tier": 1, "paid": 300, "startedAt": 1797000000000, "doneAt": 1797000000000 },
    "7": { "typeId": "t3", "tier": 0, "paid": 50, "startedAt": 1797000000000, "doneAt": 1797000000000 },
    "3": { "typeId": "t2", "tier": 2, "paid": 120, "startedAt": 1797000000000 }
  },
  "seenCards": ["chatter"],
  "seenOracleWeek": "2026-12-14"
}
```

- Swift 那邊是 `struct TribeSaved: Codable { var v = 2; var plots: [Int: TribePlot] = [:]; var seenCards: [String] = []; var seenOracleWeek = "" }`。每一欄都用 `decodeIfPresent`，少了當預設（照 v1 的寫法，`init(from:)` 寫在 extension 才保得住逐欄建構子）。
- 位置：`LaunchOptions.dataFolder ?? URL.applicationSupportDirectory`，跟 v1 同一個資料夾。寫檔 `.atomic`；寫不進去只記一行 log（只印錯誤型別，安全標準 S8）。
- 沒有檔、讀不到、讀不懂：當空的（安全標準 I1 的精神：不當掉、不動別的檔）。

#### 3.1.2 v1 升級（只做一次）

`init` 的順序：

1. v2 檔**存在**（不管讀不讀得懂）→ 讀它，讀不懂當空的。不看 v1。
2. v2 檔不存在、v1 讀得懂 → `TribeUpgrade.plots(fromBuiltAt:)`，`seenCards`、`seenOracleWeek` 帶過來，**當場存一份 v2**。v1 檔不刪、不改。
3. 兩個都沒有 → 空的，不寫檔。

`folder` 是 nil（只放記憶體）時不升級。

#### 3.1.3 清理規則 `TribeLand.clean`（照 index 由小到大處理）

| 情況 | 怎麼辦 |
|---|---|
| index 不在 0...23、`typeId` 是空字串、`tier` 不在 0...3 | 丟掉那一筆 |
| `paid` < 0 | 當 0 |
| `paid` > 價錢 | 夾到價錢 |
| `paid` ≥ 價錢而 `doneAt` 是 nil | `doneAt` 補 `startedAt` |
| 小東西 `paid` < 價錢 | 丟掉（小東西沒有蓋到一半） |
| 同一條線同一個 `tier`（1...3）出現兩次 | 留 index 小的 |
| 同一條線第二個沒蓋好的大房子 | 丟掉後面的 |
| 大房子的 `tier` 前面缺一棟（例如有 2 沒有 1） | **留著**（不沒收），照樣畫；之後動工從缺的那一棟補 |

#### 3.1.4 算法定義

- **累計**：`earned[typeId] = whole(Tribe.powerByType(state)[typeId])`。作廢的本來就不在 `beans` 裡。
- **已花**：`spent[typeId] = 那個 typeId 所有地塊的 paid 加總`（含在蓋的）。
- **餘額**：`max(0, earned - spent)`。
- **餘額不夠（匯入舊備份、同步後紀錄變少）**：蓋好的、在蓋的**都不動**；餘額顯示 0；不能再送；拆掉退回的份數照 `paid` 從 `spent` 扣，餘額還是 `max(0, …)`，所以可能拆了之後餘額仍是 0 或比 `paid` 少。不寫任何提示。
- **刪掉的標籤**：不在 `stocks`、不出 `offers`；它蓋的東西留在地上，`TribeBuilt` 的名字與顏色用 `Machine.typeOf(state, typeId)`（刪掉時留下的），`canGive` 是 0，可以拆。
- **時代**：照舊，總專注分鐘不套上限，0／20／80 小時。`openRows = rowsAtEra[era.rawValue]`。
- **地塊狀態**：有東西 → `site` 或 `done`（**就算在還沒開的那幾排也照畫、照樣能送能拆**）；空的而且 `row >= openRows` → `locked(eraOpening(row:))`；其他 → `empty`。
- **大房子下一棟**：那條線「蓋好的大房子數」是 n；n < 3 而且這條線沒有在蓋的 → 出一列 `tier = n + 1`，`cost = houseCosts[n]`。
- **小東西**：每條線永遠出一列 `tier = 0`。
- **動工**：`!hasFire` → `.noFire`；index 不對 → `.outOfRange`；那塊是 `.locked` → `.locked(era)`；有東西 → `.taken`；`offer` 不在 `snapshot.offers` 裡（比 `typeId` 與 `tier`）→ `.notOffered`；小東西餘額 < 50 → `.short(need: 50 - 餘額)`；大房子餘額 0 → `.short(need: 1)`。成功：`paid = min(餘額, cost)`，付滿就記 `doneAt = now`。
- **送**：一次送到滿或送光，`give = min(餘額, cost - paid)`；0 → `.nothingToGive`。付滿記 `doneAt = now`。
- **拆／不蓋了**：同一個動作。蓋好的大房子而且 `laterFirst` → `.laterFirst`；其他整塊拿掉，`moved = paid`。在蓋的隨時可以放棄。
- **村民數**：`folk(done: 蓋好的東西數)`，還沒有營火也是 1。
- **剛收下那顆**（`lastGain`）：`sortedBeans` 的最後一顆。它的標籤不在 `settings.types` → nil。`amount = whole(收下後那個標籤的累計) - whole(收下前的累計)`（收下前＝同一天排在它前面的用掉多少，照 `dayPower`）。`isFirst = 全部只有這一顆`。`era` 用 `eraEvents` 的同一套：這顆的時刻剛好是某個時代到達的時刻就帶那個時代（跨兩個帶後面那個）。
- **部落史**：`.built` 改成從地塊來：每塊 `doneAt != nil` 的出一條，時刻用 `doneAt`。拆掉就沒有那一條。

#### 3.1.5 `Design/WordsTribe.swift` 要加的（規則層寫，另外兩人用）

```swift
static func goodsName(_ goods: TribeGoods) -> String   // 穀子、石頭、顏料、木頭、獸皮、陶土
static func smallName(_ god: TribeGod) -> String        // 麥田、石堆、圖騰、柴堆、皮帳、陶罐（earth、forge、wisdom、stars、strength、nameless）
/// tier 0 → smallName；1...3 → buildingName
static func thingName(_ god: TribeGod, tier: Int) -> String
```

改字：`history` 的 `.era` →「部落進了農耕時代」；`.built` →「\(thingName)蓋好了」。

### 3.2 像素圖（畫面照這個接）

```swift
/// 外面叫村民拜一次：seq 變了就播一次
struct PixelWorship: Equatable {
    /// 朝哪一塊地
    var plot: Int
    /// true＝剛蓋好：全體拜。false＝只送了一部分：最近的 1–2 個拜
    var full: Bool
    /// 每次加 1
    var seq: Int
    /// 截圖走查用：定格在舉手那一格，不結束
    var hold = false
}

/// 首頁整頁的部落場景：上面是天空（照時代與深淺色），horizonY 以下是地面與 6×4 的格子，
/// 最底下一排是營火與走動的村民。自己不管安全區，給多大畫多大。
struct PixelField: View {
    var era: TribeEra
    /// TribeSnapshot.plots，固定 24 個
    var plots: [TribePlotState]
    var folk: Int
    var hasFire: Bool
    /// 還在出沒的精怪、已經學會儀式的（跟舊場景一樣站在地平線左右兩邊）
    var spirits: [TribeSpiritKind]
    var learned: [TribeSpiritKind]
    /// 地面從這個 y 開始（這個 View 自己的座標，單位點）
    var horizonY: CGFloat
    /// 半頁開著的那一塊：畫一圈框；沒有是 nil
    var picked: Int?
    var worship: PixelWorship?
    /// 這一頁現在看不到（滑到別頁、被整頁蓋住）：停掉走動
    var paused = false
    /// 讀屏念每一塊地的字（畫面給）
    var label: (Int) -> String
    /// 點到第幾塊地（0...23，含還沒開的）。點到別的地方不叫
    var onTap: (Int) -> Void
}

/// 單一樣東西的小圖。tier 0 是小東西。built false 畫淡灰剪影
struct PixelIcon: View {                 // 欄位不變，只是 tier 收 0
    var god: TribeGod
    var tier: Int
    var color: TomatoColor
    var built: Bool
    var size: CGFloat
}

/// 蓋到幾成的小圖（半頁「蓋到一半」用）
struct PixelRise: View {
    var god: TribeGod
    var tier: Int
    var color: TomatoColor
    var share: Double
    var size: CGFloat
}

struct PixelFire: View { var size: CGFloat }   // 照舊

enum PixelArt {
    // 原有的照舊（building(_:tier:) 的行為不變，測試還在用）
    static let smalls: [TribeGod: PixelSprite]
    /// tier 0 → 小東西；其他 → building
    static func thing(_ god: TribeGod, tier: Int) -> PixelSprite
}
```

格子換算全在像素圖這邊（`UI/PixelFieldLayout.swift`，純算，可測）：

```swift
struct PixelFieldGrid: Equatable {
    /// 一格幾個螢幕像素；橫的幾格
    let unit: Int
    let cols: Int
    init(size: CGSize, horizonY: CGFloat, displayScale: CGFloat)
    /// 第幾塊地的框（點，PixelField 的座標）
    func frame(of plot: Int) -> CGRect
    /// 點在哪一塊地上；不在格子上回 nil
    func plot(at point: CGPoint) -> Int?
}

enum PixelFieldLayout {
    /// 這麼寬的場景，地面原本要多高（點）：整頁部落算 horizonY 用
    static func naturalGround(width: CGFloat, displayScale: CGFloat) -> CGFloat
}
```

格子的數字（放 `Tokens.TribeArt`，照原型）：

| 代號 | 值 | 意思 |
|---|---|---|
| `fieldRows` | 104 | 地面原本幾格高 |
| `plotWide`／`plotTall` | 19／20 | 一塊地幾格 |
| `plotTop` | 25 | 地面上緣到第一排的腳 |
| `sceneColumns` | 120（原有） | 橫的至少幾格 |

- `unit = max(1, min(widthPx / sceneColumns, groundPx / fieldRows))`，`groundPx` 是 `horizonY` 到底邊。地面比 104 格高時，格子**貼著底邊**，多的空在地平線與第一排中間。
- 6 欄置中：`x0 = (cols - 6 * plotWide) / 2`。第 r 排的腳在「底邊往上 `(fieldRows - plotTop - r * plotTall)` 格」。
- 一塊地的東西水平置中、腳踩在那一排的腳上。空地畫一個小「＋」；還沒開的畫一塊淡色；在蓋的先畫淡灰剪影再由下往上畫到 `share`（沿用 `PixelSprite.lower`）。
- 最底下 19 格：營火在正中（`hasFire` 才畫，兩拍輪流），村民在這一排走。
- 太陽、雲、樹、柵欄、石牆都貼著地平線，往上不超過 40 格；再上面留給時間與按鈕的字。
- 天空與地面的顏色沿用 `Tokens.TribeArt.look(era)`（已有深色那一組）。

**村民走動與崇拜**（`UI/PixelFolk.swift`，時間都用傳入的秒數，不讀真的時鐘）：

```swift
enum PixelPose: Equatable { case walk, raise, bow }

/// 一個村民此刻在哪、什麼姿勢。share 是橫的幾成（0 貼左、1 貼右）
struct PixelStance: Equatable {
    var share: Double
    var pose: PixelPose
}

/// 正在播的一次崇拜
struct PixelRite: Equatable {
    var worship: PixelWorship
    /// 開始的時刻（秒）
    var start: Double
    /// 那塊地的中心在橫的幾成
    var target: Double
}

enum PixelFolk {
    /// 平常走到哪：只看第幾個與時間，每次算都一樣（不用亂數、不存狀態）
    static func walk(index: Int, time: Double) -> Double
    /// 這次誰要拜：full 是全部；不是 full 是開始那一刻離 target 最近的 min(riteFew, count) 個
    static func joins(count: Int, rite: PixelRite) -> [Int]
    /// 這次崇拜全長幾秒（走過去＋拜＋走回來；still 是減少動態：只有停住那一段）
    static func length(still: Bool) -> Double
    /// rite 是 nil 或已經播完：walk。播放中沒參加的照常走
    static func stance(index: Int, count: Int, time: Double, rite: PixelRite?, still: Bool) -> PixelStance
    /// 那塊地上方的光點：各自往上飄了幾格（still 時固定在原地、不飄）。播完是空的
    static func sparks(time: Double, rite: PixelRite?, still: Bool) -> [Int]
}
```

崇拜的時間軸（一般）：

| 段 | 多久 | 參加的人 |
|---|---|---|
| 走過去 | `riteGather` 0.3 秒 | 從 `walk` 的位置滑到 target 附近（幾個人左右排開，不疊在一起） |
| 拜 | `riteBows` 3 次，一共 `riteTime` 1.6 秒 | `raise`、`bow` 輪流，從 `raise` 開始；光點往上飄 |
| 走回去 | `riteGather` 0.3 秒 | 滑回那一刻 `walk` 該在的位置，姿勢是 `walk` |

- 減少動態效果（`still`）：不走位、不彎腰。參加的人原地換成 `raise`，停 `riteStill` 1.0 秒再換回 `walk`；光點畫出來但不動。
- `hold` 是 true：一直是「拜」那一段的第一格（`raise`），光點在起點。
- 播放中又來一次（`seq` 再變）：從頭播新的。
- 只有 1 個村民：就他一個拜。
- 誰驅動：`PixelField` 自己。`worship?.seq` 變了就記下開始時刻（`@State`）；`TimelineView` 平常每 `walkBeat` 一拍，崇拜中每 `riteBeat` 一拍；減少動態時 `TimelineView` 停著，用 `.task(id: seq)` 睡 `riteStill` 再清掉。`paused`、進背景時走動停，崇拜照樣要能收尾（清掉狀態）。
- 震動不在像素圖這邊。

`Tokens.TribeArt` 新增（像素圖的檔。調度者說放 TokensTribe，這裡放在同一組的 `TokensTribeArt.swift`，因為 `TokensTribe.swift` 是畫面的檔）：`walkBeat = 0.42`、`riteBeat`（約 0.13）、`riteGather = 0.3`、`riteTime = 1.6`、`riteBows = 3`、`riteStill = 1.0`、`riteFew = 2`、`sparkCount = 5`、`sparkRise`（飄幾格）、`fieldRows`、`plotWide`、`plotTall`、`plotTop`、`skylineRows = 40`。

**要畫的圖**

| 圖 | 檔 | 說明 |
|---|---|---|
| 石堆 | 沿用 `PixelArtScenery.rock` | 10×6 |
| 麥田 | 沿用 `PixelArtScenery.wheat` | 16×5 |
| 圖騰 `totem` | 新，`PixelArtSmalls` | 木柱，臉或條紋用 `T`／`t`（標籤色）。不用 `standard`：它是寫死的紅旗，跟青銅時代右下角撞 |
| 柴堆 `woodpile` | 新 | 原型是 10×4，可以加高一點 |
| 皮帳 `tent` | 新 | 不用 `hut`：那是無名之神第一棟「小屋」，兩個長一樣會分不出來 |
| 陶罐 `pot` | 新 | 帶一圈 `T` |
| 村民舉手、彎腰 | 新，`PixelArtPoses`：`villagerRaise`、`villagerBow`、`farmerRaise`、`farmerBow` | 跟原本的 `villager`、`farmer` 同寬；腳的位置不變 |

新圖每張 ≤ 16 格寬、每行一樣寬、只用色盤裡的字（`PixelArtTests` 會查）。`PixelArt.all` 要含新圖。

**讀屏**：畫布本身 `accessibilityHidden(true)`。`PixelField` 在上面疊看不見的元件，位置用 `grid.frame(of:)`：
- 有東西的、空的（已開的排）每塊一個，`accessibilityLabel(label(index))`、`.isButton`、點兩下叫 `onTap(index)`。
- 還沒開的排：每排只放第一塊（一排一個），同樣叫 `label`、`onTap`。
- 點擊用 `SpatialTapGesture`（`.onEnded { grid.plot(at: $0.location) }`），整個畫布 `contentShape(Rectangle())`。

### 3.3 畫面

#### 首頁怎麼疊（部落開著、待機）

```
HomeScreen.content（待機）
└─ HomeIdle                          ← 前景，安全區內，左右有頁邊距
   ├─ 上面那塊：在做什麼、大時間、只這一顆那行
   └─ 下面那塊（VStack）：背景音・開始鈕・標籤 那排 ＋ TribeStockRow
      └─ 整塊發 TribeSkylineKey（Anchor<CGRect>，照 JarStartKey 的寫法）
   .backgroundPreferenceValue(TribeSkylineKey.self) → TribeYard（背景）
      .padding(.horizontal, -Tokens.Layout.screenMargin).ignoresSafeArea(edges: .vertical)
HomeScreen.overlay(.topTrailing)：TribeEraChip（待機與休息才有）
```

- `HomeIdleStack` 的算法不動：下面照舊留 `pileShare`（最少 `pileMin`），只是留給的東西從番茄堆換成地面。物資列算在「開始鈕那排」那一塊裡，所以開始鈕會比現在高一點。
- 地平線：`horizonY = 那一塊的 maxY + Tokens.TribePage.skyGap`（在背景的 `GeometryReader` 裡用 anchor 換算）。
- 前景的空白處不加 `contentShape`，點擊才會落到後面的地塊（`HomeIdle` 現有註解同一條）。
- **部落關掉**：沒有背景場景、沒有物資列、沒有時代鈕；版面就是現在的樣子少了番茄堆（下面空著）。
- **計時中、鈴響**：`content` 的那兩個分支本來就不掛這些；時代鈕自己看 `phase`。`phase` 變成 focus／bell 時半頁、日記、整頁全部收掉。
- **休息**：`TribeGainCard`（取代 `TribeRiseCard`，同一個位置）。點了開整頁 `TribeScreen`（`fullScreenCover`）：同一個 `TribeYard` 鋪滿，上面一排 `TribeStockRow`，右上「關閉」。休息到點或按了回去（`phase` 不是 rest／idle）整頁自己收。這樣剛拿到物資的那五分鐘就能蓋。
- **日記入口**：`TribeEraChip`，右上角（原本帳篷鈕的位置）。膠囊：時代名＋書的圖示（SF Symbol `book`），讀屏「日記，石器時代」。點了開半頁：`NavigationStack { TribeDiary(...) }`，右上關閉。

#### 畫面自己的型別（名字固定，內部自己決定）

```swift
/// 首頁、休息卡、整頁部落共用的那一份：算好的 snapshot、開著哪塊地、那句話、拜的訊號。
/// HomeScreen 用 @State 拿著，.environment 傳下去（PagerMotion 的做法）
@MainActor @Observable
final class TribeDesk {
    private(set) var snapshot: TribeSnapshot?
    /// 半頁開著的那一塊
    var picked: Int?
    private(set) var toast: TribeToast?
    private(set) var worship: PixelWorship?
    /// 蓋好幾次了：數字變了輕震一下
    private(set) var finished = 0
    /// 哪一種物資的數字要跳一下（typeId）；每次換一個新的 TribeBump 才會再跳
    private(set) var bump: TribeBump?

    /// 紀錄、標籤、地塊變了才叫；不在每次重畫時算
    func refresh(_ state: AppState, book: TribeBook, now: Millis)
    /// 點了一塊地：沒有火、還沒開 → 只出那句話；其他 → picked = index
    func tap(_ plot: Int)
    func start(_ offer: TribeOffer, state: AppState, book: TribeBook, now: Millis)
    func give(state: AppState, book: TribeBook, now: Millis)
    func clear(state: AppState, book: TribeBook, now: Millis)
    /// 剛收下的那顆：now - gain.time < gainWindowMs 而且這顆還沒講過，就出那句話＋跳一下
    func greet(now: Millis)
    func closeAll()
}

struct TribeToast: Equatable, Identifiable { var id: Int; var text: String }
struct TribeBump: Equatable { var typeId: String; var seq: Int }

struct TribeYard: View { var horizonY: CGFloat; var paused: Bool }   // PixelField＋半頁＋那句話
struct TribeStockRow: View { var stocks: [TribeStock]; var bump: TribeBump? }
struct TribePlotSheet: View { var plot: Int }                         // 三種內容照 snapshot.plots[plot]
struct TribeGainCard: View { var run: RestRun; var onOpen: () -> Void }
struct TribeEraChip: View { var era: TribeEra; var action: () -> Void }
struct HomeTribe: ViewModifier                                         // 時代鈕、日記半頁、整頁、refresh 的時機
struct TribeSkylineKey: PreferenceKey                                  // Anchor<CGRect>?
```

動作之後（`TribeDesk` 裡，照 `TribeDone`）：

| 結果 | 那句話 | 拜 | 震 |
|---|---|---|---|
| `started`、`finished` | 「石堆蓋好了」 | `PixelWorship(plot:, full: true, seq: +1)` | `finished += 1` → 輕震一次 |
| `started`、沒滿 | 「石斧動工了，先送了 120 份」 | `full: false` | 不震 |
| `gave`、`finished` | 「石斧蓋好了」 | `full: true` | 輕震一次 |
| `gave`、沒滿 | 「送了 120 份，石斧又高了一點」 | `full: false` | 不震 |
| `cleared` | 「300 份石頭退回倉庫」＋那一種物資跳一下 | 不拜 | 不震 |
| 失敗 | `noFire`、`locked`、`laterFirst` 各一句（下表）；其他失敗不出字（畫面本來就不會讓人按到） | 不拜 | 不震 |

- 收下番茄只有物資數字跳一下＋那句話，**不拜**。
- 震動：`.haptic(.impact(weight: .light), trigger: desk.finished)` 掛在 `TribeYard`。一個動作最多這一次。收下那一下的震照舊由 `RootView` 發。
- 動工、送、拆成功後半頁收掉。
- 那句話：最上面一條深色膠囊，`Tokens.TribePage.toastSeconds` 後淡掉；`accessibilityAddTraits(.updatesFrequently)` 不用，改成出現時 `AccessibilityNotification.Announcement(text).post()`。
- 減少動態：數字不跳（`NumberChange` 已經會自己處理）、那句話直接出現；崇拜的簡化在像素圖那邊。
- `refresh` 的時機：`onChange(of: model.state.days, initial: true)`、`onChange(of: model.state.settings.types)`、`onChange(of: book.plots)`、`onChange(of: book.isOn)`。`greet` 在 `refresh` 之後叫。
- `paused`：`model.page != .home`，或整頁部落蓋在上面時底下那一個。

#### 物資列

- 只列 `earned >= 1` 的標籤（還沒拿過的不列，不出現一排 0）；一個都沒有就整列不畫。
- 一個膠囊：標籤色的小方塊＋「石頭 120」。最多 `chipMax` 6 個、一排 `chipPerRow` 3 個，現在選著的標籤排第一個，其他照設定的順序。
- 數字用 `.modifier(NumberChange(value:))`；`bump` 對到的那一個放大一下（`Tokens.Motion` 的代號）。
- 讀屏：「石頭 120 份，工作」。

#### 半頁三種內容（`SheetCard`）

| 那塊地 | 標題 | 內容 |
|---|---|---|
| `.empty` | 這塊地要蓋什麼 | `offers` 裡 `canStart` 的每一列：小圖 `PixelIcon`、名字、「石頭 300 份，可以先送一部分」或「石頭 50 份」、右邊「你有 120」。一列都沒有：「倉庫裡的物資還不夠。小東西要 50 份。」。有蓋不起的：最下面「還有 3 樣要等物資。想要哪種物資，就用那個標籤專注。」 |
| `.site` | 工作的石斧 | 小字「蓋到一半」、`PixelRise`、`TribeBar`、「石頭 120／300」、大鈕「送 120 份石頭過去」（`canGive` 是 0 時不能按，字換成「石頭用完了，用「工作」專注就有」）、文字鈕「不蓋了，120 份全部退回」 |
| `.done` | 工作的石斧 | `PixelIcon`、「300 份石頭蓋的，是你用「工作」專注 5 小時換來的。」、「鍛造之神管這一棟。」（小東西沒有這句）、文字鈕「拆掉，300 份全部退回」（`laterFirst` 時按了只出「要先拆後面那一棟」） |

拆掉與不蓋了都會全退、可以再蓋，所以不另外跳確認框。

#### `Design/WordsTribeUI.swift` 新詞（畫面的檔；舊的 `siteTitle`、`full`、`startFirst`、`startNext`、`goVillage`、`noFire`、`fireWhy`、`dayFull`、`siteName`…`rise` 沒人用就刪）

| 代號 | 字 |
|---|---|
| `title` | 部落 |
| `diary` | 日記 |
| `goTribe` | 去部落 |
| `gain(_:)` | 「石頭 +25，進倉庫了」；第一顆「部落點起了營火。石頭 +25」；`amount` 是 0「工作 25 分，今天的物資領完了」 |
| `eraOpened(_:)` | 「進了農耕時代，多開了一排地」（`gain.era` 有值時接在後面當第二句） |
| `needFire` | 先收下第一顆番茄，部落才點得起火 |
| `rowLocked(_:hours:)` | 農耕時代才會開墾到這裡，還差 3 小時 20 分 |
| `menuTitle` | 這塊地要蓋什麼 |
| `houseCost(_:)`／`smallCost(_:)` | 石頭 300 份，可以先送一部分／石頭 50 份 |
| `have(_:)` | 你有 120 |
| `menuShort` | 倉庫裡的物資還不夠。小東西要 50 份。 |
| `menuWait(_:)` | 還有 3 樣要等物資。想要哪種物資，就用那個標籤專注。 |
| `thingTitle(_:)` | 工作的石斧 |
| `halfway` | 蓋到一半 |
| `amount(_:)` | 石頭 120／300 |
| `give(_:)`／`giveNone(_:)` | 送 120 份石頭過去／石頭用完了，用「工作」專注就有 |
| `drop(_:)`／`tearDown(_:)` | 不蓋了，120 份全部退回／拆掉，300 份全部退回 |
| `madeOf(_:)` | 300 份石頭蓋的，是你用「工作」專注 5 小時換來的。 |
| `godLine(_:)` | 鍛造之神管這一棟。 |
| `laterFirst` | 要先拆後面那一棟 |
| `built(_:)`／`begun(_:)`／`raised(_:)`／`refunded(_:)` | 石堆蓋好了／石斧動工了，先送了 120 份／送了 120 份，石斧又高了一點／300 份石頭退回倉庫 |
| `stockSpoken(_:)` | 石頭 120 份，工作 |
| `plotSpoken(_:index:)` | 空地：「空地，第 1 排第 3 塊」；在蓋：「石斧，蓋到一半，石頭 120／300」；蓋好：「石堆」；沒開：「第 3 排，農耕時代才會開墾」 |
| `eraChipSpoken(_:)` | 日記，石器時代 |

數字（50、300）一律從 `TribeRule` 與型別帶，不寫在字串裡。寫字的規矩照舊：短、具體；不准「不是 X 而是 Y」、三段排比、「解鎖」「開啟」「旅程」；不催、不出現「0 份」當責備。

#### `Design/TokensTribe.swift`（`Tokens.TribePage`）

留：`icon`、`iconLarge`、`bar`、`dateColumn`、`riseWindowMs`（改名 `gainWindowMs`，一樣 3000）。刪：`door`。新增：`skyGap`（開始鈕那塊到地平線，用 `Tokens.Layout.group`）、`chipDot`、`chipMax = 6`、`chipPerRow = 3`、`toastSeconds = 2.0`、`coverSky`（整頁部落時地平線在高的幾成，建議算 `高 - naturalGround`，放不下才用這個比例）。

#### 設定

「手感」區拿掉傾斜那一列，只剩部落開關；整區包在 `if let tribe` 裡（不然會剩一個空的區）。標籤字用 `WordsTribeUI.title`（部落）。

## 4. 追加：給物資之後村民會拜（多米 12-22 追加）

已併進上面，這裡收成一張表方便對：

| 項 | 定案 | 誰做 |
|---|---|---|
| 觸發 | 動工（含小東西一次付滿）、送物資，成功之後各一次。收下番茄、拆掉、放棄不觸發 | 畫面（`TribeDesk` 照 `TribeDone.deed`） |
| 回傳值 | `TribeDone` 的 `deed`、`plot`、`finished`、`moved` | 規則層 |
| 入口 | `PixelField.worship: PixelWorship?`，`seq` 變了播一次 | 像素圖 |
| 內容 | 走到那塊地下面，舉手、彎腰來回 3 次約 1.6 秒，光點往上飄，拜完走回去 | 像素圖 |
| 強度 | 蓋好：全體拜＋輕震一次。只送一部分：最近 1–2 個拜、不震 | 像素圖（幾個人）、畫面（震） |
| 1 個村民 | 就他一個拜 | 像素圖 |
| 減少動態 | 不走位不彎腰，舉手停約 1 秒；光點不飄 | 像素圖 |
| 計時中、鈴響 | 不會發生（沒有場景） | — |
| 數字 | `Tokens.TribeArt` 的 `rite*`、`spark*` | 像素圖 |
| 截圖 | `DOUZHANG_PAGE=tribe-worship` → `PixelWorship(plot:, full: true, seq: 1, hold: true)` | 畫面 |

## 5. 測試

### 5.1 規則層

`TribeLandTests`
1. 預設五個標籤對穀子、石頭、顏料、木頭、獸皮；自訂標籤是陶土。
2. 兩個自訂標籤各自一份餘額，互不相通。
3. 餘額＝累計−已花；累計照每日上限（一天 700 分 → 360＋120＝480 份）。
4. 作廢的不給。
5. 紀錄變少（已花 300、累計只剩 100）：餘額 0、那棟還是 `done`、`canGive` 0。
6. 那種情況拆掉：餘額是 `max(0, 100 - 0)` = 100，不是 300。
7. 刪掉的標籤不在 `stocks`、`offers`；它蓋的還在 `plots`，名字是刪掉時的。
8. 石器開 2 排、農耕 3 排、青銅 4 排；沒開的空地是 `locked(那個時代)`。
9. 沒開的排上有東西：照樣是 `site`／`done`。
10. 村民數：蓋好 0、1、2、3、10、11、20 樣 → 1、1、2、2、6、6、6；在蓋的不算。
11. `offers`：新的線出第 1 棟＋小東西；有工地時只出小東西；蓋好 3 棟只出小東西。
12. `canStart`：大房子餘額 1 就可以；小東西 49 不行、50 可以。
13. `laterFirst`：第 1 棟蓋好、第 2 棟在蓋 → 第 1 棟 true；第 2 棟拿掉 → false。
14. `clean` 八種情況逐條（3.1.3）。
15. `whole`：NaN、負的、1e300 都不當掉。
16. 沒有番茄：`hasFire` false、`folk` 1、`plots` 24 個。

`TribeMoveTests`（查回傳的結果種類）
17. 沒有火動工 → `.noFire`。
18. 沒開的排 → `.locked(.farming)`；index 24 → `.outOfRange`；有東西 → `.taken`。
19. 跳過順序（直接要第 2 棟）、同線第二個工地 → `.notOffered`。
20. 小東西餘額 30 → `.short(need: 20)`；大房子餘額 0 → `.short(need: 1)`。
21. 小東西動工：`deed .started`、`finished true`、`moved 50`、有 `doneAt`。
22. 大房子餘額 120 動工：`finished false`、`moved 120`、`paid 120`、沒有 `doneAt`。
23. 大房子餘額 500 動工第 1 棟：`moved 300`、`finished true`、餘額剩 200。
24. 送：餘額 100、差 180 → `deed .gave`、`moved 100`、`finished false`；再有 200 → `moved 80`、`finished true`。
25. 送到蓋好的 → `.alreadyDone`；餘額 0 → `.nothingToGive`；空地 → `.nothingHere`。
26. 拆蓋好的：`deed .cleared`、`moved 300`、`finished false`、餘額回來。
27. 不蓋了（工地）：`moved` 是已付的。
28. 有後面一棟時拆前面 → `.laterFirst`；先拆後面再拆前面都成功。
29. 拆掉第 1 棟後 `offers` 又出第 1 棟。
30. 小東西可以重複蓋很多個。

`TribeGainTests`
31. 沒有番茄 nil；只有一顆 `isFirst`。
32. 25 分 → `amount 25`；延長 5 分 → 30。
33. 今天已經 600 分之後的那顆 → `amount 0`。
34. 跨過 360 的那顆切開算（350 之後再 20 分 → 15）。
35. 這顆讓總時數過 20 小時 → `era .farming`；沒過是 nil。
36. 最後那顆的標籤刪掉了 → nil。

`TribeUpgradeTests`
37. `{"t2": [a, b], "t1": [c]}` → index 0 是 t1 第 1 棟、1 是 t2 第 1 棟、2 是 t2 第 2 棟，都付滿、`doneAt` 是原時刻。
38. 超過 3 個時刻只取前 3；超過 24 棟後面的不放。
39. 空的 → 空的。

`TribeBookTests`（重寫）
40. 新的本子是空的、開關預設開；開關存 UserDefaults。
41. 動工後存檔，重開讀得回來。
42. 只有 v1 檔：升級出地塊、看過的卡與神諭週帶過來、資料夾裡多一個 v2 檔、v1 檔內容沒變。
43. v2 已經在：不再看 v1（改 v1 內容重開，地塊不變）。
44. v2 壞檔：當空的，之後動工照樣存得進去。
45. 少欄位、多不認得的欄位照樣讀。
46. `reset`：空的、開關不動、v1 檔不在了、重開不會再升級出東西。
47. 不給資料夾只放記憶體，也不升級。
48. 動作失敗時 `plots` 不變、不寫檔。

`TribeRuleTests`：`TribePowerTests` 全部不動。`TribeLineTests` 留時代那三條與「預設標籤照編號對神職」，其餘（差神力、可以蓋、第三棟不等時代、蓋完、刪掉的標籤）刪掉，內容由上面 1、7、11 取代。`TribeSample.shot`／`line` 的 `built:` 參數拿掉。
`TribeStoryTests`：精怪、神諭不動。部落史：「村子進了農耕時代」改「部落進了農耕時代」；「蓋好的建築照時刻排進去」改用地塊；加一條小東西也會寫、拆掉就沒有。

### 5.2 像素圖

`PixelArtTests`：留圖的那幾條（每行一樣寬、色盤、18 棟不一樣、帶標籤色、超出範圍、精怪與儀式、三個時代、併成一段、小圖置中）。刪四條舊場景的（格線、排在中間、十八棟排得下、讀屏那句）。加：
1. 六位神都有小東西的圖，六張都不一樣；`thing(_, tier: 0)` 是小東西、1...3 跟 `building` 一樣。
2. 皮帳跟小屋不是同一張。
3. 四張姿勢圖跟原本的村民同寬。

`PixelFieldTests`
4. 1179×2622 像素、地面 936 像素：`unit` 9；24 塊的框互不重疊、都在畫面內、都在 `horizonY` 以下。
5. 每塊框的中心丟回 `plot(at:)` 得到自己；天空、格子外回 nil。
6. 地面不夠高（SE：750 寬、地面 424 像素）：`unit` 變小，24 塊還是都在地面內。
7. 地面比 104 格高：格子貼底，第一排的腳離地平線變遠。
8. 大小是 0 不當掉。

`PixelFolkTests`（時間都是傳進去的數字）
9. `walk` 永遠在 0...1；同樣的輸入同樣的輸出；兩個村民不會一直在同一個位置。
10. 沒有 rite：`pose` 是 `walk`。
11. `full`：6 個人全部在 `joins`；不是 `full`：2 個，而且是開始那一刻離 target 最近的；只有 1 個人：就他。
12. 拜的那一段：參加的人只會是 `raise` 或 `bow`，第一格是 `raise`，`bow` 出現 `riteBows` 次；沒參加的一直是 `walk`。
13. 走過去那一段結束時，參加的人離 target 很近；`length(still: false)` 之後全部是 `walk`，位置等於 `walk(index:time:)`。
14. `still`：位置不變、沒有 `bow`、`riteStill` 內是 `raise`、之後是 `walk`。
15. `hold`：過再久都是 `raise`。
16. `sparks`：拜的時候有 `sparkCount` 顆、越來越高；`still` 時不動；播完是空的。

### 5.3 畫面

`TribeUIWordsTests`：`gain` 三種、`eraOpened`、半頁每一句、四種動作後的那句、`plotSpoken` 四種、`stockSpoken`。字裡沒有「村子」。
`TribeDeskTests`（`@MainActor`，`TribeBook(folder: nil, defaults: nil)`）：
1. 沒有火點地：`picked` 還是 nil、有那句話。
2. 點沒開的排：那句話帶還差多久。
3. 蓋好（小東西）：`finished` 加 1、`worship.full` true、`seq` 加 1、`picked` 清掉。
4. 只送一部分：`finished` 不變、`worship.full` false。
5. 拆掉：`worship` 不變、`bump` 換新的。
6. `greet`：三秒內的那顆講一次，再叫不重講；超過三秒不講。

### 5.4 既有測試要動的

| 檔 | 誰 | 怎麼動 |
|---|---|---|
| `TribeSiteTests.swift` | 規則層 | 刪 |
| `TribeRuleTests.swift`、`TribeStoryTests.swift`、`TribeBookTests.swift` | 規則層 | 照 5.1 |
| `PixelArtTests.swift` | 像素圖 | 照 5.2 |
| `HomeIdleSplitTests.swift`、`AppModelJarTests.swift`、所有 `Jar*Tests.swift`、`SettingsLogicTests.swift` | — | 不動，答案不變 |

### 5.5 截圖走查

`LaunchOptions`（畫面）：刪 `opensTribe`；留 `tribeDiary`（`tribe-diary`：一打開就開日記半頁）；加

```swift
/// "tribe-plot-7" → 7：一打開就開那塊地的半頁
static var tribePlot: Int?
/// "tribe-worship"：村民定格在舉手那一格（朝 make_state 擺好的那一塊）
static var tribeWorship: Bool
/// "tribe-cover"：休息時一打開就開整頁部落
static var tribeCover: Bool
```

`make_state.py`（畫面）：`tribe` 情境照舊寫 `tribe.v1.json`（順便驗升級）。加情境 `tribe-v2`：idle 的紀錄再多幾天（到農耕時代），寫 `tribe.v2.json`：index 0 工作第 1 棟蓋好、1 工作第 2 棟付 120、2 閱讀的圖騰、6 一般的麥田、7 一般的農田蓋好，其他空。

`screens.sh` 的 `shots`：

| 名字 | 情境 | 頁 | 看什麼 |
|---|---|---|---|
| `01-home-empty`（原有） | empty | home | 沒有火的空部落，沒有物資列 |
| `02-home-idle`、`13-home-idle-dark`（原有） | idle | home | 有火、有物資、還沒蓋；深色 |
| `04-home-rest`、`41-rest-first`、`43-rest-dark`（原有） | rest | home | 休息卡「穀子 +25，進倉庫了」／「部落點起了營火」 |
| `35-tribe-built`、`36-tribe-built-dark` | tribe-v2 | home | 蓋了幾樣、一個工地、農耕三排 |
| `37-tribe-bronze`、`38-tribe-bronze-dark`（原有改頁） | tribe | home | v1 升級後自動擺好、青銅四排 |
| `39-tribe-diary`（原有） | tribe | tribe-diary | 日記半頁 |
| `40-tribe-menu` | tribe-v2 | tribe-plot-3 | 空地選單 |
| `42-tribe-site` | tribe-v2 | tribe-plot-1 | 蓋到一半 |
| `44-tribe-done` | tribe-v2 | tribe-plot-0 | 蓋好的 |
| `45-tribe-worship` | tribe-v2 | tribe-worship | 村民舉手、光點 |
| `46-tribe-cover` | rest | tribe-cover | 休息時的整頁部落 |
| `47-home-plain` | idle | home | 部落關掉 |

- 原本的 `35-tribe`、`36-tribe-dark`、`40-tribe-empty`、`42-tribe-first` 拿掉（那一頁沒有了）。
- `47-home-plain`：這一張之前 `xcrun simctl spawn "$UDID" defaults write "$BUNDLE" tribe.isOn -bool NO`，拍完 `defaults delete "$BUNDLE" tribe.isOn`。放在迴圈裡用名字判斷，或排最後一張再還原。

## 6. 風險與沒把握的地方（動手前先看）

| # | 哪裡 | 會怎樣 | 怎麼避 |
|---|---|---|---|
| 1 | SwiftFormat `--lint`（CI 比 SwiftLint 先跑） | 多行集合少結尾逗號、一行超過 100、參數沒照 before-first 換行就紅 | 多行的陣列／字典／呼叫結尾都加逗號；長簽名每個參數一行 |
| 2 | `--strict`：警告就是錯 | 檔 > 300 行、函式 > 40 行、型別 > 200 行、一行 > 100 字 | 檔已經照第 2 節切好；`TribeLand` 的三個動作分在 `TribeLandMoves.swift`；painter 一段一個函式 |
| 3 | `identifier_name` 最少 3 個字 | `i`、`n`、`g`、`to`、`up`、`no` 這類變數與 enum case 會被擋 | 只有 `id`、`x`、`y`、`z`、`ms`、`xs`、`s`、`m`、`l`、`xl` 例外 |
| 4 | 寫死數值四條 | `.padding(8)`、`spacing: 4`、`cornerRadius: 12`、`duration: 0.3`、`.easeOut`、沒指定曲線的 `withAnimation {`、`Color(red:`、`#RRGGBB` | 全部走 `Tokens`；動畫用 `Tokens.Motion.*` 或 `Feel.change`；像素色用 `TintPair(0x…)` 放 `TokensTribeArt.swift` |
| 5 | `force_unwrapping`、`force_try` 是錯 | `plots[index]!`、`costs[tier]`（越界會當） | 一律 `guard let`、`indices.contains` |
| 6 | `Int(Double)` | NaN、無限大、超大數直接當掉（匯入檔的 `len` 給 1e300 是已知缺口） | 一律走 `TribeRule.whole` |
| 7 | `[Int: TribePlot]` 的 JSON | `JSONEncoder` 對 Int 鍵會寫成 `{"0": …}`，讀也收字串鍵；但字典的走訪順序不固定 | 任何「照順序」的邏輯先 `keys.sorted()`；測試不要比 JSON 字串 |
| 8 | 自訂 `init(from:)` | 寫在 struct 本體會吃掉逐欄建構子 | 照 v1：寫在 extension |
| 9 | `Result` 的錯誤型別 | `TribeFail` 沒有 `: Error` 編不過 | 已寫在型別上 |
| 10 | 型別被刪 | `TribeLine`、`TribeNext`、`TribeStep`、`PixelBuilding`、`PixelScene`、`PixelWords`、`PixelGrid`、`PixelLayout`、`TribeBook.built` 還有人用就整包編不過 | 三個人收工前各自 grep 這些名字（含測試）；畫面的人特別查 `TribeDiary`、`TribeParts`、`SettingsScreen` |
| 11 | `TribeBar`、`TribeNote` | 在要刪的 `TribeSiteCard.swift` 裡 | 先搬進 `TribeParts.swift` 再刪檔 |
| 12 | 背景收不到點擊 | 前景容器加了 `contentShape` 或底色，地塊就點不到 | `HomeIdle`、`HomeIdleStack` 的空白處不加；物資列只有膠囊本身可點 |
| 13 | 點擊位置 | `onTapGesture { location in }` 的多載在不同 SDK 會選錯 | 用 `SpatialTapGesture().onEnded { $0.location }` |
| 14 | `Canvas` 的 closure | 不能抓 `inout`；每一幀建 `PixelInks` 會慢 | 照舊場景：先在外面組好 painter（值型別）再丟進 closure |
| 15 | `TimelineView` 停著時崇拜收不了尾 | 減少動態或 `paused` 時村民卡在舉手 | 用 `.task(id: seq)` 計時清狀態，不靠 timeline |
| 16 | 兩個 `.sheet` | 同一個 View 上掛兩個 `sheet` 只有一個會開 | 地塊半頁掛在 `TribeYard`、日記掛在 `HomeTribe`、原有的掛在 `HomeScreen`，各在不同的 View |
| 17 | 整頁與半頁疊著 | `fullScreenCover` 裡的 `TribeYard` 與底下那個同時活著，各開各的半頁 | `picked` 只有一份在 `TribeDesk`；底下那個 `paused` 而且不掛半頁（`TribeYard` 加一個 `presents: Bool`，自己的事，不算跨人介面） |
| 18 | `@Environment(TribeBook.self) private var book: TribeBook?` | 測試與預覽沒注入時是 nil | 照現有寫法用 optional，nil 就當部落關著 |
| 19 | 小手機 | iPhone SE 地面只有約 210 點，一塊地約 38 點寬，比 44 點小一點 | 先接受；截圖走查沒有 SE，多米真機不是 SE。要修就調 `Tokens.Home.pileShare`，那是下一步的事 |
| 20 | 天空上的字 | 大時間、那句是主題色，壓在三種天空（淺、深各一）上可能不夠清楚 | 看 `02`、`13`、`35`–`38` 六張；不夠清楚先加深天空色（像素圖的檔），不改主題 |
| 21 | 物資列讓開始鈕變高 | 兩排物資時開始鈕往上約 60 點，可能頂到大時間 | 物資列用小字級膠囊；看 `35`、`37` |
| 22 | 每日上限與「專注 5 小時換來的」 | 超過 6 小時那天是半價，300 份不一定剛好是 300 分鐘 | 照原型的字寫（多米看過）；不另外算 |
| 23 | 三個人都編不了 | 各推各的，CI 會紅在別人還沒寫完的地方 | 三個人都寫完、各自 grep 過第 10 條，**合成一個 commit 再推一次**；commit 訊息不帶 `[testflight]` |
| 24 | `make_state.py` 的 `tribe.v2.json` | 鍵名跟 Swift 不一樣就整份被當空的，截圖是空部落也不會報錯 | 兩邊都照 3.1.1；`37`、`35` 兩張截圖要真的看到房子 |

## 7. 代決清單（這份規格自己定的，可以推翻）

1. 休息畫面留卡片，點了開**整頁部落、可以蓋**（不是只看）。理由：剛拿到物資的五分鐘最想蓋；用的是同一個 `TribeYard`，多的工不多。
2. 日記入口是右上角的時代膠囊，待機與休息都有。
3. 部落關掉時首頁版面不動（下面空著），不重排開始鈕。
4. 物資列只列拿過物資的標籤，最多 6 個；不出現一排 0。
5. `reset`（清除所有資料）順便刪 v1 檔，才不會留舊資料（安全標準 P5）；升級時 v1 不刪。
6. 紀錄變少時不沒收、不提示，餘額顯示 0。
7. 皮帳、圖騰不沿用 `hut`、`standard`，另外畫；石堆、麥田沿用。
8. 拆掉不跳確認框（全退、可以重蓋）。
9. 精怪這一批還是站在地平線兩邊，不走進部落（那是第二批）。
10. 崇拜的數字放 `TokensTribeArt.swift`（像素圖的檔），不放 `TokensTribe.swift`（畫面的檔），一個檔才只有一個人改。
11. 蓋好的那一下東西直接出現，不做長高動畫；慶祝交給崇拜與輕震。
