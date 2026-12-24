import SwiftUI

/// 鈴響頁（收下這趟）換成像素介面之後自己的尺寸（介面改版 DD4）。
/// 數字照設計稿的產生程式（.vibe/update-feel-1220/DD-介面重新規劃/gen.mjs 的 mkBell）。
/// 稿子的半頁只有標題、換到什麼、一句說明與一顆主按鈕；這裡多留了收據那一塊與「再做」兩顆，
/// 所以半頁比稿子高，上下怎麼分另外定（PixelBellMath）。
extension Tokens {
    enum PixelBell {
        // MARK: 上下怎麼分

        /// 半頁還沒上來時露出多高：跟首頁的土層一樣高，場景才會從首頁原本的位置開始往上推
        static let peek = Pixel.unit + Pixel.deckTall - Pixel.deckSafe
        /// 場景在地面上面至少留多少天空（狀態列下面算起）：半頁再高也先讓出地面加這一段
        static let skyLeast = Space.section
        /// 可是半頁至少拿得到這一頁的幾成（小手機、字放大）：這時地面最上面那幾排會被推出畫面
        static let sheetShare: CGFloat = 0.55

        // MARK: 半頁

        /// 左右離螢幕邊（跟土層上的鈕對齊）；最上面兩條線下面、最下面各留多少
        static let side = Pixel.deckSide
        static let top = Pixel.unit * 2 + Space.s
        static let bottom = Space.m
        /// 「這趟走完了」；換到的那種物資的名字
        static let titleFont = Fonts.title.weight(.heavy)
        static let goodsFont = Fonts.section.weight(.heavy)
        /// 「+25」一格幾點；旁邊色塊線裡面的邊長
        static let digit: CGFloat = 5
        static let swatch: CGFloat = 16
        /// 那面可以往下拖的旗：24 格的圖，一格剛好 3 點
        static let flag: CGFloat = 72
        /// 念頭、有人找那一列左邊小圖框線裡面的邊長
        static let jotBox: CGFloat = 28
    }
}
