@testable import Douzhang

/// 由 .vibe/update-feel-1220/CC-科技樹/gen_answers.mjs 跑原型的 logic.js 產生，不手改。
/// 原型的價錢表、每一顆給什麼，與幾組局面的答案。這裡紅了先看是不是規則改了：
/// 要改答案就改 logic.js 再跑一次工具，不准直接改這幾個檔。
enum TreeAnswerTable {
    /// 第 1 到第 5 排：蓋房子、學蓋法、技術、祭典各幾份
    static let build = [100, 300, 600, 900, 1200]
    static let learn = [0, 50, 80, 120, 150]
    static let tech = [40, 120, 220, 320, 400]
    static let rite = [30, 90, 160, 240, 300]
    static let small = 50
    static let joinCost = 200
    static let cutMost = 30
    static let folkMax = 8
    /// 一條線全部點完、沒有折扣時一共幾份
    static let lineTotal = 5420
    /// 學蓋法半價之後各幾份
    static let halves = [0, 25, 40, 60, 75]
    /// 房子便宜百分之幾 → 五棟各幾份
    static let cuts: [Int: [Int]] = [
        0: [100, 300, 600, 900, 1200],
        5: [95, 285, 570, 855, 1140],
        10: [90, 270, 540, 810, 1080],
        15: [85, 255, 510, 765, 1020],
        20: [80, 240, 480, 720, 960],
        25: [75, 225, 450, 675, 900],
        30: [70, 210, 420, 630, 840],
    ]
    /// 每條線五排的技術給什麼（TreePerk 的寫法）
    static let perks: [String: [String]] = [
        "t1": ["small(30)", "cut(10)", "daily(10)", "perTrip(3)", "swap(2)"],
        "t2": ["small(30)", "cut(10)", "learnHalf", "perTrip(3)", "allCut(5)"],
        "t3": ["small(30)", "cut(10)", "daily(10)", "perTrip(3)", "allLearnHalf"],
        "t4": ["small(30)", "cut(10)", "daily(10)", "perTrip(3)", "allCut(5)"],
        "t5": ["small(30)", "cut(10)", "folk(1)", "perTrip(3)", "folk(2)"],
        "c1": ["small(30)", "cut(10)", "daily(10)", "perTrip(3)", "allSmall(30)"],
    ]
    /// 每條線五排的祭典開哪個畫面
    static let shows: [String: [String]] = [
        "t1": ["flowers", "rain", "cheer", "smoke", "visitors"],
        "t2": ["bonfire", "smoke", "sparks", "lanterns", "glow"],
        "t3": ["flags", "fireflies", "birds", "kite", "rainbow"],
        "t4": ["stars", "meteor", "aurora", "clouds", "glow"],
        "t5": ["dance", "runner", "cheer", "sparks", "flags"],
        "c1": ["flowers", "petals", "fireworks", "fireflies", "lanterns"],
    ]
    /// 「合」的三顆：要哪兩條線、給什麼、開哪個畫面（沒有是空字串）
    static let joinSides: [String: [String]] = [
        "plow": ["t1", "t2"],
        "almanac": ["t3", "t4"],
        "feast": ["t5", "c1"],
    ]
    static let joinPerks: [String: [String]] = [
        "plow": ["pairCut(5)"],
        "almanac": ["daily(10)"],
        "feast": ["folk(2)"],
    ]
    static let joinShows: [String: String] = [
        "plow": "",
        "almanac": "",
        "feast": "fireworks",
    ]
    /// 「合」要兩條線各蓋好第幾排（0 起）
    static let joinRow = 1
}

/// 一條線的答案。cells 是主幹、技術、祭典各五個字，一排一個：
/// l 還不能、o 可以點、k 會蓋了、s 在蓋、b 蓋好、d 點過。
struct TreeAnswerLine {
    var cells: String
    /// 學蓋法、蓋房子現在各幾份（已經算進折扣）
    var learn: [Int]
    var build: [Int]
    var small: Int
    /// 這條線的房子便宜百分之幾
    var cut: Int
    var balance: Int
    var lit: Int
    /// 下一棟是第幾棟（1 起）；有工地、五棟都有了是 0
    var next: Int
    /// 下一棟還不會蓋
    var isGated: Bool
}

/// 地上的一樣：tier 0 是小東西；cost 是動工那一刻的價錢。
struct TreeAnswerPlot {
    var typeId: String
    var tier: Int
    var paid: Int
    var cost: Int
}

/// 換一次物資：from 給 got 的兩倍，into 拿 got 份。
struct TreeAnswerSwap {
    var from: String
    var into: String
    var got: Int
}

/// 一組局面：怎麼排出來（earned、plots、nodes、swaps），與原型算出來的答案。
/// 標籤 t1 到 t5 是五個預設標籤，c1 是一個自訂標籤。
struct TreeAnswer {
    var name: String
    var earned: [String: Int]
    var plots: [TreeAnswerPlot]
    var nodes: [String: [String: Int]]
    var swaps: [TreeAnswerSwap]
    var lines: [String: TreeAnswerLine]
    /// 犁、曆書、慶典各一個字：l 還沒開、o 開了、d 點過
    var joins: String
    /// 現在點得起幾顆（含「合」）
    var ready: Int
    var folk: Int
    /// 幾份換一份；還不能換是 0
    var swapRate: Int
    /// 開著的畫面，照字排
    var shows: [String]

    static let all: [TreeAnswer] = [fresh, first, midway, pair, joined, full]
}
