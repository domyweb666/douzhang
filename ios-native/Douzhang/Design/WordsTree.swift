import Foundation

/// 科技樹那一頁的字：入口的膠囊、分頁、節點下面的小字、說明卡、選地、換物資、讀屏。
/// 每一顆的名字與那一句用處在 WordsTreeNodes.swift。一樣只講看得到的事：不催，物資不夠就寫還差幾份。
enum WordsTree {
    static let title = "科技樹"
    static let back = "‹ 部落"
    static let backSpoken = "回部落"
    /// 更後面的節點，方塊裡畫這個（名字照寫）
    static let unknown = "?"
    private static let comma = "，"
    private static let list = "、"

    // MARK: 入口

    /// 首頁右上的膠囊：有點得起的就帶顆數。
    static func pill(ready: Int) -> String {
        ready >= 1 ? "\(title) \(ready)" : title
    }

    static func pillSpoken(ready: Int) -> String {
        ready >= 1 ? "\(title)，有 \(ready) 個點得起" : title
    }

    // MARK: 分頁與欄頭

    static let joinTab = "合"
    static let joinPurse = "兩種各付一半"
    static let joinNote = "兩位神各蓋到第二棟，這裡才會開"

    static func column(_ branch: TreeBranch) -> String {
        switch branch {
        case .learn: "房子"
        case .tech: "技術"
        case .rite: "祭典"
        }
    }

    /// 分頁上的小字：「3/15」。
    static func count(lit: Int, of total: Int) -> String {
        "\(lit)/\(total)"
    }

    static func tabSpoken(_ name: String, lit: Int, of total: Int, isHot: Bool) -> String {
        let line = "\(name)，點亮 \(lit) 個，共 \(total) 個"
        return isHot ? line + "，有可以點的" : line
    }

    /// 分頁下面那一行：「用「工作」專注換石頭」。
    static func source(_ stock: TribeStock) -> String {
        "用「\(stock.tagName)」專注換\(WordsTribe.goodsName(stock.goods))"
    }

    // MARK: 節點下面那行小字

    static let canBuild = "會蓋了"
    static let built = "蓋好了"
    static let learned = "學會了"

    static func cost(_ amount: Int) -> String {
        "\(amount) 份"
    }

    /// 工地蓋到幾成：「蓋到 40%」。
    static func rising(_ share: Double) -> String {
        "蓋到 \(TribeRule.whole(share * 100))%"
    }

    /// 「穀子 100＋石頭 100」。
    static func joinCost(_ parts: [(goods: TribeGoods, amount: Int)]) -> String {
        parts.map { "\(WordsTribe.goodsName($0.goods)) \($0.amount)" }.joined(separator: "＋")
    }

    // MARK: 說明卡

    static let emptyTitle = "點一個看看"
    static let emptyBody = "金框的是現在可以點的。灰的要先把旁邊或上面那一棟蓋好。"

    /// 還沒蓋的房子：開出什麼、現在蓋要幾份。
    static func houseAhead(_ opens: [String], cost: Int, goods: TribeGoods) -> String {
        "\(houseRising(opens))蓋要 \(cost) 份\(WordsTribe.goodsName(goods))。"
    }

    /// 蓋到一半的：價錢動工時就定了，不再寫。
    static func houseRising(_ opens: [String]) -> String {
        "蓋好之後開出：\(opens.joined(separator: list))。"
    }

    static func houseOpened(_ opens: [String]) -> String {
        "它開出了：\(opens.joined(separator: list))。"
    }

    /// 「穀子 120／50」：有多少、要多少。
    static func have(_ goods: TribeGoods, balance: Int, cost: Int) -> String {
        "\(WordsTribe.goodsName(goods)) \(balance)／\(cost)"
    }

    /// 「合」兩種物資各有多少、各要多少，排成一行。
    static func joinHave(_ parts: [String]) -> String {
        parts.joined(separator: "　")
    }

    /// 那顆鈕上的字。
    static func ask(_ ask: TreeAsk) -> String {
        switch ask {
        case let .learn(cost): "學會蓋法（\(cost) 份）"
        case let .light(cost): "學會（\(cost) 份）"
        case .plant: "去部落選一塊地蓋"
        case .send: "回部落送物資"
        default: idle(ask)
        }
    }

    /// 灰的那幾種。物資不夠只寫還差幾份，不用紅字、不掛牌子。
    private static func idle(_ ask: TreeAsk) -> String {
        switch ask {
        case let .short(need): "還差 \(need) 份"
        case let .wait(nodes): "要先蓋好 \(names(nodes))"
        case .busy: "先把這條線的工地蓋完"
        case .built: built
        default: learned
        }
    }

    private static func names(_ nodes: [TreeNode]) -> String {
        nodes.map { WordsTreeNodes.name($0) }.joined(separator: list)
    }

    // MARK: 點亮之後最上面那句話

    static func learnedHouse(_ name: String) -> String {
        "學會蓋\(name)了，回部落選地"
    }

    static func lit(_ name: String, effect: String) -> String {
        effect.isEmpty ? "學會\(name)了" : "學會\(name)：\(effect)"
    }
}

/// 選地、換物資、讀屏的字。
extension WordsTree {
    // MARK: 選地模式（部落最上面那一條，不會自己消失）

    static func plantLine(_ name: String) -> String {
        "點一塊空地，蓋\(name)"
    }

    static func moveLine(_ name: String) -> String {
        "點一塊空地，把\(name)搬過去"
    }

    // MARK: 換物資

    static let swapTitle = "換物資"
    static let swapAgain = "重選要給的"

    static func swapNote(rate: Int, lot: Int) -> String {
        "\(rate) 份換 1 份，最少換 \(lot) 份。先選要給的，再選要拿的。"
    }

    static func swapGive(_ goods: TribeGoods) -> String {
        "給\(WordsTribe.goodsName(goods))"
    }

    static func swapGiveNote(_ tagName: String, amount: Int) -> String {
        "\(tagName)，滿 \(amount) 份可以換"
    }

    /// 選好要給的之後：那個標籤、手上有幾份
    static func swapHave(_ tagName: String, balance: Int) -> String {
        "\(tagName)，\(WordsTribeUI.have(balance))"
    }

    /// 選份數那一排
    static func swapCount(gave: Int, got: Int) -> String {
        "給 \(gave) 份，拿到 \(got) 份"
    }

    static let swapMinus = "－"
    static let swapPlus = "＋"
    static let swapMost = "最多"
    static let swapLess = "少換一點"
    static let swapMore = "多換一點"
    static let swapMostSpoken = "換到最多"

    static func swapTake(_ goods: TribeGoods) -> String {
        "拿\(WordsTribe.goodsName(goods))"
    }

    static func swapTakeNote(
        _ tagName: String,
        gave: Int,
        from goods: TribeGoods,
        got: Int
    ) -> String {
        "\(tagName)，用 \(gave) 份\(WordsTribe.goodsName(goods))換 \(got) 份"
    }

    static func swapped(gave: Int, from: TribeGoods, got: Int, into: TribeGoods) -> String {
        "\(gave) 份\(WordsTribe.goodsName(from))換成 \(got) 份\(WordsTribe.goodsName(into))"
    }

    static func swapSpoken(_ title: String, note: String, balance: Int) -> String {
        [title, note, WordsTribeUI.have(balance)].joined(separator: comma)
    }

    /// 換的紀錄滿了：列都按不下去，寫這一句。
    static func swapFull(_ most: Int) -> String {
        "已經換了 \(most) 次，不能再換了。"
    }

    // MARK: 讀屏

    /// 「水井，房子，可以學，50 份，穀子有 120」。會蓋了、蓋好了的不念價錢。
    /// have 只有可以學的才給（haveSpoken）。
    static func nodeSpoken(
        _ name: String,
        column: String,
        state: TreeState,
        under: String,
        have: String? = nil
    ) -> String {
        let status: String? = switch state {
        case .locked: "還沒輪到"
        case .open: "可以學"
        default: nil
        }
        return [name, column, status, under, have].compactMap { $0 }.joined(separator: comma)
    }

    static func haveSpoken(_ stock: TribeStock) -> String {
        "\(WordsTribe.goodsName(stock.goods))有 \(stock.balance)"
    }
}
