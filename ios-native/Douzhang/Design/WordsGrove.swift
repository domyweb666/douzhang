import Foundation

/// 樹頁（一頁五排、一排六樣）的字：下一樣、排的標題、格子的小字、說明卡、讀屏。
/// 房子與物資的名字照舊在 WordsTribe。不催；沒有的數字不寫，不出現「0」。
enum WordsGrove {
    private static let comma = "，"
    private static let list = "、"
    private static let stop = "。"

    /// 最上面回部落那顆：箭頭是像素圖（讀屏念 WordsTree.backSpoken）
    static let back = "部落"

    // MARK: 下一樣

    static let own = "你釘的下一樣"
    static let auto = "村民挑的下一樣"
    static let off = "不釘"
    static let letPick = "讓村民挑"
    static let allDone = "三十樣都蓋好了"

    /// 「沒有釘。物資照標籤帶：工作帶石頭。」
    static func offLine(_ tagName: String, goods: TribeGoods) -> String {
        "沒有釘。物資照標籤帶：\(tagName)帶\(WordsTribe.goodsName(goods))。"
    }

    /// 進度條右邊：「還差 32」、「240 份，夠了」。
    static func progress(need: Int, lack: Int) -> String {
        lack > 0 ? "還差 \(lack)" : "\(need) 份，夠了"
    }

    /// 釘住之後最上面那句，讀屏也念這一句。
    static func pinned(_ name: String) -> String {
        "釘住\(name)，下一趟先帶它缺的"
    }

    // MARK: 排的標題

    static let ranks = ["起家", "站穩", "熱鬧", "講究", "氣派"]

    static func rank(_ tier: Int) -> String {
        let name = ranks.indices.contains(tier - 1) ? ranks[tier - 1] : ""
        return "第 \(tier) 排　\(name)"
    }

    /// 右邊那一句。開了、一樣都還沒蓋好的不寫。
    static func rankNote(_ tier: Int, isOpen: Bool, built: Int) -> String? {
        guard isOpen else { return opens(after: tier - 1) }
        return built > 0 ? "蓋好 \(built) 樣" : nil
    }

    static func opens(after tier: Int) -> String {
        "第 \(tier) 排蓋好 \(GroveTable.openAt) 樣就開"
    }

    // MARK: 格子

    static let tagOwn = "釘"
    static let tagAuto = "挑"
    static let built = "蓋好了"
    static let ready = "蓋得起"
    static let site = "蓋到一半"
    static let shut = "還沒開"

    static func under(_ cell: GroveCell) -> String {
        switch cell.state {
        case .built: built
        case .ready: ready
        case .site: site
        case .open: "差 \(cell.lack.values.reduce(0, +))"
        case .shut: "\(cell.need.values.reduce(0, +)) 份"
        }
    }

    /// 「水井，第 2 排，還差木頭 32 份、穀子 120 份，你釘的」。
    static func spoken(_ cell: GroveCell, how: GrovePinHow?) -> String {
        var parts = [
            WordsTribe.thingName(cell.item.god, tier: cell.item.tier),
            "第 \(cell.item.tier) 排",
        ]
        switch cell.state {
        case .built: parts.append(built)
        case .ready: parts.append(ready)
        case .shut: parts.append(shut)
        case .site: parts += [site, lacks(cell.lack)].filter { !$0.isEmpty }
        case .open: parts.append(lacks(cell.lack))
        }
        switch how {
        case .own: parts.append("你釘的")
        case .auto: parts.append("村民挑的")
        default: break
        }
        return parts.joined(separator: comma)
    }

    private static func lacks(_ lack: [TribeGoods: Int]) -> String {
        let short = TribeGoods.allCases.compactMap { goods in
            lack[goods].map { "\(WordsTribe.goodsName(goods)) \($0) 份" }
        }
        return short.isEmpty ? "" : "還差" + short.joined(separator: list)
    }

    // MARK: 說明卡

    static let close = "收起"

    static func ask(_ ask: GroveAsk) -> String {
        switch ask {
        case .plant: "去選一塊地蓋"
        case .pin: "釘這一樣"
        case .pinned: "釘住了，先帶它缺的"
        case .send: "送物資去蓋"
        case let .shut(tier): opens(after: tier)
        }
    }

    /// 「蓋好之後：之後的房子，木頭少一成。每天第一趟多 10 份。」
    static func effect(_ item: GroveItem, isBuilt: Bool) -> String {
        let head = isBuilt ? "有的效果：" : "蓋好之後："
        return head + GroveTable.perks(item).map { perk($0) + stop }.joined()
    }

    static func perk(_ perk: GrovePerk) -> String {
        switch perk {
        case let .small(goods, cost): "\(WordsTribe.smallName(Grove.god(goods)))只要 \(cost) 份"
        case let .allSmall(cost): "所有小東西只要 \(cost) 份"
        case let .cut(goods, rate): "之後的房子，\(WordsTribe.goodsName(goods))少\(share(rate))"
        case let .allCut(rate): "之後的房子，兩種都少\(share(rate))"
        case let .daily(count): "每天第一趟多 \(count) 份"
        case let .perTrip(count): "每一趟多 \(count) 份"
        case let .folk(count): "多\(people(count))個村民"
        case let .swap(rate): "可以換物資：\(rate) 份換別種 1 份"
        }
    }

    /// 百分之幾寫成幾成：5 是半成、15 是一成五。
    private static func share(_ percent: Int) -> String {
        let known = [5: "半成", 10: "一成", 15: "一成五", 20: "兩成"]
        return known[percent] ?? "\(percent)%"
    }

    private static func people(_ count: Int) -> String {
        let few = ["一", "兩", "三"]
        return few.indices.contains(count - 1) ? few[count - 1] : " \(count) "
    }
}
