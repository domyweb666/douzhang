import SwiftUI

/// 週報那一頁自己的尺寸。面板、字級跟倉庫同一套（Tokens.Store），這裡只放多出來的。
extension Tokens {
    enum Week {
        /// 最上面那一排到第一張、最後一張到底
        static let headGap = Space.xs
        static let bottom = Space.l
        /// 不能再翻的那顆箭頭淡到幾成
        static let arrowOff = Store.arrowOff
        /// 部落那週一條一條中間；句子到「改長度」
        static let deedGap = Space.s
        static let editTop = Space.xs
        /// 沒買的那一列：線裡面最少多高、「完整版」與箭頭中間
        static let offerTall = Shape.tapMin
        static let offerGap: CGFloat = 6
    }
}
