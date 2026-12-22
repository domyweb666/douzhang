import Foundation

/// 番茄帳 介面用詞。翻自 Expo 版 design/words.js；畫面上每一個字只准從這裡拿。
/// 要新詞先加進詞彙表再加這裡。按鈕名一律動詞帶對象。帶數字的句子在 WordsFormat.swift。
enum Words {
    /// app 名字只寫在這裡與 project.yml 的 CFBundleDisplayName；別處一律引用，改名才只要換一次
    static let appName = "部落出門了"

    // MARK: 核心

    static let start = "開始"
    static let keepThis = "收下這趟"
    static let keepAndRest = "收下，休息一下"
    static let rest = "休息"
    /// 休息結束的通知內文：那時是叫人回來開始，字照舊
    static let backFromRest = "回來了，開始下一趟"
    /// 休息中待機那顆大按鈕：按了只回待機、不會開始，所以不寫「開始下一趟」（12-09 定）
    static let backFromRestButton = "回來了"
    static let ripeTitle = "這趟走完了"
    static let today = "今天"
    /// 以前叫「寫一句給自己」；可以寫很多字之後改名（多米 2026-11-27）
    static let noteTitle = "專注筆記"
    static let notePlaceholder = "記下這趟的想法、下次從哪接"

    // MARK: 中途

    static let quickNote = "記一筆"
    static let noteThought = "冒出念頭"
    static let notePing = "有人找"
    static let noteTitleThought = "冒出什麼念頭？"
    static let noteTitlePing = "誰找你、什麼事？"
    static let jotDown = "記下"
    static let tapNoteHint = "點一下畫面記一筆"
    static let endThis = "結束這趟"
    /// 計時中右上、聚焦模式那顆：位子窄，讀屏念的是 endThis
    static let endShort = "結束"
    static let endTitle = "結束這趟？"
    static let doneEarly = "提早做完了"
    static let stopNow = "停下來"
    static let voidThis = "作廢這趟"
    /// 第二個跟計時中記一筆的「有人找」同名：同一件事只有一個名字。以前叫「訊息」，見 WordsInsight
    static let voidReasons = ["念頭", "有人找", "卡住", "其他"]
    static let voidTextPlaceholder = "例：去看留言"
    static let keepGoing = "繼續做"

    // MARK: 正在做什麼

    static let doing = "在做什麼"
    static let doingPlaceholder = "例：寫第三節"
    static let clearDoing = "清掉這句"
    /// 紀錄的收據裡點收下的那一列：半頁標題、讀屏提示
    static let editWordsTitle = "改這趟的字"
    static let editWordsHint = "點兩下改這趟的字"

    // MARK: 聚焦模式

    static let zenEnter = "聚焦模式"
    /// 計時中下面那顆圓鈕：位子窄，讀屏念的是 zenEnter
    static let zenShort = "聚焦"
    static let zenLeave = "離開聚焦"

    // MARK: 標籤

    static let taskType = "標籤"
    static let thisToDo = "這趟要做"
    /// 只給新安裝用：第一個原本叫「專注」，跟設定的「專注」區、專注筆記撞名，12-09 改「一般」。
    /// 已經在用的人檔裡存著自己的名字，不會被改；iCloud 兩邊都沒動過時照字比，舊的「專注」贏
    static let presetTags = ["一般", "工作", "閱讀", "學習", "運動"]
    static let newTag = "＋ 新標籤"
    static let addType = "加一個標籤"
    static let deleteThisType = "刪除這個標籤"
    static let typeNameA11y = "標籤名字"
    static let lengthA11y = "長度"
    static let minuteUnit = "分"
    static let dialDone = "完成"
    static let dialHint = "點兩下改長度"
    static let newTypeName = "新標籤"
    static let unnamedType = "未命名"
    static let devTypeName = "測試"

    // MARK: 通知：文案固定，不含使用者寫的那句

    static let rang = "響了。"
    static let bellSub = "這趟走完了，回來收下。"
    static let restDone = "休息完了"
    static let autoNextStarted = "下一趟自己開始了。"
    static let notificationOffLine = "到點通知沒開。鈴只在\(appName)打開時響。"
    static let openNotifications = "打開通知"

    // MARK: 平實語氣的系統訊息：第一句先回答有沒有損失

    static let saveFailed = "這台裝置沒辦法存，記得匯出資料"
    static let importUnreadable = "這個檔案讀不懂，原本的資料沒動"

    // MARK: 分頁

    static let rack = "紀錄"
    static let home = "部落"
    static let settings = "設定"

    // MARK: 設定：節奏、提醒、手感

    /// 設定頁那一區的標題（12-13 從「節奏」改）
    static let rhythm = "專注節奏"
    /// 節奏的字 2026-12-12 重寫（多米 12-10：「節奏文案設計一下」）：選項直接講休息怎麼定，
    /// 下面一行白話講選了會怎樣；不寫算式（QC-0008 筆 49 拿掉過「專注 ÷ 5，每滿 100 分 +10」）
    static let restRow = "休息怎麼算"
    static let restModeAuto = "照我設的"
    /// 12-13 從「看今天做多少」改；下面那行說明照舊
    static let restModeSmart = "智能計時"
    static let restModeSelf = "不計時"
    static let restShortRow = "短休息"
    static let restShortAuto = "專注的五分之一"
    static let restLongRow = "長休息"
    static let restLongOff = "關"
    static let autoNextRow = "休息完自動開始下一趟"
    static let notifRow = "到點通知"
    static let notifOn = "開著"
    static let notifOff = "沒開"
    static let soundRow = "聲音"
    static let feel = "手感"
    static let devSection = "開發"
    static let testModeRow = "測試模式"

    // MARK: 計時中擋住其他 app

    static let shieldSection = "專注"
    static let shieldRow = "計時中擋住其他 app"
    static let shieldAppsRow = "要擋的 app"
    static let shieldAppsNone = "還沒選"
    static let shieldDenied = "螢幕使用時間沒有允許，所以開不了。"

    // MARK: 備份與清除

    static let importTooBig = "這個檔案太大，不像\(appName)的備份，原本的資料沒動"
    static let autoBackupFailed = "沒辦法先把現在的資料備份起來，這次不匯入，原本的資料沒動"
    static let exportFailed = "這次沒匯出成功，原本的資料沒動"
    static let backupsLeft = "資料清掉了，但自動備份檔沒刪乾淨，再按一次清除試試"
    static let importConfirm = "用這份換掉現在的紀錄、標籤和設定？"
    static let importConfirmOk = "換掉現在的資料"
    /// 匯入確認框的內文最後多這一句：匯入檔帶了部落的擺法時才有
    static let importTribeToo = "部落的擺法也會換成這份的。"
    static let cancel = "取消"
    static let wipeTitle = "清除所有紀錄和設定後就找不回來了"
    static let wipeExportFirst = "先匯出資料"
    static let wipeAgainTitle = "真的要清除？清了就拿不回來"
    static let wipeAgainOk = "永久清除"
    static let wipedLine = "全部清掉了。清掉的拿不回來，有匯出過的備份可以在設定匯入。"
    static let wipedAction = "去設定匯入"

    // MARK: 白噪音

    static let ambienceTitle = "背景音"
    static let ambienceVolumeCap = "音量"

    // MARK: 紀錄

    static let rackModeStats = "分析"
    static let viewDay = "天"
    static let viewThree = "3 天"
    static let viewWeek = "週"
    static let viewMonth = "月"
    static let prevPeriod = "‹"
    static let nextPeriod = "›"
    static let prevPeriodA11y = "上一段"
    static let nextPeriodA11y = "下一段"
    /// 月檢視的星期列與長條圖下面那排，週一開頭
    static let weekdayShort = ["一", "二", "三", "四", "五", "六", "日"]
    static let statsEmpty = "這段時間還沒有紀錄。"
    static let thisWeek = "這週"
    static let rackEmpty = "收下第一趟，今天做了什麼就會記在這裡。"
    static let rackEmptyAction = "回去開始一趟"
    static let check = "✓"
    static let confirm = "好"
    static let voidA11y = "作廢"
    static let leafDay = "這天沒有紀錄。"
    static let noNoteMark = "沒留話"
    /// 改這顆的字改過又下滑時的問句：兩顆鈕，沒有說明句、不用紅字（12-09 定 P01 方向甲）
    static let discardEdits = "放棄修改"
    static let keepEditing = "繼續改"

    /// 收下後那幾句，輪替、不連續重複。可愛的話只准由這裡說。
    static let restLines = [
        "收下了，這趟是完整的。",
        "今天又記上一筆。",
        "響完了，起來喝口水。",
        "好，停在這裡剛剛好。",
        "這趟從頭走到尾。",
        "先離開螢幕五分鐘。",
        "去窗邊看一下遠的地方。",
        "又往前走了一段。",
        "站起來伸個懶腰吧。",
        "手機先別拿，走兩步。",
        "剛那段辛苦了。",
        "這趟走得挺穩。",
        "一段沒被打斷的，收進來。",
        "好，喝水時間。",
        "旗子插好了。",
        "先閉眼坐一下也行。",
        "這趟算數。",
        "去倒杯水，鈴響再回來。",
    ]
}
