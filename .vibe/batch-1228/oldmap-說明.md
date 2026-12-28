# oldmap：刪舊地圖／出門探險（2026-12-28）

## 關鍵做法
- 以前多搬回來的物資（`Trip.hauled`）只看每一趟寫好的 `haul` 與分鐘（不到 10 分留到下一趟），跟地圖無關。
  改成不產生地圖的算法（`Core/Trip.swift`），所以不用凍結成新欄位，存檔格式不動。
  新舊算法用隨機紀錄比過（Linux run 52270150993 綠；那支暫時的測試已刪）。
- 存檔留著：`TripSheet`、`TripWire`、`TripJoin*`、`TripBook*`、`TripFile`、`TripSaved`、`BackupTrips`、`CloudLink+Trip`、`AppModel+Trip`、`LandSpot`／`LandSeed`（搬進 `TripTypes`）。
  只留在手機的欄位（draft、target、tried、tries、stayed）收成 `TripBook.phone`，讀到什麼寫回什麼。
- `craft-` 開頭的地塊照樣讀到就丟、時刻留著（`TribeLand.isCraft`）。`TribePlot.parts` 欄位留著。
- 給開包留：`PixelArtFinds*`、`PixelArtKeeps`（內容沒動）、`PixelArtTrips`（只剩發現與紀念物兩張表）、`WordsTripFinds`。

## 代決
- 湊出來的 28 樣（`PixelArtMixes*`，含 KK 4.1 提到的魚燈）、九種建築、客人的東西的圖都刪了，要用從 1331139 撈。鼓還在 `PixelArtKeeps`。

## 截圖腳本
- `check_trips.py`、`land_hand.py`、`land_map.py` 刪了，`make_state.py` 的 trip-*、link-* 只留一個很滿的舊存檔，改叫 `old-trips`（截圖 60、61）。
- 它的出門紀錄凍在 `scripts/old_trips.json`：1331139 的 link-full 造好的 130 趟，時刻寫成「第幾顆番茄、收下之後幾毫秒」。
- 時間固定在下午一點，screens.sh 用到的每個情境新舊兩版造出來的檔一模一樣（只差沒出過門的不再寫空的 trips.v1.json）；
  固定在清晨一點，只有 old-trips 不同（舊的每次重抽，新的是凍住的）。

## 刪除有沒有誤傷（對 1331139 的 diff 逐段看過）
- 讀檔、同步、備份：`TripWire`、`TripFile`、`BackupTrips`、`BackupTribe`、`CloudLink+Trip`、`TripJoinBuys`、`TribeSaved` 一行都沒動。
  `TripJoin` 只換常數的名字，值一樣（7 步、2 格、500 份、200 格、12 題各 2 個選項）。存檔欄位沒有增減。
- 物資：`Trip.hauled` 跟舊的走法同一套條件。成就、小工具、鎖定畫面的檔沒動。
- 底稿在刪之前就沒有掛 `TripWatch`，所以新的一趟早就不記了，這次沒有改變行為。
- KK 4.2 的 24 樣：名字、那一句、圖都在，內容沒動。

## 測試拿掉的檢查
- 只測地圖本身的整支刪掉。留下的檔裡，靠地圖規則才問得出來的幾句也拿掉
  （`TripJoinTests` 答案換到哪個紀念物、兩台合起來的地圖；`TripBuyWireTests` 不認得的不算花掉；`TribeLandTests` 真的人數）。
  其他預期答案沒改。

## 看起來像舊的、刻意沒動（不是地圖）
`TribeDiary`、`TribeParts` 裡的舊日記卡、`RackScreen` 與 `Rack*`、`TribeGainCard`、`SettingsAchievements`、`FrameMeter`：沒有畫面在用，但不在這次範圍。
