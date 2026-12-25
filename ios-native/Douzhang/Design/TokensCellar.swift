import SwiftUI

/// 地窖那一輪（GG「玩法當家」甲 地層）自己的尺寸。數字照比較稿的產生程式
/// （.vibe/update-feel-1220/GG-玩法當家/body.part.mjs）。稿子的線畫在盒子外面；
/// 這裡的元件把線算在自己的大小裡（跟 TokensPixel 同一個算法），所以寫的是線裡面那一塊。
/// 顏色、線、框都用 Tokens.Pixel 與 UI/PixelFrame.swift 現有的，這裡不放顏色。
/// GG2 放首頁「下一樣」那一顆用到的，GG3 放「這趟為誰專注」那幾列的；之後別片往裡加。
extension Tokens {
    enum Cellar {
        // MARK: 首頁「下一樣」那一顆（稿子的 goalChip）

        /// 線裡面最少多高、左右留白、小圖到那句話（線是 Pixel.unitSmall）
        static let goalTall: CGFloat = 34
        static let goalPad: CGFloat = 10
        static let goalGap = Space.s
        /// 小圖的方塊邊長：比線裡面矮，上下各留 3 點
        static let goalIcon: CGFloat = 28
        /// 「這趟換什麼」那一行到這一顆
        static let goalTop = Layout.tight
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
