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

    // MARK: 下一樣（LL 規格 4.2；哪一種、差幾份是 GroveGoal 給的）

    /// 首頁大時間下面那一顆、開包面板下面那塊小牌同一句：「水井還差穀子 120、木頭 32」
    /// 「蓋得起水井了」「挑下一樣要蓋的」「三十樣都蓋好了」。
    static func goal(_ goal: GroveGoal) -> String {
        goalParts(goal).joined()
    }

    /// 同一句拆成幾段：一行放不下時在這裡換行。
    static func goalParts(_ goal: GroveGoal) -> [String] {
        switch goal {
        case let .short(item, lack): ["\(name(item))還差", list(lack)]
        case let .ready(item): ["蓋得起\(name(item))了"]
        case .pick: ["挑下一樣要蓋的"]
        case .done: ["三十樣都蓋好了"]
        }
    }

    /// 讀屏念點了會怎樣。
    static func goalHint(_ goal: GroveGoal) -> String {
        goal.isReady ? "選一塊地蓋" : "打開科技樹"
    }

    /// 右上科技樹那顆讀屏念什麼；一樣都蓋不起就只念名字。
    static func treeSpoken(ready: Int) -> String {
        ready >= 1 ? "\(WordsTree.title)，蓋得起 \(ready) 樣" : WordsTree.title
    }

    private static func name(_ item: GroveItem) -> String {
        WordsTribe.thingName(item.god, tier: item.tier)
    }

    /// 日記那一塊的牌子要用的：「水井還差 155 份」。是 0 就用 bellGoalReady，不寫 0。
    static func bellGoalLack(name: String, lack: Int) -> String {
        "\(name)還差 \(lack) 份"
    }

    /// 「蓋得起水井了」
    static func bellGoalReady(name: String) -> String {
        "蓋得起\(name)了"
    }
}
