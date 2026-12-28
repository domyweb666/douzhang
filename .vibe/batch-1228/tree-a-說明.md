# tree-a：一棵樹的甲包，存檔升第 4 版（2026-12-28）

規格 `.vibe/update-feel-1220/LL-一棵樹規格.md` 第 2 節與第 5 節「甲」。畫面、價錢折扣、釘什麼、包怎麼分都還沒接，這一包進去之後玩起來跟現在一樣。

## 做了什麼

- `Core/GroveItem.swift`：`item` 的寫法、每一樣的原價（哪兩種、各幾份）、地塊清理 `GroveItem.clean`。
- `Core/GroveCarry.swift`：`carry`、`pin` 的型別、擋壞值、讀寫、合併。
- 版號 4。雲端檔、備份的 `tribe` 欄、手機的 `tribe.v2.json` 三個地方一起。舊資料不換算；第 3 版以前的地塊照 `TribeLand.clean`，一個數字都沒變。
- 第一次寫第 4 版之前抄 `tribe.v3-backup.json`：已有不蓋；抄不成就不寫、`cloudSheet` 是 nil、下次存檔再試；清除時一起刪。
- `TribeSheet.isEmpty`（傳不傳、備份插不插）與 `isUntouched`（新手帶路）分開。`TribeGuide` 那兩處換成 `isUntouched`，那個檔分給乙，我只動這兩個字與一行註解。
- `BackupTribe.spliced` 驗回來連 `carry`、`pin` 一起比。

## 乙、丁怎麼接

- **價錢表只有一份**：`GroveItem.base`、`mains`、`sides`、`pairs`。`GroveTable` 從這裡拿，只加名字、效果、折扣。改價錢就改這裡，讀檔的夾也會跟著變（付的夾到新原價，規格風險 6）。
- 地上這一塊算三十樣的哪一樣：`GroveItem(plot:)`。清理一律用 `GroveItem.clean`，不要直接叫 `TribeLand.clean`：它會把 `parts` 清掉。
- 現有的 `TribeLand.price`、`isDone`、`spent` 不認得 `item`，會照舊價錢算。乙要先改好這幾個，才能寫出第一塊有 `item` 的地。
- 小本子的欄位叫 `loads`、`pinned`（讓出 `carry(tripKey:state:)`、`pin(_:now:)` 兩個名字）。要改就改一份 `sheet` 再 `adopt`。
- `Tribe.snapshot` 裡自己組的 `TribeSheet` 沒有 `carry`、`pin`；`TribeDesk.isCurrent` 也沒比這兩欄，改了釘的不會重算。乙、丁各要補一處。
- 換物資「換成物資後兩邊同一種」的那幾筆（自訂換自訂）**留在檔裡**，現在的算法還要用。乙算的時候跳過，跟 `logic.js` 一樣。
- **「不釘」之後按「讓村民挑」還缺一種寫法**：原型是把 `pin` 清掉，但清掉的那台沒有時刻，下次同步別台舊的「不釘」會蓋回來。做法建議：`pin.item` 多收一個字 `auto`（帶時刻），加在 `GroveCarry.settled`；要在第一次打包前定，之後才加，已經上手機的第 4 版會當成沒釘過。

## 代決

1. **還沒存過檔就先傳**：打開舊檔、什麼都沒動時，iCloud 那份會先寫成第 4 版，這時手機上的原檔還是第 3 版、沒動過，所以還沒抄。抄了但失敗才停傳。
2. **另存的第 3 版不刪**：更新那一刻手機還鎖著，原檔會先被搬到旁邊；之後合回來時，還沒有 `tribe.v3-backup.json` 就把它改名留著，本來是直接刪。
3. 原檔是第 2 版的也抄，檔名一樣。
4. `item` 寫壞的那一塊連時刻都不留。留著等於「拆掉了」，別台好的那一份會跟著不見。`item` 寫成 null 也算壞。
5. 有 `item` 而明細寫壞的：房子留著、讀不懂的那種當沒付（使用者不會少）。
6. `carry` 的編號最多 32 字；`pin` 釘小東西當沒有。

## 改了既有測試的答案（只因為版號與多一個檔）

- 「版本是 3」改 4；「第 4 版不讀」改第 5 版：`TreeWireTests`、`TribeWireTests`、`TribeBookTests`、`TribeFileTests`、`TreeMoveInTests`、`TribeUpgradeTests`、`BackupTribeTests`、`CloudTribeTests`、`SyncTribeFilesTests`。
- `TribeFileTests` 三處「資料夾裡有哪些檔」多一個 `tribe.v3-backup.json`。

## 2.4 的情境

| 條 | 測試 | 還沒有的 |
|---|---|---|
| 1 | `GroveUpgradeTests`：五份舊檔直接跟檔裡的字比，地塊、節點、換物資都在 | 每種物資 ≥ 舊算法、開到的排：乙 |
| 2 | `GroveUpgradeTests`：讀 3、寫 4、讀 4、再合 3；倉庫、地、樹用現在的算法前後一樣 | |
| 3 | `GroveJoinTests`（新、新、舊六種排法兩種括法）、`GroveLawsTests`（隨機 400 輪） | |
| 4 | `GroveJoinTests` 三種都有 | 「另一棟的物資回來」的數字：乙 |
| 5 | `GroveBrokenTests`、`GroveWireTests`，雲端與手機兩條讀法各跑一次 | |
| 6 | `GroveKeepOldTests` | |
| 7 | `GroveBrokenTests`：5,000 筆（兩台每一筆都不同，最壞的情況）讀加合併 0.2 秒內、小於 512 KB。雲端的除錯版量三次取最快；第一版單次量到 0.23 秒，改快過。真機沒量 | |
| 8 | 沒有 | 六種相加等於總數要 `Grove.spread`：乙 |

## 沒驗的、已知的

- **測試存檔是 `make_state.py`、`make_backup.py` 造的，不是真機匯出的。** 129 的真備份拿到後，放進 `測試存檔/` 與 `GroveSaves.swift` 再跑一次，沒跑過以前不打包。
- 真機、真的 iCloud、真的裝回舊版都沒走過（LL-1、7、8、9、10）。
- **本來就有的洞，這包沒改**：兩台各蓋同一樣，其中一台又把它搬走，而且同步剛好讀到對方的舊檔，兩棟會都不見（物資會回來）。用 `logic.js` 的合併重現過，`TribeJoin` 是同一個規則：被丟掉的那塊留著原本的時刻，同一刻空的贏。要修得改合併規則，請多米或審的人決定。
- `carry` 5,000 筆、節點 1,000 顆、換物資 2,000 筆同時全滿時沒量，可能超過 512 KB，別台會讀不到這份。蓋完 30 樣約 600 筆，平常碰不到。
- `.vibe/安全標準.md` 的 S3、I8、I11、N3、N9、P5 沒補，規格說調度改。
