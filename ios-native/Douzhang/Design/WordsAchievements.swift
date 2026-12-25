import Foundation

/// 成就的字（多米 12-10：番茄鐘「加入成就」；12-13 改成跟豆鍵一樣的貼紙）。
/// 只數做了的，不數連續。畫面上的字照豆鍵 AchievementText，名稱與條件是番茄帳自己的。
extension Words {
    static let achievements = "成就"
    static let achievementsSeeAll = "所有成就"
    static let achievementSecretTitle = "？？？"
    static let achievementSecretDetail = "做著做著就知道了"
    /// 驚喜型還沒拿到時，剪影中間那個問號
    static let achievementSecretMark = "?"
    static let achievementNew = "新"
    static let achievementNotYet = "還沒拿到"
    static let achievementHintGot = "拖著轉轉看，光會跟著走"
    static let achievementHintLocked = "還沒拿到，也可以拿起來轉"
    static let achievementBannerOneHint = "點一下拿起來看"
    static let achievementBannerManyHint = "點一下去看"

    /// 「3／17 張」
    static func achievementsScore(_ got: Int, of total: Int) -> String {
        "\(got)／\(total) 張"
    }

    /// 成就頁大數字後面那段：「／17 張」
    static func achievementsScoreTail(_ total: Int) -> String {
        "／\(total) 張"
    }

    /// 一組的「2／6」
    static func achievementsGroupCount(_ got: Int, of total: Int) -> String {
        "\(got)／\(total)"
    }

    /// 進度環中間：「30%」
    static func achievementPercent(_ percent: Int) -> String {
        "\(percent)%"
    }

    /// 還沒拿到的累積型：「6／10」「320／1,000」
    static func achievementCount(_ value: Int, of goal: Int) -> String {
        "\(min(value, goal).formatted())／\(goal.formatted())"
    }

    /// 詳情的日期膠囊：「2026/12/13 拿到」
    static func achievementGotOn(_ date: Date) -> String {
        "\(achievementDay(date)) 拿到"
    }

    /// 設定頁那一排小卡：「12/13 拿到」
    static func achievementGotOnShort(_ date: Date) -> String {
        "\(achievementDay(date).dropFirst(5)) 拿到"
    }

    private static func achievementDay(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents(
            [.year, .month, .day], from: date
        )
        return String(format: "%04d/%02d/%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// 拿到那一條的大字：一個寫名字，好幾個寫幾張
    static func achievementBannerTitle(_ items: [VeggieAchievement]) -> String {
        if items.count == 1, let one = items.first {
            return "拿到新貼紙：\(one.title)"
        }
        return "拿到 \(items.count) 張新貼紙"
    }

    /// 驚喜型還沒拿到時不說名字、不說條件
    static func achievementShownTitle(_ item: VeggieAchievement, got: Bool) -> String {
        item.hidden && !got ? achievementSecretTitle : item.title
    }

    static func achievementShownDetail(_ item: VeggieAchievement, got: Bool) -> String {
        item.hidden && !got ? achievementSecretDetail : item.detail
    }

    /// 讀屏：「草鞋磨薄了，已拿到，2026年12月13日」
    /// 「草鞋磨薄了，還沒拿到，收下 10 趟，進度百分之 30」「驚喜貼紙，還沒拿到」
    static func achievementSpoken(_ item: VeggieAchievement, date: Date?, percent: Int?) -> String {
        if let date {
            return "\(item.title)，已拿到，\(date.formatted(date: .long, time: .omitted))"
        }
        if item.hidden {
            return "驚喜貼紙，還沒拿到"
        }
        var text = "\(item.title)，還沒拿到，\(item.detail)"
        if let percent {
            text += "，進度百分之 \(percent)"
        }
        return text
    }

    /// 成就頁每一組標題旁邊那行小字
    static func achievementGroupNote(_ group: String) -> String {
        switch group {
        case groupBeans: "幾趟、幾天"
        case groupFocus: "一天、一趟、總時間"
        case groupJots: "筆記、念頭、標籤"
        default: ""
        }
    }

    private static let groupBeans = "出門"
    private static let groupFocus = "專注"
    private static let groupJots = "隨手記"

    /// 番茄帳的成就。id 存檔用，定了不改；順序就是成就頁的順序。
    static let tomatoAchievements: [VeggieAchievement] = [
        VeggieAchievement(
            id: "beans1", title: "營火點起來了", detail: "收下第一趟",
            icon: "flame.fill", group: groupBeans
        ),
        VeggieAchievement(
            id: "beans10", title: "草鞋磨薄了", detail: "收下 10 趟",
            icon: "figure.walk", group: groupBeans
        ),
        VeggieAchievement(
            id: "beans50", title: "路都認得了", detail: "收下 50 趟",
            icon: "map.fill", group: groupBeans
        ),
        VeggieAchievement(
            id: "beans100", title: "第一百趟", detail: "收下 100 趟",
            icon: "signpost.right.fill", group: groupBeans
        ),
        VeggieAchievement(
            id: "beans300", title: "部落好熱鬧", detail: "收下 300 趟",
            icon: "house.fill", group: groupBeans
        ),
        VeggieAchievement(
            id: "days10", title: "十個出門的日子", detail: "有 10 天收過一趟以上，不用連續",
            icon: "calendar", group: groupBeans
        ),
        VeggieAchievement(
            id: "day4", title: "一輪", detail: "同一天收下 4 趟",
            icon: "circle.grid.2x2.fill", group: groupFocus
        ),
        VeggieAchievement(
            id: "day8", title: "滿滿一天", detail: "同一天收下 8 趟",
            icon: "square.grid.3x3.fill", group: groupFocus
        ),
        VeggieAchievement(
            id: "long50", title: "走得特別遠", detail: "有一趟做了 50 分以上",
            icon: "timer", group: groupFocus
        ),
        VeggieAchievement(
            id: "flow", title: "欲罷不能", detail: "鈴響之後再做一下",
            icon: "forward.fill", group: groupFocus
        ),
        VeggieAchievement(
            id: "minutes1000", title: "一千分鐘", detail: "專注加起來滿 1000 分",
            icon: "hourglass", group: groupFocus
        ),
        VeggieAchievement(
            id: "minutes6000", title: "一百小時", detail: "專注加起來滿 100 小時",
            icon: "mountain.2.fill", group: groupFocus
        ),
        VeggieAchievement(
            id: "clue", title: "寫給自己", detail: "收下時寫一句給自己",
            icon: "pencil", group: groupJots
        ),
        VeggieAchievement(
            id: "thought", title: "念頭先放著", detail: "計時中記下一個念頭",
            icon: "lightbulb.fill", group: groupJots
        ),
        VeggieAchievement(
            id: "ping", title: "有人找也不慌", detail: "計時中記下有人找",
            icon: "bubble.left.fill", group: groupJots
        ),
        VeggieAchievement(
            id: "tags3", title: "三樣事情", detail: "用過 3 個不同的標籤",
            icon: "tag.fill", group: groupJots
        ),
        VeggieAchievement(
            id: "done", title: "提早做完", detail: "標過一趟提早做完",
            icon: "checkmark.seal.fill", group: groupJots, hidden: true
        ),
    ]
}
