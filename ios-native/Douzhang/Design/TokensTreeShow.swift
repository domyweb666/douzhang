/// 祭典點過之後部落多出來的畫面（12-24，照原型的簡單版：幾個像素的點與線）：顏色、位置、節拍。
/// 長度的單位是格，「離地平線幾格」往上算；幾拍的一拍是 beat 秒。
/// 色碼只寫在這個檔，每色淺色、深色外觀各一個值：深色外觀的天是暗的，鳥與風箏線換成淺色才看得到。
extension Tokens {
    enum TreeShowArt {
        // MARK: 節拍

        /// 一拍多久（秒）：原型是 130 毫秒，跟崇拜的那一拍一樣快
        static let beat = 0.13
        /// 拍數數到這麼多就從頭：數字不會一直變大，一天半才繞一圈
        static let tickLoop = 1_000_000.0
        /// 停著的時候（看不到、減少動態、計時中）固定畫這一拍；外地人與跑的人固定在這一刻（秒）
        static let restTick = 3
        static let restTime = 12.0

        // MARK: 天空

        /// 星星：幾顆、最低離地平線幾格、往上散幾格高、一顆比一顆高幾格（繞回去）
        static let star = TintPair(0xFFFFFF, 0xFFF3C4)
        static let starCount = 9
        static let starLow = 44
        static let starBand = 36
        static let starRise = 11
        /// 每幾拍閃一輪、其中亮幾拍、一顆比一顆晚幾拍
        static let starLoop = 14
        static let starLit = 9
        static let starPhase = 5
        /// 流星：每幾拍一顆、飛幾拍；從寬的幾成、離地平線幾格出發，每拍往左幾格、往下幾格；幾格長
        static let meteorEvery = 60
        static let meteorSteps = 10
        static let meteorShare = 0.75
        static let meteorLift = 86
        static let meteorRun = 5
        static let meteorFall = 2
        static let meteorWide = 3
        /// 極光：離地平線幾格、一段幾格寬幾格高、上下擺幾格、多寬擺一輪
        static let aurora = TintPair(0x8CDCBE, 0x6FE0C0)
        static let auroraOpacity = 0.35
        static let auroraLift = 74
        static let auroraWide = 2
        static let auroraTall = 4
        static let auroraSwing = 3.0
        static let auroraWave = 9.0
        /// 多的那兩朵雲：底離地平線幾格（比原本的雲高，不會疊到太陽與樹）、幾拍飄一格
        static let cloudLifts = [50, 40]
        static let cloudPaces = [3, 5]
        /// 鳥與風箏線。鳥：離地平線幾格、兩隻差幾格、從畫面外幾格飛進來、每 birdSlow 拍飛 birdRun 格、幾拍拍一次翅
        static let bird = TintPair(0x2B2329, 0xD8D2CC)
        static let birdLift = 62
        static let birdGaps = [0, 7]
        static let birdLead = 15
        static let birdRun = 6
        static let birdSlow = 5
        static let birdFlap = 4
        /// 風箏：在寬的幾成、離地平線幾格、一邊幾格、上下飄幾格、飄一輪多久、線幾節
        static let kite = TintPair(0xE8542E, 0xE8542E)
        static let kiteShare = 0.25
        static let kiteLift = 58
        static let kiteSide = 3
        static let kiteBob = 2.0
        static let kiteWave = 5.0
        static let kiteTail = 6
        /// 彩虹：由外到內一圈一色；左邊離畫面幾格、最外圈半徑幾格、腳比地平線高幾格
        static let rainbow = [
            TintPair(0xE8542E, 0xC24626),
            TintPair(0xF29E38, 0xCB842F),
            TintPair(0xFFD95A, 0xF2CC55),
            TintPair(0x8CC25A, 0x73A04A),
            TintPair(0x7CC4E8, 0x67A4C4),
        ]
        static let rainbowOpacity = 0.85
        static let rainbowLeft = 4
        static let rainbowReach = 23
        static let rainbowLift = 4

        // MARK: 整個畫面

        /// 雨：每幾拍下一陣、一陣幾拍、幾條、一條幾格長；起點橫的直的各隔幾格散開，每拍往右、往下幾格
        static let rain = TintPair(0x3E7CB1, 0x8FC4E8)
        static let rainOpacity = 0.6
        static let rainEvery = 90
        static let rainFor = 34
        static let rainCount = 34
        static let rainTall = 3
        static let rainAcross = 17
        static let rainDown = 29
        static let rainRun = 2
        static let rainFall = 7
        /// 花瓣：幾片；散開與飄的算法跟雨一樣，慢很多
        static let petal = TintPair(0xE58BB8, 0xD27AA6)
        static let petalCount = 10
        static let petalAcross = 31
        static let petalDown = 43
        static let petalRun = 1
        static let petalFall = 2

        // MARK: 地上

        /// 小花：幾朵、三色輪流；離地平線至少幾格、底下留幾格不長（營火與村民那一排）
        static let flowers = [
            TintPair(0xFFFFFF, 0xE6E2DC),
            TintPair(0xFFD95A, 0xF2CC55),
            TintPair(0xE58BB8, 0xD27AA6),
        ]
        static let flowerCount = 14
        static let flowerAcross = 37
        static let flowerDown = 23
        static let flowerTop = 8
        static let flowerKeep = 22
        /// 螢火：幾隻；每幾拍閃一輪、亮幾拍、一隻比一隻晚幾拍；最高離底邊幾格、往下散幾格高；左右晃幾格
        static let firefly = TintPair(0xFFD95A, 0xFFE27A)
        static let flyCount = 8
        static let flyLoop = 9
        static let flyLit = 6
        static let flyPhase = 4
        static let flyAcross = 29
        static let flyLow = 28
        static let flyBand = 20
        static let flyRise = 7
        static let flySwing = 3.0
        static let flyWave = 6.0
        static let flyTurn = 9
        /// 火星：每幾拍迸一次、一次幾拍、幾顆、兩顆隔幾格；離地平線幾格、一顆比一顆低幾格、每拍往上幾格；高低分幾層
        static let ember = TintPair(0xF29E38, 0xFFB04A)
        static let emberRows = 3
        static let emberEvery = 26
        static let emberFor = 5
        static let emberCount = 6
        static let emberGap = 9
        static let emberTop = 40
        static let emberDown = 14
        static let emberRise = 2
        /// 旗桿、燈籠的線
        static let pole = TintPair(0x2B2329, 0x1E181C)
        /// 彩旗：一面換一個顏色；第一根在第幾格、每幾格一根；桿子幾格高、插進地面幾格；旗面幾格寬幾格高、幾拍飄一輪
        static let flags = [
            TintPair(0xB8342C, 0x982B25),
            TintPair(0xFFD95A, 0xF2CC55),
            TintPair(0x7CC4E8, 0x67A4C4),
            TintPair(0x8CC25A, 0x73A04A),
        ]
        static let flagFirst = 6
        static let flagEvery = 22
        static let poleTall = 9
        static let poleSink = 2
        static let flagWide = 4
        static let flagTall = 3
        static let flagLoop = 6
        /// 燈籠：兩個顏色輪流亮；第一顆在第幾格、每幾格一顆；線的上緣比地平線高幾格、線幾格長、燈一邊幾格、幾拍閃一輪。
        /// 掛在地平線上面：第一排的房子最高剛好頂到地平線，掛下面會疊在屋頂上
        static let lamps = [
            TintPair(0xFFD95A, 0xF2CC55),
            TintPair(0xF29E38, 0xCB842F),
        ]
        static let lampFirst = 14
        static let lampEvery = 18
        static let lampLift = 5
        static let stringTall = 2
        static let lampSide = 3
        static let lampLoop = 8
        /// 營火變大：火上面多一大一小兩截，兩個顏色輪流；各一邊幾格、幾拍閃一輪
        static let flames = [
            TintPair(0xF29E38, 0xCB842F),
            TintPair(0xFFD95A, 0xF2CC55),
        ]
        static let flameBig = 4
        static let flameSmall = 2
        static let flameLoop = 4

        // MARK: 房子上

        /// 煙：幾拍飄到頂、隔壁的房子晚幾拍；一邊幾格、離圖右邊幾格、比屋頂高幾格、左右晃幾格
        static let smoke = TintPair(0xFFFFFF, 0xD8D2CC)
        static let smokeOpacity = 0.75
        static let smokeLap = 12
        static let smokeGap = 3
        static let smokeSide = 2
        static let smokeInset = 5
        static let smokeLift = 2
        static let smokeSway = 3
        /// 發亮：沿著屋頂的輪廓掛一串小燈，門窗透出光。燈隔幾格一顆、三個顏色輪流；
        /// 一半亮一半暗、幾拍換一次；亮著的往上下左右散一格淡淡的光
        static let glow = TintPair(0xFFD95A, 0xFFE27A)
        static let glowHalo = 0.45
        static let glowLoop = 10
        static let bulbs = [
            TintPair(0xFFD95A, 0xFFE27A),
            TintPair(0xE8542E, 0xF0643E),
            TintPair(0xFFFFFF, 0xFFF3C4),
        ]
        static let bulbFirst = 1
        static let bulbEvery = 3
        /// 燈掛在圖最外面那圈墨線上（煙、星光那些飄在外面的不掛）；門窗裡面是這個字
        static let bulbKey: Character = "k"
        static let paneKey: Character = "n"

        // MARK: 村民

        /// 戰舞：每幾拍跳一陣、一陣幾拍、跳幾格高、幾拍上下一次。歡呼：每幾拍舉手一陣、一陣幾拍
        static let danceEvery = 40
        static let danceFor = 8
        static let danceHop = 1
        static let hopLoop = 4
        static let cheerEvery = 55
        static let cheerFor = 6
        /// 外地人：幾個、走得比村民慢幾成、從第幾種長相開始（鐵匠、書生：早期的部落裡沒有這種人）
        static let visitorCount = 2
        static let visitorPace = 0.6
        static let visitorLook = 2
        /// 跑的人左右來回一趟幾秒
        static let runLap = 17.0

        // MARK: 煙火

        /// 幾朵，各在寬的幾成、一朵一個顏色；第一朵的中心離地平線幾格、後面的一朵比一朵低幾格
        static let bursts = [
            TintPair(0xFFD95A, 0xFFE27A),
            TintPair(0xE8542E, 0xF0643E),
            TintPair(0x7CC4E8, 0x8AD0F0),
        ]
        static let burstShares = [0.25, 0.5, 0.75]
        static let burstLift = 66
        static let burstDrop = 5
        /// 放幾拍（要比一次崇拜短）、每拍往外幾格、後面的一朵比一朵大幾格、一圈幾顆；截圖定格在第幾拍
        static let burstSteps = 16
        static let burstGrow = 1.4
        static let burstStagger = 2.0
        static let burstRays = 12
        static let burstHold = 10

        // MARK: 選地

        /// 選地模式空地的「＋」：金色，比平常的明顯
        static let plant = TintPair(0xE0A100, 0xF2C14E)
        static let plantOpacity = 0.9
    }
}
