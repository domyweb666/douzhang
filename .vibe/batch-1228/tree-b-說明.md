# tree-b：一棵樹的乙包，規則（2026-12-29，**做到一半**）

**現在的狀態（第二位接手後）：app 的程式全部接上了，測試還沒改完，這個分支編不過測試，不能合、不能打包。**
最後一個全部編得過的 commit 是 `03378b5`（macOS run 52343627764：編譯過，單元測試只紅 `TribeDeskKneelTests`、`TribeDeskEpochTests`、`WordsOldThemeTests` 那三份，別的分支修過了）。

| 查過的 | 結果 |
|---|---|
| Linux 編 `Core/` 等規則層（run 52346890417 起） | 過 |
| SwiftLint、SwiftFormat（run 52348277025） | 過 |
| `check.mjs` | 34 條 0 紅 |
| `Screens/`、`UI/`、`App/` 的畫面程式 | **沒編過**，要 macOS |
| 任何一條 Swift 測試（含新的 `GroveBookTests`） | **沒跑過**，測試那一包編不過 |

## 寫好的（都是新檔，沒改任何既有檔、沒改任何既有答案）

| 檔 | 內容 |
|---|---|
| `Core/GroveTable.swift` | 三十樣的順序、蓋好就有什麼。價錢從 `GroveItem.base` 拿，沒有第二張 |
| `Core/GroveRule.swift` | `GroveLand(plots:tree:)`：蓋好的、工地、開到第幾排、`price`、`need`、`landRows(era)`、村民、換物資；`Grove.gifts` 祭典畫面 |
| `Core/GroveHaul.swift` | `Grove.trips`（紀錄走一遍）、`bonuses`（房子與以前的技術取一次）、`spread`、`raw`（六種餘額，可能是負的） |
| `Core/GroveShot.swift` | `GroveCell`、`GroveState`、`GroveNext`（`.loads` 就是下一趟要記的 carry）、`GrovePinHow`、`Grove.shot(land:raw:pin:)` |
| `LL-一棵樹/gen_answers.mjs` | 跑 `logic.js` 產生 `GroveAnswers+1…4.swift`；`logic.js` 沒動 |

算一次的順序：`Grove.trips(state, sacks:)` → `GroveLand` → `Grove.raw` → `Grove.shot`。`carry` 只照每一趟的編號查。

## 有測試守著的

- 1.2 分包、1.3 四種狀態、1.4 折扣與節點房子取一次、1.5 開排開地與舊工地、1.6 換物資兩種寫法與祭典順序。
- 2.4 第 1 條（五份舊檔每種物資 ≥ 舊算法、開到的排不比蓋過的低）、第 4 條（另一棟的物資回來）、第 8 條（隨機 200 份）。
- 以前點過技術的人每一趟不變少；一萬趟含五千筆分配 0.2 秒內。
- 隨機 8 局整局對 `logic.js`：餘額、加成、開包、開排、開地、下一樣、分配、三十格、三十六個價錢。

## 接上了什麼（還沒有測試證明）

- `GroveTally(state, sheet:, hauled:)`：紀錄走一遍、地上看一遍，往下傳。`Tribe.snapshot` 多 `carry`、`pin`，多 `grove`。
- `TribeStock` 固定六個，id 是物資 rawValue；`earned − spent` 就是 `Grove.raw`。
- `TribeOffer` 多 `item`、`need`、`lack`；`TribeLand.start(offer)` 換成 `build(item)`，一次付清。`give` 只剩舊工地用。
- 三十樣 `isRooted`；`gate`、`opens`、`laterFirst` 欄位還在、永遠是空的，丁清掉。
- `Tree.light`、`TribeBook.light`、`TreeDesk.light` 整個刪掉，不是擋掉。舊樹頁「學會」「點亮」是灰的（`TreeAsk.isActive`）。
- `TribeBook+Grove.swift`：`pin(_:now:)`（回 Bool，沒開的、蓋好的不收）、`carry(tripKey:state:)`（給收下**之後**的 state）。
- 換物資寫物資的 rawValue；能不能換看 `GroveLand.swapRate`。
- 祭典 `Grove.shows`、`Grove.lastGift`；`TribeGain.show`、`sure`、`more`（面板兩行）。
- `PixelRackGot.find(_, sheet:)` 按物資對帳，多 `goodsByDay`、`total(_, goods:)`；`RackSeen` 看整份 `sheet`。
- `shownRows(era:plots:tree:)`：樹開的排另外傳。`PixelEraCue.land`：樹已經開的排，換時代時不會先蓋起來再翻開（動畫本身沒動）。
- `TribeOwing`、`TribeBump` 改成按物資；`TribeLand.sources` 一種物資一條線各推一次。

## 還要做的（照這個順序）

1. 把測試編過。編譯器一次只報幾份，`ci.sh linux` 要跑好幾輪。確定要改的寫法：
   - `Tribe.lastGain(state, tree:)` 沒有了，用 `Tribe.snapshot(...).lastGain`。
   - `stocks.first { $0.id == "t1" }` 改成物資名（"grain"）；`TribeLand.stocks`、`offers`、`spent`、`Tree.spent`、`swapped`、`TribeLand.opens`、`hasLater` 沒有了。
   - `book.start(offer, ...)` 改 `book.build(item, ...)`；`TreeDone` 只剩 `paid`；`TribeGoal` 沒有 `typeId`，`find` 不收標籤。
   - `PixelRackGot.find(state, tree:)` 改 `sheet:`；`sources` 改 `sheet:`；`TribeBump(typeId:)`、`TribeOwing(typeId:)` 換了。
   - `TreeYardSample.light`、`TribeYardSample.learn` 已改成直接寫紀錄（當作別台舊版點的），不回結果。
2. 改答案，逐條把理由寫進這份檔。`TreePriceTests`、`TreeAnswers*`、`TreeRuleTests` 對的是舊的價錢與點亮規則，整組換掉了：新的由 `GroveAnswers` 守，可以刪，刪之前確認每一條在 Grove 那邊有對應。
3. 跑 `GroveBookTests`（新的，沒跑過）：每個動作後總數守恆、兩台各蓋同一樣、節點同步與匯入不重複扣也不重複退、一次付清、不能拆、舊工地照原價、`carry` 只寫一次、釘、換時代前後排數。
4. `MAC=macos-26 ci.sh mac`，截圖 60、61、64，並看圖。
5. 還缺的測試：祭典 `lastGift`、`sure`＋`more` 等於 `amount`、`TribeOwing.left`、`RackSeen` 只改釘或地塊時會重算、`PixelEraCue.land`。

## 給丙、丁的接法

- 丙：樹頁只看 `desk.snapshot.grove`（`cells`、`openRows`、`next`、`ready`）。釘：`book.pin(item.text／""／GrovePin.auto, now:)`。蓋：`desk.tree` 的選地模式還拿 `TreeNode`，換成 `GroveItem`，`TribeDesk.place` 裡那一行跟著改。舊的 `Tree.shot`、`TreeEffects` 的價錢、`TreeHouses` 跟舊樹頁一起刪，只留 `TreeEffects.shows`。換物資那張還寫標籤名。
- 丁：`HomeRunPage.keep` 收下之後、`refresh` 之前叫 `book.carry(tripKey:state:)`。**沒接以前每一趟都照標籤帶**，首頁「走完還差」已經照新的算（當作會先帶缺的），兩邊要一起上。
- 丁：首頁與鈴響的物資名還是標籤那種，用 `Grove.spread(數量, typeId:, loads: shot.grove.next.loads)` 分。標籤選單的下一樣已經拿掉（`goal: nil`）。
- 丁：倉庫每列的「這週幾分鐘」暫時是給這種物資的那些標籤加起來，動 M9 到 M12 前先走 `domi-analytics-control`。
- 物資的顏色與 `tagName` 暫時是設定裡第一個給那種物資的標籤。

## 代決

1. 刪掉的標籤賺的也算進物資：它蓋的房子照樣扣，不算會變負的。比現在多，不會少。
2. 以前地圖搬回來的照標籤換成物資，算進餘額（`logic.js` 沒寫這一項）。
3. 「讓村民挑」不挑還沒開的；工地也在能挑的裡面，跟 `logic.js` 一樣。
4. 節點帶來的村民不再算，只看房子（規格「其他舊技術只看房子」）。
5. 小東西的顏色也用最後收下那一趟的標籤，跟 `logic.js` 一樣。
6. 舊標籤刪掉的工地可以繼續送：物資不分標籤了。
7. 有工地的那一樣不列在空地選單；蓋不起的大房子照列，按不下去。

已知：拆掉以前沒學蓋法就蓋成的自訂標籤舊房子，那一排可能關回去（`logic.js` 也是）；蓋好的不受影響。
