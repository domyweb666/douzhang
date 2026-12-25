import Foundation

/// 半頁換成像素介面之後新加的字（介面改版 DD3，詞彙表 2026-12-24 那一節）。
/// 其他的字照舊在 Words、WordsTribeUI、WordsTree、WordsSpend。
enum WordsPixelSheet {
    /// 整頁部落物資條右邊那顆鈕。讀屏念 WordsTree.swapTitle（「換物資」）
    static let swap = "換"
    /// 「這塊地要蓋什麼」每一列右邊那顆鈕：現在蓋得起。整列讀屏照舊念 WordsTribeUI.offerSpoken
    static let build = "蓋"

    /// 工地那張的份數，給點陣數字畫的：「75/300」。讀屏念的是 WordsTribeUI.amount（「穀子 75／300」）
    static func ratio(_ paid: Int, of cost: Int) -> String {
        "\(paid)/\(cost)"
    }

    // MARK: 這趟為誰專注（GG3，詞彙表 2026-12-25 那一節；份數與還差幾份是規則算好帶進來的）

    /// 標籤半頁的標題。部落關掉用原本的 Words.thisToDo（「這趟要做」）
    static let godsTitle = "這趟為誰專注"
    /// 最下面那顆。部落關掉用原本的 Words.newTag（「＋ 新標籤」）；加號跟那顆一樣寫在字裡
    static let godsAdd = "＋ 多拜一位神（新增標籤）"

    /// 每列第二行：「一趟 45 分，換穀子 45 份」。
    /// 部落關掉（goods 是 nil）、這趟換 0 份（今天的物資領完了）只寫「一趟 45 分」：畫面上不寫 0。
    static func godsTrip(len: Double, goods: TribeGoods?, amount: Int) -> String {
        let base = "一趟 \(Words.typeLen(len))"
        guard let goods, amount > 0 else { return base }
        return "\(base)，換\(WordsTribe.goodsName(goods)) \(amount) 份"
    }

    /// 每列第三行：「下一樣：水井，還差 200 份」。name 是下一棟的名字（WordsTribe.buildingName）。
    /// 現在就蓋得起（還差 0 份）換成「下一樣：水井，蓋得起了」，不寫 0。
    static func godsNext(name: String, lack: Int) -> String {
        lack > 0 ? "下一樣：\(name)，還差 \(lack) 份" : "下一樣：\(name)，蓋得起了"
    }

    /// 整列讀屏念的一句：名字、神名、一趟幾分換什麼、下一樣，有的才念。
    static func godsSpoken(name: String, god: String?, trip: String, next: String?) -> String {
        [name, god, trip, next].compactMap { $0 }.joined(separator: "，")
    }

    /// 鉛筆讀屏念的：「改工作的名字、顏色、長度」
    static func godsEdit(_ name: String) -> String {
        "改\(name)的名字、顏色、長度"
    }
}
