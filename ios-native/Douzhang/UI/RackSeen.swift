import Foundation

/// 番茄架畫的那份資料：看得到時照 model 現在的樣子，看不到時停在上一次看到的（效能審查乙2）。
/// 放在參照型別裡、在 body 一開頭換：看不到時 body 完全不讀 model，主畫面收一顆、記一筆、改設定，這頁就不跟著重算；
/// 用 @State 的值存的話，換新本身又會觸發一次重算。
@MainActor
final class RackSeen {
    private(set) var state = Store.blank()
    private(set) var todayKey = ""
    private(set) var wiped = false
    /// 每一趟換到幾份（介面改版 DD7）。部落關掉、沒有小本子、跟倉庫對不上帳都是 nil：畫面就不寫「換到」
    private(set) var got: PixelRackGot?
    /// 上一次算 got 用的那份擺法；部落關掉、沒有小本子是 nil
    private var sheet: TribeSheet?
    private var taken = false

    /// 看得到、或一次都還沒拿過：照 model 現在的樣子換新。
    /// 只有這裡讀 model（與部落的小本子），讀到的欄位 SwiftUI 才會盯著。
    /// 「換到」只在紀錄、地塊、樹、分配真的變了才重算（房子會多給，分配決定是哪一種）：要把全部的紀錄走過一遍，不能每畫一次算一次。
    func refreshed(from model: AppModel, book: TribeBook? = nil, inView: Bool) -> RackSeen {
        if inView || !taken {
            let next = model.state
            let nextSheet: TribeSheet? = book.flatMap { $0.isOn ? $0.sheet : nil }
            if !taken || next != state || nextSheet != sheet {
                got = nextSheet.flatMap { PixelRackGot.find(next, sheet: $0) }
            }
            state = next
            sheet = nextSheet
            todayKey = model.todayKey
            wiped = model.wiped
            taken = true
        }
        return self
    }
}
