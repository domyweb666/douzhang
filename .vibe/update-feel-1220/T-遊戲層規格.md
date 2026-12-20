# T：遊戲層「神之意志」MVP 規格（2026-12-20 多米拍板）

分支 `feat-20261220-tribe`（從 `feat-20261220-update-feel` 的 4b10e92 開）。世界觀與原文在 `docs/handoff/gamified-changes.md`，畫面示意在 `docs/handoff/boards/V2Tomato*.html`。這份是實作時的唯一依據；跟原文衝突以這份為準（這份是多米 12-20 選過的）。

## 多米選的四件事

1. **整份 MVP 一次做**：三個時代、五條神職線各 3 棟、部落史自動寫、兩種精怪、每週神諭、不在計時中才能進部落。
2. **圖用程式畫的像素圖當替代**，之後再換正式的圖。不生圖、不花點數。
3. **數字**：時代 0／20／80 小時（石器、農耕、青銅），建築一條線三棟 300／900／2400 神力。
4. **神力綁標籤**：哪個標籤的分鐘，只能蓋那個標籤的線。

## 鐵則（違反就退回）

- 遊戲層可以在設定裡整個關掉。關掉後工具功能一個都沒少，畫面上看不到任何遊戲層的東西。
- 不做：隨機抽卡、連續天數、斷了歸零、付費買進度、排行、死亡、飢餓、倒退、負面事件、計時中的互動。
- 累積的東西只會變多。很久沒來，部落照常，不出現任何催促或愧疚的字（規矩檔：不准「你今天還沒開始」、紅字催促、「0 顆」）。
- 計時、存檔、同步、備份格式（`Core/State*.swift`、`Sync*.swift`、`Machine*.swift`）一行都不改，現有測試答案不變。
- 計時中（focus）與鈴響（bell）進不了部落。

## 資料怎麼來：能算的都用算的

遊戲層幾乎不存東西。下面這些每次都從現有的 `AppState.days`（收下的 `Bean`、作廢的 `VoidEntry`）重新算，所以同步、匯入、換手機之後自然是對的，也不會被沒收：

| 東西 | 怎麼算 |
| --- | --- |
| 一顆的分鐘 | 跟分析頁算專注時數同一個算法（找 `Core/Stats.swift`／`Insights.swift` 現成的函式用，不要自己重寫一套） |
| 每天的神力 | 那一天收下的番茄照收下時刻排，每分鐘 1 點；當天累計前 360 分鐘全額、360 到 600 分鐘減半、600 之後不給。作廢的不給、也不扣 |
| 每條線的神力 | 每顆的神力記在它的 `typeId` 上 |
| 時代 | 總專注時數（不套每日上限）：0、20、80 小時 → 石器、農耕、青銅 |
| 精怪進度 | 嘰喳鳥：收下的番茄裡 `notes` 不是空的顆數；敲門小鬼：`pings` 不是空的顆數。**每天每種最多算 2 次**（模擬發現短顆可以刷）。滿 10 次＝村民學會儀式，解鎖建議卡 |
| 部落史 | 從收下的番茄（哪個神、幾分鐘、`doing` 寫了什麼）、時代到達的那一天、蓋好的建築，排成一條一條，新的在上 |
| 每週神諭 | 上一個完整的週（週一到週日）：專注總時數、最常專注的時段、花最多時間的標籤。那一週沒有任何番茄就沒有神諭 |

真的要存的只有三樣，放一個小的本機檔（Application Support 裡一個 JSON，不進備份檔、不進同步；讀不懂就當空的，不准動到 `StateFile`）：

- 每條線已經蓋了幾棟（`[typeId: Int]`）與每一棟蓋好的時刻
- 已經看過的建議卡、已經看過的那一週神諭（用來顯示小紅點以外的「新的」標記；不做紅點也可以）
- 遊戲層開關放 UserDefaults（預設開）

已知限制：換手機或重裝後「蓋了幾棟」會歸零，但神力是算的、都還在，可以再蓋一次。寫進驗收表。

## 神職與建築

預設五個標籤用 id 對（`t1`…`t5`，名字使用者可能改過，所以不能用名字對）：

| typeId | 預設名 | 神職 | 三棟（照時代） |
| --- | --- | --- | --- |
| t1 | 一般 | 大地之神 | 農田 → 水井 → 倉庫 |
| t2 | 工作 | 鍛造之神 | 石斧 → 窯 → 工坊 |
| t3 | 閱讀 | 智慧之神 | 壁畫 → 結繩記事 → 文字石板 |
| t4 | 學習 | 星辰之神 | 曆法石 → 算數板 → 觀星台 |
| t5 | 運動 | 力量之神 | 狩獵場 → 馬廄 → 競技場 |
| 其他（自訂） | 標籤自己的名字 | 無名之神 | 小屋 → 長屋 → 石屋 |

`Words.presetTags` 實際順序是「一般、工作、閱讀、學習、運動」，上表已照它對（12-20 規則層回報後改正）。

- 線只列現在設定裡有的標籤（`settings.types`），顏色跟著標籤的番茄色。
- 第 n 棟要「這條線累計神力 ≥ 300／1200／3600（＝300、+900、+2400）」而且「時代到了第 n 個」才能蓋。蓋是使用者自己按的（休息時的那個動作），不自動蓋。
- 蓋了不扣別的東西；神力是「累計到多少」，不是餘額，所以沒有花錯的問題。

## 精怪與建議卡（MVP 兩種）

| 記下的 | 精怪 | 滿 10 次村民學會 | 建議卡 |
| --- | --- | --- | --- |
| 冒出念頭（notes） | 嘰喳鳥 | 蓋念頭樹洞 | 計時前先花 1 分鐘把腦中的事倒出來 |
| 有人找（pings） | 敲門小鬼 | 派守門人 | 開勿擾模式，或在番茄架上標示專注時段 |

次數是 0 時精怪不出現。1 到 9 次在村子邊緣出沒，顯示「撐過 N／10 次」。滿了之後精怪換成那個儀式（樹洞、守門人），建議卡可以一直回來看。

## 畫面（都在遊戲層開著時才有）

1. **入口**：待機與休息畫面上一顆小按鈕進部落；計時中與鈴響沒有。開一整頁（`fullScreenCover` 或 sheet，右上關閉）。
2. **部落頁**（一頁往下捲）：
   - 最上面一幅像素場景：照時代換天空與地面，已經蓋好的建築排在地上，精怪在邊緣。
   - 現在的時代、離下一個時代還差幾小時（青銅之後寫「之後還有更多時代」這類中性的話，不寫還差多少）。
   - 五條線（或更多）：神職名、標籤名、累計神力、三棟的狀態（蓋好、可以蓋、還差多少神力、等時代）。可以蓋的有一顆「蓋」的鈕。
   - 精怪兩張小卡。
   - 這週的神諭一張卡。
   - 部落史最近 30 條。
3. **設定**：「手感」那區加一列開關「部落（遊戲層）」。關掉後入口消失。

樣式一律用現有的 `Tokens`、`SettingsSection`、`BigButton` 這些元件；`.swiftlint.yml` 的規矩（不准寫死顏色字級間距秒數曲線、檔案 300 行、函式 40 行、一行 100 字）全部適用。像素圖的顏色用 `RGB(hex: 0x……)` 放在一個 `Design/TokensTribe*.swift`（這個寫法不會被 lint 擋）。

## 文字

- 介面字放 `Design/WordsTribe.swift`（神職、建築、精怪、建議卡、部落史與神諭的句子）與 `Design/WordsTribeUI.swift`（按鈕、標題）。
- 寫之前讀 `C:\Users\fcharlie\.claude\skills\domi-longform-to-notion\references\anti-ai-voice.md`，不准「不是 X 而是 Y」、三段排比、「旅程」「解鎖」「開啟」這類詞。句子要短、具體、像部落裡的人在講。
- 神諭只講看得到的事實（「這週你在上午最專注，一共 6 小時 20 分，鍛造之神收到最多」），不評價、不鼓勵、不比較上週變差。

## 檔案分工（三個人同時在這個 worktree，不要改別人的檔）

| 誰 | 檔案 |
| --- | --- |
| 規則層 | `Core/Tribe*.swift`、`App/TribeBook.swift`、`Design/WordsTribe.swift`、`DouzhangTests/Tribe*Tests.swift` |
| 像素圖 | `UI/Pixel*.swift`、`Design/TokensTribeArt.swift`、`DouzhangTests/Pixel*Tests.swift` |
| 畫面 | `Screens/Tribe*.swift`、`UI/Tribe*.swift`、`Design/WordsTribeUI.swift`、`Design/TokensTribe.swift`，以及接入口要動的 `HomeIdle*.swift`、休息畫面、`SettingsScreen.swift`、`DouzhangApp.swift`、`LaunchOptions.swift`、`scripts/screens.sh` |

## 規則層對外的介面（畫面與像素圖照這個接）

```swift
/// 純算的，不存任何東西
enum Tribe {
    static func snapshot(_ state: AppState, built: [String: Int], now: Millis) -> TribeSnapshot
}

struct TribeSnapshot: Equatable {
    var era: TribeEra                 // .stone / .farming / .bronze
    var totalHours: Double
    var hoursToNextEra: Double?       // 青銅之後是 nil
    var lines: [TribeLine]            // 照 settings.types 的順序
    var spirits: [TribeSpirit]        // 固定兩個：.chatter（嘰喳鳥）、.knocker（敲門小鬼）
    var oracle: TribeOracle?          // 上一個完整的週；沒有番茄是 nil
    var history: [TribeEvent]         // 新的在前，最多 30 條
}

struct TribeLine: Equatable, Identifiable {
    var id: String                    // typeId
    var god: TribeGod                 // .forge .wisdom .stars .strength .earth .nameless
    var tagName: String
    var color: TomatoColor
    var power: Double                 // 累計神力
    var built: Int                    // 0...3
    var next: TribeNext               // .canBuild / .needPower(Double) / .needEra(TribeEra) / .done
}

struct TribeSpirit: Equatable, Identifiable { var kind: TribeSpiritKind; var count: Int; var need: Int; var learned: Bool }
struct TribeOracle: Equatable { var weekKey: String; var minutes: Double; var bestPart: DayPart?; var topGod: TribeGod? }
enum TribeEvent: Equatable { case bean(...), era(...), built(...) }   // 細節規則層定，附上時刻

/// 存的那一點點
@MainActor @Observable final class TribeBook {
    var isOn: Bool                    // 遊戲層開關
    private(set) var built: [String: Int]
    func build(_ typeId: String, now: Millis)   // 只在 next == .canBuild 時有用
}
```

建築的圖用 `(god, tier)` 找，像素圖那邊提供：

```swift
PixelScene(era: TribeEra, buildings: [(god: TribeGod, tier: Int, color: TomatoColor)], spirits: [TribeSpiritKind], learned: [TribeSpiritKind])
PixelIcon(building: (TribeGod, Int))   // 線上每一棟的小圖
```

`TribeEra`、`TribeGod`、`TribeSpiritKind` 三個 enum 由規則層定義在 `Core/TribeTypes.swift`，像素圖那邊直接用；兩邊同時開工，所以這三個 enum 的 case 名字照上面寫的，不要改。
