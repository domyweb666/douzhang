# sack-show：開包的時間表、畫、面板與字（12-28）

規格是 `.vibe/update-feel-1220/KK-開包規格.md` 第 5、6、7.1、8.3、8.4 節（乙、丙兩列）。節奏照原型 `src.html`。
**首頁還沒接**：現在收下一趟還是舊的演法，只有設定頁的「開包」樣本頁看得到（開發版與 TestFlight 版）。

## 檔案

| 檔（`ios-native/Douzhang/`） | 做什麼 |
|---|---|
| `UI/SackPlan.swift` | `SackCue`、`SackPlan`：每一拍的時刻、第幾級光、數字加到幾 |
| `UI/SackLook.swift` | 這一格包、字母、面板、稀有的東西、暗天、震、閃各是什麼樣子 |
| `UI/SackPlay.swift` | `SackPlace`（畫在哪）、`SackPlay`（正在演的那一包：跳過、停著、淡掉）、`PixelKneelCue.opened(by:)` |
| `UI/SackBeat.swift` | 第幾秒出聲、震、物資條加到幾 |
| `UI/SackRays.swift`、`SackSparks.swift`、`SackPaint.swift` | 光芒、碎片、畫出來 |
| `UI/PixelArtSack.swift`、`PixelSpritePlate.swift`、`SackPorter.swift` | 字母與二十四樣的圖、照一格幾點畫一張圖、舉籃子的環境值 |
| `Screens/SackLayer.swift`、`SackPanel.swift` | 蓋在場景上的那一層、面板 |
| `Screens/SackSamplePage.swift` | 樣本頁與截圖定格 |
| `Design/TokensSack*.swift`、`WordsSack.swift` | 數字、顏色、字 |

改到的：`PixelDrop`、`PixelKneel`、`PixelKneelPlay`、`PixelRiteBeat`、`PixelFolkPaint`、`PixelFolkGait`、`PixelField`、
`PixelKneelPaint`（`PixelShake` 多一種震）、`WordsTribeUI.gain`、`WordsPixelRack`、`LaunchOptions`、`PixelSamplePage`、`scripts/screens.sh`、`linux_pkg.py`。

## 合併時

- `Core/SackTypes.swift` 是暫時檔，從規則分支（feat-20261228-sack-rule）的工作資料夾原樣抄的。**合併時整檔用規則分支的版本。**
- `Core/TribeLandTypes.swift`（`TribeGain.sack` 那一欄）同上，用規則分支的。

## 丁（接線）要知道的

1. **按下收下**（`beginKneel`，祭拜的 cue 排好之後、建 `PixelKneelPlan` 之前）：
   ```swift
   let place = SackPlace(
       stage: stage,                 // 跟祭拜同一份（換時代的那一次是降過地平線的那份）
       top: 物資條下緣的螢幕 y,
       seat: SackPlace.seat(porter: 鈴響時挑的那個編號, time: start, stage: stage)
   )
   let sack = shot.lastGain.flatMap {
       SackPlay(gain: $0, teases: $0.sack?.rare.map(SackRule.teases) ?? [],
                start: start, place: place, isStill: kept.isStill)
   }
   let cue = sack.map(usual.opened(by:)) ?? usual   // 蓋到的時刻、拜幾下、從哪落下，都在這裡
   ```
   沒有包的趟 `SackPlay` 是 nil，全部照舊。有包的趟**不要叫 `dropToken`**，+N 照鈴響的字淡掉。
2. **場景跟著震**：`kneel?.sack = sack?.plan`。只有這一欄，`PixelShake` 會自己照時刻挪、四邊補色。跳過、收掉時設回 nil。
3. **掛上去**：`SackLayer(play: sack) { desk.skipSack() }`。框要跟 `HomeTribeScene` 一樣大一樣位置
   （含撐掉的左右內距與狀態列後面），疊在場景、大時間與休息的字上面，牌子、物資條、土層下面。
4. **`skipSack()`**：`sack = sack?.tapped(at: 現在)`。演到一半會跳到結果；停著會開始淡掉。
   第一次點時順便把還沒做的 `SackBeat` 全部取消、`owing` 清掉（數字直接是總數）、`kneel?.sack = nil`；祭拜不動。
5. **什麼時候拿掉**：`sack.gone`（秒，跟 `start` 同一種時刻）。點過之後會變，要重排。到了把 `sack` 設 nil。
   沒拿掉也不擋東西（那一層自己會變空的），可是別靠它。`dropKneel`、`cutKneel` 直接設 nil，不淡。
6. **聲音、震動、物資條**：`SackBeat.list(sack.plan)` 照時刻一個一個做。`.thud(幾成)` 咚、`.pop(幾成)` 啵、
   `.hit` 重震加滿音量的咚、`.shown` 輕震加滿音量的啵、`.count(left:)` 把 `TribeOwing` 換成還差幾份。
   一開始 `owing` 是總份數。減少動態只有一聲咚，數字一開始就是總數。
7. **祭拜的 `.land`**：有開包時 `left` 是 nil，數字不動（已經改在 `TribeDesk+Kneel.follow`）。
   **還要改**：同一個地方 `index == 0` 時 `feel.landed += 1` 在有開包時不要做，不然會多震一下。
8. **鈴響舉籃子**：這趟會有包（10 分鐘以上、今天還沒領完）時，鈴響那一刻用 `SackPlace.porter(folk:time:cols:)` 挑一次、記住，
   場景加 `.environment(\.folkPorter, 編號)`。按下收下後拿掉。不要每一格重挑，籃子會在人頭上跳來跳去。
9. **字**：休息那一行、休息卡、待機那句話走 `WordsTribeUI.gain`，已經換好。讀屏用 `WordsSack.spoken(gain)`。
   日記念的那一句 `WordsPixelRack.gotTail(goods:amount:sack:)`，下面那一行 `WordsSack.brought(rare)`。
10. 截圖 215–229 留給你；啟動參數不要用 `sack-sample-` 開頭。

## 代決

- 原型開完有一個空籃子放回地上，規格的表沒寫，沒做：小包就是從那一包散開的，籃子留在跪著的人旁邊會多一樣東西。
- 字母蓋到之後祭拜的第一包落地，場景不再另外震一次（規格 6.1 第 7 條只留蓋到那一下）。
- 只剩一樣稀有的沒拿：不輪，直接亮相（規格 4.2），那一段少 0.9 秒。
- 爆出來的碎片用這趟標籤的顏色加那一級光的顏色（原型是木頭與石頭兩色，因為原型的保底與多帶是兩種物資）。
- 四格等級的字固定大小，不跟系統字級放大；其他的字到 `accessibility1` 為止。
- 樣本頁多了四顆鈕可以在手機上按著看整段：S 平常很久才遇到一次，這樣才看得到。
- 日記讀屏在份數後面念「A 級，多帶 23 份」。

## 請調度改

- `.uiux/05-設計代號/Tokens.js`、`pairs.json`：加 `Design/TokensSack.swift` 的四級光、暗掉的天、墨色壓在四個底上。
- `.uiux/05-設計代號/詞彙表-暫定.md`：加 `Design/WordsSack.swift` 的字。

## 截圖 200–214 逐張要跟原型比什麼

這 15 張我一張都沒看過（macOS 還沒編完就交接）。原型用 `開包原型/index.html#shot-A-1200` 這種網址停在第幾毫秒
（等級 C、B、A、S；`end` 是演完；`-rm` 是減少動態）。每張都看：切字、重疊、圖沒出來、面板有沒有壓到上面那一排。

| 編號 | 定格 | 原型 | 要看什麼 |
|---|---|---|---|
| 200 sack-bell | 還沒按 | `start` | 只有一個人舉籃子，籃子貼著手、沒蓋到臉、沒飄在半空 |
| 201 sack-C-tier | 光最後一段 | `C-500` | 米白 6 道、短；天暗、分得出格子；包壓扁憋著，在光的正中間 |
| 202 sack-C-hit | 蓋到後 0.09 秒 | `C-810` | 字母大、正中間、邊不糊；碎片從包往上爆；閃白淡淡一層；天在亮回來 |
| 203 sack-C-end | 演完 | `C-end` | 面板只有一行數字；字母剛好停在左上的空位；亮的是 C 那格 |
| 204 sack-B-tier | 光最後一段 | `B-800` | 草綠 8 道，比 201 長 |
| 205 sack-B-end | 演完 | `B-end` | 兩行：+45、+9「B 級多帶的」 |
| 206 sack-A-tier | 光最後一段 | `A-1140` | 金色 10 道，比 204 長；包沒有細縫 |
| 207 sack-S-tier | 光最後一段 | `S-1520` | 藕紫 12 道鋪滿寬度、有星星；光的邊沒有被切成方形 |
| 208 sack-S-roll | 輪著閃快停 | `S-3749` | 方塊在地平線下面、後面有光；面板兩行數字已經數完，第三行還是空的 |
| 209 sack-S-rare | 亮相後 0.25 秒 | `S-4119` | 野莓、名字與「稀有的東西」在方塊下面、白字描邊讀得到，沒貼到土層 |
| 210 sack-S-end | 演完 | `S-end` | 三行，野莓在第三行；「多一倍＋稀有」沒切字 |
| 211 sack-S-done | 都拿過了 | 沒有 | 只有兩行，沒有空一行 |
| 212 sack-A-end-dark | 深色 | 沒有 | 面板是深的羊皮紙；字母與亮的那格是原色底、墨色字，看得清楚 |
| 213 sack-S-end-huge | 最大字級、有技術 | 沒有 | 四行都在；放不下的自己換行、沒切字；字母與四格沒跟著變大。面板會往下長，看蓋到哪 |
| 214 sack-A-kneel | 面板還在、第一拜 | 沒有 | 有技術那一行；面板跟跪著的人、落地的小包不打架 |

最可能出錯的：字母沒停在空位（位置是面板排好才量的）、包或光芒跟場景的格子差半格、213 面板太高。
定格不震，所以震的時候四邊有沒有露白，截圖看不出來，要真機。

## 驗到哪

- Linux run 52275356530（第 3 輪）：送出後沒看到結果。第 2 輪 52274952918 的規則測試全綠，只紅一行太長與它的格式，第 3 輪就是修那一行。
- macOS：我這條分支沒有編過。52274611886 是我取消的（換新的一輪），52275378101 由調度取消；改看 `feat-20261228-sack` 的 52276927273。
- 畫面檔（SwiftUI 那幾個）與 `SackToneTests`（對比）只有 macOS 會編，還沒編過。

## 真機清單

- 樣本頁四級各按一次：節奏跟原型一樣；S 整段開 `FrameMeter` 不掉格（光芒是第一次出現時才算圖，看每升一級那一下）。
- 演到一半點一下直接是結果，再點一下收掉；收掉之後上面那一排與底下的鈕都按得到。
- 蓋到那一下震，畫面四邊沒有露出底色。
- 減少動態只有淡入。
