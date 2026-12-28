# tree-a：一棵樹的甲包，存檔升第 4 版（2026-12-28）

規格 `.vibe/update-feel-1220/LL-一棵樹規格.md` 第 2 節與第 5 節「甲」。畫面、價錢折扣、釘什麼、包怎麼分都還沒接，這一包進去之後玩起來跟現在一樣。

## 做了什麼

- `Core/GroveItem.swift`：`item` 的寫法、每一樣的原價（哪兩種、各幾份）、地塊清理 `GroveItem.clean`。
- `Core/GroveCarry.swift`：`carry`、`pin` 的型別、擋壞值、讀寫、合併。
- 版號 4。雲端檔、備份的 `tribe` 欄、手機的 `tribe.v2.json` 三個地方一起。舊資料不換算；第 3 版以前的地塊照 `TribeLand.clean`，一個數字都沒變。
- 打開第 3 版的檔當場抄 `tribe.v3-backup.json`：已有不蓋；抄不成就不寫、`cloudSheet` 是 nil、下次存檔或打開再試；清除時一起刪。
- `TribeSheet.isEmpty`（傳不傳、備份插不插）與 `isUntouched`（新手帶路）分開。`TribeGuide` 那兩處換成 `isUntouched`，那個檔分給乙，我只動這兩個字與一行註解。
- `BackupTribe.spliced` 驗回來連 `carry`、`pin` 一起比。

## 乙、丁怎麼接

- **價錢表只有一份**：`GroveItem.base`、`mains`、`sides`、`pairs`。`GroveTable` 從這裡拿，只加名字、效果、折扣。改價錢就改這裡，讀檔的夾也會跟著變（付的夾到新原價，規格風險 6）。
- 地上這一塊算三十樣的哪一樣：`GroveItem(plot:)`。清理一律用 `GroveItem.clean`，不要直接叫 `TribeLand.clean`：它會把 `parts` 清掉。
- 現有的 `TribeLand.price`、`isDone`、`spent` 不認得 `item`，會照舊價錢算。乙要先改好這幾個，才能寫出第一塊有 `item` 的地。
- 小本子的欄位叫 `loads`、`pinned`（讓出 `carry(tripKey:state:)`、`pin(_:now:)` 兩個名字）。要改就改一份 `sheet` 再 `adopt`。
- `Tribe.snapshot` 裡自己組的 `TribeSheet` 沒有 `carry`、`pin`；`TribeDesk.isCurrent` 也沒比這兩欄，改了釘的不會重算。乙、丁各要補一處。
- 換物資「換成物資後兩邊同一種」的那幾筆（自訂換自訂）**留在檔裡**，現在的算法還要用。乙算的時候跳過，跟 `logic.js` 一樣。
- 改釘的一律用 `GroveCarry.pinned(_:now:after:)`：`item` 給三十樣之一、`""`（不釘）、`GrovePin.auto`（讓村民挑），時刻它會算。不要把 `pin` 清成 nil。讀到 `auto` 跟 nil 一樣是村民挑。
- 會動到兩塊以上的地：叫 `keep(_:also:now:)`，它會讓幾塊蓋同一個時刻、比每一塊舊的都晚。

## 代決

1. **打開就抄，不等到要寫**：等到要寫才抄的話，開了同步但沒再動過部落的人一直不會上傳。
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
| 7 | `GroveBrokenTests`：5,000 筆（兩台每一筆都不同，最壞的情況）讀加合併 0.2 秒內、小於 512 KB。雲端的除錯版量三次取最快；審查後又量到 0.235 秒（紅），合併時少組字之後連兩輪綠。門檻沒放寬。真機沒量 | |
| 8 | 沒有 | 六種相加等於總數要 `Grove.spread`：乙 |

## 沒驗的、已知的

- **測試存檔是 `make_state.py`、`make_backup.py` 造的，不是真機匯出的。** 129 的真備份拿到後，放進 `測試存檔/` 與 `GroveSaves.swift` 再跑一次，沒跑過以前不打包。
- 真機、真的 iCloud、真的裝回舊版都沒走過（LL-1、7、8、9、10）。
- **兩台搬到同一塊地**：輸的那一棟會不見、物資退回。這是「逐塊地後改的贏」本來就有的規則，沒改。
- `carry` 5,000 筆、節點 1,000 顆、換物資 2,000 筆同時全滿時沒量，可能超過 512 KB，別台會讀不到這份。蓋完 30 樣約 600 筆，平常碰不到。
- `.vibe/安全標準.md` 的 S3、I8、I11、N3、N9、P5 沒補，規格說調度改。

## 審查後修的（12-28 晚）

| 條 | 怎麼修 | 測試 |
|---|---|---|
| 備份常常整欄沒有部落 | `spliced` 先整份取整再比，比對沒放寬 | `GroveWireTests` 時刻帶小數 |
| 同一樣重複，兩棟都不見 | `TribeLand.unique`：蓋好的先於工地 → 時刻晚的 → 編號小的；`logic.js` 的 `tidy` 同一個規則 | `GroveVanishTests`（3,000 輪隨機）、`check.mjs` |
| 時鐘慢的手機搬家也會不見（修上一條時發現） | `TribeBook.keep`：搬家的兩塊蓋同一個時刻，比原地的晚 | `TribeBookStaleTests` 時鐘慢 |
| 清除中途被關、刪不掉 | `TribeFile.wipe` 直接刪、先刪再存空的；沒刪掉的記在 UserDefaults `tribe.leftovers`，下次打開再刪、不合回來；設定頁用現成那句「沒刪乾淨」 | `GroveWipeTests` |
| `pin` 的 `auto` | 見上面「乙、丁怎麼接」 | `GroveJoinTests` 讓村民挑、`check.mjs` |
| 還沒抄就先傳 | 打開就抄，抄好 `cloudSheet` 才有 | `GroveKeepOldTests` |
| 一塊的型別寫壞，整檔讀不懂 | 只丟那一塊與它的時刻；有 `item` 的 `tier`、`paid` 本來就重算，寫壞房子也留著（跟雲端檔一樣） | `GroveBrokenTests` |

重演（`logic.js`，重複規則前後各跑一次；不含兩台搬到同一塊地）：

| | 原本 | 只看時刻 | 現在（蓋好的先） |
|---|---|---|---|
| 只蓋和搬，40,000 次有東西不見 | 7 | 0 | 0 |
| 加上工地，40,000 次有東西不見 | 4 | 0 | 0 |
| 加上工地，蓋好的變回工地 | 5,420 | 5,922 | 187 |
| 最後各台不一致 | 0 | 0 | 0 |
| 怎麼括不一樣（30,000 次，沒有工地） | 3,309 | 2,316 | 2,316 |
| 怎麼括不一樣（30,000 次，有工地） | 3,330 | 2,368 | 3,119 |

「蓋好的先」在有工地時，結合性比只看時刻差，但沒有比原本差，所以留著。剩下的 187 次是同一塊地上後送的工地贏過先蓋好的，屬於逐塊地後改的贏。括法不同時差在哪塊地，再同步一輪就一樣。

複審後再修：**同一刻有東西的贏空的**（原本空的贏）。混著還沒更新的手機時，新舊兩台會留不同塊，空的贏就兩塊都不見。真的拆掉、搬走、匯入換掉都用 `stamp`，一定晚至少 1 毫秒，不會被舊檔復活（`TribeBookStaleTests`、`GroveVanishTests`、`check.mjs`）。

只改同刻的輸贏會讓「再合一次」變樣（同一塊地的贏家因為重複被丟掉，輸的那一樣下一次才補上），所以改成幾份的地塊一起挑（`TribeJoin.picked`、`logic.js` 的 `pick`）。修完重演 40,000 輪：混舊版、加工地、加時鐘不準都是 0 次不見、各台一致；括法不同的次數（30,000 次）降到 1,861，有工地 2,334，比只看時刻還少，上面那張表是修之前的。

已知的小地方：重複的兩塊清掉一塊之後，把留下的那塊拆掉，又讀到很舊的檔時，清掉的那塊會再出現，再拆一次就好。

改了答案的既有測試（規則真的變了）：

- `TribeJoinTests` 同一刻：有東西的贏，原本空的贏。
- `TribeJoinTests` 同一棟兩台各蓋：留第 5 塊（時刻晚的），原本留第 2 塊。
- `GroveJoinTests` 新舊寫法的同一樣：晚蓋的在編號大的那塊就留那塊。
- `GroveKeepOldTests` 第一次、`TribeFileTests` 沒有版本與舊版本：打開之後多一個 `tribe.v3-backup.json`。

會紅的證明：run 52324501789 把每一條的修正拿掉、留著新測試跑，上表每一列的測試都紅（同一次也有樣本寫錯的一條，已改）。

沒驗的：真機刪不掉檔、真的 iCloud 兩台時鐘不同。設定頁那句「沒刪乾淨」只接了線，沒有自動測試。那句寫的是「自動備份檔沒刪乾淨」，部落的舊檔不算自動備份，不夠準；字表裡沒有更準的，沒加新字，要改請調度定。

合併時注意：`feat-20261228-all` 的 `96ad34d` 也改了 `BackupTribe.spliced`，兩邊寫法一樣，留這邊的（多了 `carry`、`pin`）。

macOS 測試本來就編不過：`TribeDeskGuideTests` 用到 `c8a91ab` 刪掉的 `Tokens.TribeArt.leaveBeat`，改成測試裡自己寫六十分之一秒（值一樣，答案沒改）。
