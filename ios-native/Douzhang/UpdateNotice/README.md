# UpdateNotice：更新提示模組

App Store 有新版本時，在 app 裡跳一張可以關掉的提示；更新完第一次打開，顯示「新功能」頁。
這個資料夾不認得所在 app 的任何型別，整包複製到別的 app 就能用。

## 檔案

| 檔案 | 做什麼 |
| --- | --- |
| `UpdateNoticeConfig.swift` | 對外的設定（bundle id、國家、存檔鍵前綴、app 名字）、樣式、畫面上的字 |
| `UpdateNoticeCenter.swift` | 總管：什麼時候查、什麼時候顯示、測試開關的三個動作 |
| `UpdateLookup.swift` | 問 Apple 的 iTunes Lookup，看懂回應 |
| `VersionCompare.swift` | 版本號逐段比數字（1.10 大於 1.9） |
| `UpdateNoticeStore.swift` | 記在 UserDefaults 的四件事 |
| `UpdateNoticeViews.swift` | 提示卡與「新功能」頁 |
| `WhatsNewNotes.swift` | 「新功能」頁的文字，依版本號對應 |

## 每次發版要改哪裡

1. 升版本號（`project.yml` 的 `MARKETING_VERSION`，app 與擴充兩處）。
2. 在 `WhatsNewNotes.swift` 的 `byVersion` 加這一版的幾條短句。沒寫就不會跳「新功能」頁。

## 搬到別的 app

1. 複製整個 `UpdateNotice/` 資料夾。
2. 建一個 `UpdateNoticeConfig`（bundle id、國家、鍵前綴、app 名字）和一個 `UpdateNoticeStyle`（顏色、字、間距、動畫都用那個 app 自己的代號填）。
3. 接三個進入點：
   - **啟動**：建一個 `UpdateNoticeCenter` 放進環境，最外層畫面掛 `.updateNotice(style:)`，資料讀好之後叫一次 `await center.launch(hasExistingData:)`。計時中這類不想被打擾的時候設 `center.isHeld = true`。
   - **設定頁那一列**：一列開關，讀 `center.isEnabled`、改的時候叫 `center.setEnabled(_:)`，字用 `center.text.toggleRow`。
   - **測試開關那一區**：`UpdateNoticeConfig.showsTestTools` 是 true 才畫，三顆鈕分別叫 `simulateOffer()`、`simulateUpdated()`、`clearRecords()`。
4. 把 `WhatsNewNotes.swift` 的內容清空，換成那個 app 的。

部落出門了的接法在 `App/UpdateNoticeSetup.swift`、`Screens/SettingsUpdates.swift`。

## 規矩

- 每天最多查一次（成功失敗都算），用使用者時區的日曆日。
- 同一版只提示一次；有更新的版本才再跳。
- 沒網路、逾時（10 秒）、回應看不懂、還沒上架：什麼都不顯示，也不重試。
- 全新安裝不顯示「新功能」頁。
- 「產品更新」開關關掉：不查詢、不跳提示，完全不連網。「新功能」頁不受影響。
- 查詢只連 `itunes.apple.com`，只帶 bundle id 與國家，不帶任何使用者資料。
- 測試開關只在 Debug 與 TestFlight 版出現（用收據檔名 `sandboxReceipt` 判斷）。
