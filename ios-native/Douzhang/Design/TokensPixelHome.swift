import SwiftUI

/// 首頁三態（待機、專注中、休息）換成像素介面之後自己的尺寸與顏色（介面改版 DD2）。
/// 數字照設計稿的產生程式（.vibe/update-feel-1220/DD-介面重新規劃/gen.mjs 的 mkIdle、mkFocus、mkRest、mkBig）。
/// 稿子的地面只有 90 格高，真的場景是 104 格：地面維持原本的大小，天空那一塊的間距比稿子收緊。
extension Tokens {
    enum PixelHome {
        // MARK: 天空那一塊

        /// 像素介面離螢幕左右 16 點（跟土層上的鈕對齊），頁面原本的內距是 20：往外推這麼多（負的）
        static let sideShift = Pixel.deckSide - Layout.screenMargin
        /// 上面那一排牌子線裡面最少多高、左右留白；牌子到物資條
        static let plateTall: CGFloat = 38
        static let platePad = Space.m
        static let rowGap: CGFloat = 10
        /// 物資條到「在做什麼」那一行；那一行到大時間、大時間到換什麼那一行
        static let labelGap = Space.s
        static let clockGap = Space.xs
        /// 換什麼那一行的框比字高：字的下緣到框的下緣至少空這麼多（大字級時）
        static let lineSlack: CGFloat = 6
        /// 待機與休息的太陽、雲跟大時間同一排：腳比大時間的下緣高多少；太陽、雲在寬的幾成
        static let sunDrop: CGFloat = 10
        static let sunShare = 0.96
        static let cloudShare = 0.04
        /// 祭典的鳥與風箏讓開字：鳥比佈景最高的那樣再高幾格；風箏離地平線幾格，
        /// 在寬的幾成（待機貼左邊、在雲的下面；計時中往右一點，讓開弧線）
        static let birdGap = 2
        static let kiteLift = 30
        static let kiteShareIdle = 0.04
        static let kiteShareFocus = 0.13
        /// 極光夾在物資條與「在做什麼」中間：下緣比太陽與雲的腳高多少點、上下擺幾格；彩虹的腳比地平線高幾格
        static let auroraRise: CGFloat = 80
        static let auroraSway = 1.0
        static let rainbowLift = 1
        /// 大時間旁邊上下箭頭疊在一起的間距
        static let arrowGap = Pixel.unitSmall

        // MARK: 小圖示（8×8 格）

        /// 一格 3 點、一格 2 點：只給整數倍，邊才不糊
        static let glyphGrid = 8
        static let glyph: CGFloat = 24
        static let glyphSmall: CGFloat = 16

        // MARK: 物資條

        /// 一排幾格：平常五格；輔助使用的大字級、或超過五種時三格（五種排成三加二）
        static let stockPerRow = 5
        static let stockPerRowBig = 3
        /// 名字的字、名字前面色塊線裡面的邊長（大字級用 Pixel.swatch）
        static let stockFont = Fonts.tab.weight(.bold)
        static let stockSwatch: CGFloat = 7
        /// 份數放不下時退一階：平常從 2 點退到 1 點
        static let digitTiny: CGFloat = 1

        // MARK: 土層上的鈕

        /// 旁邊兩顆小鈕下面那行字；開始兩個字中間拉開多少
        static let deckSmallFont = Fonts.tab.weight(.bold)
        static let startTracking: CGFloat = 6

        // MARK: 太陽的弧線（畫在場景裡，單位是場景的格）

        /// 最多幾格：一分鐘一格，超過就一格代表好幾分鐘（PixelSunArc.each）
        static let arcMost = 60
        /// 一趟最長當成幾分鐘算（延長再久也不會算爆）
        static let arcLongest = 1440.0
        /// 一格的邊長幾格；弧線兩端離左右邊幾格；兩端比地平線高幾格（讓開地平線上的樹）
        static let arcCell = 2
        static let arcInset = 9
        static let arcLift = 20
        /// 弧線最高那一點在天空那一塊的上緣往下多少（點）：牌子那一排下面
        static let arcDrop: CGFloat = 80
        /// 整分鐘那一刻時鐘差一點點沒到，也算走到了（毫秒）
        static let arcSlackMs = 500.0
        /// 走過的格子、還沒走的格子
        static let arcWalked = TintPair(0xE8A23A, 0xE8A23A)
        static let arcAhead = TintPair(0x8FB3C8, 0x41607C)
    }
}
