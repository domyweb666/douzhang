import SwiftUI

/// 倉庫（GG6）自己的尺寸。數字照比較稿的產生程式
/// （.vibe/update-feel-1220/GG-玩法當家/body.part.mjs 的 mkStore4、storeHead）。
/// 稿子的線畫在盒子外面，這裡的元件把線算在自己的大小裡，所以面板的間距扣掉上下兩條線。
extension Tokens {
    enum Store {
        // MARK: 最上面那一排（稿子的 storeHead）

        /// 寫在土色上的字與小圖示：淺色是羊皮紙、深色是字的那個淺色（深色的羊皮紙跟土色分不開）
        static let onSoil = TintPair(0xF4E9CF, 0xF2E8DA).color
        /// 這一段叫什麼（稿子 15 點最粗）
        static let headFont = Fonts.chip.weight(.heavy)
        /// 已經到今天、不能再往後翻的那顆 › 淡到幾成
        static let arrowOff = 0.4
        /// 週、月兩顆：線裡面多高、左右留白、兩顆中間（稿子 6，扣掉兩條線）；選著的字最粗
        static let pickTall: CGFloat = 32
        static let pickPad: CGFloat = 14
        static let pickGap: CGFloat = 2
        static let pickFont = Fonts.caption.weight(.bold)
        static let pickFontOn = Fonts.caption.weight(.heavy)

        // MARK: 面板

        /// 面板與面板中間（稿子 14，扣掉上下兩條線）、線裡面四邊的留白
        static let panelGap: CGFloat = 14 - Pixel.unit * 2
        static let pad: CGFloat = 14
        /// 每張的標題（稿子 14 點最粗）；標題到內容、三格數字到長條
        static let titleFont = Fonts.sub.weight(.heavy)
        static let titleGap = Space.s
        static let chartTop = Space.m
        /// 「你平常一天」那一格：分隔線離長條多遠、那一格上下的留白
        static let usualTop: CGFloat = 10
        static let usualPad = Space.m
        /// 小字（稿子 12 點）：粗的是標籤名、「現有」、哪一週；細的是這週進幾份那一行
        static let smallFont = Fonts.tab.weight(.bold)
        static let flowFont = Fonts.tab.weight(.medium)

        // MARK: 每一種物資那一列（稿子的 goodsRow4）

        static let rowPad = Space.m
        /// 色塊、物資名、標籤名、現有、數字中間；每一行中間
        static let rowGap = Space.s
        static let lineGap = Space.xs
        /// 物資名（稿子 16 點最粗）、下一樣的名字（13 點粗）
        static let goodsFont = Fonts.bodyStrong.weight(.heavy)
        static let nextFont = Fonts.caption.weight(.bold)
        /// 下一樣那棟的小圖：方塊邊長（一格 2 點，最高的那一棟 20 格）
        static let houseIcon: CGFloat = 40
        /// 房子的名字最少多寬，幾列的進度條才從同一個地方開始；進度條最少多寬，再窄就換行
        static let houseName: CGFloat = 40
        static let barLeast: CGFloat = 60

        // MARK: 神諭、這兩週記了什麼

        /// 內文（稿子 14 點）
        static let bodyFont = Fonts.sub
        /// 精怪一列：小圖的方塊邊長、圖到字、最少多高
        static let spiritIcon: CGFloat = 28
        static let spiritGap: CGFloat = 10
        static let spiritTall: CGFloat = 36

        // MARK: 村民帶回來的

        /// 稀有的東西一格幾點、每一樣佔多大（最大的那張 16 格乘 12 格）、中間
        static let rareCell: CGFloat = 2
        static let rareWide: CGFloat = 32
        static let rareTall: CGFloat = 28
        static let rareGap: CGFloat = 12
    }
}
