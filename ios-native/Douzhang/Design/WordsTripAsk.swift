import Foundation

/// 村民來問你的十二題：他說什麼、兩個選項、選了得到什麼、日記多出來的段落。
/// 得到什麼照規則層的 TripPerk 寫，不跟題目綁在一起。
extension WordsTrip {
    static let askTitle = "村民來問你"
    static let askSpoken = "有個村民有事想問你，點兩下聽他說"

    private static let asks = [
        "「撿到一塊好石頭跟一團好泥，先做哪個？」",
        "「剩下那樣也想做。讓誰來？」",
        "「村口站了一個人，他不肯說從哪來。」",
        "「晚上睡不著，大家想找點事做。」",
        "「有人想把每天的事刻下來。」",
        "「隔壁山頭冒煙，那邊也有人。」",
        "「小孩撿了一窩蛋回來。」",
        "「下了三天雨，路都不見了。」",
        "「他們兩個都想帶隊。」",
        "「老人說他想再上山一次。」",
        "「火堆旁邊一直有一個空位。」",
        "「大家想給部落取個名字。」",
    ]

    private static let options = [
        ["磨石刀", "捏水罐"],
        ["年輕人", "老人"],
        ["讓他住下來", "請他畫張地圖"],
        ["圍著火講故事", "敲石頭唱歌"],
        ["刻在樹上", "記在心裡就好"],
        ["送果子過去", "先遠遠看"],
        ["孵孵看", "放回去"],
        ["重新踩一條", "在家待著"],
        ["輪流帶", "比誰跑得快"],
        ["陪他去", "請他教年輕人"],
        ["留著", "找人來坐"],
        ["用河的名字", "用山的名字"],
    ]

    private static let tales: [Int: String] = [
        2: "老人一個人做到天黑，誰都不准碰。做好了他先抱著睡一晚，隔天才拿出來給大家用。",
        4: "老人講一條大魚的故事，講到一半自己睡著了。後面那段，每個小孩說的都不一樣。",
        5: "他們說好睡前輪流講一件今天的事。第一晚就吵起來，沒人記得早上是誰先起床的。",
        7: "大家輪流抱著蛋睡。第三晚殼裡有東西在敲，沒有人敢翻身。",
        8: "他們在家補草鞋，補好的排成一排，比誰的最醜。比到一半，雨停了。",
        9: "第一天往左，第二天往右。第三天兩個人都忘了輪到誰，大家就睡到中午。",
        11: "有人說是留給走丟的人，有人說是留給下一個來的。晚上一隻狐狸走過來，坐了一下就走。",
    ]

    /// 第幾題（1 起）；超出範圍回空字串。
    static func ask(_ ask: Int) -> String {
        asks.indices.contains(ask - 1) ? asks[ask - 1] : ""
    }

    /// 第幾題的第幾個選項（0 或 1）。
    static func option(_ ask: Int, pick: Int) -> String {
        guard options.indices.contains(ask - 1),
              options[ask - 1].indices.contains(pick) else { return "" }
        return options[ask - 1][pick]
    }

    static func gain(_ perk: TripPerk) -> String {
        switch perk {
        case .folk: "部落多一個人"
        case let .keep(keep): "多了\(name(.keep(keep)))"
        case let .hint(place): WordsMix.reveal(place)
        case .tale: "日記多一段"
        }
    }

    /// 一個選項得到的全部接成一行。
    static func gains(_ perks: [TripPerk]) -> String {
        perks.map { gain($0) }.joined(separator: "，")
    }

    static func tale(_ ask: Int) -> String {
        tales[ask] ?? ""
    }
}
