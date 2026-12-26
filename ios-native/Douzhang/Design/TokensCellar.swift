import SwiftUI

/// 地窖那一輪（GG「玩法當家」甲 地層）自己的尺寸。數字照比較稿的產生程式
/// （.vibe/update-feel-1220/GG-玩法當家/body.part.mjs）。稿子的線畫在盒子外面；
/// 這裡的元件把線算在自己的大小裡（跟 TokensPixel 同一個算法），所以寫的是線裡面那一塊。
/// 顏色、線、框都用 Tokens.Pixel 與 UI/PixelFrame.swift 現有的，這裡不放色碼
/// （草地那一條只是取場景現成的代號）。
/// GG2 放首頁「下一樣」那一顆用到的，GG3 放「這趟為誰專注」那幾列的，GG1 放地窖外框的；之後別片往裡加。
extension Tokens {
    enum Cellar {
        // MARK: 地窖外框（稿子的 cellar、tabs、plate、iconPlate）

        /// 最上面那條草地，部落關掉時用的：場景農耕時代的地面色（稿子的 GRASS 就是這一組兩個值），
        /// 不另外寫色碼。部落開著時用現在那個時代的地面色（CellarTurf）
        static let grass = TribeArt.farmingLook.ground.color
        /// 草地從螢幕頂算多高（稿子 54）。其中狀態列那一段由系統的安全區給（稿子的手機是 47）：
        /// 元件只撐安全區下面露出來的那一截，顏色往上鋪進狀態列後面
        static let turfTall: CGFloat = 54
        static let turfSafe: CGFloat = 47
        /// 安全區下面露出來的那一截，也就是草地下緣那條線離這一層的頂多遠
        static let turfLine = turfTall - turfSafe
        /// 草地下緣的線與土的亮線（各一個 Pixel.unit）到上面那一排：
        /// 稿子那一排離頂 74，扣掉草地、那兩條線、牌子自己的線
        static let barTop: CGFloat = 74 - turfTall - Pixel.unit * 3
        /// 那一排線裡面多高：牌子、分頁一樣高，行囊圖示牌子是這個邊長的正方形
        static let barTall = PixelHome.plateTall
        /// 那一排左右離螢幕邊（稿子 19，扣掉線）；排不下時牌子與分頁中間最少留多少
        static let side = Pixel.deckSide
        static let barGap = Space.s
        /// 兩顆分頁中間（稿子 9，扣掉兩條線）、分頁線裡面左右留白
        static let tabGap: CGFloat = 3
        static let tabPad: CGFloat = 16
        /// 分頁的字（稿子 15 點）：選著的最粗、沒選的粗一階；都跟著系統字級放大
        static let tabFont = Pixel.fontMid
        static let tabFontOn = Fonts.chip.weight(.heavy)
        /// 行囊圖示畫多大（稿子 20；小圖示只給 8 的整數倍，收成 16）
        static let packGlyph = PixelHome.glyphSmall
        /// 那一排到內容：稿子內容從 132 起，扣掉那一排、牌子的線、面板自己的線
        static let bodyTop: CGFloat = 132 - 74 - barTall - Pixel.unit * 2
        /// GG1 先掛著的舊頁面（舊分析、舊紀錄、舊設定）左右留白：照它們原本在三頁裡的頁面內距，
        /// 它們自己往外推的底與選單才對得上
        static let oldSide = Layout.screenMargin

        // MARK: 首頁入口（稿子的 A-home 最上面那一排）

        /// 牌子與牌子中間最少留多少（稿子 12，扣掉兩條線）
        static let homePlateGap: CGFloat = 12 - Pixel.unit * 2
        /// 三顆放不下時，時代牌子的字最多縮到幾成
        static let homeEraShrink: CGFloat = 0.6

        // MARK: 首頁「下一樣」那一顆（稿子的 goalChip）

        /// 線裡面最少多高、左右留白、小圖到那句話（線是 Pixel.unitSmall）
        static let goalTall: CGFloat = 34
        static let goalPad: CGFloat = 10
        static let goalGap = Space.s
        /// 小圖的方塊邊長：比線裡面矮，上下各留 3 點
        static let goalIcon: CGFloat = 28
        /// 「這趟換什麼」那一行到這一顆
        static let goalTop = Layout.tight
        /// 這一顆下面讓給佈景：地平線的算法當最下面那行字自己有一段空（lineSlack），
        /// 這一顆是實心的框沒有那段空，不補的話樹梢會頂進框裡
        static let goalBottom = PixelHome.lineSlack + Space.xs
        /// 那句話的字（稿子 13 點粗體，照舊跟著系統字級放大）；一行放不下時最多縮到幾成
        static let goalFont = Fonts.caption.weight(.bold)
        static let goalShrink: CGFloat = 0.7

        // MARK: 這趟為誰專注（稿子的 godRow）

        /// 一列線裡面的留白：上下、左右（稿子 10×12，選著的線粗一階也是這個數）
        static let godsPadTall: CGFloat = 10
        static let godsPadWide = Space.m
        /// 列與列中間、色塊到字、字到鉛筆
        static let godsGap = Space.m
        /// 三行字中間；名字到神名；下一樣的小圖到那句話
        static let godsLineGap: CGFloat = 3
        static let godsNameGap = Space.s
        static let godsNextGap: CGFloat = 6
        /// 下一樣那棟的小圖：方塊邊長（一格一點，最高的那一棟 20 格）
        static let godsIcon: CGFloat = 20
        /// 鉛筆畫多大（稿子 20；小圖示只給 8 的整數倍，收成 16），按得到的範圍是 Shape.tapMin 見方
        static let godsPencil: CGFloat = 16
        /// 最後一列到最下面那顆
        static let godsAddTop = Space.card
        /// 名字（稿子 17 點最粗）、神名（12 點粗）、一趟換什麼（13 點粗）、下一樣（12 點）；都跟著系統字級放大
        static let godsNameFont = Fonts.bodyStrong.weight(.heavy)
        static let godsGodFont = Fonts.tab.weight(.bold)
        static let godsTripFont = Fonts.caption.weight(.bold)
        static let godsNextFont = Fonts.tab.weight(.medium)
    }
}
