/// 按開始：太陽下山、天色先暗一下，再從左邊升起來，村民停下來看日出（II 第二批甲）。
/// 秒數照可玩原型（.vibe/update-feel-1220/II-動畫第二批/src.html 的 A），從按下算起；
/// 距離是場景的格，寫「點」的才是點。都還沒在真機上調過。
extension Tokens {
    enum Sunup {
        // MARK: 前面的字與鈕

        /// 待機的字、物資條淡掉多久；物資條往上收幾點、一次動幾點
        static let wordsTime = 0.16
        static let stockRise = 12.0
        static let stockStep = 3.0
        /// 計時中的字：幾秒開始淡入、多久
        static let runWait = 0.1
        static let runTime = 0.18
        /// 土層上待機那幾顆鈕多久淡掉（底下一開始就是新的鈕）
        static let deckTime = 0.22

        // MARK: 太陽、雲、弧線

        static let cloudTime = 0.25
        /// 太陽從大時間右邊沉下去：幾秒開始、多久、往右偏幾點
        static let fallWait = 0.02
        static let fallTime = 0.5
        static let fallShift = 6.0
        /// 躲在地平線下時，太陽的上緣比地平線低幾格
        static let sunSink = 2
        /// 弧線的點從左到右冒出來：幾秒開始、多久；剛冒的幾顆是亮的、比平常大幾格
        static let arcWait = 0.5
        static let arcTime = 0.6
        static let arcHotSpan = 1.4
        static let arcHotGrow = 1
        /// 太陽從左邊升起來：幾秒開始、多久；走到幾成時衝到最高、超過多少倍，剩下的落回來
        static let riseWait = 0.72
        static let riseTime = 0.62
        static let risePeak = 0.75
        static let riseOver = 1.04

        // MARK: 天色

        /// 變暮色：幾秒開始、多久、分幾階；暮色變清晨也是
        static let duskWait = 0.05
        static let duskTime = 0.5
        static let duskSteps = 12.0
        static let dawnWait = 0.55
        static let dawnTime = 0.75
        static let dawnSteps = 14.0
        /// 暮色＝清晨色混幾成這個顏色。深色模式兩個都比清晨色暗：天色只能先變暗，不能亮一下
        static let duskShare = 0.42
        static let duskHazeShare = 0.45
        static let dusk = TintPair(0x6B4F7C, 0x24142C)
        static let duskHaze = TintPair(0xC9744E, 0x42261E)

        // MARK: 升起時地平線上的暖色、太陽探頭的光芒

        /// 幾條；最下面那條多寬、一條短多少；上緣離地平線幾格、一條高多少、多厚；多濃、一條淡多少；
        /// 比太陽早收掉的倍數
        static let bands = 4
        static let bandWide = 26
        static let bandLess = 5
        static let bandLift = 3
        static let bandGap = 2
        static let bandTall = 2
        static let bandFade = 0.5
        static let bandFadeStep = 0.1
        static let bandRush = 1.1
        static let band = TintPair(0xFFE3A0, 0xB07A48)
        /// 太陽走到幾成（時間的）開始、多久、幾顆、離太陽中間幾格往外散幾格、轉一點點角度
        static let rayFrom = 0.62
        static let rayTime = 0.42
        static let rays = 8
        static let rayNear = 7.0
        static let rayGrow = 4.0
        static let rayTurn = 0.2
        static let ray = TintPair(0xFFD95A, 0xF2D27A)
        static let arcHot = TintPair(0xFFE38A, 0xF2D27A)

        // MARK: 村民看日出

        /// 第一個幾秒停下來、一個晚一個多久；幾秒看完、一個晚一個多久
        static let lookWait = 0.35
        static let lookGap = 0.05
        static let quitWait = 1.55
        static let quitGap = 0.06

        /// 天空幾秒之後不再變：光芒最後散完
        static let over = riseWait + riseTime * rayFrom + rayTime
        /// 截圖走查定格的三個時刻：雲淡到一半；太陽快沉完、弧線的點快冒完而太陽剛升
        static let poseFade = 0.12
        static let poseFall = 0.45
        static let poseRise = 0.95
    }
}
