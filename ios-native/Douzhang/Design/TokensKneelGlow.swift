/// 收下祭拜的光、灰、火星（HH 第三段）。距離是場景的格，算式照 src.html。
extension Tokens {
    enum Glow {
        // MARK: 灰

        /// 一陣灰多久；幾成之前有大顆的、幾成之後變淡，兩段各多濃
        static let puffTime = 0.42
        static let puffBig = 0.35
        static let puffLate = 0.7
        static let puffFade = 0.85
        static let puffThin = 0.45
        /// 落地：往兩邊多開、最下面那層幾顆、上面幾層幾顆
        static let landReach = 5.0
        static let landMany = 7
        static let landFew = 3
        /// 額頭貼地：幾顆；離跪的位子幾格（跪左邊的、跪右邊的）；到了至少多久才揚
        static let bowMany = 2
        static let bowLeft = 11.0
        static let bowRight = -3.0
        static let bowSettled = 0.8
        static let dust = TintPair(0xFBF4E2, 0xA89A86)

        // MARK: 光

        /// 光柱最上面半寬幾格、到物資那裡多幾格；裡面那層窄幾格
        static let beamHalf = 5
        static let beamGrow = 11.0
        static let beamInset = 4
        /// 地上那圈半寬幾格、上下各幾格、多扁
        static let haloHalf = 22.0
        static let haloRows = 3
        static let haloFlat = 3.6
        static let beamFade = 0.17
        static let coreFade = 0.2
        static let haloFade = 0.32
        static let beam = TintPair(0xFFF2B0, 0xE8D488)
        static let core = TintPair(0xFFF7CF, 0xF0E0A4)

        // MARK: 飄的光點、額頭貼地的光圈

        static let motes = 14
        /// 每幾顆有一顆畫大的
        static let moteBigEvery = 4
        static let moteLife = 2.2
        static let moteLifeMore = 1.6
        static let moteLag = 4.0
        /// 從物資上面幾格開始、往上飄幾格；左右晃幾格、散開幾格
        static let moteLift = 8.0
        static let moteRise = 62.0
        static let moteSway = 5.0
        static let moteWide = 16.0
        static let ringTime = 0.8
        static let ringDots = 10
        static let ringFrom = 8.0
        static let ringGrow = 18.0
        static let ringLast = 26.0
        static let ringWide = 1.35
        static let ringTall = 0.7
        static let ringLift = 4.0
        static let mote = TintPair(0xFFE38A, 0xF2D27A)
        /// 往下掉的小包後面那條尾巴：幾段、第一段多淡、一段淡多少
        static let tails = 3
        static let tailFade = 0.5
        static let tailStep = 0.12

        // MARK: +N 碎成光點

        /// 一塊活多久、最多再多多久；編號加多少再打散一次（高低與顏色用）
        static let chipLife = 0.28
        static let chipLifeMore = 0.27
        static let chipSeed = 77
        /// 往兩邊散多快（格/秒）：各自亂散的、離中間一欄多快一點；一開始往下、往上、之後往下加快
        static let chipSpread = 112.5
        static let chipOut = 26.0
        static let chipDown = 25.0
        static let chipUp = 87.5
        static let chipFall = 187.5
        /// 多久之前還是字的顏色；幾成之後變成一格見方；高低超過多少是亮的那個黃
        static let chipInk = 0.05
        static let chipSmallFrom = 0.6
        static let chipHotFrom = 0.4
        /// 光點那一塊畫多大（格）：比螢幕寬一點，散得更遠的本來就在螢幕外面
        static let chipField = 200
        /// 碎開那一下的十字白光：多久、一開始幾格、再長幾格
        static let crossTime = 0.09
        static let crossFrom = 6.0
        static let crossGrow = 8.0
        static let cross = TintPair(0xFFFFFF, 0xFFFFFF)

        // MARK: 營火、演出

        /// 營火多久換一張；火星幾顆、一秒飄幾輪、從火腳上面幾格飄多高、左右晃幾格
        static let fireBeat = 0.19
        static let embers = 3
        static let emberRate = 0.55
        static let emberGap = 0.36
        static let emberLift = 10.0
        static let emberRise = 11.0
        static let emberSway = 2.2
        static let emberHot = TintPair(0xFFD95A, 0xFFD95A)
        static let emberCool = TintPair(0xF29E38, 0xE08F30)
        /// 演出多久重畫一次：還有人在跑在拜、只剩走回去
        static let busyBeat = 1.0 / 60
        static let calmBeat = 1.0 / 30
        /// 場景的時刻最多比收下早這麼久、比演完晚這麼久還算在演；再多就是手機時鐘被改了
        static let early = 1.0
        static let late = 1.0
        /// 截圖走查沒有剛收下的物資時當成幾份
        static let poseAmount = 50
    }
}
