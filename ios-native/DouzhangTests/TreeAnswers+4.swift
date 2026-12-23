@testable import Douzhang

// 由 .vibe/update-feel-1220/CC-科技樹/gen_answers.mjs 跑原型的 logic.js 產生，不手改。

extension TreeAnswer {
    /// 全部點完：每條線的答案
    static let fullLines: [String: TreeAnswerLine] = [
        "t1": TreeAnswerLine(
            cells: "bbbbb ddddd ddddd",
            learn: [0, 25, 40, 60, 75],
            build: [75, 225, 450, 675, 900],
            small: 30,
            cut: 25,
            balance: 700,
            lit: 15,
            next: 0,
            isGated: false
        ),
        "t2": TreeAnswerLine(
            cells: "bbbbb ddddd ddddd",
            learn: [0, 25, 40, 60, 75],
            build: [75, 225, 450, 675, 900],
            small: 30,
            cut: 25,
            balance: 895,
            lit: 15,
            next: 0,
            isGated: false
        ),
        "t3": TreeAnswerLine(
            cells: "bbbbb ddddd ddddd",
            learn: [0, 25, 40, 60, 75],
            build: [80, 240, 480, 720, 960],
            small: 30,
            cut: 20,
            balance: 875,
            lit: 15,
            next: 0,
            isGated: false
        ),
        "t4": TreeAnswerLine(
            cells: "bbbbb ddddd ddddd",
            learn: [0, 25, 40, 60, 75],
            build: [80, 240, 480, 720, 960],
            small: 30,
            cut: 20,
            balance: 1085,
            lit: 15,
            next: 0,
            isGated: false
        ),
        "t5": TreeAnswerLine(
            cells: "bbbbb ddddd ddddd",
            learn: [0, 25, 40, 60, 75],
            build: [80, 240, 480, 720, 960],
            small: 30,
            cut: 20,
            balance: 1260,
            lit: 15,
            next: 0,
            isGated: false
        ),
        "c1": TreeAnswerLine(
            cells: "bbbbb ddddd ddddd",
            learn: [0, 25, 40, 60, 75],
            build: [80, 240, 480, 720, 960],
            small: 30,
            cut: 20,
            balance: 1240,
            lit: 15,
            next: 0,
            isGated: false
        ),
    ]
}

extension TreeAnswer {
    static let full = TreeAnswer(
        name: "全部點完",
        earned: ["t1": 6000, "t2": 6000, "t3": 6000, "t4": 6000, "t5": 6000, "c1": 6000],
        plots: fullPlots,
        nodes: fullNodes,
        swaps: [
            TreeAnswerSwap(from: "t1", into: "t2", got: 10),
            TreeAnswerSwap(from: "t4", into: "c1", got: 10),
        ],
        lines: fullLines,
        joins: "ddd",
        ready: 0,
        folk: 8,
        swapRate: 2,
        shows: [
            "aurora",
            "birds",
            "bonfire",
            "cheer",
            "clouds",
            "dance",
            "fireflies",
            "fireworks",
            "flags",
            "flowers",
            "glow",
            "kite",
            "lanterns",
            "meteor",
            "petals",
            "rain",
            "rainbow",
            "runner",
            "smoke",
            "sparks",
            "stars",
            "visitors",
        ]
    )
}
