/// 蓋房子的灰、光點、「＋」與閃的顏色、敲的聲音（HH 第三段後半之三）。
/// 距離是場景的格，算式照 src.html 的 building()；疊幾層、多久在 TokensKneelMore.swift。
extension Tokens.Layers {
    /// 地面那一張蓋的時候多久重畫一次（秒），蓋完就停
    static let beat = 1.0 / 30
    /// 新的一層離地時往旁邊偏幾格：一層左、一層右。0＝不晃，多米看過的原型就是不晃
    static let sway = 0
    /// 空地的「＋」閃的時候暗的那一下、亮的那一下；蓋好閃的也是亮的那個
    static let dim = TintPair(0x2B2329, 0x2B2329)
    static let bright = TintPair(0xFFF6E0, 0xFFF6E0)

    /// 灰：放一層幾顆、蓋好幾顆（往兩邊多開一格）；蓋好那一陣的編號
    static let dustFew = 3
    static let dustMany = 9
    static let dustSeed = 40

    /// 蓋好往外散的光點：幾顆、多久；第一顆的角度、一顆差多少；
    /// 橫的散到幾個圖寬、直的散到幾個圖高、從圖高的幾成散出去；多久之後一閃一閃、一下多久
    static let sparks = 6
    static let sparkTime = 0.9
    static let sparkFrom = 0.3
    static let sparkTurn = 1.05
    static let sparkWide = 0.75
    static let sparkTall = 0.7
    static let sparkLift = 0.55
    static let sparkLate = 0.6
    static let sparkFlicker = 0.05

    /// 每一層敲一下：放上去之後多久才響、是蓋好那一聲的幾成大聲
    static let knockLag = 0.06
    static let knockLoud = 0.4
}
