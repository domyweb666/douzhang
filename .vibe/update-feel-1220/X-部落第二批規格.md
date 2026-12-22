# X：部落第二批實作規格（2026-12-22）

分支 `feat-20261222-village`，worktree `E:/豆帳/.claude/worktrees/update-feel`。接在 `W-部落第一批規格.md` 後面，W 沒被這份改到的地方照舊。
多米 12-22 試過 1.1.0 (118) 說「好玩，做第二批」「一次做完，最後再測」。

五項：
1. 擺法進備份與同步（第 1 節）
2. 刪番茄堆程式（第 2 節）
3. 點房子看是哪幾顆番茄蓋的（第 3 節）
4. 精怪走進部落，點牠看說明（第 4 節）
5. 計時中天色變亮（第 5 節）

本機編不了 Swift，CI 一次 20–50 分鐘。W 規格第 6 節的坑全部適用（SwiftFormat、`--strict`、識別字至少 3 個字、不准寫死數值、不准 force unwrap、`Int(Double)` 走 `TribeRule.whole`）。
**每個檔只屬於一個人**，分工在第 6 節。介面照這份的名字，不准各自改名。

## 0. 鐵則

- 不做：抽卡、連續天數、倒退、付費買物資、排行、催促的字。
- 番茄那條線（番茄、作廢、標籤、設定的讀寫與合併）的行為一個都不變；現有測試答案不變，除了第 2 節列的要刪的。
- 存檔欄位不刪：`settings.tilt` 這類已經寫進狀態檔、備份檔、同步檔的欄位照樣讀、照樣寫，只是沒有畫面用它。
- 圖全部用程式畫，不生圖。字只准來自 `Words*`，數字只准來自 `Tokens`／`Params`／`TribeRule`。
- 安全標準（`.vibe/安全標準.md`）S3、S8、I1–I11、N1–N9、P5 適用於第 1 節。

## 1. 擺法進備份與同步

地塊的擺法（哪塊地蓋了什麼、付了幾份）跟著「備份匯出／匯入」與「iCloud 同步」走。看過的建議卡、看過的神諭、開關不帶。
最高原則：番茄那條線不變。`SyncMerge`、`SyncTags`、`SyncJoin`、`SyncLimits`、`StateEncoding.object` 一行都不改。

### 1.0 現況

- `AppModel` 與 `CloudLink` 原本不認得 `TribeBook`（它是 `DouzhangApp` 的 `@State`，只靠 `.environment` 傳給畫面），要加接點。
- 自動備份寫的是狀態檔原文（`file.readRaw()`），不是重新編碼。
- `SyncFiles.locate` 是唯一的路徑白名單（`ICloudDrive.place`、`CloudCatalog`、假雲端都靠它）。
- 「清除所有資料」`SettingsWipe` 先 `model.wipeAll(...)`（關同步、忘帳本）再 `tribe?.reset()`，順序正確，不改。

### 1.1 共用（Core，純函式）

`Core/TribeSheet.swift`

```swift
/// 要帶出門的擺法：地塊，加每塊地最後一次動（動工、送、拆、匯入）的時刻（整毫秒）。
/// marks 有、plots 沒有的那一塊＝那個時刻拆掉了。兩邊都沒有＝這台對那塊地沒意見。
struct TribeSheet: Equatable, Sendable {
    var plots: [Int: TribePlot] = [:]
    var marks: [Int: Millis] = [:]
    var isEmpty: Bool { plots.isEmpty && marks.isEmpty }
}
```

`Core/TribeJoin.swift`

```swift
enum TribeJoin {
    static func merged(_ local: TribeSheet, _ remotes: [TribeSheet]) -> TribeSheet
    static func settled(_ sheet: TribeSheet) -> TribeSheet
    static func stamp(_ now: Millis, after old: Millis?) -> Millis   // floor(max(now, (old ?? 0) + 1))
    static func filled(_ sheet: TribeSheet) -> TribeSheet            // 有地塊沒時刻的補 floor(doneAt ?? startedAt)
}
```

合併規則：**逐塊地「後改的贏」**。

- 每一份先 `filled`、時刻取整毫秒，再比。24 塊各自比 `marks`，大的那邊整塊拿過來（含「空的」）；一邊沒有 mark 就拿另一邊。
- mark 相同內容不同：空的贏；都有東西就把 `[typeId, tier, paid, startedAt, doneAt]` 轉成字串用 `SyncJoin.precedes` 比、取大的。
- 全部比完跑 `settled`：時刻取整毫秒、mark 只留 0...23、`TribeLand.clean`；被 clean 丟掉的那幾塊留原本的 mark、變成空的。

邊界：

- 拆掉留 mark 沒有 plot（墓碑，最多 24 個）。
- 本機每次改動一律 `stamp(now, after: marks[plot])`，一定比舊的大（手機時鐘往回調也一樣）。
- 兩台各送同一工地：取晚的那一份。
- 兩台各蓋同一條線同一棟：clean 留 index 小的，另一塊變墓碑。
- 合起來已花比累計多：照現有規則餘額顯示 0，不沒收。
- 交換律、冪等成立。結合律只在沒觸發 clean 丟地塊時成立；觸發了再同步一輪會收斂。
- 本機的 `startedAt` 帶小數、合完是整毫秒：`take` 拿「自己取整之後」的那份比，只差小數不算有變、不重存。

`Core/TribeWire.swift`（走 `JSONSerialization`＋`JSONRead`，不用 Codable：一塊壞的不拖垮整檔）

```swift
enum TribeWire {
    static let fileName = "tribe.json"
    static let formatVersion = 1
    static func text(_ sheet: TribeSheet) -> String?            // sortedKeys、時刻 floor
    static func object(plots: [Int: TribePlot]) -> JSONObject   // 備份用，只有 v 與 plots
    static func json(_ object: JSONObject) -> String?           // sortedKeys；有 NaN 這類寫不出去的回 nil
    static func sheet(_ data: Data) -> TribeSheet?              // 雲端檔
    static func plots(_ value: Any?) -> [Int: TribePlot]?       // 備份欄位
}
```

雲端檔：`{"v":1,"plots":{"0":{…}},"marks":{"0":1797000000000}}`。讀的時候：

- `data.count > Params.cloudTribeBytes`（64 KB）整檔不讀。
- `v` 缺、不是整數、大於 `formatVersion`：整檔跳過。
- 鍵：`Int(key)` 在 `0..<TribeRule.plotCount`，而且 `String(index) == key`（`"007"`、`"+5"` 不收）。
- 每塊地：`typeId` 非空、不超過 `Params.cloudTribeIdChars`（64）字；`tier` 走 `JSONRead.int`、要是 `TribeRule.cost(tier:)` 認得的；`paid` 走 `JSONRead.int` 再夾在 `0...那一樣的價錢`；`startedAt`、`doneAt`（有寫才看）、mark 走 `JSONRead.number`，要在 `Params.cloudTimes` 內。任何一項不合，那一塊連 mark 一起跳過，別塊照收。
- 讀完跑 `filled` 再 `settled`。

### 1.2 備份

匯出檔頂層多一個可選欄位，`v` 不動：`"tribe": { "v": 1, "plots": { … } }`。只帶 plots（不帶 marks）；地上空的不寫這欄。舊版 app 匯入時不認得這欄，照舊只讀番茄。

`App/BackupTribe.swift`

```swift
enum BackupTribe {
    /// 在原文最後一個 } 前插入 ,"tribe":{…}。任何一步不對就回原文。
    static func spliced(_ text: String, plots: [Int: TribePlot]) -> String
    /// 匯入檔裡的地塊；沒有這欄、讀不懂、v 太新、清完是空的都回 nil。
    static func plots(in text: String) -> [Int: TribePlot]?
}
```

`spliced`：plots 空回原文；原文要能解析成非空物件而且沒有 `tribe` 鍵，否則回原文；在最後一個 `}` 前插入；插完再解析一次，拿掉 `tribe` 之後要跟插之前解析出來的一模一樣，而且 `tribe` 讀得回同一份地塊，否則回原文。

接點：

- `App/AppModel+Tribe.swift`：`var tribe: TribeBook? { cloud.tribe }`、`func attach(_ book: TribeBook)`（接上小本子、存檔後叫 `cloud.saved()`）、`func withTribe(_ text: String) -> String`。
- `App/BackupFiles+Tribe.swift`：`BackupFiles.readTribe(_ url: URL) -> [Int: TribePlot]?`，自己借權限、看大小（跟匯入同一個上限）、讀字，再叫 `BackupTribe.plots(in:)`。`readImport` 的簽名不動。
- `AppModel+Backup.swift` 只加呼叫：匯出與自動備份的字過 `withTribe`；`importPicked` 在 `pendingImport = imported` 之後 `tribe?.hold(BackupFiles.readTribe(url))`；`confirmImport` 在 `replaceAll(...)` 之後 `tribe?.adoptHeld(now:)`；`importPicked` 一開頭 `tribe?.dropHeld()`（上一次選的檔帶的不留）。**`cancelImport` 不丟**：確認框收掉時 `SettingsData` 的 binding 會先叫 `cancelImport`、才輪到「換掉」那顆鈕的 `confirmImport`（所以那顆鈕自己帶著要換上的狀態），在取消裡丟的話按了換掉也換不到擺法。

定案：

- 匯入前的自動備份含地塊，那個檔之後還能匯入。
- 匯入檔沒有地塊欄位（或讀不懂、v 太新、清完空的）→ 現有擺法留著。
- `adoptHeld(now:)` 把匯入動到的每一塊（舊 plots、新 plots、舊 marks 的聯集）蓋 `stamp(now, …)`：匯入的那份在每台都贏。
- 匯入確認框：標題不動；匯入檔帶了地塊時，內文最後多一句 `Words.importTribeToo`「部落的擺法也會換成這份的。」（`Screens/SettingsData.swift`）。
- 本機狀態檔讀不懂（不是 JSON）時，匯出與自動備份是原文，一個位元都不多。

### 1.3 同步

檔放 `<這台的編號>/tribe.json`，只寫自己的資料夾；`sheet.isEmpty`（沒動過部落）不寫；上次沒存進去（`cloudSheet` 是 nil）不寫。

- `Core/SyncFiles.swift`：`Place` 加 `var isTribe = false`；`locate` 認 `編號/tribe.json`；`Remote` 加 `var land: TribeSheet?`；`piece` 在 `readable(data)` **之前**分流到 `TribeWire.sheet`（自己的編號照舊回 nil）；`joined` 併 `land`；`outgoing` 不動。
- `App/CloudHost.swift`：`CloudContent` 加 `land: TribeSheet?`，`init(_ state: AppState, land: TribeSheet? = nil)`。
- `App/CloudLink.swift`：加 `@ObservationIgnored weak var tribe: TribeBook?`；`hasNews` 比的那份帶 `land: tribe?.cloudSheet`。
- `App/CloudLink+Transfer.swift`：`pull` 在 `guard await join(...)` **之後**加 `tribe?.take(remotes.compactMap(\.land))`；交給 `join` 的那份先拿掉「只有地塊」的別台（見下）。`push` 取 `let sheet = tribe?.cloudSheet`，parcels 加上 `landParcels(sheet, device:)`，傳完記 `CloudContent(state, land: sheet)`。
- `App/CloudLink+Land.swift`：`func landParcels(_ sheet: TribeSheet?, device: String) -> [Parcel]`（0 或 1 個）；`SyncFiles.Remote.isLandOnly`。
- `App/CloudLedger.swift`：`isGone` 數「少了幾個檔」時不算地塊檔。
- `App/DouzhangApp.swift`：`.task` 裡先 `model.attach(tribe)` 再 `await model.run()`。
- `App/TribeSaved.swift`：`TribeSaved`、`TribeSavedOld` 從 `TribeBook.swift` 搬過來；`TribeSaved` 加 `var marks: [Int: Millis] = [:]`（`decodeIfPresent`）。
- `App/TribeBook.swift`：加 `marks`、`held`、`isSaved`、`onChange`、`sheet`、`cloudSheet`、`adopt(_:)`。三個動作成功時 `marks[plot] = TribeJoin.stamp(now, after: marks[plot])`，對外簽名不變；`save()` 結尾叫 `onChange?()`；讀進來後 `TribeJoin.filled`（只在記憶體補，init 不因此寫檔）；`reset()` 連 marks、held 一起清。
- `App/TribeBook+Share.swift`：`take(_:)`（`TribeJoin.merged`，有變才 adopt）、`hold(_:)`、`adoptHeld(now:)`、`dropHeld()`。

實作時對出來、跟原設計不一樣的兩處（都是為了番茄那條線不變；第三處是 1.2 的 `cancelImport` 不丟）：

1. **只有地塊的別台不進番茄的合併。** 別台的 `tribe.json` 讀到了、番茄與標籤的檔還沒下載好時，`joined` 會多出一份只有 `land` 的 `Remote`。原本這種時候沒有別台、`SyncMerge` 原封不動；多出一份空的別台會讓它把本機重排一次。所以 `pull` 交給 `join` 的是 `remotes.filter { !$0.isLandOnly }`。
2. **帳本的「少了檔」不算地塊檔。** `isGone` 是「少了兩個以上就問雲端被清空」。地塊檔不算進去，番茄那條線的判斷跟沒有地塊檔時一模一樣；地塊檔自己不見了，`push` 看到清單上沒有就補寫。

還有一處沒辦法完全照舊：`hasNews` 會因為擺法變了而成立，`push` 多列一次清單；番茄與標籤的檔 SHA 沒變、檔還在，不會重寫。

### 1.4 測試

- `TribeJoinTests`：沒有別台原封不動；一邊有拿有的；晚的贏、拆掉贏過較舊的蓋；拆掉後另一台重蓋（mark 更晚）會回來；同 mark 空的贏；同 mark 兩個不同 plot 結果與左右順序無關；新手機 1 塊＋舊手機 15 塊合完 16 塊；同一棟兩台各蓋留 index 小的、另一塊變墓碑；兩台各送同一工地取晚的；`stamp` 一定比舊的大；`filled` 補的是 `doneAt ?? startedAt`。
- `TribeJoinLawsTests`（照 `SyncLawsTests` 的固定種子骰子）：交換、冪等任意輸入；結合只測不會觸發 clean 丟地塊的輸入；任意三份互傳兩輪後三份相同。
- `TribeWireTests`：寫出去讀回來一樣、同內容同字串；v 缺、v 是 2、不是物件、超過上限整檔 nil；鍵 `"24"`、`"-1"`、`"007"`、`"a"` 跳過；paid 是 1e300、1.5、字串那塊跳過別塊照收；tier 4、startedAt 5e12 或負的、mark 超出範圍整塊連 mark 跳過；typeId 空或 65 字；小數時刻寫出去是整數。
- `SyncTribeFilesTests`：`locate` 認 `編號/tribe.json`，不認 `tribe.json`、`編號/Tribe.json`、`編號/tribe.txt`、`編號/a/tribe.json`；`piece` 讀地塊檔得到只有 land 的 Remote、自己的編號回 nil、v 太新回 nil；`joined` 把同一台的 land 與日子併在一起；地塊檔不會被當成標籤檔；帳本少了地塊檔不算被清空。
- `BackupTribeTests`：沒地塊回原文；插完 `StateDecoding.parseBackup` 讀得進去而且狀態跟沒插一樣；`plots(in:)` 讀得回同一份；原文不是 JSON、是陣列、是 `{}`、已有 tribe 鍵回原文；結尾有換行照樣插對；匯入檔沒有欄位、欄位是字串、v 是 9、清完空的都回 nil。
- `TribeBookShareTests`：三個動作各蓋章、失敗不蓋；marks 存檔讀回還在；舊檔（無 marks）讀進來自動補而且 init 不寫檔；`take` 有變才存；`hold`→`adoptHeld` 換掉並蓋章、`hold(nil)`→`adoptHeld` 不動、`dropHeld` 後 `adoptHeld` 不動；`reset` 清 marks 與 held；存不進去時 `cloudSheet` 是 nil；`onChange` 每次存檔叫一次。
- `CloudTribeTests`：兩台各蓋不同塊同步後一樣；一台拆掉另一台也沒了、再同步不回來；沒動過部落的手機不寫 `tribe.json`；擺法沒變不重寫；只寫自己的資料夾；別台的 `tribe.json` 壞檔或 v 太新番茄照樣合；第一次拉完之前不傳地塊；沒接 tribe 的 CloudLink 行為照舊；只有地塊檔的別台不讓番茄那邊多合一次。
- `AppModelTribeTests`：匯出檔帶地塊、地上空的不帶；匯入有地塊的檔按「換掉」才換、取消不換；匯入沒地塊的檔擺法留著；匯入前的自動備份裡有原本的擺法而且那個檔還能匯入；本機狀態檔讀不懂時自動備份是原文。

既有測試答案都不變。

### 1.5 最危險的五處

1. `SyncFiles.piece` 的分流要在 `readable` 之前：漏了，地塊檔會被當成標籤檔讀。
2. `spliced` 寫壞自動備份：插完一定重新解析驗一次。
3. `pull` 那一行要在 `guard await join(...)` 之後。
4. `CloudContent` 多了 land 會讓 `hasNews` 因為地塊變了觸發傳送：番茄檔 SHA 沒變會被跳過，不會多寫番茄檔。
5. 帳本 `sent` 裡多了 `tribe.json`：`CloudLedger.isGone` 不算它。

## 3. 點房子看是哪幾顆番茄蓋的

### 3.1 算法（規則層，純函式）

物資是同一個標籤裡不分彼此的，地塊只記付了幾份，所以「哪幾顆」用先進先出推回去：

- 一個標籤的番茄照 `Tribe.sortedBeans` 的順序排，每顆拿到的份數照 `powerByType` 的同一套（每日上限、跨界線切開）。累計起來每顆佔一段 `[從, 到)`（浮點數，單位是份）。
- 同一個標籤的地塊照 `startedAt` 由小到大排（一樣就照 index），每塊佔一段 `[前面幾塊的 paid 加總, 再加自己的 paid)`。
- 一塊地的來源＝跟它那一段有交集的每一顆，帶交集的長度。交集小於 `TribeRule.sourceMin`（0.5 份）的不列。
- 紀錄變少（已花比累計多）時，排在後面的地塊可能一顆都對不到：回空的，畫面不畫那一區。
- 拆掉一塊地之後別塊的來源會往前遞補，這是預期的（物資本來就不分彼此）。

新檔 `Core/TribeSource.swift`：

```swift
/// 蓋這一樣用到的一顆番茄
struct TribeSource: Equatable, Identifiable {
    /// 那顆的編號（Tribe.key(of:)）
    var key: String
    var time: Millis            // keptAt
    var doing: String
    var minutes: Double
    /// 這顆有幾份用在這一樣上（取整數，至少 1）
    var amount: Int

    var id: String { key }
}

extension TribeLand {
    /// 第 plot 塊地是哪幾顆番茄蓋的：新的在前。空地、對不到回空的
    static func sources(_ state: AppState, plots: [Int: TribePlot], at plot: Int) -> [TribeSource]
}
```

`TribeRule` 加 `static let sourceMin = 0.5`、`static let sourceShown = 5`（規則層的人加在 `Core/TribeRule.swift`）。

### 3.2 畫面

- `TribeDesk` 加 `func sources(at plot: Int, state: AppState, book: TribeBook) -> [TribeSource]`（直接轉叫 `TribeLand.sources`）。
- 半頁「蓋好的」與「蓋到一半」兩種內容，在拆掉／不蓋了那顆文字鈕的上面加一區：
  - 小標「這幾顆番茄蓋的」（`WordsTribeUI.sourcesTitle`）
  - 最多 `TribeRule.sourceShown` 列，新的在前。一列：左邊日期（`12/21`，照日記部落史那一欄的格式與寬 `Tokens.TribePage.dateColumn`）、中間那顆的「在做什麼」（沒填就是標籤名，一行截斷）、右邊「25 份」。
  - 超過的：最下面一行「還有 7 顆」（`WordsTribeUI.sourcesMore(_:)`）。
  - 一顆都對不到：整區不畫。
- 新 View 放新檔 `UI/TribeSourceList.swift`：`struct TribeSourceList: View { var sources: [TribeSource]; var tagName: String }`。`TribePlotSheet.swift` 只加呼叫（那個檔已經 212 行，不要超過 300）。
- 讀屏：一列念「12 月 21 日，寫企劃，25 份」。

新詞（`Design/WordsTribeUI.swift`，這個檔 206 行，新詞放新檔 `Design/WordsTribeMore.swift`，寫成 `extension WordsTribeUI`）：

| 代號 | 字 |
|---|---|
| `sourcesTitle` | 這幾顆番茄蓋的 |
| `sourceAmount(_:)` | 25 份 |
| `sourcesMore(_:)` | 還有 7 顆 |
| `sourceSpoken(_:tagName:)` | 12 月 21 日，寫企劃，25 份 |

### 3.3 測試

`TribeSourceTests`（規則層）：
1. 一顆 25 分、小東西還沒蓋：空地回空的。
2. 兩顆各 25 分蓋一個 50 份的小東西：兩顆都列，各 25 份，新的在前。
3. 三顆各 30 分（90 份）、先蓋小東西 50 再動工大房子付 40：小東西是第 1 顆 30＋第 2 顆 20；大房子是第 2 顆 10＋第 3 顆 30。
4. 兩個標籤互不相干。
5. 超過每日上限的那顆（拿 0 份）不列。
6. 紀錄變少：已花 300、累計只剩 100，排後面的那塊回空的、不當掉。
7. `startedAt` 一樣時照 index。
8. 交集不到 0.5 份的不列。

`TribeUIWordsTests` 加四個新詞（畫面的人）。

## 4. 精怪走進部落

現在：還在出沒的精怪（`count >= 1` 而且還沒學會）站在地平線左右兩邊上下浮；學會的畫儀式，也在地平線兩邊。

改成：
- **還在出沒的**：在地面上自己走。嘰喳鳥走第 1、2 排中間那條縫，敲門小鬼走第 2、3 排中間那條縫（還沒開的排也照走）。左右來回，快慢跟村民不一樣，兩隻錯開；走的時候照舊單數拍浮起一格。
- **學會的儀式**：照舊站在地平線兩邊，不動。
- **點牠**：點到還在出沒的精怪，開牠的說明（就是日記裡那張「撐過幾次」的卡點進去的那一頁，`TribeAdvice`）。點到儀式不做事。精怪擋在地塊前面時，點到的算精怪。
- 減少動態、這一頁看不到、進背景：停在那一刻的位置。
- 計時中（第 5 節的場景）精怪照樣走，但點不到（整個場景不收點擊）。

### 4.1 像素圖介面

`UI/PixelFolk.swift` 已經 228 行，精怪的走法放新檔 `UI/PixelRoam.swift`（純算，可測）：

```swift
enum PixelRoam {
    /// 這隻精怪此刻在橫的幾成（0 貼左、1 貼右）。只看時間，每次算都一樣
    static func share(_ kind: TribeSpiritKind, time: Double) -> Double
    /// 走在第幾排的腳下面那條縫（0 起）：嘰喳鳥 0、敲門小鬼 1
    static func lane(_ kind: TribeSpiritKind) -> Int
}
```

`PixelFieldGrid`（`UI/PixelFieldLayout.swift`，143 行）加：

```swift
/// 精怪此刻的框（點，PixelField 的座標），比圖本身往外多 Art.spiritTouch 格，手指才點得到
func frame(of kind: TribeSpiritKind, time: Double) -> CGRect
```

腳的位置：`foot(row: lane) + Art.roamDrop * unit`（在那一排的腳再往下幾格，站在兩排中間）。

`PixelField` 加一個欄位：

```swift
/// 點到還在出沒的精怪。點到的時候不叫 onTap
var onSpirit: (TribeSpiritKind) -> Void = { _ in }
```

- 點擊的判斷在 `SpatialTapGesture.onEnded`：先用現在的時刻（跟畫的那一層同一個算法：停著的時候用停住那一刻）算每隻還在出沒的精怪的框，點在裡面就叫 `onSpirit`；不然照舊算地塊。
- 讀屏：每隻還在出沒的精怪多一個看不見的元件（位置用那一刻的框，不用跟著動），`accessibilityLabel(spiritLabel(kind))`、`.isButton`、點兩下叫 `onSpirit`。`PixelField` 加欄位 `var spiritLabel: (TribeSpiritKind) -> String = { _ in "" }`。
- 時間停住的處理：`PixelField` 記住「最後畫的那一刻」不可行（Canvas 裡不能寫狀態）。做法：停著（`paused || reduceMotion || 背景`）時畫的那一層與點擊判斷都用同一個固定時刻 `Art.roamRest`（例如 0），沒停時都用 `Date.now`。也就是 `PixelFolkPainter` 多收一個 `roamTime`，由 `PixelField` 決定。

`Tokens.TribeArt` 新增：`roamLap`（走一趟幾秒）、`roamSpread`（兩隻差多少）、`roamDrop`、`spiritTouch`、`roamRest`。`spiritInset`、`spiritSink` 儀式還在用，留著。

### 4.2 畫面

- `TribeYard` 把 `onSpirit` 接到 `desk.meet(kind)`；`TribeDesk` 加 `var met: TribeSpiritKind?`（開著哪隻的說明）與 `func meet(_ kind: TribeSpiritKind)`；`closeAll()` 也清它。
- 說明用半頁開，掛在 `HomeTribe`（跟日記同一層，不要跟地塊半頁掛在同一個 View）：`.sheet(item:)` 裡放 `NavigationStack { TribeAdvice(...) }`，照日記半頁的樣子（`.medium`、拖曳條、圓角）。`TribeAdvice` 現在是從日記推進去的，要讓它在半頁裡單獨開也有標題與關閉鈕（看 `Screens/TribeDiary.swift` 怎麼寫的，缺就補）。開過之後照日記同一條路 `book.markCardSeen(kind)`。
- 整頁部落（`TribeScreen`）裡點精怪也要能開：整頁自己掛一個同樣的半頁（`presents` 的那個原則：只有最上面那一個場景開）。
- 讀屏的字 `WordsTribeMore.spiritSpoken(_:)`：「嘰喳鳥，點兩下看說明」／「敲門小鬼，點兩下看說明」。名字從 `WordsTribe` 現有的拿。

### 4.3 測試

`PixelRoamTests`（像素圖）：
1. `share` 永遠在 0...1；同樣的輸入同樣的輸出；NaN、無限大不當掉。
2. 兩隻同一刻不在同一個位置（抽 20 個時刻，至少 15 個差超過 0.05）。
3. `lane` 兩隻不同排。
4. `frame(of:time:)` 在畫面內、在地平線以下；點框的中心會落在框裡（廢話但防算錯座標）。
5. 精怪的框比圖大 `spiritTouch` 格。

`TribeDeskTests` 加（畫面）：`meet` 之後 `met` 是那一隻；`closeAll` 清掉。

## 5. 計時中天色變亮

### 5.1 看起來怎樣

- 計時中，主畫面後面也是部落（跟待機同一個場景、地平線在同一個高度，按下開始時場景不跳）。**不能點**，沒有物資列、沒有時代鈕、沒有那句話。村民、營火、精怪照常動。
- 太陽：開始時剛好整顆在地平線下面，照進度往上升，到點時升到平常的位置（`sunLift`）。
- 天空：從「清晨色」漸漸變成那個時代平常的天空色；地平線上那條淡色同理。清晨色每個時代一組（淺色、深色各一個），只比平常的色暗一點、暖一點——**主畫面的字（時間、標籤）是主題色，壓在天空上要一直看得清楚**，所以不做全黑的夜。
- 響了（鈴響頁）、休息：照舊沒有場景。回到待機是平常的天色。
- 橫放的聚焦模式（`FocusScreen`）不改。
- 減少動態：照樣變（一分鐘動不到一格，不算動態效果）。
- 部落關掉：計時中後面也沒有場景。

### 5.2 像素圖介面

`PixelField` 加一個欄位：

```swift
/// 計時中的進度 0...1：太陽升到幾成、天色亮到幾成。nil＝平常（等於 1）
var dawn: Double?
```

- `PixelFieldPainter` 收 `dawn: Double`（`PixelField` 把 nil 換成 1，並夾在 0...1、NaN 當 1）。
- 太陽的腳：`horizonPx - lift * unit`，`lift = round(lerp(-sun.height, sunLift, dawn))`（格）。太陽在地平線下面的部分要被地面蓋住：先畫天空 → 太陽與雲 → 再畫地面（現在 `drawBackdrop` 一次畫天與地，要拆成兩段；雲不動）。
- 天空色：`TribeArtLook` 加 `dawnSky: TintPair`、`dawnHaze: TintPair`；顏色用 RGB 線性內插（`TintPair`／它的 `rgb(dark:)` 型別加一個 `mix(_:_:share:)`，放 `TokensTribeArt.swift` 或像素圖自己的檔，不動 `Design/TomatoTints.swift` 等別人的檔；如果那個型別在別的檔，就寫一個自由函式）。
- 純算的部分放新檔 `UI/PixelDawn.swift`，可測：

```swift
enum PixelDawn {
    /// 夾在 0...1；NaN 當 1
    static func clamp(_ dawn: Double?) -> Double
    /// 太陽比地平線高幾格（負的＝還在地平線下）
    static func sunLift(_ dawn: Double, sunHeight: Int) -> Int
    /// 兩個顏色中間（0 是 from、1 是 into），每個分量 0...255
    static func mix(_ from: Int, _ into: Int, share: Double) -> Int   // 0xRRGGBB
}
```

清晨色建議值（可以調，先求字看得清楚）：

| 時代 | 平常 sky（淺／深） | 清晨 dawnSky（淺／深） | 清晨 dawnHaze（淺／深） |
|---|---|---|---|
| 石器 | F3D9B5／3B2F3A | E8C4A8／2A2230 | F1D3B0／3A2C36 |
| 農耕 | A9D6EA／22364A | E3C9B8／1E2838 | F0D8C0／2C3848 |
| 青銅 | 8FC7EE／1C2C48 | DDC3BC／182238 | EED6C4／283450 |

### 5.3 畫面

- `HomeScreen.content` 的計時中那個分支掛背景：新 View `HomeTribeDawn`（放 `Screens/HomeTribe.swift` 會超過 300 行的話放新檔 `Screens/HomeTribeDawn.swift`）。
  - `GeometryReader` 裡算地平線：`高 - HomeIdleStack.pileRoom 想要的那個高（高 * Tokens.Home.pileShare，最少 pileMin） + Tokens.TribePage.skyGap`，跟待機盡量同一個位置（待機的地平線是 `shutterTop + shutter + skyGap`，也就是 `高 - room + skyGap`）。
  - 往外撐掉頁邊距與安全區，跟 `HomeTribeBack` 一樣。
  - `TribeYard` 加兩個參數：`dawn: Double? = nil`、`locked = false`（true＝不收點擊、不開半頁、不震；`allowsHitTesting(false)`）。
  - 進度：`(現在 - run.startedAt) / (run.endAt - run.startedAt)`，用 `TimelineView(.periodic(from:by:))` 每 `Tokens.TribePage.dawnBeat`（20 秒）算一次，再量化到 `Tokens.TribePage.dawnSteps`（60 階），場景才不會每次都重畫。延長（`endAt` 變了）自然跟著算。`FocusRun` 的欄位名以 `Core/AppState.swift` 為準。暫停的概念如果有，照 `FocusRing` 怎麼算進度就怎麼算（**先讀 `FocusRing` 的算法，用同一個**）。
  - 這一層 `accessibilityHidden(true)`。
- `HomeTribe` 的 `canShow`（時代鈕、那句話）不變：計時中照舊不顯示。`refresh` 的時機不變（`desk.snapshot` 計時中也要是新的：`onChange(of: model.state.days, initial: true)` 本來就不看 phase，確認一下）。
- 計時中的字與按鈕壓在場景上：`FocusRing` 下面的時間在天空上（跟待機的大時間一樣的處境）；最下面那排圓鈕（背景音、記一筆、聚焦）會壓在地面上。圓鈕下面的小字如果在地面色上看不清楚，給那一排加一條底：`Tokens.Colors.card` 的膠囊底（整排一個），只在部落開著時加。**先不加，看截圖再決定**——截圖走查加兩張（下面）。

### 5.4 測試與截圖

`PixelDawnTests`（像素圖）：
1. `clamp`：nil → 1、-1 → 0、2 → 1、NaN → 1。
2. `sunLift(0)` 是 `-sunHeight`（整顆在下面）、`sunLift(1)` 是 `Art.sunLift`、中間單調不減。
3. `mix`：share 0 是 from、1 是 into、0.5 每個分量在中間；share 超出範圍夾住。

截圖（`scripts/screens.sh`、`LaunchOptions`、`make_state.py` 是畫面的人的檔）：

| 名字 | 情境 | 看什麼 |
|---|---|---|
| `48-focus-dawn` | 計時中、剛開始（進度約 0.1）、有部落（`tribe-v2` 的地塊＋一顆進行中） | 太陽剛冒頭、清晨色、字看得清楚 |
| `49-focus-noon` | 計時中、快到點（進度約 0.9） | 太陽快到位、天色接近平常 |
| `50-focus-dawn-dark` | 同 48，深色 | 深色的字看得清楚 |
| `51-tribe-spirits` | `tribe-v2`、有記過念頭與有人找（兩隻都在出沒） | 兩隻精怪在地面上、不擋字 |
| `52-tribe-source` | `tribe-v2`、開蓋好的那塊（`tribe-plot-0`） | 「這幾顆番茄蓋的」那一區 |

`make_state.py` 需要的新情境照現有的寫法加（先讀它現在怎麼做 `rest`、`tribe-v2`、進行中的那顆）。既有的 `44-tribe-done` 可以直接當 52 用（那就不用加 52，在驗收表註明）。
