import Foundation

/// 倉庫（GG6）的字。照 .analytics/07-圖表與文案.md 最後一節的字串表，每句前面寫它的編號。
/// 只講看得到的事：0 的那一半不寫，還差 0 份換成「蓋得起了」那一句。
/// 已經有的不在這裡重寫：S-2 是 Words.statsFocus、Words.statsKept、WordsPixelRack.got 與 gotCount；
/// S-3 是 Words.usualTitle 與 Words.usual；S-8 是 WordsTribe.oracleWeek 與 oracleLines；
/// S-9 是 Words.jotTitle；S-10 是 Words.statsEmpty。
enum WordsStore {
    /// S-1：第一張的標題，看一週的時候
    static let weekTitle = "這週進倉"
    /// S-1：第一張的標題，切到月
    static let monthTitle = "這個月進倉"
    /// S-4：第二張的標題
    static let stockTitle = "每一種物資，離下一樣多遠"
    /// S-5、S-7 句子裡隔開兩樣的全形空白
    private static let gap = "　"

    /// S-5：每列第一行「穀子　一般　現有 145」。現有是 0 那一半不寫：「穀子　一般」。
    static func head(goods: TribeGoods, tag: String, balance: Int) -> String {
        let name = WordsTribe.goodsName(goods) + gap + tag
        return balance > 0 ? name + gap + "現有 \(balance)" : name
    }

    /// S-6：每列小字「這週進 45 份，1 小時 30 分。一共花掉 60 份」。minutes 是整數分。
    /// gained 是 nil（對不上帳）或 0、minutes 是 0、spent 是 0：那一半不寫。
    /// 這週沒進也沒有時間只寫「一共花掉 60 份」；都沒有回 nil，這行不出現。
    static func flow(gained: Int?, minutes: Int, spent: Int) -> String? {
        let recent = thisWeek(gained: gained ?? 0, minutes: minutes)
        let total: String? = spent > 0 ? "一共花掉 \(spent) 份" : nil
        let parts = [recent, total].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: "。")
    }

    /// S-6 的前半：「這週進 45 份，1 小時 30 分」。
    /// 沒進只寫「這週 1 小時 30 分」，沒有時間只寫「這週進 45 份」，兩樣都沒有回 nil。
    private static func thisWeek(gained: Int, minutes: Int) -> String? {
        let time: String? = minutes > 0 ? Words.duration(Double(minutes)) : nil
        guard gained > 0 else { return time.map { "這週 \($0)" } }
        let gain = "這週進 \(gained) 份"
        return time.map { "\(gain)，\($0)" } ?? gain
    }

    /// S-7：每列的下一樣「水井　還差 200 份」。name 是下一棟的名字（WordsTribe.buildingName）。
    /// 現有夠了（還差 0 份）換成「蓋得起水井了」，不寫 0。五棟蓋完沒有下一樣，這行不出現。
    static func next(name: String, lack: Int) -> String {
        lack > 0 ? name + gap + "還差 \(lack) 份" : "蓋得起\(name)了"
    }

    /// S-7：直接拿算好的下一樣（TribeGoal）接成那一句，名字與還差幾份都從它來。
    static func next(_ goal: TribeGoal) -> String {
        next(name: WordsTribe.buildingName(goal.god, tier: goal.tier), lack: goal.lack)
    }
}
