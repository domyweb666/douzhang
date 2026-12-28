/// 開包的包怎麼動、光芒與碎片怎麼散（KK，數字同 TokensSack.swift 的原型）。
extension Tokens {
    enum SackFx {
        /// 原型一格是 3 點：下面「幾倍大」是點，換成格要除它
        static let cell = 3.0

        // MARK: 包

        /// 拋出去時幾倍大、最多再大幾倍、分幾階、弧線多高（格）
        static let tossFrom = 3.0
        static let tossGrow = 3.0
        static let tossSteps = 4.0
        static let tossArc = 22.0
        /// 落地壓扁：寬、高各幾倍；第 1 級光時幾倍，之後一級大一倍
        static let flatWide = 7.0
        static let flatTall = 5.0
        static let tierSize = 6.0
        /// 每一級一開始鼓起來多久、跳幾格；一下一下晃多久一次；最後憋住不動多久
        static let puffMs = 60
        static let puffLift = 2.0
        static let swayMs = 60
        static let holdMs = 80

        // MARK: 字母

        /// 蓋下來從幾倍大到幾倍大、蓋到那一下被壓多扁、多久
        static let markFrom = 4.2
        static let markInto = 2.4
        static let markFlat = 2.2
        static let markFlatMs = 60
        static let markFade = 3.0
        static let flySteps = 6

        // MARK: 面板

        /// 字母開始縮之後多久淡入、分幾階、多久、從下面幾點上來；一行一行出來的從左邊幾點
        static let panelWaitMs = 60
        static let panelSteps = 3
        static let panelMs = 140
        static let panelRise = 6.0
        static let rowMs = 80
        static let rowSteps = 2
        static let rowSlide = 6.0

        // MARK: 稀有的東西

        /// 出來時一階一階變大、一階多久；亮相從幾倍縮回來、一階多久；飛進面板縮到幾倍
        static let popIn = [0.5, 0.75, 1]
        static let popInMs = 40
        static let popShow = [1.6, 1.45, 1.3, 1.15, 1]
        static let popShowMs = 50
        static let flyInto = 0.34
        /// 亮相多久之後名字出來
        static let nameMs = 100

        // MARK: 光芒

        /// 轉一格多久、一道光分幾格轉
        static let turnMs = 100
        static let turnParts = 4
        /// 換到下一級：分幾階長出去、多久；一開始整片白多久；蓋下來時再長幾成
        static let growSteps = 3
        static let growMs = 120
        static let whiteMs = 50
        static let burst = 1.12
        static let firstReach = 8.0
        /// 往外散的一圈：從幾格、到光芒的幾倍、多久、多粗（半徑差幾格以內）
        static let ringFrom = 6.0
        static let ringOver = 1.05
        static let ringMs = 200
        static let ringHalf = 1.3
        /// 中心那一團是光芒的幾成、至少幾格；短的那幾道多長；幾成之內是亮的、幾成之外打散
        static let coreShare = 0.16
        static let coreLeast = 5.0
        static let shortBeam = 0.7
        static let lightPart = 0.5
        static let loosePart = 0.8
        /// 亮相的光：幾道、從幾格長到幾格、亮相時幾格、多久；那一圈從幾格到幾格、多久
        static let rareBeams = 8
        static let rareFrom = 10.0
        static let rareInto = 34.0
        static let rareReach = 46.0
        static let rareGrowMs = 160
        static let rareRingFrom = 8.0
        static let rareRingInto = 56.0
        static let rareRingMs = 220

        // MARK: 碎片

        /// 亂數的種子：固定一個，同一包重畫幾次都一樣
        static let seed: UInt32 = 7
        /// 藕紫那一級的星星幾顆、多久換一次亮暗；左右上下各留幾格
        static let stars = 14
        static let starMs = 90
        static let starSide = 6.0
        static let starTop = 8.0
        static let starFoot = 30.0
        /// 往上冒的光點：多久一顆（一級少這麼多）、活多久、多寬（一級寬這麼多）、飄多遠、升多高
        static let moteMs = 70
        static let moteLess = 14
        static let moteLife = 420
        static let moteWide = 30.0
        static let moteMore = 14.0
        static let moteDrift = 10.0
        static let moteRise = 26.0
        static let moteHigh = 30.0
        static let moteLift = 10.0
        /// 爆出來的：四級各幾顆、活多久、多快（格/秒）、往下掉多快（格/秒²）
        static let bits = [16, 22, 30, 44]
        static let bitsMs = 600
        static let bitSlow = 50.0
        static let bitFast = 110.0
        static let bitFall = 190.0
        static let bitLift = 4.0
        static let bitEdge = 0.08
        static let bitSpan = 0.84
        static let bitBig = 0.3
        /// 從上面飄下來的（A、S）：幾顆、一顆活多久、多久內陸續出來、多快、左右晃幾格
        static let falls = [0, 0, 16, 40]
        static let fallMs = 800
        static let fallBornMs = 300
        static let fallSlow = 154.0
        static let fallFast = 132.0
        static let fallSway = 6.0
        static let fallSwayMs = 120.0
        /// 亮相時散開的：幾顆、多久、多快、掉多快
        static let sparks = 30
        static let sparkSlow = 40.0
        static let sparkFast = 90.0
        static let sparkFall = 120.0
    }
}
