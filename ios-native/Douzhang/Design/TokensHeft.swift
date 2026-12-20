import CoreGraphics

/// 手感層（12-20）的數字：番茄落桌、最後一段脈動、拖著番茄收下、咕咚、種子、紙條。
/// 曲線在 Tokens.Motion（heft、fly，其餘沿用 change、transition、celebrate）；這裡只有距離、比例、秒數。
/// 都還沒在真機上調過。
extension Tokens {
    enum Heft {
        // MARK: 番茄落桌

        /// 開始不到這麼久（毫秒）出現的那顆才算剛按開始：回前景、從聚焦模式回來不重演
        static let startWindowMs = 1500.0
        /// 從多高掉下來：環直徑的幾成
        static let dropFrom: CGFloat = 0.45
        /// 開始掉到碰到桌面大約多久（秒）：「咚」和那一下震動等這麼久才出
        static let thudDelay = 0.16
        /// 「咚」：最低的那個碰撞音放慢到幾成速、音量是音量軸的幾成（碰撞音的檔本來就很大聲）
        static let thudRate: Float = 0.7
        static let thudVolume = 0.3

        // MARK: 最後一段脈動

        /// 最後一分鐘（短的顆是最後兩成）；一下 1.6 秒、最多大 4%；那一段每 1/60 秒重算一次大小
        static let pulse = PulseRule(
            windowMs: Params.msPerMinute,
            share: 0.2,
            period: 1.6,
            depth: 0.04
        )
        static let pulseRedraw = 1.0 / 60

        // MARK: 有重量的收下

        /// 往下跟八成半；左右、往上越拉越緊，最多 36、24；番茄往下 120 算收下；
        /// 拉過門檻的四成再往下甩，估會到 200 也算
        static let pull = PullRule(
            follow: 0.85,
            side: 36,
            lift: 24,
            pass: 120,
            flickFrom: 0.4,
            flick: 200
        )
        /// 往下拉超過這麼多才出現那句提示：只是碰一下不跳字
        static let hintFrom: CGFloat = 12
        /// 沒過門檻彈回去大約多久（秒）：之後換回收據上原本那顆
        static let settleTime = 0.5
        /// 放手的速度（pt/秒）帶進番茄堆時夾在這之間；放手超過這麼久（秒）才輪到番茄堆就照常掛藤
        static let tossMin = 200.0
        static let tossMax = 1400.0
        static let tossFresh = 1.0

        // MARK: 咕咚

        /// 「咕」是原本的啵，隔這麼久（秒）接「咚」；咚的音量是啵的幾成
        static let gulpGap = 0.09
        static let gulpVolume = 0.22
        /// 落地那顆把多近的擠開（兩顆半徑和的幾倍）、最快推多快（pt/秒）
        static let squeezeReach = 1.6
        static let squeezeSpeed = 170.0

        // MARK: 種子與紙條

        /// 種子多大、歪幾度、描邊多粗；番茄縮到幾成時換成種子
        static let seed = CGSize(width: 15, height: 21)
        static let seedTilt = 18.0
        static let seedLine: CGFloat = 2
        static let seedShrink: CGFloat = 0.12
        /// 紙條多大、摺起來剩幾成高、上面兩條線多長多粗
        static let slip = CGSize(width: 38, height: 30)
        static let slipFold: CGFloat = 0.5
        static let slipLine = CGSize(width: 20, height: 2)
        /// 紙條從主畫面多高的地方出現（由上往下幾成）：半頁收下去時不會被它蓋住
        static let slipFrom: CGFloat = 0.45
        /// 變種子、摺紙條停多久才飛（秒）；飛到角落時縮到幾成
        static let foldTime = 0.28
        static let pocketScale: CGFloat = 0.5
    }
}
