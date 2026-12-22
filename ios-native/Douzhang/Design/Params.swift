import Foundation

/// 番茄帳 非樣式數字。翻自 Expo 版 design/params.js；畫面與 Core 只准從這裡拿數字。
/// 只放已經有人用的：還沒搬過來的畫面要的數字，等那一片再加。
enum Params {
    static let msPerSecond = 1000.0
    static let secondsPerMinute = 60.0
    static let msPerMinute = secondsPerMinute * msPerSecond
    static let msPerHour = 60 * msPerMinute
    /// 一天從幾點開始算。0＝午夜（多米 2026-11-22 定：先維持午夜）。
    static let dayStartHour = 0.0

    /// 畫面時鐘多久刷新一次（毫秒）
    static let tickMs = 250
    /// 響的那一刻 app 開著才震：到點後這麼久內換成鈴響才算（毫秒）。切回來才看到收據的那次早就響過，不震
    static let bellBuzzWindowMs = 2000.0
    /// 鈴響頁寫那一句：停手這麼久才存（毫秒）。每個字都存的話，注音組字每一步都整份寫一次檔
    static let draftSaveMs = 500
    /// 設定頁做完一件事的那一句（已複製版本資訊）留多久（毫秒）
    static let noticeMs = 2600
    /// 專注筆記（多米 2026-11-27：可以寫一大堆話，不只一句）、記一筆一行、作廢原因那一行最多幾個字
    static let noteMaxChars = 2000
    static let jotMaxChars = 60
    static let voidTextMaxChars = 40
    /// 「在做什麼」最多幾個字
    static let doingMaxChars = 60
    /// 鈴響後「再做一下」的兩個選項
    static let flowMinutes = [15, 30]
    /// 慶祝畫面「今天收了幾顆」那排最多畫幾顆（多的只畫最後這幾顆）
    static let celebrateTomatoes = 12
    /// 那排從第幾顆起寫總數：第 8 顆起番茄折成兩行，「今天」下面剛好有空位
    static let todayTotalFrom = 8
    /// 番茄大小：25 分鐘那顆半徑多少（pt）；別的長度是它的幾倍，最小、最大夾在這之間（Core/BeanSize.swift）
    static let beanRadius = 28.0
    static let beanRefMinutes = 25.0
    static let beanSizeMin = 0.5
    static let beanSizeMax = 1.9
    /// 匯入檔大小上限 5 MB
    static let importMaxBytes = 5 * 1024 * 1024

    /// 標籤長度的刻度：1–90 分，一分鐘一格
    static let typeLengths = Array(stride(from: 1.0, through: 90.0, by: 1.0))
    /// 刻度尺每幾分畫一條長線、寫數字
    static let rulerMajorEvery = 5

    /// 新安裝的五個標籤的長度與番茄色；名字在 Words.presetTags，順序對齊。
    /// 番茄五色（12-15）：五個標籤各一色。前四個跟 12-13 那版畫出來同一色（那時存紫、藍，現在畫成粉、綠），運動換成橘
    static let presetLengths: [Double] = [25, 50, 30, 45, 10]
    static let presetColors: [TomatoColor] = [.red, .pink, .green, .yellow, .orange]

    /// 計時中長大的番茄：一開始是全熟大小的幾成
    static let growMinScale = 0.4
    /// 從開始長到全熟分幾步：全熟 164 時一步邊緣只動 0.008 點，看不出階梯
    static let growSteps = 6000.0
    /// 一步最短幾秒：120Hz 螢幕的一格再少一點，剛好一格時螢幕時刻差一點點就會多等一格
    static let growFastest = 0.9 / 120
    /// 休息時那顆還沒長的小青番茄：全熟大小的幾成
    static let restTomatoScale = 0.4
    /// 計時中番茄的顏色停點（走了幾成）：綠、黃綠、黃、橘、紅，色碼在 Tokens.Tomato.ripeStops，一一對齊。
    /// 12-13 晚上多米選的設計稿 M：前一半綠、四分之三左右轉黃、最後八分之一才紅
    static let ripeStops: [Double] = [0, 0.5, 0.72, 0.87, 1]

    /// 「加一個標籤」新標籤的長度
    static let newTypeMinutes = 15.0
    /// 休息完自動開始：休息到點後先停在待機這麼久，讓剛收的那顆掉進番茄堆
    static let autoNextDelayMs = 2500.0
    /// 開發期測試顆與它的休息都是這麼久
    static let devTestSeconds = 5.0
    static let typeNameMaxChars = 20
    /// 開始不到這麼久就停，不留紀錄
    static let stopNoRecordMinutes = 5.0

    /// 短休息、長休息的刻度
    static let restShortOptions: [RestShort] = [
        .auto,
        .minutes(3),
        .minutes(5),
        .minutes(10),
        .minutes(15),
    ]
    /// 今天每收下幾顆來一次長休息；0＝關
    static let restLongEveryOptions = [0, 3, 4, 5]
    static let restLongMinuteOptions = [15, 20, 30]

    /// 智能調節的休息：專注幾分 ÷ divisor；今天每滿 bonusEvery 分再加 bonusMinutes；夾在最少與最多之間
    enum SmartRest {
        static let divisor = 5.0
        static let bonusEvery = 100.0
        static let bonusMinutes = 10
        static let minMinutes = 3
        static let maxMinutes = 30
    }

    /// 番茄工作法頁最上面的示意圖（12-15）：長休息關著、不計時的時候畫幾顆
    static let rhythmSampleBeans = 3
    /// 智能計時的範例：三顆長短不一樣的，加起來剛好 100 分，最後那次看得到多休
    static let rhythmSmartSample = [25.0, 50.0, 25.0]

    /// 白噪音舊的三段各自的大小（0–1）：讀舊檔換算用
    static func ambienceVolume(_ level: AmbienceLevel) -> Double {
        switch level {
        case .low: 0.25
        case .mid: 0.5
        case .high: 0.85
        }
    }

    /// 滑桿的音量最接近舊的哪一段：寫給舊版看。0 也算小（關掉白噪音是另一個選項）
    static func ambienceLevel(nearest volume: Double) -> AmbienceLevel {
        AmbienceLevel.allCases.min {
            abs(ambienceVolume($0) - volume) < abs(ambienceVolume($1) - volume)
        } ?? .mid
    }

    /// 聲音的預設大小（0–1）：就是改成音量軸以前開著的那個大小
    static let soundVolumeDefault = 1.0
    /// 音量滑桿一格多少（0–1）
    static let volumeStep = 0.05

    /// 分析頁的視窗與門檻（.analytics/05-指標字典.md）。都是起點數字，用真資料量過再調
    enum Insight {
        /// 「這個長度的結果」看最近幾天、至少幾筆才列；作廢不超過幾筆就把分鐘一個個列出來
        static let lengthDays = 28.0
        static let lengthMin = 5
        static let lengthListMax = 3
        /// 「記了什麼、作廢的原因」看最近幾天；至少幾筆才分種類、分原因講
        static let jotDays = 14.0
        static let splitMin = 5
        /// 一筆的時區跟手機現在的時區最多差 26 小時（UTC+14 對 UTC−12），日期最多差兩天：往前多翻這幾格
        static let zoneSlackDays = 2
        /// 「你平常幾顆」看今天之前幾天、至少要幾個有開始番茄的日子、取中間哪一段
        static let usualDays = 21
        static let usualMinDays = 10
        static let usualLow = 0.25
        static let usualHigh = 0.75
        /// 斷了一陣子：用不到幾天不判斷、間隔看最近幾天、至少隔幾天才算
        static let backMinUse = 14
        static let backWindow = 28
        static let backMinGap = 4
    }

    /// 聚焦模式：看重力落在哪一軸判斷直拿或橫放
    enum Zen {
        /// 重力有這麼多成落在同一軸才算直拿或橫放；斜拿、平放都不算
        static let ratio = 0.75
        /// 新姿勢要維持這麼久才換畫面
        static let dwellMs = 800.0
        /// 加速度計多久看一次
        static let sampleMs = 200.0
    }

    /// 成就的門檻（TomatoAchievements）。只數做了的：總數、有番茄的天數、單日最多，都不要求連續。
    enum Achieve {
        static let basket = 10
        static let box = 50
        static let hundred = 100
        static let field = 300
        /// 有收過番茄的日子，不用連續
        static let days = 10
        /// 同一天收下幾顆：4 顆是一輪番茄鐘
        static let round = 4
        static let fullDay = 8
        static let longMinutes = 50.0
        static let thousandMinutes = 1000.0
        static let hundredHours = 6000.0
        static let tags = 3
        /// 一百小時那個的進度用小時數
        static let minutesPerHour = 60.0
        /// 設定頁成就卡那一排：最近拿到的、快拿到的各放幾個
        static let stripEach = 3
    }
}
