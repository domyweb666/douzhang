/// 收下時全村跪拜、村民平常怎麼走、蓋房子一層層疊上去、收下後換頁的銜接（HH，12-26）。
/// 秒數與距離照可玩原型（.vibe/update-feel-1220/HH-收下祭拜/src.html）；原型一格 8 個螢幕像素、
/// 橫的 150 格，這裡的距離都換成場景的格。速度與重力是 150 格寬的值，寬窄不一樣的手機照比例放大，
/// 跑過整個畫面花的時間才會一樣。都還沒在真機上調過。
extension Tokens {
    enum Kneel {
        /// 原型的場景橫的幾格；一個站著的人幾格寬、最寬的那張（額頭貼地）幾格寬
        static let baseCols = 150.0
        static let body = 8
        static let widest = 14

        // MARK: +N 往下掉、碎成光

        /// 按鈕收下的：先往上提幾格、提多久（秒）；拖著放手的直接掉。提起來的那一段落下時多久收回去
        static let tapLift = 2.5
        static let tapWait = 0.12
        static let tapSettle = 0.1
        /// 掉多快（格/秒²）
        static let gravity = 775.0
        /// 在地平線上面幾格碎開；放手的地方已經比那裡低，至少再往下掉幾格（快碰到物資堆就沒有那麼多）
        static let splitLift = 26.0
        static let splitDrop = 5.0
        /// 放手的地方、速度最多算到這麼大（格、格/秒）：壞掉的數字不會讓時間表變無限大
        static let farRow = 10000.0
        static let fastest = 10000.0
        /// 沒有物資：那一顆淡掉多久、多久之後村民才動
        static let fadeTime = 0.2
        static let emptyWait = 0.3

        // MARK: 物資小包

        /// 幾份一包、最多幾包
        static let perParcel = 10
        static let parcelMost = 6
        /// 一包幾格寬、疊上去一層高幾格；最下面那層的腳離場景底邊幾格（在營火後面）
        static let parcelWide = 7
        static let parcelTall = 5
        static let pileFoot = 17
        /// 最上面那一包與碎開的地方至少隔幾格
        static let pileGap = 6
        /// 幾包各怎麼疊：中心離正中間幾格、第幾層
        static let piles: [[ParcelSeat]] = [
            [ParcelSeat(0, 0)],
            [ParcelSeat(-4, 0), ParcelSeat(4, 0)],
            [ParcelSeat(-4, 0), ParcelSeat(4, 0), ParcelSeat(0, 1)],
            [ParcelSeat(-8, 0), ParcelSeat(0, 0), ParcelSeat(8, 0), ParcelSeat(0, 1)],
            [
                ParcelSeat(-8, 0), ParcelSeat(0, 0), ParcelSeat(8, 0),
                ParcelSeat(-4, 1), ParcelSeat(4, 1),
            ],
            [
                ParcelSeat(-8, 0), ParcelSeat(0, 0), ParcelSeat(8, 0),
                ParcelSeat(-4, 1), ParcelSeat(4, 1), ParcelSeat(0, 2),
            ],
        ]
        /// 一包隔多久掉一包；碎開時已經有多快（格/秒）
        static let parcelGap = 0.075
        static let parcelSpeed = 37.5
        /// 落地壓扁一格多久；數字往上跳一格多久
        static let squashTime = 0.07
        static let hopTime = 0.05
        /// 第一包落地整個場景往下震幾點、多久，再往回幾點、到什麼時候停
        static let shakeDown = 2.0
        static let shakeBack = -1.0
        static let shakeHalf = 0.05
        static let shakeTime = 0.1
        /// 拜完幾秒開始跳進地窖鈕、一包隔多久、跳多久、弧線多高；跳之前先蹲多久
        static let storeWait = 0.05
        static let storeGap = 0.1
        static let storeTime = 0.36
        static let storeRise = 17.0
        static let storeFlat = 0.4
        static let storeCrouch = 0.09
        /// 地窖鈕的字在場景底邊下面幾格：小包跳到那裡，過了土層的上緣就看不到
        static let storeSink = 10.0

        // MARK: 位子

        /// 跪的位子：左邊第一個、右邊第一個的左邊離正中間幾格；一個隔一個最多幾格；離畫面邊至少幾格
        static let leftSeat = 21
        static let rightSeat = 13
        static let seatGap = 14
        static let seatEdge = 1
        /// 只有一個人：站在正中間左邊幾格以左就跪左邊
        static let fireHalf = 4.0

        // MARK: 嚇一跳、跑過來

        /// 碎開的那一刻起：多久跳起來、跳到幾時、落下來的那一格到幾時；跳幾格
        static let startleAt = 0.05
        static let startleTop = 0.14
        static let startleEnd = 0.18
        static let startleHigh = 2
        /// 多久才轉身跑；近的先跑，一個隔一個多久；再各自多等 0 到這麼久
        static let turnWait = 0.16
        static let turnGap = 0.05
        static let turnJitter = 0.1
        /// 前後跟著跑的：後面那個至少晚前面的這麼久
        static let tailGap = 0.04
        /// 跑多快（格/秒）、幾秒加到全速、一步多久；不到幾格的不用跑，走過去
        static let runSpeed = 52.0
        static let runRamp = 0.32
        static let runStep = 0.085
        static let runLeast = 2.0
        /// 到了之後站多久、俯身到什麼時候才跪好
        static let standTime = 0.09
        static let settleTime = 0.2

        // MARK: 三拜

        /// 有物資拜幾下、領完了拜幾下
        static let bows = 3
        static let bowsEmpty = 1
        /// 一拜多久；一拜裡面：跪直到幾秒、舉手到幾秒、俯身到幾秒，額頭貼地停多久、起來俯身多久
        static let bowBeat = 1.3
        static let kneelEnd = 0.06
        static let praiseEnd = 0.43
        static let leanEnd = 0.55
        static let downTime = 0.5
        static let downLast = 1.55
        static let riseTime = 0.13
        /// 從中間往外一個慢一個多久；再各自多慢 0 到這麼久
        static let lagStep = 0.07
        static let lagJitter = 0.05
        /// 物資都落地之後多久、幾成的人到了之後多久開始拜；晚到的到了至少這麼久才跟下一拜
        static let fullWait = 0.3
        static let crowdShare = 0.85
        static let crowdWait = 0.32
        static let catchUp = 0.25
        /// 最後一拜起來多久開始收
        static let riseWait = 0.45

        // MARK: 走回去

        /// 中間往外一個比一個晚起身，晚的倍數
        static let leaveLag = 1.6
        /// 起身站多久、什麼時候開始走；單數的人這中間舉手跳一下
        static let leaveStand = 0.22
        static let leaveWalk = 0.5
        static let leaveHopFrom = 0.3
        static let leaveHopInto = 0.4
        /// 走多快（格/秒）、一步多久。要比平常走路最快的時候快，才追得上自己本來該在的地方
        static let backSpeed = 11.0
        static let backStep = 0.13
        /// 找「全部走回去了」的時候一次看多久、最多看多久
        static let backScan = 0.1
        static let backMost = 60.0

        // MARK: 光

        /// 亮起來、暗下去多久；平常、額頭貼地各亮幾成，額頭貼地亮多久；沒有物資時打幾折
        static let lightIn = 0.35
        static let lightOut = 0.7
        static let lightUsual = 0.78
        static let lightBow = 0.5
        static let lightEmpty = 0.55

        // MARK: 減少動態、提早收掉

        /// 減少動態：原地跪著低頭幾秒
        static let stillTime = 1.0
        /// 又開始計時：光暗掉多久；落了地的小包一個隔一個多久收走
        static let cutFade = 0.2
        static let cutGap = 0.04
    }

    /// 平常走路：在原本來回走的算法上，讓時間忽快忽慢（慢到幾乎停下來就站著看你），步子各走各的
    enum Stroll {
        /// 時間前後挪幾秒、一輪幾秒、每個人錯開多少。挪的秒數要小於一輪除以 2π，才不會倒退走
        static let ebb = 1.95
        static let ebbLap = 12.5
        static let ebbPhase = 2.1
        /// 看前後各幾秒走了橫的幾成來決定朝哪邊；不到這麼多就是停著
        static let look = 0.35
        static let restShare = 0.0032
        /// 幾秒換一次腳；每個人錯開幾拍（一拍是 footBeat）
        static let footBeat = 0.24
        static let footPhase = 0.37
        /// 待機、休息、鈴響多久重畫一次（秒）：身體每走一格就換位置，才不會頓。
        /// 計時中照舊 TribeArt.walkBeat，省電（PixelStroll.gap）
        static let redraw = 0.12
        /// 鈴響時等你收下：一秒跳幾下、每個人錯開多少；一輪裡舉手到幾成、哪一段離地
        static let cheerRate = 1.25
        static let cheerRaise = 0.62
        static let cheerHopFrom = 0.1
        static let cheerHopInto = 0.3
        /// 把編號打散成 0 到 1 用的（黃金比例的小數）
        static let scatter = 0.6180339887498949
    }
}

/// 一包疊在哪：中心離正中間幾格、第幾層（0 是最下面）
struct ParcelSeat: Equatable {
    let offset: Int
    let level: Int

    init(_ offset: Int, _ level: Int) {
        self.offset = offset
        self.level = level
    }
}
