/// 換時代那 6.4 秒（II 動畫第二批的丙）的時刻：舊的一排沉進地裡、新的顏色從營火往外擴、
/// 新的一排立起來、最大的一座落定、多開的地翻開、全村歡呼。
/// 秒數都從跪拜收尾那一刻（PixelKneelPlan.rises）起算，照可玩原型
/// （.vibe/update-feel-1220/II-動畫第二批/src.html 的 B）。距離、顆數、顏色在 TokensEraLook.swift。
/// 都還沒在真機上調過。
extension Tokens {
    enum Era {
        // MARK: 營火、地面震

        /// 營火多久竄到最高；新的顏色擴散之後多久開始收、收多久
        static let flareIn = 0.3
        static let flareHold = 0.5
        static let flareOut = 0.8
        /// 村民幾秒嚇一跳、中間往外一個晚多久；跳起來那一下、跳到最高、落下來各到幾秒
        static let startleAt = 0.1
        static let startleGap = 0.05
        static let startleRise = 0.05
        static let startleTop = 0.14
        static let startleEnd = 0.18
        /// 地面微微震：從幾秒到幾秒、多久換一次方向
        static let rumbleAt = 0.05
        static let rumbleEnd = 1.0
        static let rumbleBeat = 0.05

        // MARK: 舊的一排沉下去

        /// 幾秒開始、最外面的晚多久；牆一塊沉多久。遠處的東西晚一點才沉、沉多久
        static let sinkAt = 0.45
        static let sinkSpread = 0.35
        static let sinkTime = 0.24
        static let sinkFarWait = 0.05
        static let sinkFarTime = 0.3
        /// 右下角那樣東西：開始沉之後多久收掉；最大的一座開始落定之後多久換成新的
        static let cornerGone = 0.3
        static let cornerBack = 0.3

        // MARK: 新的顏色從營火往外擴

        /// 幾秒開始、擴多久；半徑照走了幾成的幾次方長（一開始慢、越來越快）
        static let waveAt = 0.85
        static let waveTime = 1.35
        static let wavePower = 1.7
        /// 圈到的時候：村民、房子各閃白多久
        static let folkFlash = 0.09
        static let houseFlash = 0.07
        /// 排數變了的那一排：跳到新位置多久、到什麼時候壓扁彈回來（都從圈到算起）；
        /// 原本畫面上沒有的那一排淡入多久
        static let hopTime = 0.32
        static let hopSquashEnd = 0.4
        static let rowFade = 0.2

        // MARK: 新的一排立起來

        /// 牆幾秒開始、最外面的晚多久、一塊立多久
        static let wallAt = 1.75
        static let wallSpread = 0.75
        static let wallTime = 0.2
        /// 遠處的東西幾秒開始、一樣隔一樣多久、一樣冒多久；落定壓扁多久
        static let farAt = 2.45
        static let farGap = 0.13
        static let farTime = 0.2
        static let farSquash = 0.08
        /// 最大的一座幾秒開始、冒多久、落定閃白（同時壓扁）多久
        static let bigAt = 3.15
        static let bigTime = 0.26
        static let bigFlash = 0.09
        /// 冒到幾成的時候腳邊揚灰
        static let dustShare = 0.7
        /// 最大的一座落定，整個場景往下震：三段各到幾秒
        static let quakeDown = 0.05
        static let quakeUp = 0.09
        static let quakeEnd = 0.13

        // MARK: 地翻開、歡呼、煙火、布條

        /// 多開的那排幾秒開始翻、從中間往外一塊晚多久；閃白多久、「＋」金色多久
        static let rowAt = 3.4
        static let rowGap = 0.16
        static let rowFlash = 0.12
        static let rowGold = 1.6
        /// 全村舉手跳：幾秒開始、中間往外一個晚多久、一下多久、離地佔幾成
        static let cheerAt = 3.45
        static let cheerGap = 0.09
        static let cheerLap = 0.46
        static let cheerAir = 0.55
        /// 幾秒開始走回平常的地方
        static let walkAt = 6.0
        /// 煙火：三發各幾秒升空、升多久、炸開多久；幾成之前是大顆的、幾成之後一閃一閃、一下多久
        static let fireAt = [3.55, 4.05, 4.6]
        static let fireRise = 0.28
        static let fireBurst = 0.95
        static let fireBig = 0.25
        static let fireLate = 0.65
        static let fireFlicker = 0.05
        /// 布條幾秒開始展開、展多久；幾秒開始收、收多久
        static let flagAt = 3.4
        static let flagIn = 0.32
        static let flagEnd = 5.9
        static let flagOut = 0.25
        /// 左上牌子換字時往上跳多久
        static let plateTime = 0.07
        /// 一層停下來時，畫的是下一次開始動的前多久
        static let restSlack = 0.02
        /// 場景挪動的那一刻：計時早醒也至少算到它之後多久
        static let shakeSlack = 0.001

        // MARK: 聲音

        /// 牆立起來響幾下（平均分在 wallSpread 裡）、第一塊動了之後多久響
        static let wallKnocks = 7
        static let wallKnockLag = 0.12
        /// 遠處一樣冒出來之後多久響；最大的一座多久響（剛好快落定）
        static let farKnockLag = 0.2
        static let bigKnockLag = 0.24
        /// 地翻開一欄響一下，隔多久
        static let rowTick = 0.08
        /// 各多大聲（按開始那一聲的幾倍）：地面震、牆、遠處的、最大的一座、布條、地翻開、煙火
        static let rumbleLoud = 0.5
        static let wallLoud = 0.3
        static let farLoud = 0.35
        static let bigLoud = 1.0
        static let flagLoud = 0.5
        static let rowLoud = 0.15
        static let popLoud = 0.2

        // MARK: 減少動態

        /// 布條直接出現、停多久直接收
        static let stillTime = 2.5
    }
}
