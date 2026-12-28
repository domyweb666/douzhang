import SwiftUI

/// 地窖「日記」那一頁自己的尺寸（GG4）。數字照比較稿的產生程式
/// （.vibe/update-feel-1220/GG-玩法當家/body.part.mjs 的 diaryBody）。
/// 線、框、紙的顏色都用 Tokens.Pixel 現有的；這裡只多一個寫在土色底上的字色。
extension Tokens {
    enum Diary {
        /// 寫在土色底上的字（每天的標頭）：淺色外觀是羊皮紙色，深色外觀是平常的字色，兩邊都看得清楚
        static let onSoil = TintPair(0xF4E9CF, 0xF2E8DA).color

        // MARK: 面板

        /// 面板與面板中間（稿子 14，扣掉上下兩條線）
        static let panelGap: CGFloat = 8
        /// 最上面那張、這一週那張線裡面上下留白
        static let topPad = Space.s
        static let weekPad: CGFloat = 10
        /// 大字、小字（稿子 14 點最粗、12 點粗），都跟著系統字級放大
        static let titleFont = Fonts.chip.weight(.heavy)
        static let noteFont = Fonts.tab.weight(.bold)

        // MARK: 這一週

        /// 標題到七格、格與格、格子裡一樣一樣中間
        static let weekTop = Space.s
        static let cellGap = Space.xs
        static let cellPad: CGFloat = 6
        /// 一塊線裡面多大（線是 Pixel.unitSmall）；疊起來時上下兩塊共用一條線
        static let blockWide: CGFloat = 22
        static let blockTall: CGFloat = 10
        static let blockLap: CGFloat = -Pixel.unitSmall
        /// 最少留幾塊的高：整週都空的時候那張卡才不會扁掉
        static let blockLeast = 2

        // MARK: 整個月（稿子的 mkMonth）

        /// 「整個月」「回這一週」兩顆小牌子：線裡面多高、左右留白、字
        static let hopTall: CGFloat = 32
        static let hopPad = Space.m
        static let hopFont = Fonts.caption.weight(.bold)
        /// 寫在土色上的「月」、那一排字與字中間
        static let monthFont = Fonts.bodyStrong.weight(.heavy)
        static let monthGap: CGFloat = 6
        /// 還不能往後翻的那顆 › 淡到幾成
        static let arrowOff = 0.4
        /// 格子那張線裡面的留白：左右、上、下；星期那一列多高
        static let gridSide: CGFloat = 8
        static let gridTop: CGFloat = 10
        static let gridBottom: CGFloat = 6
        static let gridNames: CGFloat = 20
        /// 一格最少多高（疊得多、又有小圖就那一週一起長高）、上面留白、一樣一樣中間
        static let dayTall: CGFloat = 92
        static let dayPad: CGFloat = 6
        static let dayGap = Space.xs
        /// 一塊線裡面多大；別月的日子淡到幾成
        static let dayBlockWide: CGFloat = 26
        static let dayBlockTall: CGFloat = 9
        static let outside = 0.35
        /// 那天蓋好的小圖：一格幾點；圖例裡的一格幾點
        static let markCell = Pixel.unitSmall
        static let markCellSmall = PixelHome.digitTiny
        /// 下面那一段線裡面上下留白；標題到句子、句子到圖例；圖例一項一項、色塊
        static let sumPad = Space.m
        static let sumFont = Fonts.caption.weight(.medium)
        static let sumTop = Space.xs
        static let legendTop = Space.s
        static let legendGap = Space.m
        static let legendInner: CGFloat = 6
        static let legendSwatch: CGFloat = 8

        // MARK: 繩

        /// 繩那張線裡面上下留白；繩多粗；結線裡面多大
        static let ropePad: CGFloat = 6
        static let ropeWide = Pixel.unit
        static let knot: CGFloat = 12
        /// 結佔的那一直條多寬（結加它的線），到字的距離
        static let lane: CGFloat = knot + Pixel.unitSmall * 2
        static let laneGap = Space.s
        /// 一趟裡面字與字中間；名字、在做什麼
        static let rowGap = Space.s
        static let nameFont = Fonts.chip.weight(.bold)
        static let doingFont = Fonts.caption.weight(.medium)
        static let goodsGap = Space.xs
        /// 開包的等級那一小塊：線裡面多大、字母一格幾點（固定大小，不跟字級放大）
        static let gradeSide: CGFloat = 16
        static let gradeCell: CGFloat = 1.5

        // MARK: 部落的事那一條

        static let deedTall: CGFloat = 40
        static let deedPad: CGFloat = 10
        static let deedPadV = Space.xs
        static let deedGap: CGFloat = 10
        static let deedIcon: CGFloat = 28
        static let deedTop: CGFloat = 2
        static let deedBottom: CGFloat = 6
        static let deedFont = Fonts.caption.weight(.bold)
    }
}
