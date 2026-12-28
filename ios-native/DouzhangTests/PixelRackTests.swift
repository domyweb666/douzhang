@testable import Douzhang
import XCTest

/// 紀錄頁換成像素介面之後的純算（介面改版 DD7）：每一趟換到幾份（要跟倉庫的累計對得上）、
/// 現成的字拆給點陣數字、長條與占比對到整數點、新加的字。
final class PixelRackTests: XCTestCase {
    private let day = Sample.key(3)

    private func bean(_ hour: Int, len: Double = 25, _ typeId: String = "t1") -> Bean {
        SackSample.quiet(November.bean(3, hour, 0, len: len, typeId: typeId))
    }

    /// 這一趟在時間軸上那一格換到幾份
    private func amount(_ got: PixelRackGot?, _ bean: Bean) -> Int? {
        guard let got, let item = Receipt.timeline(DayRecord(beans: [bean], voids: [])).first else {
            return nil
        }
        return got.shares(item, dayKey: day).map { $0.reduce(0) { $0 + $1.amount } }
    }

    // MARK: 每一趟換到幾份

    func test平常一分鐘換一份每一趟各算各的() {
        let focus = bean(9)
        let work = bean(10, len: 50, "t2")
        let got = PixelRackGot.find(TribeSample.oneDay([focus, work]), tree: TreeLog())
        XCTAssertEqual(amount(got, focus), 25)
        XCTAssertEqual(amount(got, work), 50)
        XCTAssertEqual(got?.total([day]), 75)
        XCTAssertEqual(got?.total([day], typeId: "t2"), 50)
        XCTAssertEqual(got?.total([Sample.key(4)]), 0)
    }

    func test超過每日上限的照減半與零算() {
        let long = SackSample.quiet(November.bean(3, 0, 0, len: 350))
        let half = bean(6, len: 30)
        let most = bean(7, len: 300)
        let none = bean(13)
        let state = TribeSample.oneDay([long, half, most, none])
        let got = PixelRackGot.find(state, tree: TreeLog())
        XCTAssertEqual(amount(got, long), 350)
        // 前 10 分全額、後 20 分減半
        XCTAssertEqual(amount(got, half), 20)
        // 到 600 分為止減半，之後不給
        XCTAssertEqual(amount(got, most), 110)
        // 換到 0 份的那一趟不寫
        XCTAssertNil(amount(got, none))
        XCTAssertEqual(got?.total([day]), 480)
        XCTAssertEqual(Tribe.earned(state)["t1"], 480)
    }

    func test半份的在累計上取整數() {
        let full = SackSample.quiet(November.bean(3, 0, 0, len: 360))
        let first = bean(7)
        let second = bean(8)
        let got = PixelRackGot.find(TribeSample.oneDay([full, first, second]), tree: TreeLog())
        // 各 12.5 份：第一趟 12、第二趟 13，加起來 25
        XCTAssertEqual(amount(got, first), 12)
        XCTAssertEqual(amount(got, second), 13)
    }

    func test技術多給的算進學會之後的那一趟() {
        let early = bean(9)
        let later = bean(11)
        let learned = Moment.local(2026, 11, 3, 10)
        let tree = TreeSample.log([TreeSample.key("t1", .tech, 3)], time: learned)
        let state = TribeSample.oneDay([early, later])
        let got = PixelRackGot.find(state, tree: tree)
        XCTAssertEqual(amount(got, early), 25)
        XCTAssertEqual(amount(got, later), 28)
        XCTAssertEqual(got?.total([day]), Tribe.earned(state, tree: tree)["t1"])
    }

    func test每個標籤加起來都等於倉庫的累計() {
        var state = TribeSample.daily(6, len: 400)
        state.days[day] = DayRecord(
            beans: [bean(9), bean(10, len: 50, "t2"), bean(12, len: 300), bean(18, len: 290, "t3")],
            voids: []
        )
        let keys = [TreeSample.key("t1", .tech, 3), TreeSample.key("t2", .tech, 2)]
        let tree = TreeSample.log(keys, time: Moment.local(2026, 11, 2, 0))
        let got = PixelRackGot.find(state, tree: tree)
        XCTAssertNotNil(got)
        let earned = Tribe.earned(state, tree: tree)
        let days = state.days.keys.sorted()
        for typeId in ["t1", "t2", "t3"] {
            XCTAssertEqual(got?.total(days, typeId: typeId), earned[typeId], typeId)
        }
        XCTAssertEqual(got?.total(days), earned.values.reduce(0, +))
    }

    func test作廢的與分不出來的不寫() {
        let void = TimelineItem(kind: .voided, start: 0, end: 0, typeId: "t1")
        let long = SackSample.quiet(November.bean(3, 0, 0, len: 355))
        let first = bean(8, len: 10)
        var twin = first
        twin.keptAt += Moment.minute
        let state = TribeSample.oneDay([long, first, twin])
        let got = PixelRackGot.find(state, tree: TreeLog())
        XCTAssertNil(got?.shares(void, dayKey: day))
        // 兩趟在時間軸上一模一樣，一趟 7 份、一趟 5 份：哪一格是哪一趟分不出來，都不寫
        XCTAssertNil(amount(got, first))
        XCTAssertNil(amount(got, twin))
        // 那天的加總照樣對得上
        XCTAssertEqual(got?.total([day]), Tribe.earned(state)["t1"])
        XCTAssertEqual(got?.total([day]), 367)
    }

    func test延長的與每天第一趟多給的都算進去() {
        let first = SackSample.quiet(November.bean(3, 9, 0, len: 25, flow: 5))
        let later = bean(11)
        let learned = Moment.local(2026, 11, 2, 0)
        let tree = TreeSample.log([TreeSample.key("t1", .tech, 2)], time: learned)
        let state = TribeSample.oneDay([first, later])
        let got = PixelRackGot.find(state, tree: tree)
        // 25 分加延長 5 分，再加每天第一趟多的 10 份
        XCTAssertEqual(amount(got, first), 40)
        XCTAssertEqual(amount(got, later), 25)
        XCTAssertEqual(got?.total([day]), 65)
        XCTAssertEqual(got?.total([day]), Tribe.earned(state, tree: tree)["t1"])
    }

    func test撞號又不在同一天的技術多給分不出來就整份不給() {
        var first = bean(9)
        first.id = "same"
        var second = November.bean(4, 9, 0, len: 25)
        second.id = "same"
        var state = TribeSample.oneDay([first])
        state.days[Sample.key(4)] = DayRecord(beans: [second], voids: [])
        let learned = Moment.local(2026, 11, 2, 0)
        let tree = TreeSample.log([TreeSample.key("t1", .tech, 3)], time: learned)
        // 沒有技術多給的：各算各的，照寫
        XCTAssertEqual(PixelRackGot.find(state, tree: TreeLog())?.total([day]), 25)
        // 兩趟各多 3 份，可是認不出哪 3 份是哪一天的：不能把 6 份都寫在第一天，整份不給
        XCTAssertNil(PixelRackGot.find(state, tree: tree))
    }

    func test這天換到的排法多的在前() {
        let state = TribeSample.oneDay([bean(9), bean(10, len: 50, "t2"), bean(12, "t3")])
        let shares = PixelRackGot.find(state, tree: TreeLog())?.shares(day) ?? []
        XCTAssertEqual(shares.map(\.goods), [.stone, .grain, .pigment])
        XCTAssertEqual(shares.map(\.amount), [50, 25, 25])
        XCTAssertEqual(PixelRackGot().shares(day), [])
    }

    // MARK: 現成的字拆給點陣數字

    func test一句話拆成數字與字() {
        let found = PixelRackText.pieces(Words.duration(145))
        XCTAssertEqual(found.map(\.text), ["2", "小時", "25", "分"])
        XCTAssertEqual(found.map(\.isDigits), [true, false, true, false])
        XCTAssertEqual(PixelRackText.pieces(Words.beansCount(4)).map(\.text), ["4", "趟"])
        XCTAssertEqual(PixelRackText.pieces("").count, 0)
        // 空白兩邊不黏在一起
        XCTAssertEqual(PixelRackText.pieces("1 2").map(\.text), ["1", "2"])
    }

    func test月曆的日期拆成前面那一段與日() {
        XCTAssertEqual(PixelRackText.cell("12/1").lead, "12/")
        XCTAssertEqual(PixelRackText.cell("12/1").day, "1")
        XCTAssertEqual(PixelRackText.cell("22").lead, "")
        XCTAssertEqual(PixelRackText.cell("22").day, "22")
        // 拆出來的每個字點陣數字都畫得出來
        for char in "12/1" {
            XCTAssertNotNil(PixelDigitArt.glyphs[char], String(char))
        }
    }

    // MARK: 長條與占比對到整數點

    func test長條每一段是整數點由上往下排() {
        let slabs = PixelRackBars.slabs([25, 60, 27], tallest: 112, full: 112)
        XCTAssertEqual(slabs.map(\.id), [2, 1, 0])
        XCTAssertEqual(slabs.map(\.tall), [27, 60, 25])
        // 除不盡：邊界在累計上取整數，整根還是剛好那麼高
        let thirds = PixelRackBars.slabs([10, 10, 10], tallest: 30, full: 100)
        XCTAssertEqual(thirds.map(\.tall), [33, 34, 33])
        // 只有最高那天的一半
        XCTAssertEqual(PixelRackBars.slabs([30], tallest: 60, full: 112).map(\.tall), [56])
    }

    func test壞掉的數字不畫() {
        XCTAssertEqual(PixelRackBars.slabs([25], tallest: 0, full: 112), [])
        XCTAssertEqual(PixelRackBars.slabs([25], tallest: .nan, full: 112), [])
        XCTAssertEqual(PixelRackBars.slabs([.nan, 30], tallest: 60, full: 100).map(\.tall), [50, 0])
        XCTAssertEqual(PixelRackBars.share(.nan, width: 200), 0)
        XCTAssertEqual(PixelRackBars.share(0.45, width: 200), 90)
        XCTAssertEqual(PixelRackBars.share(1.5, width: 200), 200)
        XCTAssertEqual(PixelRackBars.share(0.5, width: 0), 0)
    }

    // MARK: 新加的字

    func test換到的字() {
        XCTAssertEqual(WordsPixelRack.got, "換到")
        XCTAssertEqual(WordsPixelRack.gotCount(145), "145 份")
        XCTAssertEqual(WordsPixelRack.tagGot(65), "換到 65 份")
        XCTAssertEqual(WordsPixelRack.plus(65), "+65")
        let two = [GroveShare(goods: .wood, amount: 15), GroveShare(goods: .stone, amount: 10)]
        let one = [GroveShare(goods: .clay, amount: 8)]
        XCTAssertEqual(WordsPixelRack.gotSpoken(two), "換到木頭 15 份、石頭 10 份")
        XCTAssertEqual(WordsPixelRack.gotTail(one), "，換到陶土 8 份")
        XCTAssertEqual(WordsPixelRack.dayGotSpoken(two), "這天換到木頭 15 份、石頭 10 份")
    }
}
