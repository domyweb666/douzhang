@testable import Douzhang
import XCTest

/// 「下一樣」：一條線的下一棟房子要幾份、還差幾份、這趟走完還差幾份（TribeGoal，GG 規格 4.1）。
/// 價錢表：房子 100、300、600、900、1200；學蓋法 0、50、80、120、150。測試的紀錄一分鐘換一份。
final class TribeGoalTests: XCTestCase {
    /// 第 1 到第 count 棟蓋好（原價付滿），從第 0 塊地排起。
    private func houses(_ typeId: String, count: Int) -> [Int: TribePlot] {
        var plots: [Int: TribePlot] = [:]
        for tier in 1 ... max(1, count) {
            plots[tier - 1] = TribeSample.plot(typeId, tier: tier)
        }
        return plots
    }

    /// 每個標籤累計這麼多份、地上與樹上是這樣時，這條線的下一樣。
    private func goal(
        _ amounts: [String: Int],
        plots: [Int: TribePlot] = [:],
        tree: TreeLog = TreeLog(),
        typeId: String = "t1",
        gain: Int = 0
    ) -> TribeGoal? {
        let shot = TribeSample.shot(TribeSample.have(amounts), plots: plots, tree: tree)
        return TribeGoal.find(shot, typeId: typeId, gain: gain)
    }

    /// t1（大地之神）那條線的答案。
    private func made(
        _ tier: Int,
        want: Int,
        lack: Int,
        left: Int,
        isSite: Bool = false
    ) -> TribeGoal {
        TribeGoal(
            typeId: "t1",
            god: .earth,
            tier: tier,
            isSite: isSite,
            want: want,
            lack: lack,
            left: left
        )
    }

    // MARK: 第 1 條：有工地

    func test有工地要的是價錢減掉已經送的() {
        // 第 1 棟蓋好（100）、第 2 棟送了 120：累計 300，倉庫剩 80
        var plots = houses("t1", count: 1)
        plots[1] = TribeSample.plot("t1", tier: 2, paid: 120)
        let found = goal(["t1": 300], plots: plots, gain: 45)
        XCTAssertEqual(found, made(2, want: 180, lack: 100, left: 55, isSite: true))
        XCTAssertEqual(goal(["t1": 300], plots: plots)?.left, 100)
    }

    func test工地不看樹上蓋的價錢() throws {
        var plots = houses("t1", count: 1)
        plots[1] = TribeSample.plot("t1", tier: 2, paid: 120)
        let shot = TribeSample.shot(TribeSample.have(["t1": 300]), plots: plots)
        var line = try XCTUnwrap(shot.tree.lines.first { $0.id == "t1" })
        line.buildCosts = []
        XCTAssertEqual(TribeGoal.find(line: line, land: shot.plots)?.want, 180)
    }

    // MARK: 第 2 條：沒有工地

    func test會蓋的要的是蓋的價錢() {
        // 什麼都還沒有：第 1 棟開局就會蓋
        XCTAssertEqual(goal([:]), made(1, want: 100, lack: 100, left: 100))
        // 第 1 棟蓋好（100）、學了第 2 棟的蓋法（50）：累計 250，倉庫剩 100
        let learned = TreeSample.log([TreeSample.key("t1", .learn, 1)])
        let found = goal(["t1": 250], plots: houses("t1", count: 1), tree: learned, gain: 45)
        XCTAssertEqual(found, made(2, want: 300, lack: 200, left: 155))
    }

    func test還沒學的加上學蓋法的價錢() {
        // 第 1 棟蓋好（100）、第 2 棟還沒學：累計 250，倉庫剩 150；要 50 + 300
        let plots = houses("t1", count: 1)
        let found = goal(["t1": 250], plots: plots, gain: 45)
        XCTAssertEqual(found, made(2, want: 350, lack: 200, left: 155))
        // 學蓋法半價（智慧之神第 5 排的技術，所有線）：25 + 300
        let half = TreeSample.log([TreeSample.key("t3", .tech, 4)])
        XCTAssertEqual(goal(["t1": 250], plots: plots, tree: half)?.want, 325)
    }

    func test蓋的價錢已經算進折扣() {
        // 大地之神第 2 排的技術：這條線的房子便宜一成。技術自己 120，累計 150、倉庫剩 30
        let cut = TreeSample.log([TreeSample.key("t1", .tech, 1)])
        XCTAssertEqual(goal(["t1": 150], tree: cut), made(1, want: 90, lack: 60, left: 60))
    }

    func test中間缺一棟先補缺的() {
        // 壞資料：只有第 2 棟。下一樣是第 1 棟，跟選單同一個挑法
        let plots = [0: TribeSample.plot("t1", tier: 2)]
        XCTAssertEqual(goal([:], plots: plots), made(1, want: 100, lack: 100, left: 100))
    }

    func test小東西不當下一樣() {
        // 蓋了一樣小東西（50）：累計 80，倉庫剩 30；下一樣還是第 1 棟
        let plots = [0: TribeSample.plot("t1", tier: 0)]
        XCTAssertEqual(goal(["t1": 80], plots: plots), made(1, want: 100, lack: 70, left: 70))
    }

    // MARK: 第 3 條：沒有下一樣

    func test五棟都蓋好沒有下一樣() {
        let plots = houses("t1", count: 5)
        XCTAssertNil(goal([:], plots: plots))
        XCTAssertNil(goal([:], plots: plots, gain: 45))
        // 別條線各算各的
        let other = goal([:], plots: plots, typeId: "t2")
        XCTAssertEqual(other?.god, .forge)
        XCTAssertEqual(other?.tier, 1)
        XCTAssertEqual(other?.want, 100)
    }

    func test蓋的價錢取不到就沒有下一樣() throws {
        let shot = TribeSample.shot(TribeSample.have(["t1": 30]))
        var line = try XCTUnwrap(shot.tree.lines.first { $0.id == "t1" })
        XCTAssertEqual(TribeGoal.find(line: line, land: shot.plots)?.lack, 70)
        line.buildCosts.removeLast()
        XCTAssertNil(TribeGoal.find(line: line, land: shot.plots))
        line.buildCosts = []
        XCTAssertNil(TribeGoal.find(line: line, land: shot.plots))
    }

    func test刪掉的標籤沒有下一樣自訂標籤照算() {
        var state = TreeSample.state(["t1": 30, TreeSample.custom: 40])
        let own = TribeGoal.find(TribeSample.shot(state), typeId: TreeSample.custom)
        XCTAssertEqual(own?.god, .nameless)
        XCTAssertEqual(own?.want, 100)
        XCTAssertEqual(own?.lack, 60)
        TreeSample.remove("t1", from: &state)
        XCTAssertNil(TribeGoal.find(TribeSample.shot(state), typeId: "t1"))
        XCTAssertNil(TribeGoal.find(TribeSample.shot(state), typeId: "不在設定裡"))
    }

    // MARK: 第 4 條：還差、這趟走完還差

    func test現有的比要的多還差是零() {
        XCTAssertEqual(goal(["t1": 500]), made(1, want: 100, lack: 0, left: 0))
        XCTAssertEqual(goal(["t1": 500], gain: 45), made(1, want: 100, lack: 0, left: 0))
        XCTAssertEqual(goal(["t1": 100])?.lack, 0)
    }

    func test這趟走完剛好夠與還不夠() {
        // 倉庫有 30，第 1 棟要 100：還差 70
        XCTAssertEqual(goal(["t1": 30], gain: 70)?.left, 0)
        XCTAssertEqual(goal(["t1": 30], gain: 69)?.left, 1)
        XCTAssertEqual(goal(["t1": 30], gain: 500)?.left, 0)
        // 這趟換不到（今天的物資領完了）、亂給負的：就是還差的那麼多
        XCTAssertEqual(goal(["t1": 30])?.left, 70)
        XCTAssertEqual(goal(["t1": 30], gain: -5)?.left, 70)
        XCTAssertEqual(goal(["t1": 30], gain: 70)?.lack, 70)
    }
}

/// 「下一樣」那幾句字：畫面上不寫 0（WordsPixelHome，詞彙表 2026-12-25 GG2）。
final class TribeGoalWordsTests: XCTestCase {
    func test首頁那一顆兩種句子() {
        XCTAssertEqual(
            WordsPixelHome.goalLine(name: "水井", lack: 200, left: 155),
            "水井還差 200 份，這趟走完剩 155"
        )
        XCTAssertEqual(WordsPixelHome.goalLine(name: "水井", lack: 45, left: 0), "這趟走完就蓋得起水井")
        XCTAssertEqual(WordsPixelHome.goalLine(name: "水井", lack: 0, left: 0), "這趟走完就蓋得起水井")
    }

    func test從算出來的下一樣接成畫面那一句() throws {
        // 第 1 棟蓋好、第 2 棟還沒學：還差 200，這趟換 45
        let plots = [0: TribeSample.plot("t1", tier: 1)]
        let shot = TribeSample.shot(TribeSample.have(["t1": 250]), plots: plots)
        let goal = try XCTUnwrap(TribeGoal.find(shot, typeId: "t1", gain: 45))
        let name = WordsTribe.buildingName(goal.god, tier: goal.tier)
        XCTAssertEqual(
            WordsPixelHome.goalLine(name: name, lack: goal.lack, left: goal.left),
            "水井還差 200 份，這趟走完剩 155"
        )
    }

    func test鈴響頁要用的兩句() {
        XCTAssertEqual(WordsPixelHome.bellGoalLack(name: "水井", lack: 155), "水井還差 155 份")
        XCTAssertEqual(WordsPixelHome.bellGoalReady(name: "水井"), "蓋得起水井了")
    }
}
