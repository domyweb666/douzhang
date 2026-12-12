import Foundation

/// 累積型成就現在數到多少（進度環、詳情的「6／10」用）。滿了就是拿到，不畫環。
struct AchievementCount: Equatable {
    let value: Int
    let goal: Int

    /// 進度環的百分比。沒數到是 0（畫面不畫環）；有數到是 1–99，四捨五入（照豆鍵）
    var percent: Int {
        guard value > 0, goal > 0 else { return 0 }
        let rounded = Int((Double(value) / Double(goal) * 100).rounded())
        return min(99, max(1, rounded))
    }
}

extension TomatoAchievements {
    /// 累積型的那幾個現在數到多少。跟 earned 看同一份紀錄（收下的番茄，作廢的不算）：
    /// value 到了 goal，earned 就會有它。一百小時用小時數，畫面上才不會寫「1,200／6,000」。
    static func counts(_ state: AppState) -> [String: AchievementCount] {
        let days = state.days.values.filter { !$0.beans.isEmpty }
        let beans = days.flatMap(\.beans)
        let goal = Params.Achieve.self
        let minutes = beans.reduce(0.0) { $0 + $1.len + $1.flow }
        let busiest = days.map(\.beans.count).max() ?? 0
        let tags = Set(beans.map(\.typeId)).count
        let hours = minutes / Params.Achieve.minutesPerHour
        return [
            "beans10": AchievementCount(value: beans.count, goal: goal.basket),
            "beans50": AchievementCount(value: beans.count, goal: goal.box),
            "beans100": AchievementCount(value: beans.count, goal: goal.hundred),
            "beans300": AchievementCount(value: beans.count, goal: goal.field),
            "days10": AchievementCount(value: days.count, goal: goal.days),
            "day4": AchievementCount(value: busiest, goal: goal.round),
            "day8": AchievementCount(value: busiest, goal: goal.fullDay),
            "minutes1000": AchievementCount(
                value: Int(minutes), goal: Int(goal.thousandMinutes)
            ),
            "minutes6000": AchievementCount(
                value: Int(hours), goal: Int(goal.hundredHours / goal.minutesPerHour)
            ),
            "tags3": AchievementCount(value: tags, goal: goal.tags),
        ]
    }

    /// 進度環要畫的百分比：累積型、不是驚喜型、還沒拿到、而且有數到才有。
    /// 一顆都還沒數到不畫環也不寫數字（不寫「0／10」這種，跟「0 顆」同一條規矩）；
    /// 數滿了是下一次存檔就會拿到，也不畫
    static func ringPercent(
        _ item: VeggieAchievement,
        got: Bool,
        counts: [String: AchievementCount]
    ) -> Int? {
        guard !got, !item.hidden, let count = counts[item.id],
              count.value > 0, count.value < count.goal
        else { return nil }
        return count.percent
    }

    /// 設定頁成就卡那一排（照豆鍵 AchievementSnapshot.strip）：
    /// 新拿到還沒看過的、最近拿到的 3 個、快拿到的 3 個（進度最多的排前面）。
    static func strip(
        unlocked: [String: Date],
        fresh: Set<String>,
        counts: [String: AchievementCount]
    ) -> [VeggieAchievement] {
        let take = Params.Achieve.stripEach
        let newOnes = all.filter { fresh.contains($0.id) && unlocked[$0.id] != nil }
        let recent = all
            .filter { unlocked[$0.id] != nil && !fresh.contains($0.id) }
            .sorted { (unlocked[$0.id] ?? .distantPast) > (unlocked[$1.id] ?? .distantPast) }
            .prefix(take)
        let percent = { (item: VeggieAchievement) in
            ringPercent(item, got: unlocked[item.id] != nil, counts: counts) ?? 0
        }
        let near = all
            .filter { percent($0) > 0 }
            .sorted { percent($0) > percent($1) }
            .prefix(take)
        return newOnes + Array(recent) + Array(near)
    }
}
