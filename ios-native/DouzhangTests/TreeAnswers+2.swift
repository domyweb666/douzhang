@testable import Douzhang

// 由 .vibe/update-feel-1220/CC-科技樹/gen_answers.mjs 跑原型的 logic.js 產生，不手改。

extension TreeAnswer {
    /// 學了幾顆：每條線的答案
    static let midwayLines: [String: TreeAnswerLine] = [
        "t1": TreeAnswerLine(
            cells: "bboll ddlll dolll",
            learn: [0, 50, 80, 120, 150],
            build: [90, 270, 540, 810, 1080],
            small: 30,
            cut: 10,
            balance: 30,
            lit: 5,
            next: 3,
            isGated: true
        ),
        "t2": TreeAnswerLine(
            cells: "bbsll odlll oolll",
            learn: [0, 50, 80, 120, 150],
            build: [90, 270, 540, 810, 1080],
            small: 50,
            cut: 10,
            balance: 0,
            lit: 3,
            next: 0,
            isGated: false
        ),
        "t3": TreeAnswerLine(
            cells: "sllll lllll lllll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 0,
            lit: 0,
            next: 0,
            isGated: false
        ),
        "t4": TreeAnswerLine(
            cells: "kllll lllll lllll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 0,
            lit: 0,
            next: 1,
            isGated: false
        ),
        "t5": TreeAnswerLine(
            cells: "kllll lllll lllll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 0,
            lit: 0,
            next: 1,
            isGated: false
        ),
        "c1": TreeAnswerLine(
            cells: "kllll lllll lllll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 80,
            lit: 0,
            next: 1,
            isGated: false
        ),
    ]
}

extension TreeAnswer {
    static let midway = TreeAnswer(
        name: "學了幾顆",
        earned: ["t1": 700, "t2": 900, "t3": 60, "c1": 80],
        plots: midwayPlots,
        nodes: midwayNodes,
        swaps: [],
        lines: midwayLines,
        joins: "oll",
        ready: 0,
        folk: 3,
        swapRate: 0,
        shows: [
            "flowers",
        ]
    )
}

extension TreeAnswer {
    /// 兩位神都到第二棟：地上的東西，照地塊編號 0 起
    static let pairPlots: [TreeAnswerPlot] = [
        TreeAnswerPlot(typeId: "t1", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "t1", tier: 2, paid: 300, cost: 300),
        TreeAnswerPlot(typeId: "t2", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "t2", tier: 2, paid: 300, cost: 300),
    ]
}

extension TreeAnswer {
    /// 兩位神都到第二棟：點過的節點，鍵 → 哪個標籤付了幾份
    static let pairNodes: [String: [String: Int]] = [
        "learn:1:t1": ["t1": 50],
        "learn:1:t2": ["t2": 50],
    ]
}

extension TreeAnswer {
    /// 兩位神都到第二棟：每條線的答案
    static let pairLines: [String: TreeAnswerLine] = [
        "t1": TreeAnswerLine(
            cells: "bboll oolll oolll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 350,
            lit: 2,
            next: 3,
            isGated: true
        ),
        "t2": TreeAnswerLine(
            cells: "bboll oolll oolll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 350,
            lit: 2,
            next: 3,
            isGated: true
        ),
        "t3": TreeAnswerLine(
            cells: "kllll lllll lllll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 0,
            lit: 0,
            next: 1,
            isGated: false
        ),
        "t4": TreeAnswerLine(
            cells: "kllll lllll lllll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 0,
            lit: 0,
            next: 1,
            isGated: false
        ),
        "t5": TreeAnswerLine(
            cells: "kllll lllll lllll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 0,
            lit: 0,
            next: 1,
            isGated: false
        ),
        "c1": TreeAnswerLine(
            cells: "kllll lllll lllll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 0,
            lit: 0,
            next: 1,
            isGated: false
        ),
    ]
}

extension TreeAnswer {
    static let pair = TreeAnswer(
        name: "兩位神都到第二棟",
        earned: ["t1": 800, "t2": 800],
        plots: pairPlots,
        nodes: pairNodes,
        swaps: [],
        lines: pairLines,
        joins: "oll",
        ready: 11,
        folk: 3,
        swapRate: 0,
        shows: []
    )
}

extension TreeAnswer {
    /// 合了三顆：地上的東西，照地塊編號 0 起
    static let joinedPlots: [TreeAnswerPlot] = [
        TreeAnswerPlot(typeId: "t1", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "t1", tier: 2, paid: 300, cost: 300),
        TreeAnswerPlot(typeId: "t2", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "t2", tier: 2, paid: 300, cost: 300),
        TreeAnswerPlot(typeId: "t3", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "t3", tier: 2, paid: 300, cost: 300),
        TreeAnswerPlot(typeId: "t4", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "t4", tier: 2, paid: 300, cost: 300),
        TreeAnswerPlot(typeId: "t5", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "t5", tier: 2, paid: 300, cost: 300),
        TreeAnswerPlot(typeId: "c1", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "c1", tier: 2, paid: 300, cost: 300),
        TreeAnswerPlot(typeId: "t1", tier: 3, paid: 510, cost: 510),
        TreeAnswerPlot(typeId: "t2", tier: 3, paid: 570, cost: 570),
        TreeAnswerPlot(typeId: "t2", tier: 4, paid: 520, cost: 855),
        TreeAnswerPlot(typeId: "t5", tier: 0, paid: 30, cost: 30),
    ]
}

extension TreeAnswer {
    /// 合了三顆：點過的節點，鍵 → 哪個標籤付了幾份
    static let joinedNodes: [String: [String: Int]] = [
        "learn:1:t1": ["t1": 50],
        "learn:1:t2": ["t2": 50],
        "learn:1:t3": ["t3": 50],
        "learn:1:t4": ["t4": 50],
        "learn:1:t5": ["t5": 50],
        "learn:1:c1": ["c1": 50],
        "join:plow": ["t1": 100, "t2": 100],
        "join:almanac": ["t3": 100, "t4": 100],
        "join:feast": ["t5": 100, "c1": 100],
        "tech:1:t1": ["t1": 120],
        "learn:2:t1": ["t1": 80],
        "tech:1:t3": ["t3": 120],
        "learn:2:t2": ["t2": 80],
        "tech:2:t2": ["t2": 220],
        "learn:3:t2": ["t2": 60],
        "rite:0:t5": ["t5": 30],
        "tech:0:t5": ["t5": 40],
        "rite:1:c1": ["c1": 90],
    ]
}
