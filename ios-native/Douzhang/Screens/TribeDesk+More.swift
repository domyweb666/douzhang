import Foundation

/// 部落第二批加在 TribeDesk 上的：這塊地是哪幾顆番茄蓋的、點到精怪。
extension TribeDesk {
    /// 第 plot 塊地是哪幾顆番茄蓋的，新的在前。空地、對不到回空的（算法在規則層）。
    func sources(at plot: Int, state: AppState, book: TribeBook) -> [TribeSource] {
        TribeLand.sources(state, plots: book.plots, at: plot)
    }

    /// 點到還在出沒的精怪：開牠的說明半頁。
    func meet(_ kind: TribeSpiritKind) {
        met = kind
    }
}
