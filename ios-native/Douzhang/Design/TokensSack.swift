/// 開包（KK）的節奏、光、碎片。數字照多米玩過的原型（JJ-科技樹改法/開包原型/src.html 的
/// timeline、TIER、drawFx、render）。長度的單位：場景的格；寫 pt 的是點；寫 Ms 的是毫秒。
/// 顏色淺深色同一組：場景本來就照時代畫，光與暗掉的天不跟系統深淺色。
extension Tokens {
    enum Sack {
        // MARK: 祭拜跟著等級分輕重

        /// C、B、A、S 各拜幾下；沒有包的趟照舊 Kneel.bows
        static let bows = [1, 2, 3, 3]

        // MARK: 時間表（毫秒，從按下「收下」起算）

        /// 包拋到畫面中間、落地壓扁一格多久
        static let tossMs = 300
        static let squashMs = 60
        /// 每一級光停多久：越後面越久
        static let tierMs = [260, 300, 340, 380]
        /// 字母蓋下來、蓋到之後停多久、縮回面板多久
        static let stampMs = 100
        static let stayMs = 220
        static let shrinkMs = 200
        /// 保底那一行數多久；隔多久換多帶的那一行、數多久
        static let baseMs = 360
        static let rowGapMs = 60
        static let extraMs = 260
        /// 稀有的東西：隔多久開始、每一張閃多久（最後三張慢下來）、亮相停多久、飛進面板多久
        static let rareGapMs = 120
        static let spinMs = [67, 67, 67, 67, 67, 67, 67, 100, 140, 200]
        static let showMs = 420
        static let flyMs = 220
        /// 最後一樣到位之後多久算結束
        static let tailMs = 120

        // MARK: 收掉（秒）

        /// 面板自己收之前停多久：平常、有稀有的東西
        static let restTime = 2.5
        static let restRare = 4.0
        /// 面板淡掉、減少動態整張淡入
        static let fadeTime = 0.2
        static let stillTime = 0.3

        // MARK: 聲音

        /// 落地的咚、四級光的啵各幾成音量
        static let thudLoud = 0.4
        static let popLoud = [0.35, 0.5, 0.65, 0.8]
        /// 物資條數數字時多久換一次值（秒）
        static let countBeat = 0.04

        // MARK: 顏色

        /// 四級光：米白、草綠、金、藕紫
        static let tones = [
            SackTone(
                light: same(0xFBF4E2), deep: same(0xE6D6AE),
                core: same(0xFFFFFF), tile: same(0xE6D6AE), reach: 30, beams: 6
            ),
            SackTone(
                light: same(0xC9E8A0), deep: same(0x8CC25A),
                core: same(0xF0FADC), tile: same(0xD5ECB5), reach: 48, beams: 8
            ),
            SackTone(
                light: same(0xFFE28A), deep: same(0xFFC72E),
                core: same(0xFFF6D2), tile: same(0xFFF1C2), reach: 70, beams: 10
            ),
            SackTone(
                light: same(0xE2C8F6), deep: same(0xB086D6),
                core: same(0xFFF1C2), tile: same(0xE7D2F7), reach: 112, beams: 12
            ),
        ]
        /// 暗掉的天、閃白、壓在四個底上的字
        static let night = same(0x1C1722)
        static let white = same(0xFFFFFF)
        static let ink = same(0x2B2329)

        private static func same(_ hex: UInt32) -> TintPair {
            TintPair(hex, hex)
        }

        // MARK: 天色與閃

        /// 暗到幾成、分幾階、多久；蓋到之後多久開始亮回來、多久
        static let dim = 0.66
        static let dimSteps = 4
        static let dimMs = 200
        static let dawnWaitMs = 40
        static let dawnMs = 160
        /// 稀有的東西亮相那一段暗到幾成、幾階、多久
        static let rareDim = 0.5
        static let rareDimSteps = 3
        static let rareDimMs = 120
        static let rareDawnMs = 200
        /// 蓋到、亮相時閃白幾成，一格 joltMs
        static let flashes = [0.85, 0.5, 0.2]
        static let rareFlashes = [0.5, 0.25]

        // MARK: 震（pt）

        /// 一格多久、往哪邊；每升一級震幾點、多久；蓋到四級各震幾點、多久；亮相震幾點、多久
        static let joltMs = 40
        static let joltLateMs = 1
        static let jolts: [(x: Double, y: Double)] = [
            (1, -1), (-1, 1), (1, 1), (-1, -1), (1, 0), (0, -1), (0, 0),
        ]
        static let tierJolt = 2.0
        static let tierJoltMs = 80
        static let hitJolts = [4.0, 5, 6, 8]
        static let hitJoltMs = 280
        static let rareJolt = 3.0
        static let rareJoltMs = 200
        /// 最多挪幾點：暗天與場景的邊要多鋪這麼多
        static let joltMost = 8.0

        // MARK: 位置（格，從地平線算）

        /// 光芒的中心、包的腳、字母的中心在地平線上面幾格；稀有的東西在下面幾格
        static let coreLift = 18
        static let footLift = 7
        static let markLift = 25
        static let rareDrop = 20
    }
}

/// 一級光：亮的、深的、中心，等級那一格的底；光芒幾格長、幾道。
struct SackTone: Equatable {
    let light: TintPair
    let deep: TintPair
    let core: TintPair
    let tile: TintPair
    let reach: Double
    let beams: Int
}
