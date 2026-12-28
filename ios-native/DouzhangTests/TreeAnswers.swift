@testable import Douzhang

/// 由 .vibe/update-feel-1220/CC-科技樹/gen_answers.mjs 跑原型的 logic.js 產生，不手改。
/// 原型的價錢表、每一顆給什麼，（幾組局面的答案跟著點亮的規則一起拿掉了）。這裡紅了先看是不是規則改了：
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
