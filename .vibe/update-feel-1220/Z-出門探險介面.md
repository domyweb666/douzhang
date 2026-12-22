# Z：出門探險，四組共用的介面（2026-12-23）

規格是 `Z-出門探險規格.md`，這份只釘名字，四組同時開工用。跟規格衝突時，玩法照規格、名字照這份。型別在 `Core/TripTypes.swift`。

2026-12-23 照規格 11.1 改成隨機、只選地點：工具、深淺都拿掉了，下面是改完的名字。

## 大家都要守

- 工作位置 `E:/豆帳/.claude/worktrees/update-feel`，分支 `feat-20261222-village`。**不 commit、不 push、不切分支、不 stash**，由調度的人統一做。
- 只改自己那組的檔。別組還沒寫好的東西照這份的名字直接用，不要自己補一份。
- 本機 Windows 編不了 Swift。寫完自己逐行讀一次型別與參數標籤。
- 先讀 `W-部落第一批規格.md` 第 6 節的坑。SwiftFormat `--lint`、SwiftLint `--strict`：檔 ≤300 行、函式 ≤40 行、型別 ≤200 行、一行 ≤100 字、識別字 ≥3 字（座標 x、y 之類照現有檔案的例外）、多行集合結尾要逗號、不准 force unwrap、畫面檔不准寫死數值與中文字。`Int(Double)` 走 `TribeRule.whole`。
- 註解學旁邊的檔：繁中、只寫為什麼。
- 改檔不要用 heredoc python 塞含反斜線的內容。
- `Core/State*`、`Core/Machine*`、`Core/Sync{Merge,Tags,Join,Limits}` 一行都不改。

## 規則組：`Core/Trip*.swift`（TripTypes 除外）、`TribeRule`、`TribeLand`

```swift
enum TripRule {
    static let shelfMax = 6
    static let ordersMax = 4000          // 多的丟掉編號字串最小的
    static let soloFinds = 4             // 每個地點前幾樣一個人就抽得到
    static func minutes(_ place: TripPlace) -> Double    // 路程只看地點
    static func people(for find: TripFind) -> Int        // 前四樣 1，後四樣照規格 2.4
}
enum Trip {
    static func snapshot(_ state: AppState, sheet: TripSheet, plots: [Int: TribePlot],
                         chosen: TripPlace?, now: Millis) -> TripSnapshot
    /// 出發那一刻抽；沒有東西可帶回 nil
    static func draw(_ state: AppState, sheet: TripSheet, plots: [Int: TribePlot],
                     chosen: TripPlace?, using dice: inout some RandomNumberGenerator) -> TripFind?
}
/// 每個地點還有沒有東西、走到一半的還差幾分鐘。不寫抽到哪一樣
struct TripRoads { var open: [TripPlace]; var left: [TripPlace: Double]
    func next(_ chosen: TripPlace?) -> TripNext? }
struct TripPlan { var roads: TripRoads; func draw(_ chosen: TripPlace?, using:) -> TripFind? }
extension TripSnapshot {
    func unseen(_ place: TripPlace) -> Int               // 還有幾樣沒看過
    func peopleShort(_ place: TripPlace) -> Int          // 還差幾個人才全部抽得到
}
struct TripQuestion { var id: Int; var options: [[TripPerk]] }   // 固定兩個選項
enum TripAsk {
    static let all: [TripQuestion]       // 12 題，照規格 4.2 與 11.1
    static func question(_ id: Int) -> TripQuestion?
}
enum TripJoin {
    static func merged(_ local: TripSheet, _ remotes: [TripSheet]) -> TripSheet
    static func settled(_ sheet: TripSheet) -> TripSheet // 清理：不認得的丟掉、時刻取整毫秒、夾上限
}
enum TripWire {                                          // 照 TribeWire 的長相
    static let fileName = "trips.json"
    static func object(_ sheet: TripSheet) -> JSONObject
    static func json(_ object: JSONObject) -> String?
    static func text(_ sheet: TripSheet) -> String?
    static func sheet(_ data: Data) -> TripSheet?
    static func sheet(_ value: Any?) -> TripSheet?       // 備份那一欄
}
```

人數公式放 `TribeRule`（給 `[Int: TribePlot]` 或蓋好的 tier 都行），`TribeLand.folk` 用它再夾 `folkMax`。提問多的人只加在 `TripSnapshot.people`。
`Params.cloudTripBytes` 由規則組加。
番茄順序照收下的時刻；`chosen` 是 nil 或那裡沒有新東西時，讓他們自己挑（規格 11.1）。看完全部之後收下的（沒有 order），`last.end` 是 `.familiar`，地點用 `chosen`，沒有就河邊。order 指到的那樣在那顆之前已經帶回來了（兩台同時走）也是 `.familiar`。

## 存檔組：`App/TripBook.swift` 等

```swift
@MainActor @Observable final class TripBook {
    static let fileName = "trips.v1.json"
    private(set) var sheet: TripSheet
    private(set) var chosen: TripPlace?         // 上次選的，只在這支手機；nil＝讓他們自己挑
    private(set) var seen: Set<TripFind>        // 看過的發現，只在這支手機
    private(set) var isSaved: Bool
    @ObservationIgnored var onChange: (() -> Void)?
    init(folder: URL?)
    static func standard() -> TripBook
    func choose(_ place: TripPlace?)
    /// 出發就抽好記下來：已經記過、沒有東西可帶的都不動。另一個多一個 using: 給測試用
    func depart(_ run: FocusRun, state: AppState, plots: [Int: TribePlot])
    func answer(_ ask: Int, pick: Int, now: Millis)   // 答過的不改
    /// 擺出來、收起來。滿了（TripRule.shelfMax）回 false
    @discardableResult func show(_ item: TripItem, now: Millis) -> Bool
    func hide(_ item: TripItem, now: Millis)
    func markSeen(_ find: TripFind)
    func take(_ remotes: [TripSheet])
    func hold(_ sheet: TripSheet?); func adoptHeld(now: Millis); func dropHeld()
    var cloudSheet: TripSheet?
    func reset()
}
```

- `depart` 掛在 `DouzhangApp` 根上（規格 6.4），部落關著不叫。測試顆（`Machine.devTypeId`）不記。
- `DouzhangApp` 用 `.environment(trips)` 傳下去，畫面用 `@Environment(TripBook.self) private var trips: TripBook?`。
- 匯入是合併，不是換掉。

## 圖組：`UI/PixelArtFinds*`、`PixelArtKeeps`、`PixelTrek`、`PixelTripIcon`、`PixelField*`、`PixelFolk`、`Tokens` 裡 TribeArt 的部分

```swift
extension PixelArt {
    static func find(_ find: TripFind) -> PixelSprite
    static func keep(_ keep: TripKeep) -> PixelSprite
    static func item(_ item: TripItem) -> PixelSprite
    static func place(_ place: TripPlace) -> PixelSprite     // 出門半頁的地點小圖，寬 ≤18、高 ≤14
    static func camp() -> PixelSprite                        // 紮營那張
}
/// 小圖。known 是 false 時畫剪影
struct PixelTripIcon: View { var sprite: PixelSprite; var known = true; var size: CGFloat }
struct PixelTrek: Equatable { var count: Int; var progress: Double }   // 地平線上的人影
```

`PixelField` 加這幾個有預設值的欄位，舊的呼叫不用改：

```swift
var shelf: [TripItem] = []                       // 擺在地平線前面，最多 6
var onItem: (TripItem) -> Void = { _ in }
var itemLabel: (TripItem) -> String = { _ in "" }
var asking = false                               // 一個村民頭上有泡泡
var onAsk: () -> Void = {}
var askLabel = ""
var trek: PixelTrek?                             // 有值＝村民出門了：地面只留一個顧火
var leavingAt: Date?                             // 開始那一刻：1.2 秒內走出右邊；減少動態直接不見
```

點擊優先順序：泡泡、擺出來的、精怪、地塊。命中範圍至少 44×44 點。

## 畫面組：`Screens/Trip*`、`Design/WordsTrip*`、`TokensTrip`、`HomeIdle`、`HomeScreen`、`HomeTribe`、`HomeTribeDawn`、`TribeYard`、`TribeDesk*`、`TribeDiary`、`LaunchOptions`、`screens.sh`、`make_state.py`

- `TribeDesk` 多拿一份 `private(set) var trips: TripSnapshot?`，跟 `snapshot` 在同一個 `refresh` 算；`TripBook.sheet` 與 `chosen` 變了也要重算。
- 場景的 `folk` 用 `min(TribeRule.folkMax, trips.people)`，沒有 trips 才用 `snapshot.folk`。
- 名字與句子：`WordsTripFinds.name(_:)`、`line(_:)`；提問 `WordsTrip.ask(_:)`、`option(_:pick:)`、`gain(_ perk:)`。
- 走查用的狀態由 `make_state.py` 另外寫一份 `trips.v1.json` 到同一個資料夾，格式照存檔組的檔：最外層 `{"v":1,"sheet":{TripWire.object 的內容},"chosen":"forest","seen":["river-1"]}`。
