# 12-13 改版 I：分析頁回到改版前（11-26 版）

分支 `feat-20261213-redesign`，commit cb93fee。沒打 tag、沒打包、沒推 main。

CI：四件一起推，最後一次 run 49097206939 全綠（SwiftFormat、SwiftLint 嚴格、模擬器編譯、單元測試、截圖走查）。中間 run 49095711195、49095919241 卡在 SwiftLint（`TomatoTints.swift` 寫了 `UIColor(red:`，畫面檔不准寫死顏色），c2ef79f 把它搬進 Tokens.swift 修好；49095992895 同一個錯，取消。截圖：`.vibe/redesign-1213/截圖-HIJ/`。

## 先講一個對不上的地方（請多米看一眼）

brief 寫的「改版前」有兩個說法，對到的是兩個不同的版本：

- 「以 60ae79f^1 的分析檔案為準」與閘門紀錄那句「11-26 版」：60ae79f^1 的分析頁是 **11-26 版**（e05d5cf「分析可以切圓餅圖」）：第一張「這週時間花在哪」（每個標籤一列，橫條或圓餅可切）、最下面一行「這週專注 X，收了 N 顆」；第二張「這兩週記了什麼、作廢的原因」（兩句計數，下面一顆一段）。
- brief 描述的畫面與參考截圖 `.vibe/overnight-screens/11-rack-stats.png`（上面「專注／收下」兩格、中間每天堆疊長條、下面每個標籤一列）是更早的 **11-21 版**（overnight 6，0e8e522），11-22 AI13 就換掉了。

這次照「60ae79f^1 為準、11-26 版」做。如果多米要的是截圖那個 11-21 版，要另外再改一輪（那版的 StatsPanel 在 0e8e522，資料格式 v2 之前寫的，不能直接搬回來）。

## 做了什麼

- 照 60ae79f^1 換回：`UI/StatsPanel.swift`、`Core/Insights.swift`、`Design/WordsInsight.swift`、`.vibe/hooks/check_words.py`、測試 `InsightsTests`、`JotWindowTests`、`UsualRangeTests`。
- `Params.Insight` 回到原值：記一筆／作廢原因看最近 14 天（`jotDays`）、這個長度的結果 28 天（`lengthDays`）；重做時合成的 `recentDays` 拿掉。
- 拿掉重做才有、回去後沒人用的檔：`Core/Analysis.swift`、`AnalysisRecent.swift`、`AnalysisStops.swift`、`Design/ParamsAnalysis.swift`、`TokensAnalysis.swift`、`WordsAnalysis.swift`、`WordsAnalysisRecent.swift`、`UI/AnalysisCards.swift`、`AnalysisCharts.swift`、`AnalysisDots.swift`、`AnalysisRecentCards.swift`，測試 `AnalysisTests`、`AnalysisRecentTests`、`AnalysisWordsTests`。刪之前查過沒有別處用到（「看每一顆」「改長度」兩張半頁只有重做的分析頁在用，跟著拿掉）。
- 保留之後才有的東西：
  - 番茄架左上選單與「分析」頁的頁首：週／月分段鈕與 ‹ 這一段 ›（`RackStatsPart` 給的 footer）。11-26 版把它放在第一張卡片底下，這次照 12-13 番茄架改版放在最上面。
  - 蒜日子配色（`Tokens.Colors`）與番茄四色（長條、圓餅、小番茄都用 `Tokens.Tomato.fill`）。
- `.analytics/閘門紀錄.md` 末尾加一行；詞彙表末尾加一段。`.analytics/2026-12-13-分析頁重做.md` 等設計檔沒刪，留著當紀錄。

## 代決清單（每條都可推翻）

1. 照 60ae79f^1（11-26 版）做，不是 11-21 截圖那版（見上面）。
2. 週／月與 ‹ 這一段 › 放在分析最上面，不放回第一張卡片底下。
3. 重做的設計檔（`.analytics/2026-12-13-分析頁重做.md`、E 交件文件）留著不刪。

## 真機驗收表

| 編號 | 怎麼做 | 應該看到什麼 |
|---|---|---|
| I1 | 番茄架點左上 ≡ →分析 | 最上面是週／月與 ‹ 這週，下面兩張卡 |
| I2 | 看第一張 | 標題「這週時間花在哪」，每個標籤一列（小番茄、名字、多久與幾顆、一條橫條），最下面「這週專注…，收了…顆」 |
| I3 | 第一張右上點「圓餅」 | 換成圓餅，中間寫總共多久，下面每個標籤一列當圖例；關掉 app 再開還是圓餅 |
| I4 | 看第二張 | 標題「這兩週記了什麼、作廢的原因」，兩句計數，下面一顆一段（星期幾、幾點、哪個標籤，記的每一筆） |
| I5 | 切到月、點 ‹ 翻到上個月 | 第一張跟著換那一段；第二張固定是最近兩週 |
| I6 | 這週沒有番茄的那週 | 第一張寫沒有番茄那句、沒有長條／圓餅切換 |
| I7 | 深色模式看一輪 | 卡片深灰、長條與圓餅是深色那組番茄色 |

## 沒做到或沒把握的

- 上面那個版本對不上的地方，等多米確認。
- 11-26 版之後才加的標籤四色、深色模式，11-26 版的畫面沒在深色模式真機看過（I7）。
