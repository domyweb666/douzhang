# AA：迷霧地圖，四組共用的介面（2026-12-23）

玩法照 `AA-迷霧地圖規格.md`，名字照這份。規則的標準答案是 `Z-迷霧地圖/logic.js`（多米玩過、點頭的那一版），規格沒寫清楚的照它。

## 1. 大家都要守

- 工作位置 `E:/豆帳/.claude/worktrees/mist`，分支 `feat-20261223-mist`。`update-feel` 那個資料夾在修舊版的編譯，不要動。**不 commit、不 push、不切分支、不 stash、不動別的 worktree**，由調度的人統一做。
- 只改自己那組的檔（第 7 節）。別組的東西照這份的名字直接用，不要自己補一份。名字不夠用就在回報裡講。
- 本機是 Windows，編不了 Swift。寫完逐行讀一次型別、參數標籤、`Sendable`、`@MainActor`。
- 先讀 `W-部落第一批規格.md` 第 6 節的坑，與 `ios-native/.swiftlint.yml`。SwiftFormat `--lint`、SwiftLint `--strict`：檔 ≤300 行、函式 ≤40 行、型別 ≤200 行、一行 ≤100 字、識別字 ≥3 字（id、x、y、z 例外）、多行集合結尾要逗號、不准 force unwrap、不准寫死數值與中文字在畫面檔。`Int(Double)` 走 `TribeRule.whole`。
- 註解學旁邊的檔：繁中、只寫為什麼。改檔不要用 heredoc 塞含反斜線的內容。
- `Core/State*`、`Core/Machine*`、`Core/Sync{Merge,Tags,Join,Limits}` 一行都不改。
- 由工具產生、不手改的四個檔：`Core/MixTable.swift`、`Design/WordsMixLines.swift`、`Design/WordsLandLines.swift`、`DouzhangTests/LandAnswers.swift`（`Z-迷霧地圖/gen_swift.mjs`）。
- 碰存檔、匯入、雲端：先讀 `.vibe/安全標準.md` 第一、二、五組。

## 2. 型別（調度的人已經寫好：`Core/LandTypes.swift`、`Core/TripTypes.swift`、`Core/MixTypes.swift`）

不改這三個檔；真的缺東西在回報裡講。座標：家是 (0,0)，x 往東、y 往南，第一區 -5…5。

## 3. 規則組

```swift
enum LandRule {
    static let reach = 5                    // 一區從中心往外幾格
    static let turns = 64                   // 產生地圖最多試幾次
    static let legsMax = 5, legSpots = 2
    static let sight = 2, tentSight = 1     // 動靜看得多遠；帳篷旁邊多一格
    static func steps(minutes: Double) -> Int          // 0...4，不含石輪
}
/// 只用 UInt32 整數，跟 logic.js 的 dice32 一字不差
struct LandDice { init(seed: UInt32); mutating func next() -> UInt32; mutating func roll(_ count: Int) -> Int }
enum LandMaker { static func map(_ seed: UInt32) -> LandMap }     // 內部快取最後一張，重算不重做
enum Trip {
    static func snapshot(_ state: AppState, sheet: TripSheet, plots: [Int: TribePlot],
                         draft: UInt32, target: LandSpot?, now: Millis) -> TripSnapshot
    /// 出發那一刻排好這趟。地圖走完了回 nil
    static func depart(_ state: AppState, sheet: TripSheet, draft: UInt32, target: LandSpot?,
                       using dice: inout some RandomNumberGenerator) -> TripOrder?
}
enum MixRule {
    static let tries = 2
    static func recipe(_ one: TripItem, _ two: TripItem) -> MixRecipe?   // 不分先後
    static func hint(_ shot: TripSnapshot) -> MixRecipe?                // 現在湊得成的，剛到手的優先
    static func isSpent(_ item: TripItem, made: Set<MixKind>) -> Bool
    static func pair(_ one: TripItem, _ two: TripItem) -> String         // 排序過的鍵
    static func flop(_ one: TripItem, _ two: TripItem) -> (kind: MixFlop, turn: Int)  // 同一對固定
}
enum TripAsk   // 現有的長相不變；題目照規格第 5 節；第一題等第二趟收下
enum TripJoin, TripWire   // 現有的長相不變；欄位換成 land、orders、answers、mixes
```

- `LandMap` 的種子用 `sheet.land?.seed ?? draft`。`draft` 是這支手機還沒出過門時先拿來畫的那張，第一次出門才寫進 `sheet.land`。這樣第一次打開就看得到動靜，換新手機時又不會搶在雲端前面（代決，規格 2.2 原本只寫「出門才產生」）。
- `snapshot` 裡 `items`、`made` 要照 6.4 重複到沒有新的為止。
- `TripWire` 的 JSON：`{"v":1,"land":{"seed":1,"at":0},"orders":{"r1":"0,-1;0,-2;1,-2+2,-2|forest-1|w"},"answers":{…},"mixes":{"jam":0}}`。`gift` 沒有就空字串，`wheel` 沒有就空字串，兩條直線都留著。
- 測試：規格 10.1 的 1–14 與 17。刪掉不再成立的舊測試（`TripPlanTests`、`TripTests` 等），不是改到會過就好。

## 4. 存檔組

```swift
@MainActor @Observable final class TripBook {
    private(set) var sheet: TripSheet
    private(set) var target: LandSpot?          // 只在這支手機
    private(set) var draft: UInt32              // 只在這支手機；第一次建立時抽一次、存起來
    func aim(_ spot: LandSpot?)
    func depart(_ run: FocusRun, state: AppState)               // 另一個多 using: 給測試；第一次順便寫 sheet.land
    func stay(_ run: FocusRun)
    func answer(_ ask: Int, pick: Int, now: Millis)
    func triesLeft(_ shot: TripSnapshot) -> Int                 // 最後收下、有出門的那顆還能湊幾次
    func isTried(_ one: TripItem, _ two: TripItem) -> Bool      // 湊過沒成
    func mix(_ one: TripItem, _ two: TripItem, shot: TripSnapshot, now: Millis) -> MixResult?  // nil＝不能湊
    // take、hold、adoptHeld、dropHeld、cloudSheet、reset、isSaved、onChange 照舊
}
```

- 拿掉 `chosen`、`choose`、`seen`、`markSeen`、`show`、`hide`、`shelf`。`depart` 不再要 `plots`。
- `mix` 成功：寫 `sheet.mixes`、次數歸零。沒成：次數減一、記下那一對。`shot` 裡沒有那兩樣、次數是 0、已經湊成過：回 nil。
- `Params.cloudTripBytes` 改 512 KB。`安全標準.md` 裡講出門紀錄的那幾格跟著改（S3、I8、I11、P5、N3 與最上面 12-23 那段）。
- 部落關著不出門、不記（`AppModel+Trip.sendOff`）。

## 5. 圖組（`UI/`）

```swift
/// 地圖要畫的全部。畫面從 TripSnapshot 做出來：LandScene(shot)
struct LandScene: Equatable { init(_ shot: TripSnapshot); var veil: [LandSpot: Double] = [:]   // 還沒給看的格子 → 霧散了幾成，0 是還蓋著
                              var flag: TripKeep? }
/// 從 top 那格開始畫 columns × rows 格，大小就是格數 × Tokens.Land.cell。讀屏略過、不收點擊，由外面處理
struct LandCanvas: View { var scene: LandScene; var top: LandSpot; var columns: Int; var rows: Int; var paused = false }
extension PixelArt { static func made(_ kind: MixKind) -> PixelSprite
                     static func item(_ item: TripItem) -> PixelSprite    // 四種都有，營火用現有的
                     static func bio(_ bio: LandBio) -> PixelSprite }     // 風景卡用
extension Tokens { enum Land { static let cell: CGFloat = 48; static let beat … } }   // Design/TokensLand.swift
```

- 地面與霧畫成一張圖快取，場景變了才重畫；會動的（動靜、營火、村民、目標框）另一層，每秒 8 格，`paused` 或減少動態就停。快取的張數要有上限。
- 畫法照 `src.html` 的 `ground`、`fog`、`cloud`、`curl`、`sign`、`ring`、腳印、虛線、旗子。深色盤要補（規格第 7 節）。
- 21 張新圖：石輪、小船、魚燈照 `build.py`；規格第 7 節的 18 張重畫，寬 ≤16、高 ≤12。木刻小像、鼓、骨片、小雞、籃子、頭帶、坐石的圖沿用（從 `TripKeep` 那邊搬到 `MixKind`）。
- `PixelField`、`PixelShelf`：擺東西那一套拿掉（`shelf`、`onItem`、`itemLabel`），其他不動。
- 畫一張淺色深色的總覽給人看，工具在 `Y-工具/`，輸出放 `AA-截圖/`。

## 6. 畫面組（`Screens/`、`Design/Words*`、`LaunchOptions`、`scripts/`）

- 待機：`HomeLand`（地圖在後面，不能拖、可以點）、底板、左上「部落」開整頁部落（日記從整頁部落進）、右上「東西 N」與「看整張」。
- 全頁：`LandScreen` 用 `fullScreenCover`，`LandScroll` 包 `UIScrollView`，點用 `UITapGestureRecognizer`。外圍多畫 3 格過不去的雲。
- 左右滑換頁照舊：`HomeLand` 只准用 tap，不准掛任何 drag。
- `TripDesk.shot` 改成新的 `TripSnapshot`；`TripBook.target` 變了也重算。
- 休息：`LandCard`（見聞卡，一格一格看）→ 有題目 `TripAskCard`，沒有就 `MixCard`。
- `ThingsPage` 取代 `TripBookPage`、`TripItemSheet`；`TripSheetView` 刪掉。
- 字：`WordsLand`（動靜、腳印、底板、讀屏）、`WordsMix`（`name(_:)`、`line(_:)`、`hint(_:)`、`effect(_:)`、`flop(_:_:)`）、`WordsTrip.name(_ item:)`、`line(_ item:)` 四種都要有。文案先讀 `~/.claude/skills/domi-longform-to-notion/references/anti-ai-voice.md`。
- 走查：`make_state.py` 改寫新的 `trips.v1.json`，最外層 `{"v":1,"sheet":{…},"draft":7,"target":"3,-1","tried":["…"],"tries":{"key":"r1","left":2},"stayed":""}`；`screens.sh` 的 60–79 換成新的情境。

## 7. 檔案

| 組 | 自己的檔 |
|---|---|
| 規則 | `Core/Land*`、`Core/Mix*`、`Core/Trip*`（型別與產生的檔除外）、對應測試 |
| 存檔 | `App/Trip*`、`App/*+Trip`、`App/BackupTrips`、`App/Cloud*`、`Core/SyncFiles`、`Design/ParamsCloud`、`Screens/SettingsWipe`、`安全標準.md`、對應測試 |
| 圖 | `UI/*`、`Design/TokensLand`、`Design/TokensTribe{Art,Trip}`、`Pixel*Tests` |
| 畫面 | `Screens/*`（SettingsWipe 除外）、`Design/Words*`（產生的檔除外）、`Design/TokensTrip`、`App/LaunchOptions`、`scripts/*`、`TripDeskTests`、`TripWordsTests` |
