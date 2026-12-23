@testable import Douzhang

// 由 .vibe/update-feel-1220/CC-科技樹/gen_answers.mjs 跑原型的 logic.js 產生，不手改。

extension TreeAnswer {
    /// 全新：地上的東西，照地塊編號 0 起
    static let freshPlots: [TreeAnswerPlot] = []
}

extension TreeAnswer {
    /// 全新：點過的節點，鍵 → 哪個標籤付了幾份
    static let freshNodes: [String: [String: Int]] = [:]
}

extension TreeAnswer {
    /// 全新：每條線的答案
    static let freshLines: [String: TreeAnswerLine] = [
        "t1": TreeAnswerLine(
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
        "t2": TreeAnswerLine(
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
    static let fresh = TreeAnswer(
        name: "全新",
        earned: [:],
        plots: freshPlots,
        nodes: freshNodes,
        swaps: [],
        lines: freshLines,
        joins: "lll",
        ready: 0,
        folk: 1,
        swapRate: 0,
        shows: []
    )
}

extension TreeAnswer {
    /// 蓋了第一棟：地上的東西，照地塊編號 0 起
    static let firstPlots: [TreeAnswerPlot] = [
        TreeAnswerPlot(typeId: "t1", tier: 1, paid: 100, cost: 100),
    ]
}

extension TreeAnswer {
    /// 蓋了第一棟：點過的節點，鍵 → 哪個標籤付了幾份
    static let firstNodes: [String: [String: Int]] = [:]
}

extension TreeAnswer {
    /// 蓋了第一棟：每條線的答案
    static let firstLines: [String: TreeAnswerLine] = [
        "t1": TreeAnswerLine(
            cells: "bolll ollll ollll",
            learn: [0, 50, 80, 120, 150],
            build: [100, 300, 600, 900, 1200],
            small: 50,
            cut: 0,
            balance: 50,
            lit: 1,
            next: 2,
            isGated: true
        ),
        "t2": TreeAnswerLine(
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
    static let first = TreeAnswer(
        name: "蓋了第一棟",
        earned: ["t1": 150],
        plots: firstPlots,
        nodes: firstNodes,
        swaps: [],
        lines: firstLines,
        joins: "lll",
        ready: 3,
        folk: 1,
        swapRate: 0,
        shows: []
    )
}

extension TreeAnswer {
    /// 學了幾顆：地上的東西，照地塊編號 0 起
    static let midwayPlots: [TreeAnswerPlot] = [
        TreeAnswerPlot(typeId: "t1", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "t1", tier: 2, paid: 300, cost: 300),
        TreeAnswerPlot(typeId: "t1", tier: 0, paid: 30, cost: 30),
        TreeAnswerPlot(typeId: "t2", tier: 1, paid: 100, cost: 100),
        TreeAnswerPlot(typeId: "t2", tier: 2, paid: 300, cost: 300),
        TreeAnswerPlot(typeId: "t2", tier: 3, paid: 250, cost: 540),
        TreeAnswerPlot(typeId: "t3", tier: 1, paid: 60, cost: 100),
    ]
}

extension TreeAnswer {
    /// 學了幾顆：點過的節點，鍵 → 哪個標籤付了幾份
    static let midwayNodes: [String: [String: Int]] = [
        "tech:0:t1": ["t1": 40],
        "rite:0:t1": ["t1": 30],
        "learn:1:t1": ["t1": 50],
        "tech:1:t1": ["t1": 120],
        "learn:1:t2": ["t2": 50],
        "tech:1:t2": ["t2": 120],
        "learn:2:t2": ["t2": 80],
    ]
}
