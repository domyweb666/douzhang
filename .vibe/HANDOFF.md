# Handoff：番茄小丸子部落第三批寫完、CI 全綠、沒打包；等多米決定打不打 TestFlight、送不送審

> 產出時間：2026-12-22
> 工作位置：`E:/豆帳/.claude/worktrees/update-feel`，分支 `feat-20261222-village`（已推，程式是 f75da64）
> 上一份交接（部落第二批）在 `.vibe/handoff/archive/HANDOFF-2026-12-22-部落第二批.md`

## ✅ 這次完成了什麼

多米 12-22 試過 1.1.0 (119) 說「好玩，做第三批」，四個方向都選了推薦的。四件事都做完：

- **兩個新時代**：鐵器 200 小時、城邦 500 小時，各多開一排地（6 欄 6 排、36 塊）。每條線多第 4、5 棟（4800、9600 份）。村民上限 8。畫面排數跟著時代（4、4、5、6、6），地面總高度不變，沒到青銅的人版面跟以前一樣。
- **像素圖全部重畫**（還是程式畫的）：30 棟建築、小東西、四種村民（走路會換腳）、精怪兩格動作、五個時代的佈景。色盤多 13 色。右下角那樣東西（麥田、大旗、鐵砧、噴泉）以前沒人畫，這次畫出來了。
- **支援對話合進來**（merge 63037ce，只有本檔衝突）；新功能頁 `WhatsNewNotes.swift` 填了 1.1.0 四條。
- **上架準備**：`.aso` 的中英描述、推廣文字、審查備註、`asc-fields.json` 照部落版重寫（version 1.1.0、build 空著）；新送審稿 `.aso/1.1-送審稿.md`；截圖計畫 `.aso/截圖/1.1-截圖計畫.md`；安全標準補支援對話一組。**後台一個字都沒動。**

舊擺法不會壞：地塊編號 0...23、tier 0...3、`tribe.json` 的 `formatVersion = 1` 意思都沒變，只多收 24...35 與 tier 4、5；有來回與合併的測試（`TribeOldSaveTests`）。番茄那條線（`Core/State*`、`Sync*`、`Machine*`）一行都沒改。

## 🚧 還沒做完／等多米

- **TestFlight 打了**：多米 12-22 說「打 TestFlight」。`tfn-19` 打在 f75da64，打包 run 50985000274（預計是 1.1.0 (120)）。**結果見本檔最下面「打包結果」；沒寫成功就 `gh run view 50985000274`。** 下一個 tag `tfn-20`。成功後把 build 號填進 `.aso/build_fields.py` 的 `BUILD` 與送審稿第三節再重跑（還沒填）。
- **沒送審**。送審前一定要過的在 `.aso/1.1-送審稿.md` 第五節：F3 飛航重開、N10 iCloud 兩台真機、支援對話真機送一則、「作廢這顆」會不會卡死、iPad 跑一次、審查錄影重錄（舊的是番茄堆）等十項。
- **真機一條都沒驗**：Y1–Y20 在 `.vibe/update-feel-1220/Y-部落第三批驗收.md`，加上第一、二批的 W、X。
- **商店截圖還沒合成**：CI 截圖有了（run 50978116881 的附件，只留幾天；五張存在 `Y-截圖/`）。照截圖計畫最後一節跑 `.aso/截圖/make_screenshots.py`，`raw/` 要先放進對應的 CI 截圖。
- **多米要在網頁做的**：App 隱私標籤重答（四項：客戶支援、照片或影片、其他使用者內容、其他診斷資料）；後台那筆 1.0.0 改成 1.1.0；選副標。
- **官網 repo（沒碰）**：`privacy.astro`、`support.astro` 還寫沒有伺服器、不收集資料；`support-apps.ts` 白名單要有 `fanqiezhang`，沒有的話支援對話按傳送會回 422。
- **需多米決定**：審查員一分鐘內蓋不了東西（最便宜 50 份＝專注 50 分鐘）。現在是備註講明加影片。另外兩條路：官網放示範備份檔讓審查員匯入，或第一顆番茄多送 50 份。

## 📌 關鍵決策

多米定的：圖用程式重畫、200 與 500 小時、第一次上架送部落版、支援對話一起合。
我代決、可以推翻的十三條在驗收表最下面。最可能被推翻的：城邦太擠（第 5 棟 20 格高、一排 13 格）、第 4、5 棟的價錢、新功能頁的四條字、商店副標。

## 📂 最重要的檔案

- `.vibe/update-feel-1220/Y-部落第三批規格.md`、`Y-部落第三批驗收.md`、`Y-截圖/`
- `.vibe/update-feel-1220/Y-工具/sprite_sheet.py`：本機把像素圖畫成 PNG 看，不用等 CI（`python … out.png [--dark] [--only 檔名片段] [--zoom 8]`）
- 規則：`ios-native/Douzhang/Core/TribeRule.swift`、`TribeLandRows.swift`
- 圖：`UI/PixelArt*.swift`（一位神一個檔）、`Design/TokensTribeArt.swift`（色盤）、`TokensTribeLooks.swift`（天地色）
- 場景：`UI/PixelFieldLayout.swift`（`rows`、`pitch`）、`PixelFolk.swift`、`Design/TokensTribeField.swift`
- 上架：`.aso/1.1-送審稿.md`、`.aso/截圖/1.1-截圖計畫.md`、`.vibe/安全標準.md`

## ⏭️ 下一步

1. `git status`、`git log -3`，確認在 `feat-20261222-village`
2. 多米說打 TestFlight → 推 `tfn-19`（打在 f75da64 或之後不帶 `[skip ci]` 的程式 commit），看 `testflight-native.yml` 的 run
3. 多米真機試：對驗收表編號；同一個問題修第二次沒好先量再改
4. 多米說送審 → 先過送審稿第五節十項，再照第六節當天清單。**送審要多米明講**

## ⚠️ 會踩到的

- arm64 機器「not acquired by Runner」：這次第二輪就遇到，`gh run rerun` 一次就分到
- 六個子代理各改各的檔、合成一個 commit，第一輪格式、lint、編譯都過，只紅四條「拿 30 當範圍外」的舊測試
- 有兩個子代理要跑 Bash 時卡在權限提示，要多米按
- `gh run view --log-failed` 的輸出很長，用 grep `error:` 篩

## CI 結果

- run 50973703638（11b0171）：格式、lint、編譯過，測試紅四條（舊測試的例子）
- run 50978116881（f75da64）：全綠，994 條測試 0 紅、2 條跳過（購買整合測試），截圖 77 張

## 打包結果

成功。run 50985000274 全部步驟過，上傳的是 **1.1.0 (120)**（tfn-19，程式 f75da64）。Apple 處理完才會出現在 TestFlight，通常十幾分鐘。這個 build 有支援對話、新功能頁有四條。真機沒驗。下一個 tag `tfn-20`。`.aso/build_fields.py` 的 `BUILD` 與送審稿第三節還沒填 120。
