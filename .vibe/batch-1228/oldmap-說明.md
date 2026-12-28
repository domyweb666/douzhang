# oldmap：刪舊地圖／出門探險（做到一半，2026-12-28）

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

## 還沒做
1. Linux、macOS 還沒綠。
2. `scripts/`：`check_trips.py`、`land_hand.py`、`land_map.py` 與 `make_state.py` 的 trip-*、link-* 還在。
   截圖 60、61 用 `link-full`（舊存檔讀得進來），`make_state` 的 COSTS、Purse 也用 `land_hand`。
   建議先跑一次 link-full，把 trips.v1.json 的 orders 照第幾顆番茄凍成固定檔，再刪這三支。
3. `Y-工具/linux/linux_pkg.py`：沒有列到被刪的檔名（用 glob），還沒實跑確認。
4. `ParamsCloud.swift`、`PixelArtKeeps.swift` 等幾行舊註解；`.vibe/規矩檔.md` 沒看。
5. 截圖跟刪之前比：基準是 run 52270171873（ci-mac-oldmap-base）。

## 看起來像舊的、刻意沒動（不是地圖）
`TribeDiary`、`TribeParts` 裡的舊日記卡、`RackScreen` 與 `Rack*`、`TribeGainCard`、`SettingsAchievements`、`FrameMeter`：沒有畫面在用，但不在這次範圍。
