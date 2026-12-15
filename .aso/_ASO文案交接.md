# ASO 線交接（子代理 2026-12-15，上下文滿了先停）

## 做完
- `E:\豆帳\.claude\worktrees\release\.aso\01-意圖清單-暫定.md`（品牌實搜、40 個詞、三個發現、疑慮清單 8 條、空位 3 條）。沒 commit。
- 原始資料：本資料夾 `aso-search-data/`（每個詞一個 json、`summary-zh.txt`、`summary-2.txt`、`summary-3.txt`、`competitors.json`＝20 個對手的名稱/評分/首發/更新/副標/描述前 600 字）。工具 `aso-tools/`（search.py、subtitle2.py、count.py、doubts.py；用 `python -I`，輸出已 reconfigure utf-8）。

## 還沒寫（照下面草稿寫進 .aso/）
格式要讓 B 線照豆鍵腳本讀：程式碼區塊不標語言＝要貼的字。
- 04-metadata.md：第一個不標語言的區塊＝繁中關鍵字；表格列 `| 名稱 | … |`、`| 副標 | … |` 放「寫進後台的暫定組」。
- 04-英國英文.md：區塊 0 名稱、1 副標、2 關鍵字、3 描述、4 推廣文字（1.0 沒有新功能說明）。
- 05-素材文案.md：區塊 0 描述、1 推廣文字、2 內購顯示名、3 內購說明。
- 1.0-送審稿.md：第一個區塊＝審查備註全文（英文，≤4000 bytes，寫完用 count.py 算）。

### metadata（字數都用 count.py 算過）
- 名稱 N1 番茄小丸子：番茄鐘專注計時（13 字，推薦）；N2 不用冒號：番茄小丸子 番茄鐘專注計時（13）；N3 番茄小丸子：番茄鐘與時間紀錄（14）。不讓「專注」「番茄」相連（專注番茄、專注時鐘是別人的 app 名）。
- 副標 S1 種番茄，記下每天讀書工作做了什麼（16，推薦，取自 VeggieConfig 的 tagline「種番茄，記下每天做了什麼」加讀書工作）；S2 番茄熟了收進罐子，傾斜手機會滾（15，只講差異）。
- 繁中關鍵字（配 N1＋S1，49 字元；豆鍵 147 bytes 的中文欄位後台收過，所以是算字元）：`工作法,學習,考試,自律,拖延,戒手機,心流,時間,紀錄,記錄,管理,統計,寫作,雨聲,上班,休息`，建議再加 `專心,效率,作業,沙漏,深度,備課`（約 67 字元，留 33 給上架後第二版）。不放：白噪音（助眠意圖）、計時器/倒數（運動、倒數日）、專注番茄/專注時鐘/Forest 等別人的名字。
- 類別：主 生產力、次 教育（讀書計時的人）。年齡分級全部「無」→ 4+。內容版權：含第三方內容＝是（Freesound CC0 雨聲柴火），有權使用；17 張貼紙是 Higgsfield 產生，授權條款要多米確認。
- 英國英文：名稱 `番茄小丸子: Pomodoro Timer`（21，避開英文 Maruko，2.3.8 跟主畫面名一致；備案 `Fanqie Xiaowanzi: Focus Timer` 29）；副標 `Focus sessions, daily time log`（30）；關鍵字 `tomato,study,work,tracker,productivity,exam,deep,flow,break,rain,ambient,habit,journal,distraction`（拿掉 concentration 後約 98，要再算）。描述要寫明 App 介面只有繁體中文。
- 內購顯示名 `番茄小丸子完整版`（8／35）；說明 `iCloud 同步、計時中擋住其他 app、聚焦模式和另外六套主題，付一次一直能用`（41／55）。
- 推廣文字（57／170）：計時的時候番茄在長，響了收下，掉進這週的罐子。計時、番茄架、分析、背景音都免費；完整版付一次就能一直用，沒有訂閱。

### 撞名（04 第五節要寫）
店面：番茄小丸子 0 筆、櫻桃小丸子前十沒有授權 app，簡中兒童遊戲名稱已有「小丸子」。權利：官方素材標 ©Sakura Production／Nippon Animation，Nippon Animation 2025 在美國告過仿冒品（著作權，不是商標）。台灣商標註冊查不到公開資料，要用 TIPO 商標檢索（twtmsearch.tipo.gov.tw）查「小丸子」第 9、42 類。判斷：審查被 5.2.1 退的機率低到中（圖示是番茄臉、不像角色），上架後被權利人檢舉下架的風險無法排除。備案（店面都空）：番茄小農、番茄罐（搜尋結果是番茄鐘類，意圖對）、番茄熟了（結果是小說）。改名要改 CFBundleDisplayName＝新 build。

### 描述（繁中，第一句＋全文要點；全部對過程式）
第一句：番茄小丸子是番茄鐘。計時的時候番茄在長，響了收下，掉進這週的罐子；每天做了什麼，番茄架上都看得到。不用帳號，番茄存在你的手機裡。
故事取自產品定稿「一句話」：寫稿、備課、剪片要分好幾段；以前用沙漏，沙漏不會記昨天專心多久、做到哪。
段落：【計時的時候】綠變紅、點一下記一筆（冒出念頭／有人找）、結束＝提早做完／作廢這顆／繼續做、背景音雨聲柴火鎖屏繼續播（只在計時中播）、鎖定畫面和動態島倒數、到點會響（允許通知才跳通知）｜【響了以後】收下掉進這週罐子（週一清空）、傾斜會滾（預設開、可關）、專注筆記 2000 字、再做 15 或 30 分、休息三種：照我設的／智能計時／不計時｜【番茄架】天、3 天、週排在時間軸上，月看整個月；分析：專注、收下、每天長條、標籤、這兩週記了什麼與作廢原因｜【標籤】一般 25、工作 50、閱讀 30、學習 45、運動 10，長度 1–90 分，可新增｜【沒有的】連續天數、排行榜、好友；作廢只記一筆｜【完整版】付一次沒有訂閱：iCloud 同步、計時中擋住選的 app（螢幕使用時間）、聚焦模式（橫放整頁大時鐘）、另外六套主題（藕紫免費）；之後新增的背景音與外觀也包含在內；沒買時計時、番茄架、分析、背景音、成就（17 張貼紙）都能用｜【資料】存在手機、我看不到、可匯出匯入檔案、iCloud 預設關存在自己的 iCloud、沒有廣告和分析工具｜尾行：雨聲、柴火錄音來自 Freesound（CC0 1.0）。

### 截圖腳本（6.9 吋 1320×2868；場景名是 ios-native/scripts/screens.sh 的）
1 `30-home-focus-late`：大「計時的時候，番茄在長」小「從綠變紅，紅了就是到點」（這是什麼）
2 `02-home-idle`：大「收下的番茄，掉進這週的罐子」小「傾斜手機，番茄跟著滾」（怎麼運作）
3 `09-rack-week`（或 10 月）：大「每天做了什麼，番茄架上看得到」小「天、3 天、週、月」（為什麼要裝）
4 `29-rack-stats-end`：大「冒出念頭，先記一筆」小「作廢只記一筆，不扣任何東西」（打斷、罪惡感）
5 `27-rhythm`：大「休息怎麼算，自己定」小「照我設的、智能計時、不計時」（長度、休息）
6 `25-theme`：大「完整版付一次，一直能用」小「iCloud 同步、擋 app、聚焦模式、另外六套主題」（訂閱、擋 app）。**畫面不能出現價格**，22-full 會顯示價格，不用
7 `12-settings`：大「不用帳號，番茄存在手機裡」小「可以匯出備份，iCloud 同步預設關」（隱私）
8 選做 `13-home-idle-dark`：大「晚上也不刺眼」小「手機切深色，跟著切」（App 沒有自己蓋外觀，跟系統）；或 F 線拍到的動態島：大「鎖住螢幕也看得到倒數」
前三張要能單獨看懂；閘門 4 新的眼睛多米沒做。

### 審查備註要點（英文，1.0-送審稿.md）
1 DEMO VIDEO [VIDEO]（不提錄影裝置，不寫 physical iPhone）｜2 用途與受眾：番茄鐘給分段工作、讀書的人；無連續天數、排行、社群｜3 怎麼用：沒有帳號；介面繁中；種番茄分頁點標籤膠囊選標籤，長度尺 1–90 分（**最短 1 分鐘**）；開始；計時中點畫面記一筆、結束鈕（提早做完／作廢／繼續做）；響了按「收下這顆」；番茄架分頁、左上選單換檢視與分析；設定分頁｜4 內購 non-consumable `org.domyweb.douzhang.full`：解鎖 iCloud 同步、擋 app、聚焦模式、六套主題；設定 >「完整版」開付費頁，同頁「恢復購買」；StoreKit 每次 10 秒時限、重試 2 次（ParamsFull）｜5 擋 app：買了之後設定多出「專注」區 > 計時中擋住其他 app > 系統螢幕使用時間授權（individual）> 要擋的 app 選 > 開始 1 分鐘的番茄 > 打開選的 app 看到系統擋板；只在計時中擋；到點時 App 在背景的話擋板要回到番茄小丸子才解開；選了哪些 app 是系統給的不透明代號，只存在手機｜6 背景音：UIBackgroundModes audio 只用來在鎖屏或切到別的 app 時繼續播使用者選的雨聲、柴火，只在計時中播｜7 動態島與鎖定畫面：計時中的 Live Activity，本機更新、沒有推播｜8 iCloud：買了才有、預設關、iCloud Drive 文件、使用者自己的帳號｜9 外部服務只有 Apple 的 iCloud 與 App Store；沒有伺服器、分析、廣告、帳號、AI、第三方 SDK；通知是本機｜10 地區差異：無｜11 受管制或第三方內容：不是受管制產業；雨聲柴火 Freesound CC0 1.0｜12 沒有帳號、沒有給別人看的內容

### 承諾對照證據（寫 05 時用）
tilt 預設開 Core/Store.swift:41；筆記 2000 Params.noteMaxChars；長度 1–90 Params.typeLengths；再做 15/30 Params.flowMinutes；預設標籤 Words.presetTags＋Params.presetLengths；完整版 Core/FullRule.swift allows(.cloud/.shield/.zen)＋Core/ThemeRule.swift（藕紫免費）；付費頁承諾 Design/WordsFull.swift fullOnce/fullLater；iCloud 預設關 App/CloudLink.swift:77；背景音只在計時中 Core/Gates.swift ambience；擋 app 只在計時中 Core/Gates.swift shouldShield、App/AppShield.swift 註解 5–9；動態島 App/LiveIsland.swift:61；恢復購買 VeggieKit「恢復購買」；StoreKit 時限 Design/ParamsFull.swift；17 張貼紙 Assets.xcassets/Stickers；外觀跟系統（沒有 preferredColorScheme）。

## 發現（範圍外，要回報主對話）
- `ios-native/Douzhang/App/VeggieSetup.swift:15` `privacyURL: nil`：App 裡沒有隱私權政策連結。審核規則 5.1.1(i) 要求後台和 App 裡都要有，要等 D 線網址上線後補、重打 build。`appStoreID: nil` 也是（評分列不出現）。
- 關鍵字欄位是算字元（豆鍵 147 bytes 收過），有一篇說 bytes，B 線推上去讀回時注意。

## 還剩
02、03、04、04-英國英文、05、1.0-送審稿、閘門紀錄（閘門 1 要多米在 iPhone 搜：番茄小丸子、番茄鐘、番茄工作法、讀書計時、專注計時）、lessons（API 抓副標要用 `class="subtitle svelte-…"` 第一個，`"subtitle":` 會抓到相關 app；apps.apple.com 連抓要隔 4 秒不然 429；`python -I` 不吃 PYTHONIOENCODING）、README。
