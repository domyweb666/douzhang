import CoreGraphics

/// 迷霧地圖上的一種顏色。實際的色碼在 Tokens.Land.dyes。
enum LandDye: CaseIterable, Sendable {
    /// 四種地面：底色、小點
    case meadow, meadowSpeck, forest, forestSpeck, mountain, mountainSpeck
    /// 河：岸、水、反光
    case bank, water, shine
    /// 腳印、小白花
    case track, petal
    /// 霧：走過的旁邊、更裡面、還不能去，各有底色與一團一團的淡色；霧裡的剪影
    case mist, mistPuff, deep, deepPuff, cloud, cloudPuff, ghost
    /// 動靜
    case smoke, smokeThin, tune, shadow
    /// 光點、影子的眼睛、花心、目標的框與虛線
    case gold
}

/// 一格裡的一小塊：從那格的左上角算，單位是地圖的像素（一格 24×24）。
struct LandBox: Equatable, Sendable {
    var x: Int
    var y: Int
    var wide: Int
    var tall: Int

    init(_ x: Int, _ y: Int, _ wide: Int, _ tall: Int) {
        self.x = x
        self.y = y
        self.wide = wide
        self.tall = tall
    }
}

/// 一格霧裡幾團淡色、左上角在哪個範圍裡抽、一團長什麼樣。
struct LandPuffs: Equatable, Sendable {
    var count: Int
    var room: LandBox
    var shape: [LandBox]
}

/// 迷霧地圖的顏色、大小、快慢。淺色照原型（多米點頭的那一版），深色是另外訂的。
extension Tokens {
    enum Land {
        // MARK: 大小與快慢

        /// 一格在畫面上幾點、裡面幾個像素。48 除以 24 是整數，兩倍、三倍的螢幕都不會糊
        static let cell: CGFloat = 48
        static let side = 24
        /// 會動的那一層幾秒換一格畫面
        static let beat = 1.0 / 8
        /// 營火、水光、村民換腳：幾格畫面動一次
        static let slow = 4
        /// 畫面的編號數到這裡從頭來（上面每一種循環都整除，接得起來）
        static let frameLap = 5040
        /// 地面的圖最多留幾張
        static let plateMost = 6
        /// 一次最多畫幾格寬、幾格高：給了壞的數字也不會要一大塊記憶體
        static let mostCells = 64
        /// 一樣東西最寬、最高幾個像素
        static let thingWide = 16
        static let thingTall = 12

        // MARK: 顏色

        static let dyes: [LandDye: TintPair] = [
            .meadow: TintPair(0xA3CF78, 0x5A7A45),
            .meadowSpeck: TintPair(0x8FBF66, 0x4E6C3B),
            .forest: TintPair(0x7FB25A, 0x3F6236),
            .forestSpeck: TintPair(0x6DA04B, 0x35552D),
            .mountain: TintPair(0xCDBF9F, 0x7D725C),
            .mountainSpeck: TintPair(0xB8A987, 0x6C624E),
            .bank: TintPair(0xD9C08A, 0x8C7A55),
            .water: TintPair(0x7CC4E8, 0x3D7594),
            .shine: TintPair(0xC5E6F6, 0x74A9C2),
            .track: TintPair(0x4F4034, 0x241C18),
            .petal: TintPair(0xFFFFFF, 0xD8D4CC),
            .mist: TintPair(0x6D6079, 0x352E41),
            .mistPuff: TintPair(0x7D7089, 0x423A50),
            .deep: TintPair(0x51465C, 0x251F2E),
            .deepPuff: TintPair(0x5D5169, 0x2E2739),
            .cloud: TintPair(0x372E41, 0x17131D),
            .cloudPuff: TintPair(0x42384D, 0x1F1A27),
            .ghost: TintPair(0x9488A0, 0x5D536C),
            .smoke: TintPair(0xE6DFE6, 0xC4BCC8),
            .smokeThin: TintPair(0xB9AEBF, 0x8B8196),
            .tune: TintPair(0xD9C4FF, 0xB9A3E0),
            .shadow: TintPair(0x2F2738, 0x100C15),
            .gold: TintPair(0xFFD95A, 0xF2CC55),
        ]

        // MARK: 地面

        /// 地上的小點：幾個、多大、左上角在 0 到幾之間
        static let speckCount = 7
        static let speck = LandBox(0, 0, 2, 1)
        static let speckRoom = 22
        /// 岸、水各離格子邊幾個像素
        static let bankInset = 4
        static let waterInset = 6
        /// 水面兩道反光；左右各晃幾個像素
        static let shines = [LandBox(8, 10, 4, 1), LandBox(12, 15, 3, 1)]
        /// 一排腳印幾個、前後隔幾個像素、左右腳各偏幾個像素、一個多寬多長
        static let printCount = 4
        static let printStep = 5
        static let printSway = 2
        static let printWide = 2
        static let printLong = 3
        /// 小白花幾朵、花心在哪個範圍（x、y 是起點，寬、高是隨機的範圍）
        static let flowerCount = 4
        static let flowers = LandBox(3, 4, 17, 15)

        // MARK: 站在哪（從格子左上角算：左右的中間、腳）

        static let thingSpot = LandSpot(x: 12, y: 20)
        static let homeTent = LandSpot(x: 7, y: 12)
        static let homeFire = LandSpot(x: 16, y: 22)
        static let homeFlag = LandSpot(x: 17, y: 11)
        static let goalFlag = LandSpot(x: 13, y: 17)
        static let frontTree = LandSpot(x: 16, y: 22)
        static let backTree = LandSpot(x: 7, y: 17)
        static let peak = LandSpot(x: 12, y: 19)
        static let rock = LandSpot(x: 12, y: 18)
        /// 這麼多成的森林格前面那棵是松樹、山上的格是山（其他是闊葉樹、石頭）
        static let pineShare = 0.5
        static let peakShare = 0.6
        /// 霧裡的兩棵樹
        static let ghostTrees = [LandSpot(x: 8, y: 19), LandSpot(x: 17, y: 21)]
        /// 村民圍著家站，從家那格的左上角算。站不下的不畫
        static let folkSpots = [
            LandSpot(x: 1, y: 23),
            LandSpot(x: 23, y: 23),
            LandSpot(x: -7, y: 20),
            LandSpot(x: 31, y: 20),
            LandSpot(x: 8, y: 27),
            LandSpot(x: 16, y: 28),
            LandSpot(x: 38, y: 25),
        ]

        // MARK: 霧

        /// 一格裡幾團淡色；一團是橫直兩塊疊起來，圓角才看得出來
        static let puffs = LandPuffs(
            count: 4,
            room: LandBox(0, 0, 16, 18),
            shape: [LandBox(1, 0, 6, 4), LandBox(0, 1, 8, 2)]
        )
        static let cloudPuffs = LandPuffs(
            count: 3,
            room: LandBox(0, 0, 14, 18),
            shape: [LandBox(1, 0, 8, 4), LandBox(0, 1, 10, 2)]
        )
        /// 霧裡看得出來是哪種地形：河的水紋、草
        static let ghostRiver = [LandBox(4, 9, 7, 1), LandBox(10, 12, 9, 1), LandBox(5, 15, 8, 1)]
        static let ghostGrass = [
            LandBox(6, 15, 1, 3), LandBox(8, 14, 1, 4),
            LandBox(15, 10, 1, 3), LandBox(17, 9, 1, 4),
        ]
        /// 霧飄到走過的格子邊上：一截多寬、最多伸進來幾個像素。霧也是這麼大一塊一塊散掉的
        static let curlWide = 3
        static let curlMost = 4

        // MARK: 動靜

        /// 煙：三團，一團升到頂要這麼多格畫面，兩團差這麼多；從哪裡冒出來；升到幾成變淡
        static let smokeCount = 3
        static let smokeLap = 30
        static let smokeGap = 10
        static let smokeFoot = LandSpot(x: 11, y: 18)
        static let smokeFade = 20
        /// 光點幾顆、亮滅一輪幾格畫面、亮著幾格、錯開幾格、在哪個範圍
        static let glowCount = 5
        static let glowLap = 12
        static let glowOn = 8
        static let glowRoom = LandBox(5, 5, 14, 13)
        /// 兩個音符：一個的樣子、第一個在哪、第二個往右往上幾個像素、上下跳幾個像素
        static let tuneCount = 2
        static let tuneShape = [
            LandBox(0, 0, 1, 6), LandBox(-2, 5, 3, 2), LandBox(1, 0, 2, 1), LandBox(3, 1, 1, 2),
        ]
        static let tuneSpot = LandSpot(x: 6, y: 10)
        static let tuneStep = LandSpot(x: 8, y: -2)
        static let tuneHop = 3
        /// 影子：由上往下越來越寬；兩隻眼睛，一輪裡最後幾格閉著
        static let shadowShape = [
            LandBox(9, 4, 5, 15), LandBox(7, 5, 9, 14), LandBox(6, 6, 11, 13),
            LandBox(5, 7, 13, 12), LandBox(4, 9, 15, 10), LandBox(3, 11, 17, 8),
            LandBox(2, 14, 19, 5),
        ]
        static let shadowEyes = [LandBox(8, 10, 2, 2), LandBox(13, 10, 2, 2)]
        static let blinkLap = 28
        static let blinkOpen = 24

        // MARK: 客人說有東西的、手上配得上的

        /// 亮著的格子上面那塊牌子、牌子上的驚嘆號
        static let litPlate = LandBox(7, 1, 10, 10)
        static let litShape = [LandBox(11, 2, 2, 5), LandBox(11, 8, 2, 2)]
        /// 小「＋」與外面那圈深色：格子的右上角，不壓到動靜
        static let fitShape = [LandBox(18, 4, 5, 1), LandBox(20, 2, 1, 5)]
        static let fitEdge = [LandBox(17, 3, 7, 3), LandBox(19, 1, 3, 7)]

        // MARK: 目標

        /// 框是會轉的虛線：一段幾個像素、其中畫幾個
        static let ringLap = 6
        static let ringOn = 4
        /// 從下一格連到目標的點：一格分幾個、一個多大
        static let dotsPerCell = 3
        static let dotSide = 2
    }
}
