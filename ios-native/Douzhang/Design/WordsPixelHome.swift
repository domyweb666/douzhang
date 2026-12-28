import Foundation

/// 首頁三態換成像素介面之後新加的字（介面改版 DD2，詞彙表 2026-12-24 那一節）。
/// 一樣只講看得到的事：份數從規則算出來帶進來，算出來是 0（今天的物資領完了）就整行不顯示，不寫在字裡。
/// 其他的字照舊在 Words、WordsTribeUI、WordsTree。
enum WordsPixelHome {
    /// 待機，大時間下面那一行：「專注 25 分，帶回木頭 15、石頭 10」
    static func idleYield(tag: String, len: Double, shares: [GroveShare]) -> String {
        "\(tag) \(Words.typeLen(len))，\(bring(shares))"
    }

    /// 專注中，大時間下面那一行：「走完帶回木頭 15、石頭 10」
    static func focusYield(_ shares: [GroveShare]) -> String {
        "走完\(bring(shares))"
    }

    /// 「帶回木頭 15、石頭 10」。鈴響大數字讀屏也念這一句
    static func bring(_ shares: [GroveShare]) -> String {
        "帶回\(list(shares))"
    }

    /// 「木頭 15、石頭 10」
    static func list(_ shares: [GroveShare]) -> String {
        shares.map { "\(WordsTribe.goodsName($0.goods)) \($0.amount)" }.joined(separator: "、")
    }

    // MARK: 下一樣（GG2，詞彙表 2026-12-25 那一節；數字是 TribeGoal 算的）

    /// 首頁大時間下面那一顆，待機、休息、專注中同一句。name 是下一棟的名字（WordsTribe.buildingName）。
    /// 這趟走完剩 0 份就換成 goalReach 那一句：畫面上不寫 0。
    static func goalLine(name: String, lack: Int, left: Int) -> String {
        left > 0 ? goalAhead(name: name, lack: lack, left: left) : goalReach(name: name)
    }

    /// 「水井還差 200 份，這趟走完剩 155」
    static func goalAhead(name: String, lack: Int, left: Int) -> String {
        "\(name)還差 \(lack) 份，這趟走完剩 \(left)"
    }

    /// 「這趟走完就蓋得起水井」
    static func goalReach(name: String) -> String {
        "這趟走完就蓋得起\(name)"
    }

    /// 鈴響頁要用的（版面是鈴響頁自己的，這裡只放字，還沒有畫面在用）：「水井還差 155 份」。
    /// lack 是收下這趟之後還差幾份；是 0 就用 bellGoalReady，不寫 0。
    static func bellGoalLack(name: String, lack: Int) -> String {
        "\(name)還差 \(lack) 份"
    }

    /// 鈴響頁要用的：「蓋得起水井了」
    static func bellGoalReady(name: String) -> String {
        "蓋得起\(name)了"
    }
}
