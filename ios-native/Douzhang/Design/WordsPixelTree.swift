import Foundation

/// 科技樹換成像素介面之後新加的字（介面改版 DD5，詞彙表 2026-12-24 那一節）。
/// 其他的字照舊在 WordsTree、WordsTreeNodes、WordsTribe。
enum WordsPixelTree {
    /// 最上面回部落那顆：箭頭改用像素圖畫，字只剩這兩個（讀屏照舊念 WordsTree.backSpoken）
    static let back = "部落"
    /// 「合」那一頁兩邊要先蓋好的那兩棟，還沒蓋的寫這個；蓋好的用 WordsTree.built
    static let notBuilt = "還沒蓋"

    /// 兩邊那一棟下面的小字。
    static func sideState(isBuilt: Bool) -> String {
        isBuilt ? WordsTree.built : notBuilt
    }
}
