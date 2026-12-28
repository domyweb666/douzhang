@testable import Douzhang

/// 一個編號擲出幾點、10／25／45／90 分各是哪一級。
struct SackAnswer {
    var key: String
    var roll: Int
    var grades: String

    init(_ key: String, _ roll: Int, _ grades: String) {
        self.key = key
        self.roll = roll
        self.grades = grades
    }
}

/// 開包的標準答案：sim_sack.py（.vibe/update-feel-1220/JJ-科技樹改法）算出來照抄的，不准手改。
enum SackAnswers {
    static let lengths: [Double] = [10, 25, 45, 90]

    static let dice: [SackAnswer] = [
        SackAnswer("r1798300800000", 8774, "CCCC"),
        SackAnswer("r1798300800001", 40, "SSSS"),
        SackAnswer("r1798302600000", 9854, "CCCC"),
        SackAnswer("r1798351171000", 5070, "CCCC"),
        SackAnswer("r1767225600000", 7667, "CCCC"),
        SackAnswer("r1798387200123", 7855, "CCCC"),
        SackAnswer("r0", 7695, "CCCC"),
        SackAnswer("r1", 2787, "CBBB"),
        SackAnswer("", 4884, "CCCC"),
        SackAnswer("r1798300800000.5", 3925, "CCCC"),
        SackAnswer("t5", 4076, "CCCC"),
        SackAnswer("r999999999999999", 9769, "CCCC"),
        SackAnswer("r1798300800002", 1567, "BBBB"),
        SackAnswer("r1798300800006", 2377, "CBBB"),
        SackAnswer("r1798300800021", 700, "BAAA"),
        SackAnswer("r1798300800030", 457, "AAAS"),
    ]

    /// 查表的等級 → 加上保底之後的
    static let streaks: [(raw: String, done: String)] = [
        ("CCCC", "CCCB"),
        ("CCCCCCCC", "CCCBCCCB"),
        ("CCBCCCC", "CCBCCCB"),
        ("CCCACCCC", "CCCACCCB"),
        ("CCCCS", "CCCBS"),
        ("SCCC", "SCCC"),
    ]

    /// 自己換到幾份 → C、B、A、S 多帶幾份
    static let extras: [(base: Int, more: [Int])] = [
        (1, [0, 1, 1, 1]),
        (5, [0, 1, 3, 5]),
        (10, [0, 2, 5, 10]),
        (12, [0, 3, 6, 12]),
        (25, [0, 5, 13, 25]),
        (45, [0, 9, 23, 45]),
        (50, [0, 10, 25, 50]),
        (90, [0, 18, 45, 90]),
    ]
}
