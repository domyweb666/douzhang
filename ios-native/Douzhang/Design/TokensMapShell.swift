import CoreGraphics

/// 地圖空殼的顏色與尺寸。顏色照首頁比較稿（.uiux 的 compare-home/map.js），深色那組往暗調。
extension Tokens {
    enum MapShell {
        /// 沒人的地、你的地、地圖外面
        static let wild = TintPair(0x83B062, 0x5F8348)
        static let mine = TintPair(0xA9D37F, 0x7FA35E)
        static let outside = TintPair(0x35523F, 0x1F3025)
        /// 草紋：沒人的地上、有人的地上
        static let blade = TintPair(0x719C52, 0x51713C)
        static let bladeOwned = TintPair(0x8BBA66, 0x6A8C4D)
        static let water = TintPair(0x6FC3D8, 0x4A8797)
        static let wave = TintPair(0xA9DFEA, 0x7DAEBB)
        static let ford = TintPair(0xC9B98C, 0x94875F)
        /// 你的地外圍那條線
        static let edge = TintPair(0xFBF3E0, 0xD9CDB2)
        /// 兩個部落的亮、暗
        static let blue = TintPair(0x4A86BD, 0x4A86BD)
        static let blueDeep = TintPair(0x2F5C86, 0x2F5C86)
        static let red = TintPair(0xC9503F, 0xC9503F)
        static let redDeep = TintPair(0x8E3228, 0x8E3228)
        /// 別人的地染上他們的顏色幾成
        static let teamMix = 0.32
        /// 首頁的窗：上面那片天
        static let sky = TintPair(0xBFE3F2, 0x26364A)

        /// 一排東西那張圖幾個像素高（最高的圖 24，再留一點）
        static let stripTall = 36
        /// 手指按著的那一塊：框多粗（像素）、裡面多亮
        static let pickLine: CGFloat = 1
        static let pickGlow = 0.35
        /// 首頁的窗佔畫面幾成高
        static let windowShare = 0.46
        /// 可以拖出地圖邊多遠（點）：角落的鈕才不會一直蓋著地
        static let slack: CGFloat = 96
        /// 手指動超過幾點就不算點
        static let tapSlop: CGFloat = 10
        /// 村民多久動一次（秒）
        static let folkTick = 0.1
        /// 右下那幾顆鈕多寬
        static let button: CGFloat = 46
    }
}
