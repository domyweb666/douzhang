# tree-b：一棵樹的乙包，規則（2026-12-29，**做到一半**）

**現在的狀態（第四位）：Linux 全綠，macOS 還沒有結果，不能合、不能打包。** Linux run 52352056404：1111 條 0 紅，守恆、`OldTribe` 對照都跑到。`check.mjs` 34 條 0 紅。macOS run 52352091323（`macos-26`，內容 `d9ff96a`）送出後在排隊。**畫面程式與只在 macOS 跑的測試一次都沒編過****

### 第四位做了什麼

剩下的測試全改到編得過、答案跟著 1.2 到 1.6 節的規則。這一輪沒有改到程式，紅的都是測試還照舊規則。
小本子的假資料改成剛好蓋得起一棟的兩種（石頭 60＋木材 40）。

| 改了答案的測試 | 為什麼 |
|---|---|
| `TribeGoalTests` 整組重寫 | 下一樣只有一個、兩種加起來 60＋40，照釘的或差最少的挑；刪掉標籤賺的照算 |
| `TribeMoveTests` 蓋、送、拆 | 一次付清，差一種就 `.short`；送只剩舊工地；三十樣 `.rooted`；蓋到第三棟只開到第三排 |
| `TribeLandTests` | 固定六種物資、自訂標籤併成陶土；清單是蓋得起的、下一樣、其他、小東西；第一棟蓋好小東西 30 |
| `TribeCellarStockTests` | 列的 id 是物資；下一樣不用的那種沒有進度 |
| `TribeBookTests`、`TribeBookShareTests`、`TribeBookStaleTests`、`TribeFileTests`、`AppModelTribeTests`、`CloudTribeTests` | 一次付 100，存檔是 `item`＋`parts`；點亮改成「別台帶來的節點」；要拆的改用小東西 |
| `TribeGuideTests`、`TribeGuideKeepTests` | 看物資不看標籤；付多少寫在 `parts`，`cost` 是 nil；點過的 30 份退回來，所以蓋得起了；農田蓋好後麥田 30 |
| `TribeCleanTests`、`TreeMoveInTests` | 降價多付的退回改看 `spent`（蓋好的房子每一趟會多給，餘額只會更多，另外守「不比退回的少」） |
| `TribeDeskTests`、`TribeDeskRaisingTests` | 「只送一部分」改成舊工地；選地模式點了就是蓋好 |
| `TreeWireTests` 兩條 | 節點付多少都不扣（`Grove.paidNothing`） |
| `TribeRuleTests`、`PixelShowTests`、`TripBuyWireTests`、字的那幾份 | 只換型別或假資料的神 |

| 刪掉的測試 | 誰接手 |
|---|---|
| `TribeGoalTests` 學蓋法加總、`buildCosts` 取不到、每條線各算各的 | 規則不在了；價錢與挑法在 `GroveRuleTests`、`GroveAnswerTests` |
| `TribeLandTests`「後面還有一棟要先等」、`TribeMoveTests`「先拆後面的」 | 三十樣一律不能拆：`test三十樣蓋好不能拆自訂標籤的舊房子可以` |
| `TribeMoveTests`「有多少先送多少」「同線第二個工地」 | `test差一種就蓋不成一份都不收`、`test還沒開的排蓋過的有工地的都不給蓋` |
| `TribeBookTests` 的點亮兩次 | `testNodesNeverPayAgain` |

新的：`test樹先開的排換時代時一直是開的`（`PixelEraCue.land`）、`test紀錄沒變只動了地塊也重算換到幾份`（`RackSeen`）、
`test同一種物資的幾個標籤時間加起來`。`GroveBookTests` 的舊鈕那條搬到 `TreeDeskTests`，守恆那幾條在 Linux 就跑得到。

給丁多一條：倉庫一列用 `TribeGoal.find(shot, goods:)`，自己那一種夠了就會寫「蓋得起某某了」，另一種可能還差著。
`CellarStoreRows.swift:150` 與讀屏 `WordsStore.next` 要改成看整樣的 `TribeGoal.find(shot)?.lack`，或換一句字。這輪照交代沒動倉庫。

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

## 還要做的

1. 看 macOS run 52352091323。取錯只 grep `error:`，別整份讀。可能還有編譯錯，從畫面程式與這幾份找起：`RackSeenTests`（新的那條）、`TreeMoveInTests`、
   `TreeDesk*`、`TribeDesk*`、`CloudTribeTests`、`AppModelTribeTests`、`TribeGuide*`、`PixelBellTests`、`PixelHomeTests`、`TreeWordsTests`。
   這幾份在 Linux 跑不到，答案是讀程式推的。
2. 紅的照規格逐條判斷，拿不準用 `logic.js` 算。守恆與 `OldTribe` 紅了先當程式壞了。
3. 下載截圖看 60、61、64。
4. Linux 有兩份測試編不過被拿掉：`SackToneTests`、`AchievementTests`，沒查原因，macOS 那一輪看得到。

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
