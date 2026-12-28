# tree-b：一棵樹的乙包，規則（2026-12-29，**做到一半**）

規則寫好、對過參考答案，**還沒接上**：`Tribe.snapshot`、倉庫、地塊、樹現在還是舊算法，app 玩起來沒變。丙、丁還不能開工。
接上會同時改到約 20 個程式檔與 60 個測試檔，那一段要一口氣做完，所以停在這裡交接。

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

**還沒有的**：一次付清、不能拆、舊工地照原價蓋完（動作）、面板兩行分法、`TribeBook.build／pin／carry`。

## 還要做的（照這個順序）

1. `TribeStock` 一種物資一個：`id` 是物資的 rawValue，照 `TribeGoods.allCases` 固定六個；`earned − spent` 要等於 `Grove.raw`（負數留給差額用，`balance` 照舊夾 0）。`hauled` 併進來。
2. `Tribe.snapshot` 加 `carry`、`pin`（預設空的），裡面組的 `TribeSheet` 也要帶；`TribeSnapshot.grove`；`openRows` 改用 `landRows`。`Grove.plan(_ shot:)` 就是 `shot.grove.next.loads`。`Tribe.sacks`、`Grove.trips` 一次算好往下傳，`lastGain` 現在會自己再走三遍。
3. `Tribe.earned`、`Tribe.bonus` 要看房子：加 `plots`。`HomeYield.amount` 也要傳，不然預告的 +N 會少房子那一份。
4. `TribeOffer` 加 `item`、`need`、`lack`；清單排法：蓋得起的 → 下一樣 → 其他開了的 → 六種小東西。蓋的時候照 `item` 找，新房子一次付清，地塊寫 `item`、`parts`；有 `item` 的 `TribeLand.price` 就是它的 `paid`。
5. 三十樣蓋好一律不能拆（`isRooted`），自訂標籤的舊房子可以；`laterFirst`、`gate`、`opens` 沒有用了。
6. **`Tree.light` 一定要關掉**：節點付的已經全退，還能點就等於白拿。
7. `TribeLand.shownRows` 要連樹開的那幾排一起算，不然開了看不到。`TribeDesk+Epoch` 用新的地塊配舊時代算「換前幾排」，直接看地塊開沒開會讓換時代前後一樣高，要另外傳樹開到第幾排。
8. `PixelRackGot` 按物資對帳；`RackSeen`（分工表沒列）只看樹變了才重算，要加看地塊與分配。
9. `TribeBook.carry(tripKey:state:)`：建議 `state` 給收下之後的，裡面把那一趟拿掉再算；已經記過、紀錄裡沒有那一趟就不寫。
10. 新手帶路 `lead` 改看物資：第一趟會先帶農田的穀子，不是標籤那種。

會跟著改答案的測試：`TreeRuleTests`、`TreeMoveTests`、`TreePriceTests`、`TreeSwapTests`、`TribeLandTests`、`TribeMoveTests`、`TribeGoalTests`、`TribeGuideTests`、`TribeSourceTests`、`TribeCellarStockTests`、`TribeStoryTests`；只在 macOS 跑的有 `TreeDesk*`、`TribeDesk*`、`PixelRackTests`、`AppModelTribeTests`、`TribeGodsWordsTests`。逐條寫理由。

## 代決

1. 刪掉的標籤賺的也算進物資：它蓋的房子照樣扣，不算會變負的。比現在多，不會少。
2. 以前地圖搬回來的照標籤換成物資，算進餘額（`logic.js` 沒寫這一項）。
3. 「讓村民挑」不挑還沒開的；工地也在能挑的裡面，跟 `logic.js` 一樣。

已知：拆掉以前沒學蓋法就蓋成的自訂標籤舊房子，那一排可能關回去（`logic.js` 也是）；蓋好的不受影響。
