import Foundation

/// 開包的數字與查表。數字從 sim_sack.py 試算來，改這裡就要一起改那一份與規格第 3 節。
/// 上架之後不能直接改：以前每一趟的等級都是現算的，表一換，倉庫的數字會跟著變。
enum SackRule {
    /// 不到這麼長的趟沒有包（跟 TreeRule.bonusMinutes 同一個數）
    static let minMinutes = 10.0
    static let steps: [Double] = [10, 15, 25, 45, 60, 90]
    /// 萬分之幾：S、A、B，跟 steps 對齊；剩下是 C。
    /// 三個累計值往下只會變大：同一顆骰子，趟越長等級不會變差
    static let odds: [[Int]] = [
        [150, 400, 1800],
        [200, 500, 2000],
        [300, 700, 2200],
        [400, 800, 2300],
        [450, 850, 2350],
        [500, 900, 2400],
    ]
    /// 多帶百分之幾，跟 SackGrade 的順序對齊
    static let rates = [0, 20, 50, 100]
    /// 連幾包 C，下一包至少 B
    static let pityRun = 3
    /// 骰子有幾面
    static let dice = 10000
    static let salt = "sack1:"
    /// 揭曉前最多輪著閃幾樣
    static let teaseMost = 3

    /// 查表的等級（還沒看保底）。不到 minMinutes 回 nil；壞掉的長度（NaN）也是 nil。
    static func grade(minutes: Double, roll: Int) -> SackGrade? {
        guard minutes >= minMinutes,
              let row = steps.lastIndex(where: { minutes >= $0 }) else { return nil }
        var edge = 0
        for (grade, share) in zip([SackGrade.s, .a, .b], odds[row]) {
            edge += share
            if roll < edge {
                return grade
            }
        }
        return .c
    }

    /// 多帶幾份：只乘自己換到的，無條件進位。
    static func extra(base: Int, grade: SackGrade) -> Int {
        guard base > 0 else { return 0 }
        return (base * rates[grade.rawValue] + 99) / 100
    }

    /// 揭曉前輪著閃的：要給的這一樣，加上清單裡接下來還沒拿到的。
    /// 拿到的一定是清單的前幾樣，所以後面的都還沒有。只剩這一樣就不輪，回空的。
    static func teases(_ rare: SackRare) -> [SackRare] {
        let left = SackRare.allCases.drop { $0 != rare }.prefix(teaseMost)
        return left.count > 1 ? Array(left) : []
    }
}

/// 保底：連 pityRun 包 C，下一包至少 B。只看查表的結果，不看升過之後的；不碰 A、S。
struct SackStreak {
    /// 前面緊接著幾包查表是 C
    private var run = 0

    /// 查表的等級照順序一包一包放進來，回最後的等級。
    mutating func settle(_ raw: SackGrade) -> SackGrade {
        guard raw == .c else {
            run = 0
            return raw
        }
        let isLifted = run % (SackRule.pityRun + 1) == SackRule.pityRun
        run += 1
        return isLifted ? .b : .c
    }
}
