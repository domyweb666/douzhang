# Handoff：番茄小丸子的村子第一批「看得懂」寫完了，等多米決定打包與真機驗

> 產出時間：2026-12-22 05:37
> 工作位置：`E:/豆帳/.claude/worktrees/update-feel`，分支 `feat-20261222-village`（已推，程式是 498fb53）
> 舊的交接（1.0 上架、12 月改版的全部細節）在 `E:/豆帳/.vibe/handoff/archive/HANDOFF-2026-12-22-*-覆寫前.md`

## ✅ 這次完成了什麼

多米說遊戲層「還是有點看不懂」，看過規劃頁後說「做第一批」。

- 休息畫面多一張卡，剛收下的番茄讓房子當場長高（`Screens/TribeRiseCard.swift`）
- 村子頁剩一幅場景、一張「正在蓋」、一顆鈕（`Screens/TribeScreen.swift`、`UI/TribeSiteCard.swift`）
- 單位從「神力」改成分鐘，進度只算這一棟自己的（`Core/TribeSite.swift`）
- 第一顆番茄點起營火；沒收過番茄時村子沒有火
- 總時數、精怪、神諭、發生過的事搬進「日記」（`Screens/TribeDiary.swift`）
- 第三棟不用再等青銅時代；「部落」全部改叫「村子」
- 格式、lint、編譯、測試、截圖在 arm64（run 50894702060）與 Intel 各跑過一次，都綠。截圖看過，正常

## 🚧 還沒做完／待決定

- **要不要打 TestFlight**：問了，多米還沒回答，先要這份交接。沒開口不准打。下一個 tag 是 `tfn-17`
- **真機都沒驗**：V1–V12（這批）、U1–U12（更新提示）、F1–F16（手感），還有 T 表沒被 V 表蓋過的項目。房子長高順不順只有真機看得出來
- **「一般的農田」**：預設標籤叫「一般」，這句讀起來怪。多米覺得卡再改
- **跟 `support-chat`（支援對話）沒合**：12-22 用 git 試算，只有 `.vibe/HANDOFF.md` 衝突，程式沒有。沒編過合併後的版本
- **`UpdateNotice/WhatsNewNotes.swift` 是空的**：新功能頁的字每條要多米確認才寫
- **「不連網」幾處文件要不要改字**：清單在 `U-更新提示.md` 最下面
- **響很久才收下會震兩次**：要不要改，在 `RootView.swift` 第 27 行附近
- **1.0 上架是另一條線**：最後紀錄停在 12-16，送審 build 115、後台寫好、還沒送審，等多米定名字、點隱私標籤、確認貼紙授權。接手前先查 App Store Connect 現況，可能已經變了

## 📌 關鍵決策

多米定的：
- 時代 0／20／80 小時，三棟要 300／900／2400 分鐘，標籤各蓋各的
- 像素圖先用程式畫的替代；村子可以在設定關掉；計時中不能進

我代決、可以推翻的（全文在 V 表）：
- 「正在蓋」照首頁選的標籤，休息中照剛收下那顆的；別條有蓋滿的先請人收
- 神的名字只在點開房子後出現，日記改寫標籤名
- 五個標籤並排的總表拿掉

## 📂 下個會話最重要的檔案

路徑都從 worktree 算起。

- `.vibe/安全標準.md`：**下一個會話必讀**
- `.vibe/規矩檔.md`：動工前必讀
- `.vibe/update-feel-1220/V-村子第一批驗收.md`：真機驗收表與代決
- `.vibe/update-feel-1220/V-村子規劃/index.html`：三批規劃與可以點的原型
- `.vibe/update-feel-1220/V-截圖/`：這批的畫面
- `.vibe/update-feel-1220/` 裡的 `U-更新提示.md`、`F-手感.md`、`T-遊戲層驗收.md`

## ⏭️ 下一步從哪繼續

1. 在 worktree 跑 `git status` 和 `git log -3`，確認在 `feat-20261222-village`、沒有別的 session 動過
2. 問多米一句：要不要打 TestFlight
3. **說要**：先看 `testflight-native.yml` 怎麼取 build 號，再把 `tfn-17` 打在 `a4bf23e`，tag 單獨推。它後面的交接 commit 帶 `[skip ci]`，打在那上面不會跑打包。這個 build 沒有支援對話，要先跟多米講
4. **驗完說可以**：做第二批，點房子看到是哪些番茄蓋的、精怪自己走進村子。第三批是更多時代與正式圖
5. **驗完說動畫不順**：先看 `TribeRiseCard.rise()`，等待用 `Tokens.Motion.pageSettle`、曲線用 `Tokens.Motion.celebrate`。同一個問題修第二次還沒好就先量再改

## ⚠️ 會踩到的

- 本機是 Windows，編不了 Swift，全靠推分支跑 GitHub，一次 20 到 50 分鐘，寫齊再推
- 出現「The job was not acquired by Runner」是機器排不到，不是程式問題。先重跑；不行就開暫用分支改 `macos-15-intel`，加一步把 `DEVELOPER_DIR` 指到 `/Applications/Xcode_26*.app`，逾時拉到 90 分鐘。這次這樣跑 22 分鐘就綠了
- `Core/State*.swift`、`Sync*.swift`、`Machine*.swift` 這條線一行都沒改，保持這樣
- 遊戲層不做抽卡、連續天數、倒退、付費、排行、催促的字

## 🗑️ 別再重新討論

- GamRef 只拿來參考資訊怎麼排，沒有用它生圖
- 看不懂的原因已經整理在規劃頁，不用重查
