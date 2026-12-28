# tree-c：一棵樹的丙包，樹頁畫面（2026-12-29，**做到一半**）

**給丁：物資色的 commit 是 `b85b73e`**（`Design/TokensGrove.swift`＋`TokensGroveTests`，單獨一個，可以直接撿）。
用法：`Tokens.Goods.fill(.grain)`；要算對比拿 `Tokens.Goods.tint(.grain)`。色塊外面一定要有線（`PixelSwatch` 本來就有）、旁邊一定寫名字。
淺色外觀的穀子、獸皮跟紙很接近，進度條裝到哪裡要再畫一條 `Tokens.Pixel.line`。

**現在的狀態：新樹頁的畫面一個都還沒寫，舊樹頁還在用、一個檔都沒刪。** macOS 沒送過，截圖沒拍。第一位停在這裡是因為上下文滿了（讀檔用掉太多）。

## 寫好的

| 檔 | 內容 | 驗過沒 |
|---|---|---|
| `Design/TokensGrove.swift` | 六種物資的顏色、對比表 | 對比用 Python 算過；Swift 測試要 macOS 才跑 |
| `Design/WordsGrove.swift` | 樹頁全部的字：下一樣、排的標題、格子小字、說明卡、效果那一句、讀屏 | 看最下面「驗證」 |
| `Screens/GroveLook.swift` | 純函式：`GroveAsk`（說明卡那顆鈕）、`GroveNeedLook`（進度條）、`GroveLook.rows(shot, picked:)`（五排三十格）、`GroveLook.site(item, in:)`（舊工地在哪一塊） | 同上 |
| `DouzhangTests/WordsGroveTests.swift` | 上面兩個檔的測試 | 同上 |

## 還要做的（照順序）

1. **接口換成 `GroveItem`，單獨一個 commit**（會碰到丁的檔，每處只有一兩行）：
   - `TreeDesk`：`picked`、`planting` 改 `GroveItem?`；`open(at: GroveItem?)`（沒帶就把 `picked` 清掉）、`plant(_ item)`。拿掉 `shot`、`page`、`turn`、`settle`、`show`、`refresh`、`TreeFind`、`TreeAsk`。留 `TreeBench`、`swap`、`moving`、`closeAll`。
   - `TribeDesk.swift`：`treeNext` 改 `GroveItem?`；`refresh` 最後那行 `tree.refresh(...)` 拿掉。丁現在正在改這個檔。
   - `TribeDesk+More.swift`：`placingLine`、`place`、`seeTree` 三處。`place` 直接 `offers.first { $0.item == item }`。
   - `TribePlotSheet.gateRow` 與 `gated` 拿掉（`offer.gate` 永遠是 nil）。
   - `HomeTribe`：`TreeScreen()` 換名字、`openForShot`、`plantForShot`（挑 `grove.cells` 第一個 `.ready`）；`TribeScreen` 的 `TreeScreen()`；`LaunchOptions.TreePage` 搬到自己的 `App/LaunchOptions+Grove.swift`。
2. **`Screens/TribeDesk+Grove.swift`（新）**：`pin`、不釘（`""`）、讓村民挑（`GrovePin.auto`）、送物資到舊工地。做完都要 `bench.refresh(now:)`：首頁沒有盯 `book.pinned`，不重算畫面不會變。
   送物資：先 `catchUp`，再 `book.give(at: GroveLook.site(...).plot, ...)`，再 `settle`。**不要設 `picked`**，不然地塊的半頁會在樹頁後面打開。釘住之後 `say(WordsGrove.pinned(name))`。
3. **畫面**：`GroveScreen`、`GroveGrid`、`GroveCard`、`GroveNext`。想好的做法在下一節。
4. 刪 `TreeScreen`、`TreeTabs`、`TreeGrid`、`TreeRopes`、`TreeCard`、`UI/PixelTreeJoin`、`TreeNodeView`、`PixelTreePlate`、`PixelTreeCheck`、`WordsPixelTree`、`Tokens.TreePage`／`PixelTree` 沒人用的；`TreeDeskTests`、`TreeDeskMoreTests`、`PixelTreeTests`、`TreeWordsTests` 跟著改。
   - `WordsTree` 留：`title`、`backSpoken`、膠囊兩句（讀屏「有 N 個點得起」改「蓋得起 N 樣」）、換物資。
   - `WordsTreeNodes` 留：`name`、`joinName`（日記在用）、`opened`（`WordsTribeUI.openedNames` 在用，丁清掉 `opens` 之後一起刪）、`show`（S 級多給的祭典畫面還沒有字，丁可能要用）。
5. `TreeSwapSheet`：不寫標籤名（「滿 20 份可以換」「用 20 份穀子換 10 份」），色塊換 `Tokens.Goods.fill`。
6. 規則層的舊東西：`TreeShot` 只留 `ready`、`swapRate`、`shows`；`Tree.shot` 的 `lines`、`joins`、`TreeHouses`、`TreeLineMaker`、`TreeEffects` 的價錢與折扣刪掉。測試裡用到的：`TreeJoinTests` 179–180 行、`TreeWireTests` 149、235 行、`TreeTestSupport` 的 `cell`、`join`。
7. 詞彙表補一節（字以 `WordsGrove.swift` 為準）、截圖 270–281 與 297、Linux、macOS `tree-c-1`、逐張看圖。

## 畫面想好的做法

- **不掉格**：整頁是 `ScrollView`＋平常的 `VStack`（三十格不用 Lazy，也不用 `scrollPosition`，那個組合會卡死）。每一格是 `Equatable` 的 View，只比 `GroveCellLook`，點一格只重畫兩格。
- **按下不慢**：捲動內容後面墊 `PromptTouches()`，按鈕用 `FadeStyle`。說明卡直接出現，不做動畫。
- **點到的那一格不被說明卡蓋住**：說明卡跟捲動區上下排（不是疊著），捲動區變矮之後 `ScrollViewReader.scrollTo(item)`（不給 anchor，只捲到看得見）。在 `onChange(of: picked)` 與捲動區高度變了（`onGeometryChange`）各叫一次，用 `Feel.change`。
- **說明卡高度**：舊的做法先用最矮的高度再量，第一格會跳。改成自己寫一個小 `Layout`：高度＝min(內容的自然高度, 頁高 × 0.56)，裡面放 `ViewThatFits(in: .vertical) { 內容; ScrollView { 內容 } }`。底是 `PixelSlab`，鋪到螢幕底。
- **格子**：一排六格、間距 7，字級 `.xxLarge` 以上改三格。小圖 `PixelIcon` 給 34 點（三倍螢幕剛好一格 5 個像素，跟原型一樣大）；工地用 `PixelRise`。沒開的圖要褪色而看得出是哪一棟（原型是灰階 0.45），`PixelIcon(built: false)` 是剪影、不是這個樣子：在 `PixelInks` 加一組灰的顏色，不要用 `.grayscale` 濾鏡。
- **格子的底與框**：蓋好了淺綠（原型 `D5ECB5`）、蓋得起 `goldSoft`＋深金框（`B67A00`）、沒開 `parchLo`＋淡框（`B7A987`）。深色外觀的值還沒定，字對底要過 4.5，加進 `TokensGroveTests`。`pixelFrame` 現在只有一種線色，要加一個有預設值的線色參數。選著的圈往外 6 點，剛好在間距 7 裡面。
- **進度條**：兩條用 `Grid` 對齊才會一樣長；放不下（字放大）用 `ViewThatFits` 換成字一行、條一行。裝到哪裡畫一條線。
- **讀屏**：點了格子，讀屏的焦點移到說明卡的名字；進度條併進格子那一句（`GroveCellLook.spoken` 已經有）。整頁字級上限 `accessibility1`。「不釘」「收起」「讓村民挑」都要 44 點。

## 截圖的假資料（還沒寫）

想法：另寫 `scripts/make_grove.py`（跟 `make_users.py` 一樣自己獨立），`screens.sh` 看到 `grove-*` 就叫它，不動 `make_state.py`，丁才好合。直接寫第 4 版的擺法檔。
270 `grove-new`、271–273 與 276–278 `grove-mid`、274 前四排各蓋三樣、275 三十樣、280 `pin` 是空字串、281 自己釘的；279 用現有的 `tree-mid`（有舊工地）、297 用現有的 `tree-all`。
頁名：`tree`、`tree-lack`、`tree-ready`、`tree-shut`、`tree-site`，從 `grove.cells` 挑第一個那種狀態的。`-huge` 結尾的自動是最大字級。

## 給丁多一條

`HomeTribe` 的 `onChange` 沒有盯 `book.pinned` 與 `book.loads`：別台改了釘的、帶的，這台首頁不會重算。`TribeDesk.isFresh` 已經有比，補兩個 `onChange` 就好。

## 代決

1. 物資色照原型的色相，石頭壓深一點（`8E9DAC`）、木頭提亮（`9A6A3E`），深色外觀整組再亮一階。
2. 淺色外觀看「顏色對外面那圈線」過 3，不要求對紙過 3：要對紙過 3，黃色會變成土色，跟點過頭的原型差太多。
3. 舊工地一份都送不出時，鈕改成「釘這一樣」，不是一顆灰的「送物資去蓋」：釘了包才會先帶它缺的。
4. 還沒蓋的房子，小圖的顏色照給那種物資的標籤；蓋好的跟地上同一個顏色。
5. 兩種都差的讀屏照物資的固定順序念（穀子先），規格的例句是木頭先。

## 驗證

Linux run 52353958353 綠：1117 條 0 紅（`WordsGroveTests` 6 條在裡面），格式與規矩過。`TokensGroveTests` 與自訂規矩 Linux 不跑。macOS 沒送、截圖沒有。
