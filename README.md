<p align="center"><img src="docs/readme/icon.png" width="96" alt="番茄小丸子的 App 圖示"></p>

<h1 align="center">番茄小丸子</h1>

<p align="center">iPhone 的番茄鐘。專注一段就收下一顆番茄，收下的番茄排進行事曆，這週的時間花在哪裡看得到。</p>

<p align="center"><img src="docs/readme/header.png" alt="首頁、計時中、鈴響收下、番茄架週檢視、分析頁"></p>

這個 repo 最早叫「豆帳」，中間叫過「番茄帳」，所以網址還是 `douzhang`。App 準備上架 App Store，TestFlight 上有測試版。

## 畫面

| | | | |
|:-:|:-:|:-:|:-:|
| <img src="docs/readme/01-home.png" width="200" alt="首頁"> | <img src="docs/readme/02-focus.png" width="200" alt="計時中"> | <img src="docs/readme/03-bell.png" width="200" alt="鈴響收下"> | <img src="docs/readme/04-rack-week.png" width="200" alt="番茄架週檢視"> |
| 首頁：寫在做什麼、選標籤，按開始。最下面是這週的番茄堆 | 計時中：番茄從綠慢慢長到紅，想到別的事點「記一筆」 | 熟了：看這顆做了什麼，收下去休息，或再做 15、30 分 | 番茄架：行事曆，這是週檢視 |
| <img src="docs/readme/05-stats.png" width="200" alt="分析"> | <img src="docs/readme/06-rhythm.png" width="200" alt="番茄工作法"> | <img src="docs/readme/07-settings.png" width="200" alt="設定"> | <img src="docs/readme/08-dark.png" width="200" alt="深色模式"> |
| 分析：這週專注多久、收下幾顆、每個標籤花多少時間 | 番茄工作法：休息怎麼算 | 設定：成就貼紙、主題、標籤 | 深色模式 |

截圖是 GitHub Actions 在模擬器上拍的，裡面的番茄是測試資料。

## 功能

### 計時

- 首頁寫一句在做什麼、選一個標籤，長度可以調。按開始，番茄從綠色慢慢長到紅色。
- 計時中想到別的事，點「記一筆」記下來，分「冒出念頭」和「有人找」兩種，不用跳出去開別的 app。
- 時間到，番茄熟了。可以收下休息，也可以再做 15 分或 30 分。中途不做了就結束這顆，作廢時選個原因（念頭、有人找、卡住、其他）。
- 番茄工作法有三種：照我設的（每顆休一樣久，幾顆換一次長休息）、智能計時（這顆做越久，休越久）、不計時（休息不倒數，想回來再按開始）。也可以設成休息完自動開始下一顆。
- 背景音有雨和柴火，鎖住螢幕、切到別的 app 也會繼續播。
- 鎖定畫面和動態島會顯示倒數。

### 收下的番茄

- 番茄堆：這週收下的番茄會掉進首頁下面，手機斜一斜，番茄會跟著滾。下週一清空重來。
- 番茄架：行事曆，可以切天、3 天、週、月，每顆番茄照標籤上色。
- 分析：分週、月，看專注多久、收下幾顆、每天的長條、每個標籤的時間，最下面列出這兩週記了什麼、作廢的原因。
- 成就：17 張番茄貼紙。

### 其他

- 標籤：新安裝有五個（一般、工作、閱讀、學習、運動），一個標籤一個顏色，各自設長度。
- 有深色模式。
- 資料可以匯出成檔案，再匯入回來。匯入前會先把現在的資料自動備份一份。

### 免費版和完整版

上面這些免費版都能用，主題是藕紫。完整版付一次就能一直用，多了這些：

- 聚焦模式：手機橫放，整頁大時鐘
- iCloud 同步：換手機番茄還在，要登入 iCloud
- 計時中擋住其他 app：要允許螢幕使用時間
- 另外六套主題：紅豆湯、青瓷、藍染、柿餅、芋泥、水墨，沒買可以先試看
- 之後新增的背景音和外觀也包含在內

## 隱私

- 不用註冊帳號，沒有廣告、沒有分析追蹤，也沒有裝別人家的 SDK。
- 資料存在手機裡。開了 iCloud 同步，資料存在你自己的 iCloud Drive，我看不到。
- 買完整版走 Apple 的 App 內購買，付款資料我拿不到。
- 計時中要擋哪些 app，是在 iOS 螢幕使用時間的選單裡選。

## 技術

- SwiftUI，iOS 17 以上，只做 iPhone。
- Xcode 專案不進 repo，用 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 照 `ios-native/project.yml` 產生。
- SwiftFormat、SwiftLint 釘死版本，格式或規矩不過就不編。
- 設定頁的共用元件放在自家的公開套件 [VeggieKit](https://github.com/domyweb666/VeggieKit)。
- 鎖定畫面和動態島的卡片是另一個擴充 `DouzhangLive`。

### 沒有 Mac 怎麼開發

開發用的電腦是 Windows，沒裝 Xcode。編譯、測試、打包全部交給 GitHub Actions 的 macOS 機器：

- `ios-native-ci.yml`：推上任何分支、有改到 `ios-native/` 就跑。順序是格式檢查、SwiftLint、編譯模擬器版、單元測試、模擬器截圖（`ios-native/scripts/screens.sh`），截圖存在 `screens` 那一包。格式不合時會另外存一份 `swiftformat-patch`，下載回來 `git apply` 就好。
- `testflight-native.yml`：推 `tfn-*` 的 tag 才跑，在 `macos-26` 上 archive、簽章、上傳 TestFlight。build 號用 run 編號加一個固定的數，不用手動改。
- 手勢和動畫要看真的動起來，用雲端模擬器跑；手感最後還是在 iPhone 真機上確認。

## 資料夾

main 只放最早的網頁原型。App 的程式在功能分支，最新的是 `feat-20261215-palette`；TestFlight 的 build 都是從 `tfn-*` tag 打出來的。

| 資料夾 | 內容 |
|---|---|
| `ios-native/` | SwiftUI 正式版。`Douzhang/` 是 App 本體，`DouzhangLive/` 是鎖定畫面卡片，`DouzhangTests/` 是單元測試 |
| `douzhang/` | 轉 SwiftUI 之前的 Expo（React Native）版，留著對照，不再加功能 |
| `app/` | 更早的灰盒子和手感原型（Expo） |
| `index.html`、`img/` | 最早的網頁原型，放在 GitHub Pages |
| `.vibe/` | 交接便條、切片帳本、規格、真機驗收清單 |
| `.uiux/` | 設計檔：參數表、詞彙表、線框 |
| `.analytics/` | 分析頁要看哪些數字的規劃 |

## 最早的網頁原型

https://domyweb666.github.io/douzhang/

用 iPhone 的 Safari 打開，按分享、加入主畫面就能用。資料只存在那支手機的瀏覽器裡，刪掉主畫面捷徑資料會一起刪。功能停在最早那一版，跟現在的 App 不一樣。
