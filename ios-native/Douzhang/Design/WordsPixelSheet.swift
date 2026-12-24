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
}
