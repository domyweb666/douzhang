# sack-rule：開包的規則與對帳（KK 第 9 節「甲」，2026-12-28）

## 做了什麼
- 新檔 `Core/SackTypes`、`SackRule`、`SackDice`、`SackGain`：等級、機率表、保底、多帶幾份、第幾個 S 拿哪一樣。
- `Tribe.earned(_:tree:sacks:)`、`TribeGain.sack`、`TribeSource`、`PixelRackGot` 都把開包多帶的算進去。存檔、`State*`、`Machine*`、`Sync*` 沒動。
- 測試：`SackDiceTests`、`SackRuleTests`、`SackGainTests`、`SackLedgerTests`；答案 `SackAnswers.swift` 從 `sim_sack.py` 產生。
- 鐵則（不比沒有開包時少）：`SackGainTests.test同樣的分鐘不會比沒有開包時少`，隨機 200 份紀錄。

## 給另外兩條分支的名字（規格沒寫、多出來的）
- `SackRule.teases(_ rare:) -> [SackRare]`：填 `SackCue.teases`。包含要給的那一樣；只剩一樣時回空的，直接亮相。
- `PixelRackGot.sacks: SackHauls`：日記的等級、倉庫的稀有那一列從這裡拿。
- `SackRare` 的名字跟圖同名（`berries`、`plume`、`water`…）。注意 `blade`、`jar`、`feather`、`cane`、兩面旗在 `PixelArtKeeps`。

## 接線（丁）一定要改，不改會出錯
- `Screens/HomeSky.swift` 的 `HomeYield.amount`：前後兩次 `Tribe.earned(…)` 都加 `sacks: false`。
  沒改之前，假的那一趟編號固定（`home-yield-probe`，查表是 C），但剛好輪到保底那一趟，+N 會多寫兩成；計時中也會多算兩遍整份紀錄。
- 同時補測試（規格 8.1 第 10 條）：前面三趟 C，第四趟 25 分的 `HomeYield.amount` 還是 25。這條現在寫會紅，所以沒寫。

## 效能
- 跟現有的 `Tribe.earned` 一樣，只在紀錄或樹變了才算：`TribeDesk.refresh`（快照）與 `RackSeen`（換到）。沒有另外做快取。
- `Tribe.sacks` 不准在畫面的 body 裡叫。一萬趟要在 0.2 秒內，有測試擋。

## 代決
- 撞號的兩趟只開一包（算紀錄裡先走到的那一趟）。`PixelRackGot` 分不出是哪一趟的照舊不寫。
- `teases` 不收「已經有的」：拿到的一定是清單前幾樣，後面的都還沒有。
- 骰子的攪法照抄進 `SackDice`；`LandDice.swift` 已經跟地圖一起刪了。

## 既有測試改了什麼
預期的答案一條都沒改，改的是造資料：那些測試不是在測開包，要的是「剛好這麼多份」。
- `TribeSample.have`：前三天挑查表是 C 的時刻；第四天起拆成九分鐘一顆（沒有包），不然保底會多帶。總分鐘、天數不變。
- `TribeSourceTests`（剛好半份那一條）、`PixelRackTests`、`TribeDeskTests`、`TribeDeskRaisingTests`：那幾趟往後挪幾毫秒，挑查表是 C 的（`SackSample.quiet`）。
- 台北時區也跑過一輪 Linux：編號從時刻來，換時區骰子會不一樣。

## 真機
這一塊沒有新畫面。合進去之後倉庫的數字會多一成多（以前的趟補算），KK-2 要先跟多米講。
