# tree-b：一棵樹的乙包，規則（2026-12-29，**做到一半**）

**現在的狀態（第三位，做到上下文上限停下）：還是編不過測試，不能合、不能打包。** 已併入 `feat-20261228-all` 到 `e580371`。
畫面程式沒有編過：macOS run 52348776538（`macos-26`，內容是 `b871345`）一直排隊，回來先看它的「編譯」那一步。

### 第三位做了什麼

讀接線找到三個錯，都改了（還沒編過畫面）：
1. 新手第一樣那句「這一趟換到幾份」比的是標籤，現在標籤一定相同，永遠成立。改成比物資。
2. 休息卡的小圖照標籤畫，字照物資寫，帶兩種時會不一樣。圖改照物資（`Grove.god`）。
3. `GroveHaulTests` 的「每一趟都不變少」拿新算法比新算法，等於沒測。舊算法從 `ed4db3e` 照抄成 `OldTribe.swift` 當對照，2.4 第 1 條也用它。

測試共用的短寫法在 `TribeTestSupport.swift`、`PixelRackTestSupport.swift`：`Tribe.lastGain(state, tree:)`、`TribeLand.stocks／sources(…plots:)`、`book.start(offer…)`、`shot.stock("t2")`、`shot.offer("forge:1")`、`PixelRackGot.find(state, tree:)`。舊測試靠它們編得過，不用逐條改。

| 改了答案的既有測試 | 為什麼 |
|---|---|
| `TreeGainTests` 最後一條 | 點過的退回：花掉 320 變 0，餘額 38 |
| `TreeSwapTests` | 換物資寫物資名；`TreeDone` 沒有 `key` |
| `TreeJoinTests` 兩台各點、合起來兩條 | 點過的一份都不扣；紀錄變少顯示 0 照舊有測 |
| `TribeSourceTests` 半份那條 | 一趟照整份分，49.75 份是 49，隔天補 1 |
| `BackupTribeTimeTests` | 房子要兩種物資；工地改成直接放舊工地 |
| `TribeDeskTests`、`TribeDeskKneelTests`、`TribeDeskSackTests` | `TribeBump`、`TribeOwing` 改按物資。**只換了型別，`TribeDeskTests` 裡動工、選地那幾條的答案還沒改** |

| 刪掉的既有測試 | 守的東西誰接手 |
|---|---|
| `TreeAnswers+1…4`、`TreeRuleTests` 前四條 | 舊價錢與點亮的局面，規則不在了；`GroveAnswerTests` 對 `logic.js` |
| `TreePriceTests` 六條（留價錢表與進位） | 折扣加總、小東西：`GroveRuleTests`；工地照原價：`GroveBookTests`；學蓋法沒有了 |
| `TreeLightTests` 整組 | 點亮沒有了；不重複扣：`testNodesNeverPayAgain`、`test節點付多少都不影響餘額` |
| `TreeRootTests` 三條、`TreeCellTests` | 不能拆：`testHousesStayAndSmallThingsRefund`；格子是舊樹頁的 |

新的：`GroveGainTests`（面板兩行、S 級祭典、節點不扣）、`TribeOwingTests`。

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

1. 剩下編不過或答案沒改的（讀過、知道要怎麼改的先列）：
   - `TribeGoalTests`：整組重寫。`find(shot, gain:)`、`find(shot, goods:)`，沒有 `typeId`、`find(line:)`；第 1 排一樣 60＋40。字那一組只有「接成畫面那一句」要改。
   - `TribeMoveTests`：`TribeStartTests` 的「有多少先送多少」「同線第二個工地」「第四棟第五棟」「先拆後面的」規則沒有了；「送到滿」「不蓋了」改用直接放舊工地；拆改用小東西或 `c1` 的舊房子。
   - `TribeLandTests`：六種固定六格、同種標籤併一份、清單順序、`canStart` 要兩種都夠；刪掉的標籤賺的照算；`laterFirst` 那條刪。
   - `TribeBookTests`、`TribeBookShareTests`、`AppModelTribeTests`、`CloudTribeTests`：假資料要給兩種（`t2` 120、`t4` 80）；`paid == 60` 的工地改直接放；「拆光」那條改用小東西，因為三十樣不能拆。
   - `TribeCellarStockTests`：列的 id 是物資名，`goal` 只有下一樣要用的那兩種有。
   - `TribeGuideTests`、`TribeGuideKeepTests`：`typeId` 改看 `goods`；第一樣寫成 `item`＋`parts`，`cost` 是 nil；刪掉的標籤也有存貨。
   - `TreeMoveInTests`：點亮那段拿掉；餘額按物資。
   - `TribeRuleTests` 兩條：`stocks` 的 id、`stocks[1].tagName`。`TribeRuleTests` 的地塊用 `t1` 第 1 棟時 `landRows` 至少 2，跟石器一樣，不影響。
   - 沒讀過的：`TreeWireTests`、`TreeWordsTests`、`TribeStoryTests`、`TribeUIWordsTests`、`TribeGodsWordsTests`、`TribeFileTests`、`TripBuyWireTests`、`PixelShow*`、`SackGainTests`、`TribeDeskGuideTests`、`TribeDeskRaisingTests`、`TribeDeskEpochWordsTests`、`TribeDeskSackTests` 其他條。
   - `TreeDeskTests`：`TreeAsk.learn(50).isActive` 現在是 false。
2. `GroveBookTests`、`GroveGainTests` 跑起來。鐵則的對照是 `OldTribe`，紅了先當成程式壞了。
3. `MAC=macos-26 ci.sh mac <名字> '^(60|61|64)'`，看圖。
4. 還缺：`RackSeen` 只改釘或地塊時會重算、`PixelEraCue.land`。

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
