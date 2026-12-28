import Foundation

/// 週報月報的字。照 .analytics/07-圖表與文案.md 的字串表，每句前面寫它的編號。
/// 只列計數，不接結論、不比上週；計數是 0 的項目不寫。
/// 已經有的不在這裡重寫：W-1、W-2 是 WordsTribe.oracleLines；W-3 是 Words.weekOf；
/// W-8 的句子是 WordsTribe.history、WordsDiary.learned、WordsDiary.sticker；W-11 是 WordsDiary.monthFocus。
enum WordsWeek {
    /// W-12：這一頁的標題；部落關掉時倉庫那張卡也叫這個
    static let title = "週報"
    /// 倉庫那張卡的讀屏提示
    static let openHint = "看週報"
    /// W-7
    static let notEnough = "再多做幾趟，這裡會多一句。"
    /// W-4 下面那一顆
    static let editLength = "改長度"
    /// W-8 的標題
    static let deedsTitle = "那週部落長了什麼"
    /// W-13：上一張、下一張週報的讀屏
    static let older = "更早的一週"
    static let newer = "更晚的一週"
    /// W-9 右邊那兩個字
    static let full = "完整版"

    /// W-9：沒買的人看到的那一列。部落關掉就不提部落。
    static func offer(isTribeOn: Bool) -> String {
        "一則觀察、" + (isTribeOn ? deedsTitle : "以前的每一週")
    }

    /// W-3：不是今年的多寫是哪一年
    static func week(_ key: String, todayKey: String) -> String {
        let name = Words.weekOf(key)
        let year = Words.rackYear(key)
        return year == Words.rackYear(todayKey) ? name : "\(year)年\(name)"
    }

    /// W-4 到 W-6。tag 是標籤現在的名字，只有 W-4 用得到。
    static func finding(_ found: WeekFinding, tag: (String) -> String) -> String {
        switch found {
        case let .length(line): length(line, tag: tag(line.typeId))
        case let .parts(one, two): part(one) + part(two)
        case let .voids(tally): voids(tally)
        }
    }

    /// W-4：「寫稿 45 分，最近 14 趟：響了就收 9、延長 2、提早做完 1、作廢 2。」
    private static func length(_ line: WeekLength, tag: String) -> String {
        let outcome = line.outcome
        let head = "\(tag) \(Words.number(line.len)) 分，最近 \(outcome.total) 趟"
        if outcome.onBell == outcome.total {
            return head + "都是響了就收。"
        }
        return head + "：" + Words.listed([
            ("響了就收", outcome.onBell),
            ("延長", outcome.flowed),
            ("提早做完", outcome.doneEarly),
            ("作廢", outcome.voidMinutes.count),
        ]) + "。"
    }

    /// W-5 的一半：「下午 14 趟：收下 12、作廢 2。」
    private static func part(_ part: WeekPart) -> String {
        "\(WordsTribe.partName(part.part)) \(part.total) 趟：" + Words.listed([
            ("收下", part.kept),
            ("作廢", part.voided),
        ]) + "。"
    }

    /// W-6：「最近作廢 6 趟：前段 4、中間 1、後段 1。」
    private static func voids(_ tally: WeekVoids) -> String {
        "最近作廢 \(tally.total) 趟：" + Words.listed([
            ("前段", tally.early),
            ("中間", tally.middle),
            ("後段", tally.late),
        ]) + "。"
    }

    /// W-8 列不下的：「還有 2 樣」
    static func moreDeeds(_ count: Int) -> String {
        "還有 \(count) 樣"
    }

    /// W-10：「上個月　11 月」。往回翻時光寫上個月分不出是哪個月
    static func lastMonth(_ key: String) -> String {
        "上個月　" + WordsDiary.monthSumTitle(key, isNow: false)
    }
}
