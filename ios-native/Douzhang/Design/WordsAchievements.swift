import Foundation

/// 成就的字（多米 12-10：番茄鐘「加入成就」）。樣子與原則跟蔬菜家族一樣：只數做了的，不數連續。
extension Words {
    static let achievements = "成就"
    static let achievementsUnlocked = "已解鎖"
    static let achievementsNote = "只數做了的，不數連續。斷了也不會拿走。"
    static let achievementSecretTitle = "？？？"
    static let achievementSecretDetail = "做著做著就知道了"
    static let achievementUnlockedCap = "解鎖成就"
    static let achievementBannerHint = "點兩下收起來"

    static func achievementsCount(_ count: Int, of total: Int) -> String {
        "\(count) / \(total)"
    }

    static func achievementsA11y(_ count: Int, of total: Int) -> String {
        "已解鎖 \(count) 個，共 \(total) 個"
    }

    static func achievementA11y(_ item: VeggieAchievement, isOn: Bool) -> String {
        if isOn {
            return "已解鎖：\(item.title)，\(item.detail)"
        }
        return item.hidden ? "還沒解鎖的驚喜成就" : "還沒解鎖：\(item.title)，\(item.detail)"
    }

    static func achievementBannerA11y(_ item: VeggieAchievement) -> String {
        "解鎖成就：\(item.title)"
    }

    private static let groupBeans = "收番茄"
    private static let groupFocus = "專注"
    private static let groupJots = "隨手記"

    /// 番茄帳的成就。id 存檔用，定了不改；順序就是成就頁的順序。
    static let tomatoAchievements: [VeggieAchievement] = [
        VeggieAchievement(
            id: "beans1", title: "第一顆熟了", detail: "收下第一顆番茄",
            icon: "leaf.fill", group: groupBeans
        ),
        VeggieAchievement(
            id: "beans10", title: "一小籃", detail: "收下 10 顆番茄",
            icon: "basket.fill", group: groupBeans
        ),
        VeggieAchievement(
            id: "beans50", title: "半箱", detail: "收下 50 顆番茄",
            icon: "shippingbox.fill", group: groupBeans
        ),
        VeggieAchievement(
            id: "beans100", title: "百顆番茄", detail: "收下 100 顆番茄",
            icon: "star.fill", group: groupBeans
        ),
        VeggieAchievement(
            id: "beans300", title: "一片番茄田", detail: "收下 300 顆番茄",
            icon: "sun.max.fill", group: groupBeans
        ),
        VeggieAchievement(
            id: "days10", title: "十個番茄日", detail: "有 10 天收過番茄，不用連續",
            icon: "calendar", group: groupBeans
        ),
        VeggieAchievement(
            id: "day4", title: "一輪", detail: "同一天收下 4 顆",
            icon: "circle.grid.2x2.fill", group: groupFocus
        ),
        VeggieAchievement(
            id: "day8", title: "滿滿一天", detail: "同一天收下 8 顆",
            icon: "square.grid.3x3.fill", group: groupFocus
        ),
        VeggieAchievement(
            id: "long50", title: "長長一顆", detail: "做一顆 50 分以上的番茄",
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
            id: "tags3", title: "三種番茄", detail: "用過 3 個不同的標籤",
            icon: "tag.fill", group: groupJots
        ),
        VeggieAchievement(
            id: "done", title: "提早做完", detail: "標過一顆提早做完",
            icon: "checkmark.seal.fill", group: groupJots, hidden: true
        ),
    ]
}
