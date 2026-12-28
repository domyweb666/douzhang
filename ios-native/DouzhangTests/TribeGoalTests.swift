@testable import Douzhang
import XCTest

/// 「下一樣」：要幾份、還差幾份、這趟走完還差幾份（TribeGoal，LL 規格 1.3）。
/// 第 1 排每一樣都是自己那種 60、另一種 40。測試的紀錄一分鐘換一份。
final class TribeGoalTests: XCTestCase {
    private func shot(
        _ amounts: [String: Int],
        plots: [Int: TribePlot] = [:],
        tree: TreeLog = TreeLog(),
        pin: String? = nil
    ) -> TribeSnapshot {
        Tribe.snapshot(
            TribeSample.have(amounts),
            plots: plots,
            tree: tree,
            pin: pin.map { GrovePin(item: $0, time: TribeSample.now) },
            now: TribeSample.now
        )
    }

    private func made(
        _ god: TribeGod,
        _ tier: Int,
        want: Int,
        lack: Int,
        left: Int,
        isSite: Bool = false
    ) -> TribeGoal {
        TribeGoal(god: god, tier: tier, isSite: isSite, want: want, lack: lack, left: left)
    }

    /// 還差 70 份的那一局：糧食 30，挑到農田（糧食 60、陶土 40）。
    private func short(gain: Int) -> TribeGoal? {
        TribeGoal.find(shot(["t1": 30]), gain: gain)
    }

    // MARK: 哪一樣

    func test什麼都沒有時是第一排第一樣兩種加起來() {
        XCTAssertEqual(TribeGoal.find(shot([:])), made(.earth, 1, want: 100, lack: 100, left: 100))
    }

    func test沒釘的挑差最少的() {
        // 石頭 60：鍛造那棟差木材 40，智慧那棟差 60
        let found = TribeGoal.find(shot(["t2": 60]), gain: 15)
        XCTAssertEqual(found, made(.forge, 1, want: 100, lack: 40, left: 25))
    }

    func test一種再多也不能抵另一種() {
        // 糧食 500：陶土 40 還是差著
        let found = TribeGoal.find(shot(["t1": 500]), gain: 45)
        XCTAssertEqual(found, made(.earth, 1, want: 100, lack: 40, left: 0))
    }

    func test釘的那一排還沒開就先挑別的() {
        let found = TribeGoal.find(shot([:], pin: "earth:2"))
        XCTAssertEqual(found?.tier, 1)
        XCTAssertEqual(TribeGoal.find(shot([:], pin: "stars:1"))?.god, .stars)
    }

    func test有工地要的是它自己的價錢減掉已經送的() {
        // 第 1 棟蓋好（100）、第 2 棟送了 120：累計 300，倉庫剩 80
        let plots = [
            0: TribeSample.plot("t1", tier: 1),
            1: TribeSample.plot("t1", tier: 2, paid: 120),
        ]
        let found = TribeGoal.find(shot(["t1": 300], plots: plots, pin: "earth:2"), gain: 45)
        XCTAssertEqual(found, made(.earth, 2, want: 180, lack: 100, left: 55, isSite: true))
    }

    func test價錢已經算進折扣() {
        // 大地之神第 2 棟蓋好：糧食少一成五，60 變 51
        let plots = [0: TribeSample.plot("t1", tier: 2)]
        let found = TribeGoal.find(shot([:], plots: plots, pin: "earth:1"))
        XCTAssertEqual(found?.want, 91)
    }

    func test小東西不當下一樣() {
        // 蓋了一樣小東西（50）：累計 80，倉庫剩 30
        let plots = [0: TribeSample.plot("t1", tier: 0)]
        let found = TribeGoal.find(shot(["t1": 80], plots: plots))
        XCTAssertEqual(found, made(.earth, 1, want: 100, lack: 70, left: 70))
    }

    func test刪掉的標籤賺的照樣算() {
        var state = TribeSample.have(["t1": 30])
        TreeSample.remove("t1", from: &state)
        XCTAssertEqual(TribeGoal.find(TribeSample.shot(state))?.lack, 70)
    }

    // MARK: 沒有下一樣

    func test選了不釘與三十樣都蓋好沒有下一樣() {
        XCTAssertNil(TribeGoal.find(shot(["t1": 30], pin: ""), gain: 45))
        var plots: [Int: TribePlot] = [:]
        for (index, item) in GroveTable.items.enumerated() {
            plots[index] = TribePlot(
                typeId: "t1",
                tier: item.tier,
                paid: 0,
                startedAt: TribeSample.now,
                doneAt: TribeSample.now,
                parts: [:],
                item: item.text
            )
        }
        XCTAssertNil(TribeGoal.find(shot([:], plots: plots), gain: 45))
    }

    // MARK: 只看一種物資

    func test一種物資只算它自己那一份() {
        let found = shot(["t1": 30])
        XCTAssertEqual(
            TribeGoal.find(found, goods: .grain),
            made(.earth, 1, want: 60, lack: 30, left: 30)
        )
        XCTAssertEqual(TribeGoal.find(found, goods: .clay)?.lack, 40)
        XCTAssertNil(TribeGoal.find(found, goods: .wood))
    }

    // MARK: 還差、這趟走完還差

    func test兩種都夠了還差是零() {
        let found = shot(["t1": 60, TreeSample.custom: 40])
        XCTAssertEqual(TribeGoal.find(found), made(.earth, 1, want: 100, lack: 0, left: 0))
        XCTAssertEqual(TribeGoal.find(found, gain: 45)?.left, 0)
    }

    func test這趟走完剛好夠與還不夠() {
        XCTAssertEqual(short(gain: 70)?.left, 0)
        XCTAssertEqual(short(gain: 69)?.left, 1)
        XCTAssertEqual(short(gain: 500)?.left, 0)
        // 這趟換不到（今天的物資領完了）、亂給負的：就是還差的那麼多
        XCTAssertEqual(short(gain: 0)?.left, 70)
        XCTAssertEqual(short(gain: -5)?.left, 70)
        XCTAssertEqual(short(gain: 70)?.lack, 70)
    }
}

/// 「下一樣」那幾句字：畫面上不寫 0（WordsPixelHome，詞彙表 2026-12-25 GG2）。
final class TribeGoalWordsTests: XCTestCase {
    private let well = GroveItem(god: .earth, tier: 2)

    /// 一棵樹（LL 規格 4.2）：不再寫「這趟走完剩幾份」，改寫還差哪幾種
    func test首頁那一顆四種句子() {
        let line = { (next: GroveNext) in WordsPixelHome.goal(GroveGoal(next)) }
        XCTAssertEqual(
            line(GroveNext(item: well, how: .auto, lack: [.wood: 32, .grain: 120])),
            "水井還差穀子 120、木頭 32"
        )
        XCTAssertEqual(
            line(GroveNext(item: well, how: .own, lack: [.wood: 32, .grain: 0])),
            "水井還差木頭 32"
        )
        XCTAssertEqual(line(GroveNext(item: well, how: .own)), "蓋得起水井了")
        XCTAssertEqual(line(GroveNext(item: nil, how: .off)), "挑下一樣要蓋的")
        XCTAssertEqual(line(GroveNext(item: nil, how: .done)), "三十樣都蓋好了")
    }

    func test數的時候前面那一種先滿() {
        let shares = [
            GroveShare(goods: .wood, amount: 30), GroveShare(goods: .stone, amount: 15),
        ]
        let now = { GroveShare.filled(shares, count: $0).map(\.amount) }
        XCTAssertEqual(now(0), [0, 0])
        XCTAssertEqual(now(20), [20, 0])
        XCTAssertEqual(now(40), [30, 10])
        XCTAssertEqual(now(45), [30, 15])
    }

    func test科技樹那顆讀屏一樣都蓋不起就只念名字() {
        XCTAssertEqual(WordsPixelHome.treeSpoken(ready: 0), "科技樹")
        XCTAssertEqual(WordsPixelHome.treeSpoken(ready: 2), "科技樹，蓋得起 2 樣")
    }

    func test從算出來的下一樣接成畫面那一句() throws {
        // 第 1 棟蓋好、第 2 排開了：糧食剩 200，水井要糧食 240、木材 160
        let shot = Tribe.snapshot(
            TribeSample.have(["t1": 300]),
            plots: [0: TribeSample.plot("t1", tier: 1)],
            tree: TreeSample.log([TreeSample.key("t1", .learn, 1)]),
            pin: GrovePin(item: "earth:2", time: TribeSample.now),
            now: TribeSample.now
        )
        XCTAssertEqual(try XCTUnwrap(TribeGoal.find(shot)).lack, 200)
        let line = WordsPixelHome.goal(GroveGoal(shot.grove.next))
        XCTAssertEqual(line, "水井還差穀子 40、木頭 160")
    }

    func test鈴響頁要用的兩句() {
        XCTAssertEqual(WordsPixelHome.bellGoalLack(name: "水井", lack: 155), "水井還差 155 份")
        XCTAssertEqual(WordsPixelHome.bellGoalReady(name: "水井"), "蓋得起水井了")
    }
}
