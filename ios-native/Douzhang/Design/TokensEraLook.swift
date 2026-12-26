/// 換時代的距離、顆數、顏色。距離是場景的格（PixelFieldGrid.unit），震與跳的是螢幕的點。
/// 什麼時候發生在 TokensEra.swift。
extension Tokens.Era {
    // MARK: 營火、地面震

    /// 火苗：在平常那一團後面多疊幾團，各往上幾格；左右錯開幾格（單數拍加倍）。竄到幾成才疊
    static let flameLifts = [3.0, 7.0, 3.0]
    static let flameAside = 1
    static let flameLeast = 0.2
    /// 多出來的火星最多幾顆、一秒飄幾輪、一顆差幾輪、再打散幾輪
    static let emberMore = 16.0
    static let emberRate = 1.25
    static let emberGap = 0.36
    static let emberJitter = 0.3
    /// 火星從火腳上面幾格飄多高、左右晃幾格；竄高時各再多多少
    static let emberRise = 11.0
    static let emberRiseMore = 34.0
    static let emberSway = 2.2
    static let emberSwayMore = 5.0
    /// 腳邊一圈光：半寬幾格、上下各幾格、多扁、多濃
    static let glowHalf = 30.0
    static let glowRows = 4
    static let glowFlat = 4.6
    static let glowFade = 0.4
    static let glow = TintPair(0xFFF2B0, 0xE8D488)
    /// 村民嚇一跳：離地幾格
    static let startleHigh = 2
    /// 地面微微震幾點；最大的一座落定往下幾點、往回幾點、再往下幾點
    static let rumble = 1.0
    static let quake = [3.0, -2.0, 1.0]

    // MARK: 擴散的圈

    /// 圈的中心在營火腳上面幾格
    static let waveLift = 4
    /// 150 格寬時最後擴到幾格（寬窄照比例，一定蓋得到最遠的角落）
    static let waveReach = 300.0
    /// 遮罩一段幾格高；邊邊參差最多差幾格（一半往外、一半往內）
    static let waveBand = 2
    static let waveRough = 5.0
    /// 邊上那圈亮的幾格粗、畫到最後半徑的幾成
    static let rimWide = 2.4
    static let rimUntil = 290.0 / 300
    static let rim = TintPair(0xFFF2B0, 0xE8D488)
    /// 房子換排時往上跳幾格；閃白的顏色
    static let hopHigh = 3.0
    static let flash = TintPair(0xFFF6E0, 0xFFF6E0)
    /// 地翻開那一下整塊閃多濃
    static let patchFade = 0.85

    // MARK: 灰

    /// 牆一塊幾顆、遠處一樣幾顆、最大的一座幾顆（往兩邊再多開幾格）
    static let wallDust = 3
    static let farDust = 6
    static let bigDust = 14
    static let bigReach = 3.0
    /// 右下角換好、地翻開各幾顆、往兩邊開幾格；地翻開的在腳上面幾格
    static let cornerDust = 7
    static let cornerReach = 6.0
    static let rowDust = 5
    static let rowReach = 5.0
    static let rowDustLift = 3.0
    /// 一陣灰最高揚到幾格：地平線那一層至少鋪這麼高
    static let dustRoom = 8
    /// 每一陣灰的編號從幾號起，長得才不會一樣
    static let wallSeed = 5
    static let farSeed = 90
    static let cornerSeed = 71
    static let rowSeed = 30

    // MARK: 遠處的東西照什麼順序冒出來

    /// 第幾個（PixelDecor.far 的先後）先冒，最後一個就是最大的那座。先後照原型；
    /// 疊在誰前面還是照 far 畫，冒完才會跟平常一樣
    static let farOrder: [TribeEra: [Int]] = [
        .stone: [0, 1, 2, 3],
        .farming: [0, 1, 2],
        .bronze: [0, 1, 2, 3],
        .iron: [1, 4, 2, 3, 0],
        .city: [1, 2, 4, 0, 5, 3],
    ]

    // MARK: 歡呼、煙火、布條

    /// 舉手跳幾格高
    static let cheerHigh = 3.0
    /// 三發各在正中間往旁邊幾格（150 格寬的值）、炸在地平線上面幾格；從地平線上面幾格升空
    static let fireAside = [-59.0, 59.0, 0.0]
    static let fireLift = [26.0, 32.0, 20.0]
    static let fireFrom = 10.0
    /// 升空拖的那一條：幾段、一段幾格高、一段淡多少
    static let trailSteps = 4
    static let trailTall = 2
    static let trailFade = 0.25
    /// 炸開兩圈：各幾顆、散到幾格；最後往下掉幾格；一閃一閃時亮的、暗的那一下
    static let outerDots = 18
    static let outerReach = 20.0
    static let coreDots = 10
    static let coreReach = 11.0
    static let fireDrop = 12.0
    static let flickerOn = 0.9
    static let flickerOff = 0.15
    /// 升空的那一條、三發外圈、裡面那一圈的顏色（夜裡的天也看得到，深淺色同一個）
    static let trail = TintPair(0xFFE38A, 0xFFE38A)
    static let bursts = [
        TintPair(0xFFD95A, 0xFFD95A),
        TintPair(0xE99BC0, 0xE99BC0),
        TintPair(0x84B95B, 0x84B95B),
    ]
    static let core = TintPair(0xFFF6E0, 0xFFF6E0)
    /// 左上牌子換字時往上跳幾點
    static let plateHop = 3.0
}
