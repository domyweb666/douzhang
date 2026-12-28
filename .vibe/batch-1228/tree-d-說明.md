# tree-d：丁一（做到一半）

## 做好的
- 收下的接線：先算、再收、真的多一趟才記，全部集中在 `AppModel.keep(text:plan:)`。首頁把畫面上那一份（`TribeDesk.plan`）帶進來；沒帶的在收下前當場算。
- `carry` 記憶體當場換好，檔在背景寫（`TribeWriter`、`TribeBook+Loads`）。寫成之前被關掉＝照標籤帶，份數不少。存成了才傳 iCloud；進背景時 `flushSaves` 等它寫完。
- 首頁待機、專注中「帶回木頭 15、石頭 10」，鈴響兩種物資那一行。三個地方與收下之後都用 `Grove.spread`。
- 測試 `TribeCarryTests`（只在 macOS 跑）。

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
   直接選地目前要造 `TreeNode(typeId: 那位神的預設標籤, branch: .learn, row: tier - 1)` 給 `desk.tree.planting`；丙改成 `GroveItem` 後跟著改。休息時還要開整頁部落（`HomeRest.onTribe`）。
2. 開包面板 `SackPanel` 每一行分種類（`gain.sure`、`gain.more`，`SackPlay` 要多帶）、下面那句小牌；`WordsSack.line`／`spoken`、`WordsTribeUI.gain` 還只寫最多的那一種。
3. 空地選單 `TribeMenu`：順序、去掉標籤名、兩種價錢、「去科技樹看全部」；「地滿了」那句。
4. 標籤選單 `TagPickRow`：拿掉換幾份與下一樣，不釘才寫「帶石頭」。
5. 新手第三句（`WordsTribeGuide.next`）；「水井蓋好了，第 3 排開了」（`TribeDesk.settle` 比 `openRows`）。
6. 換物資寫標籤名：字在 `WordsTree.swapTakeNote`；色塊在 `Screens/TreeSwapSheet`，是丙的範圍。
7. 物資條色塊改物資的顏色：等丙的 `TokensGrove`。
8. 截圖 282–296、299 都還沒加進 `screens.sh`，也沒有假資料。

丁二（倉庫、日記、當天清單、分析，298）完全沒動，動工前先走 `domi-analytics-control`。

## 代決
- 帶兩種時鈴響不寫「收下之後倉庫有幾份」，一行放不下；只有一種照舊寫。
- 收下時同一個編號已經在那一天的不記 `carry`，免得改到舊的那一趟。
