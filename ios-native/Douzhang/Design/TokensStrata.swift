/// 下地窖那半秒（II 動畫第二批「乙」）：整個畫面往上移，像往下走。
/// 數字照多米看過的原型（.vibe/update-feel-1220/II-動畫第二批/src.html 的 LEN.cellar、cellar、crumbs）。
/// 這個檔不碰 SwiftUI，Linux 才測得到；算法在 UI/StrataGlide.swift。
extension Tokens {
    enum Strata {
        /// 走一趟幾秒；減少動態時淡入淡出幾秒（跟原本的 Motion.transition 一樣長）
        static let time = 0.5
        static let stillTime = 0.25
        /// 下去時面板一張比一張晚幾秒停好、最多晚到第幾張（再後面的一起停）
        static let lateStep = 0.035
        static let lateMost = 6
        /// 走到幾成開始換鈕、換多少成：主畫面土層的鈕淡掉、地窖最上面那排牌子淡入
        static let swapFrom = 0.35
        static let swapOver = 0.3
        /// 最後這一段主畫面的地面淡成地窖頂上那條草地
        static let turfFrom = 0.86
        static let turfOver = 0.14
        /// 淡入淡出最少這麼淡：0 的時候點不到
        static let faintest = 0.02
        /// 草地往上多鋪幾點：還沒量到要走多遠之前，至少蓋得到螢幕頂
        static let turfReach = 120.0

        // MARK: 停下來時頂上掉的土

        /// 出發幾秒後開始掉、一共多久、一粒最多晚多少、多久淡完
        static let crumbWait = 0.4
        static let crumbTime = 0.6
        static let crumbLag = 0.12
        static let crumbFade = 0.5
        /// 幾粒；橫的分成幾格、離左邊幾格起、散在幾格裡
        static let crumbCount = 13
        static let crumbCols = 150
        static let crumbInset = 6.0
        static let crumbWide = 138.0
        /// 一格幾點（跟介面的線一樣粗）；亂數大過這個的那幾粒兩格寬
        static let crumbCell = 3.0
        static let crumbBig = 0.6
        /// 從草地下緣那條線往下幾點開始、一開始每秒幾點、每秒平方再快幾點
        static let crumbTop = 5.0
        static let crumbSpeed = 25.0
        static let crumbPull = 500.0
        /// 畫掉土的那一塊多高：夠最快的那一粒掉到淡完
        static let crumbTall = 200.0
        /// 深的那種土；淡的那種是土層的亮線（Pixel.soilHi）
        static let crumbDark = TintPair(0x3E2B21, 0x120C08)
    }
}
