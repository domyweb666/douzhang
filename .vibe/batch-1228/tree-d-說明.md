# tree-d：丁一（做到一半）

**給樹頁那位撿的：`ef2f5d9`（選地與開樹頁改拿 `GroveItem`），後面接著撿 `68840fe`（只有測試搬檔）。**
- `TribeDesk.pick(_ item: GroveItem)`：關樹頁與半頁、進選地，點了空地就蓋。地滿了只講「地滿了，先拆一樣小東西」。
- `TribeDesk.openTree(at item: GroveItem? = nil)`：開樹頁，要選著的那一樣在 `desk.treeItem`，新樹頁讀它。
- 舊樹頁還走 `TreeDesk.plant(TreeNode)`，`TribeDesk+Pick.swift` 的 `plantingItem` 接著；舊頁刪掉時一起拿掉，`openTree` 裡的 `old` 也是。
- 先撿 `b85b73e`：物資條已經用 `Tokens.Goods.fill`（`7a781ef`）。

## 做好的
- 收下的接線：先算、再收、真的多一趟才記，全部集中在 `AppModel.keep(text:plan:)`。首頁把畫面上那一份（`TribeDesk.plan`）帶進來；沒帶的在收下前當場算。
- `carry` 記憶體當場換好，檔在背景寫（`TribeWriter`、`TribeBook+Loads`）。寫成之前被關掉＝照標籤帶，份數不少。存成了才傳 iCloud；進背景時 `flushSaves` 等它寫完。
- 首頁待機、專注中「帶回木頭 15、石頭 10」，鈴響兩種物資那一行。三個地方與收下之後都用 `Grove.spread`。
- `HomeTribe` 盯 `book.pinned` 與 `book.loads`：別台改了才重算；自己收下、自己釘的由 `isFresh` 擋掉，不多算。
- 測試 `TribeDeskPickTests`、`TribeCarryTests`（只在 macOS 跑）。

## 哪些路徑會產生紀錄
| 路徑 | 怎麼處理 |
|---|---|
| 鈴響按收下、把 +N 拖下去 | 首頁那一份 plan |
| Apple Watch 收下，app 開著 | `keep` 在收下前當場算 |
| Apple Watch 在背景叫醒 app，小本子還沒接上 | 先記是哪一趟，`attach` 時補；中間 app 被關掉就照標籤 |
| iCloud 別台來的 | 用別台的 `carry`；沒有就照標籤 |
| 匯入、舊檔升級 | 檔裡有 `carry` 就用，沒有就照標籤 |
| 自動收下、補記 | 程式裡沒有這兩條路。`Machine.settle` 只收休息、開始下一趟 |
| 部落關著時收的 | 不記，照標籤 |

## 丁一還沒做
1. 首頁「下一樣」（`HomeGoal.swift`）還是舊句子。要改四種：差兩種／蓋得起（淺金、點了選地）／挑下一樣／都蓋好。專注中與鈴響不收點擊；鈴響那個空位也要放。
   直接選地用 `desk.pick(item)`；休息時還要叫 `HomeRest.onTribe` 開整頁部落（從首頁來的 `HomeTribe` 不會自己開）。
2. 開包面板 `SackPanel` 每一行分種類（`gain.sure`、`gain.more`，`SackPlay` 要多帶）、下面那句小牌；`WordsSack.line`／`spoken`、`WordsTribeUI.gain` 還只寫最多的那一種。
3. 空地選單 `TribeMenu`：順序、去掉標籤名、兩種價錢、「去科技樹看全部」（`desk.seeTree()`，半頁收好才開）。
4. 標籤選單 `TagPickRow`：拿掉換幾份與下一樣，不釘才寫「帶石頭」。
5. 新手第三句（`WordsTribeGuide.next`）；「水井蓋好了，第 3 排開了」（`TribeDesk.settle` 比 `openRows`）。
6. 換物資寫標籤名：字在 `WordsTree.swapTakeNote`；色塊在 `Screens/TreeSwapSheet`，是丙的範圍。
7. 物資條色塊已改；首頁那一行、面板的色塊還是標籤色。
8. 截圖 282–296、299 都還沒加進 `screens.sh`，也沒有假資料。

丁二（倉庫、日記、當天清單、分析，298）完全沒動，動工前先走 `domi-analytics-control`。

## 代決
- 帶兩種時鈴響不寫「收下之後倉庫有幾份」，一行放不下；只有一種照舊寫。
- 收下時同一個編號已經在那一天的不記 `carry`，免得改到舊的那一趟。

## 驗證
- Linux 52355243231 綠（規則、格式）。畫面程式與 `TribeCarryTests`、`TribeDeskPickTests`、`TribeDeskTests` 還沒編過、沒跑過。
- macOS 52355579553（`68840fe`，截圖 02、03、05、115、72、73）送出後在排隊。先看它的編譯錯，再接「丁一還沒做」。
