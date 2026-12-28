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

## 第二位做好的（程式寫完，畫面沒編過、沒看過）
- 首頁「下一樣」：`Core/GroveGoal.swift`（四種）、`UI/GroveGoalPlate.swift`（長相）、`HomeGoal.swift`（位子）。待機、休息可點（`TribeDesk.follow`），專注中與鈴響不收點擊；鈴響頁也放了一顆。
- 科技樹牌子的數字改成蓋得起幾樣（`grove.ready`）。
- 開包面板：自己換到的加房子給的一行、多帶的一行，各分種類；一種數滿再數下一種，跟物資條同一個先後。下面小牌數完才淡入。
- 空地選單：蓋得起的房子、還不夠的下一樣、蓋得起的小東西、「去科技樹看全部」。列上不寫標籤名。
- 標籤選單只留標籤，沒有下一樣可帶才寫「帶石頭」。
- 新手第三句帶下一樣的名字；「水井蓋好了，第 3 排開了」（`TribeDesk.openedRow`）。

## 丁一還沒做
1. macOS 編譯、測試（`TribeCarryTests`、`TribeDeskPickTests` 要確認真的有跑到）、看截圖。run 編號在「驗證」。
2. 截圖 282–290、294–296、299 與假資料都沒加。`make_state.py` 要能寫第 4 版：地塊 `item`＋`parts`、`carry`、`pin`，格式看規格 2.2。296 可用現成的 `rest-built`＋`home`；295 用 `tribe-planting`；289、290 用 `tribe-sack-X-end`。285 要三十樣都有 `item`（`tree-all` 只有 25 樣）。
   先看：282 與 286 的字有沒有切、290 面板加小牌會不會壓到村民或超出、296 泡泡放不放得下。
3. 舊字還沒改：蓋好的半頁（`TribeDoneBody`）標題還帶標籤名、`madeOf` 只寫一種物資、`rooted` 還寫「它開出的東西學會了」。
4. 沒人用的可以清：`WordsTribeUI.openedNames`／`opened`、`Tokens.Cellar.godsNext*`／`godsIcon`、`TribeOffer.gate`、`WordsTree.pillSpoken`（樹頁那位的檔）。

丁二（倉庫、日記、當天清單、分析，291、292、298）完全沒動，動工前先走 `domi-analytics-control`。換物資（293）歸樹頁那位。

## 代決
- 物資的先後照 `TribeGoods` 的順序（穀子在木頭前），跟樹頁同一個；規格範例寫的是「木頭 32、穀子 120」。
- 休息那一行帶回兩種時只寫各幾份，不寫多帶與房子給的（面板講過了，讀屏照念），一行才放得下。
- 「技術給」一律改「房子給」；面板併進第一行，寫「這趟 45 分，房子給 13」。
- 三十樣都蓋好的人，標籤選單也寫「帶石頭」：那時包也是照標籤帶。
- 標籤選單留著神名。
- 點了以前的工地（不管夠不夠）開樹頁，不進選地。
- 今天的物資領完了，下一樣那一顆照樣在（以前會消失）。
- 新手還在帶路時，首頁與面板都沒有那塊牌子。
- 帶兩種時鈴響不寫「收下之後倉庫有幾份」，一行放不下；只有一種照舊寫。
- 收下時同一個編號已經在那一天的不記 `carry`，免得改到舊的那一趟。

## 驗證
- Linux 52356505480 綠（第一個 commit）；52356963240 測試綠，格式差一行空白，已補。
- 最後的程式 Linux 52357439970：第一次只紅 GroveBrokenTests 五千筆讀檔 0.205 秒（上限 0.2，機器慢），重跑結果 success。
- macOS 52357478767（5fb7f13，只拍現成的截圖）送出後在排隊，還沒編過。52355579553 被它取代，已取消。
