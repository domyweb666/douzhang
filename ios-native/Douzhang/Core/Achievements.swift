import Foundation

/// 一個成就（蔬菜家族共用的樣子，規格在薯記 docs/成就系統-共用規格.md）。
/// 原則：只數做了的，不數連續；拿到就不會拿走，只有清除所有資料才歸零。
struct VeggieAchievement: Identifiable, Hashable {
    /// 存檔用的代號，定了就不要改
    let id: String
    /// 解鎖後顯示的名字
    let title: String
    /// 怎麼拿到（沒解鎖也看得到，除非 hidden）
    let detail: String
    /// SF Symbol
    let icon: String
    /// 成就頁分組的標題
    let group: String
    /// 驚喜型：解鎖前只顯示「？」
    var hidden = false
}

/// 番茄帳的成就：從存著的紀錄算現在拿到哪些。只看收下的番茄，作廢的不算、也不數連續。
enum TomatoAchievements {
    static let app = "douzhang"

    static var all: [VeggieAchievement] {
        Words.tomatoAchievements
    }

    /// 現在已經達成的代號。純函式：每次存檔後算一次，交給成就本比對哪些是新的。
    static func earned(_ state: AppState) -> Set<String> {
        let days = state.days.values.filter { !$0.beans.isEmpty }
        let beans = days.flatMap(\.beans)
        let goal = Params.Achieve.self
        let minutes = beans.reduce(0.0) { $0 + $1.len + $1.flow }
        let busiest = days.map(\.beans.count).max() ?? 0
        let checks: [(String, Bool)] = [
            ("beans1", beans.count >= 1),
            ("beans10", beans.count >= goal.basket),
            ("beans50", beans.count >= goal.box),
            ("beans100", beans.count >= goal.hundred),
            ("beans300", beans.count >= goal.field),
            ("days10", days.count >= goal.days),
            ("day4", busiest >= goal.round),
            ("day8", busiest >= goal.fullDay),
            ("long50", beans.contains { $0.len >= goal.longMinutes }),
            ("flow", beans.contains { $0.flow > 0 }),
            ("minutes1000", minutes >= goal.thousandMinutes),
            ("minutes6000", minutes >= goal.hundredHours),
            ("clue", beans.contains { !$0.clue.isEmpty }),
            ("thought", beans.contains { !$0.notes.isEmpty }),
            ("ping", beans.contains { !$0.pings.isEmpty }),
            ("tags3", Set(beans.map(\.typeId)).count >= goal.tags),
            ("done", beans.contains(where: \.done)),
        ]
        return Set(checks.filter(\.1).map(\.0))
    }
}
