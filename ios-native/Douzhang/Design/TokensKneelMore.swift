extension Tokens.Kneel {
    /// 物資落地的聲音：後一包是前一包的幾成大聲
    static let knockFade = 0.85
}

/// 蓋房子一層層疊上去、村民跑去拜、收下後換頁的銜接。收下時跪拜與平常走路的在 TokensKneel.swift。
extension Tokens {
    enum Layers {
        /// 空地那個「＋」先閃多久、一下多久
        static let blinkTime = 0.2
        static let blinkStep = 0.05
        /// 整棟分幾層、一層多久；新的一層離地一格到幾成。
        /// 原型 0.14 是 0.027 秒，地面 1/30 秒才畫一次會跳過去，拉長到一定畫得到一格
        static let steps = 6
        static let stepTime = 1.15 / 6
        static let airShare = 0.18
        /// 架子比蓋到的地方高幾格、最多比整棟高幾格；橫的那一條離頂幾格；蓋滿之後多久倒完
        static let postLift = 4
        static let postOver = 3
        static let barDrop = 2
        static let fallTime = 0.27
        /// 蓋好壓扁一格多久、閃白多久
        static let squashTime = 0.07
        static let flashTime = 0.06
        /// 半頁收起來要一段時間：等它讓開才開始疊
        static let sheetWait = 0.35
        /// 蓋好之後村民輪流跳：一個晚一個多久、一共多久、一下多久、跳幾格
        static let cheerGap = 0.06
        static let cheerTime = 1.1
        static let cheerLap = 0.36
        static let cheerHigh = 2.4
    }

    /// 送物資時村民跑到那塊地下面拜（排法與次數沿用 TribeArt 的 riteGap、riteBows、riteTime）
    enum Visit {
        /// 拜的訊號留多久（秒）就收掉：要比最久的那一次拜（PixelVisitPlan.ends）久，測試會查
        static let keep = 30.0
        /// 看到之後多久才跑；全部到了再等多久開始拜
        static let wait = 0.1
        static let settle = 0.12
    }

    /// 收下之後從鈴響的樣子換成休息的樣子
    enum Turn {
        /// 太陽從弧線終點升到時間旁邊：幾秒開始、走多久
        static let sunWait = 0.05
        static let sunTime = 1.1
        /// 弧線從左邊一顆一顆收掉，一共多久
        static let arcTime = 0.45
        /// 雲淡入：幾秒開始、多久
        static let cloudWait = 0.3
        static let cloudTime = 0.5
        /// 鈴響的字淡掉多久、「今天」那條同時往下掉幾點；休息的字幾秒開始淡入、多久
        static let bellTime = 0.16
        static let todayDrop = 10.0
        static let restWait = 0.32
        static let restTime = 0.18
        /// 物資條從上面滑下來：幾秒開始、多久、滑幾點、一次動幾點
        static let stockWait = 0.12
        static let stockTime = 0.2
        static let stockRise = 12.0
        static let stockStep = 1.0
        /// 土層上鈴響那幾顆鈕幾秒淡掉（底下一開始就是新的鈕）
        static let deckTime = 0.22
        /// 淡入的字與鈕最少這麼淡：0 的時候點不到，讀屏也念不到
        static let faintest = 0.02
        /// 整段幾秒：太陽最後到
        static let over = sunWait + sunTime
        /// 小包跳進去時地窖鈕往下壓幾點、多久
        static let cellarDip = 3.0
        static let cellarTime = 0.07
    }
}
