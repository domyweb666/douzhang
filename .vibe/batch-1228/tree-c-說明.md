# tree-c：一棵樹的丙包，樹頁畫面（2026-12-29）

**給丁：物資色的 commit 是 `b85b73e`**，用 `Tokens.Goods.fill(.grain)`；色塊外面一定要有線、旁邊一定寫名字。

## 做好的
- 新樹頁：`Screens/GroveScreen`、`GroveGrid`、`GroveNext`、`GroveCard`，尺寸與格子顏色在 `Design/TokensGrovePage`。
- 換物資那張（`TreeSwapSheet`）：不寫標籤名，色塊換物資色。
- 刪掉舊樹頁的七個畫面檔、`TokensPixelTree`、`TokensTree`、`WordsPixelTree`，`WordsTree`、`WordsTreeNodes` 沒人用的字，`TreeDesk` 的分頁與選著哪顆。
- 規則層：`TreeShot` 只剩 `ready`、`swapRate`、`shows`；`TreeEffects` 只剩畫面。
- 假資料 `scripts/make_grove.py`、截圖 270–281（多了 276b、276c、278b、280b）與 297。原本 64–69、95 拍舊樹頁，拿掉了。
- 撿了丁的 `ef2f5d9`、`68840fe`。`TribeDesk+Pick`、`TribeDesk` 裡只剩給舊樹頁用的幾行順手拿掉（`tree.planting`、`tree.open`、`tree.refresh`）；丁合的時候留這邊的版本。

## 手感怎麼做的
- 三十格一次排好，不用 Lazy。每一格只比自己的內容，點一格只重畫兩格（`GroveDeskTests` 有查）。
- 捲動內容後面墊 `PromptTouches`；說明卡直接出現，高度一次算好（`GroveCardLayout`），第一次不跳。
- 說明卡跟捲動區上下排；選著的那一格被擠出去就捲到看得見。

## 代決
1. 「送物資去蓋」留在樹頁，出一句話，不關掉樹頁。後面的部落被蓋著，所以不演疊上去。
2. 再點一次選著的那一格不會收起，要按「收起」。
3. 「下一樣」那張卡本身點了沒反應，只有右上的字鈕能按。
4. 物資色照原型、石頭壓深、木頭提亮，深色整組再亮一階；淺色只要求對線過 3。
5. 舊工地一份都送不出時，鈕是「釘這一樣」。
6. 讀屏照物資的固定順序念，規格的例句是木頭先。

## 還沒做、可以再清的
- 規則層沒人用的：`TreeRule.half`、`TreePerk` 的學蓋法半價、`TreeTable.gods` 等（測試還在查，留著不影響畫面）。
- `WordsTreeNodes.opened`：等丁清掉 `WordsTribeUI.openedNames` 一起刪。
- `make_state.py` 的 `tree-first`、`tree-join` 沒有截圖在用了。

## 真機要看
點格子有沒有立刻反應、手指放在格子上捲不捲得動、說明卡出現時選著的那格看不看得到、讀屏的焦點有沒有到說明卡的名字、最大字級。

## 驗證
Linux run 52356012775 綠（e4212f7 之後那一筆）。macOS 看最下面一行。
