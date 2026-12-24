import SwiftUI

/// 科技樹那一頁換成像素介面之後自己的尺寸與顏色（介面改版 DD5）。
/// 數字照設計稿的產生程式（.vibe/update-feel-1220/DD-介面重新規劃/gen.mjs 的 mkTree、mkJoin、treeTop）。
/// 稿子的方塊線裡面是 48 點；這裡收成 45，連線外緣剛好 17 格（單數），正中間才有一格可以接連線，邊不會糊。
/// 金色、線、字、羊皮紙都用 Tokens.Pixel 的；這裡只放樹上才有的：還沒輪到的底、連線的兩種顏色。
/// 分頁的寬高、說明卡多高、付得起那圈光的快慢照舊在 Tokens.TreePage。
extension Tokens {
    enum PixelTree {
        // MARK: 節點

        /// 方塊線裡面的邊長（房子的小圖也畫這麼大，一格剛好 2 點）；含線多大
        static let tile: CGFloat = 45
        static let tileOuter = tile + Pixel.unit * 2
        /// 旁邊的名字與小字離方塊多遠（要讓出選著的那一圈）
        static let labelGap: CGFloat = 8
        /// 技術、祭典旁邊的名字與小字
        static let nameFont = Fonts.caption.weight(.bold)
        static let underFont = Fonts.tab
        /// 蓋好、學會的那個勾：線色的方塊多大、比方塊的外緣凸出去多少
        static let mark: CGFloat = 16
        static let markOut: CGFloat = 1
        /// 蓋好、學會的底：亮階的紙蓋上幾成的標籤色
        static let doneWash = 0.42
        /// 選著的那一圈比方塊的外緣多出去多少（空一格、圈一格）
        static let ringOut = Pixel.pickGap + Pixel.unit

        // MARK: 房子名字的小牌子

        /// 字、線裡面最少多高（跟著字級放大）、左右留白
        static let plateFont = Fonts.tab.weight(.bold)
        static let plateTall: CGFloat = 18
        static let platePad: CGFloat = 6
        /// 疊在方塊下緣幾點；「合」那一頁選著的圈比較明顯，牌子改成離方塊這麼遠
        static let plateLap: CGFloat = 6
        static let plateDrop: CGFloat = 12
        /// 最寬多寬（左右兩顆方塊中間的空），再長字就縮
        static let plateMost: CGFloat = 75

        // MARK: 連線

        /// 方塊與方塊中間那一段多長（4 格）；線在方塊外緣往下幾點的地方（正中間那一格）
        static let rope: CGFloat = 12
        static let ropeDrop = (tileOuter - Pixel.unit) / 2
        /// 虛線畫幾格、空幾格；短於多少就不畫
        static let dashOn = 2
        static let dashOff = 1
        static let ropeMin = Pixel.unit
        /// 那一排的房子蓋好了還沒點的（比金框深一階，細線在紙上才看得到）、還沒輪到的
        static let ropeGold = TintPair(0xC08A14, 0xF2C94C).color
        static let ropeDim = TintPair(0xA39574, 0x6B5F4B).color
        /// 還沒輪到的方塊的底
        static let tileDim = TintPair(0xDCCFAF, 0x1F1A15).color

        // MARK: 格子

        /// 欄頭到第一排（讓出選著的那一圈）
        static let headGap = ringOut

        // MARK: 合

        /// 兩邊那兩棟：線裡面的邊長（線是細的）、含線多大、比中間那顆低多少才對齊正中間
        static let sideTile: CGFloat = 41
        static let sideOuter = sideTile + Pixel.unitSmall * 2
        static let sideDrop = (tileOuter - sideOuter) / 2
        /// 兩邊的名字與小字最寬多寬；兩邊到中間那一段連線多長（16 格）
        static let sideWide: CGFloat = 93
        static let joinRope: CGFloat = 48
        /// 一排裡方塊下面的東西一共多高（牌子、兩種各幾份那一行、留白；跟著字級放大）
        static let joinUnder: CGFloat = 62

        // MARK: 分頁

        /// 名字的字（選著的再粗一階）、色塊到名字、左右留白
        static let tabFont = Fonts.caption.weight(.bold)
        static let tabFontOn = Fonts.caption.weight(.heavy)
        static let tabGap: CGFloat = 5
        /// 有點得起的節點時右上那個金色小方塊（不是紅的、不閃）線裡面的邊長
        static let hotDot: CGFloat = 4

        // MARK: 最上面那一排與說明卡

        /// 回部落那個箭頭多大（8×8 格，一格 2 點）
        static let backGlyph: CGFloat = 16
        /// 這條線的餘額那塊牌子：線裡面最少多高、左右留白、色塊線裡面的邊長
        static let purseTall: CGFloat = 32
        static let pursePad: CGFloat = 10
        static let purseSwatch: CGFloat = 8
        /// 分頁下面那一行中間那條直線多高
        static let noteBar: CGFloat = 12
        /// 說明卡：名字旁邊「房子」那個小標左右留白、最少多高
        static let kindPad: CGFloat = 6
        static let kindTall: CGFloat = 20
    }
}
