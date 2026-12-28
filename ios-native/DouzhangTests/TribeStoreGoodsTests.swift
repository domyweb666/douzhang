@testable import Douzhang
import XCTest

/// 倉庫的「蓋得起」要兩種物資都夠才寫（LL 規格 1.3）：每一列只看自己那種，另一種可能還差。
final class TribeStoreGoodsTests: XCTestCase {
    /// 下一樣釘農田：穀子 60、陶土 40。
    private func rows(_ amounts: [String: Int]) -> [CellarStock] {
        let shot = Tribe.snapshot(
            TreeSample.state(amounts),
            plots: [:],
            pin: GrovePin(item: "earth:1", time: TribeSample.now),
            now: TribeSample.now
        )
        return CellarStock.rows(shot, gains: [:])
    }

    private func lines(_ amounts: [String: Int]) -> [String] {
        rows(amounts).map { WordsStore.spoken($0, span: .thisWeek) }
    }

    func test只有一種夠不寫蓋得起() {
        for line in lines(["t1": 500, TreeSample.custom: 10]) {
            XCTAssertFalse(line.contains("蓋得起"), line)
        }
        for line in lines(["t1": 500]) {
            XCTAssertFalse(line.contains("蓋得起"), line)
        }
    }

    func test兩種都夠兩列都寫蓋得起() {
        let found = lines(["t1": 60, TreeSample.custom: 40])
        XCTAssertEqual(found.count, 2)
        for line in found {
            XCTAssertTrue(line.contains("蓋得起農田了"), line)
        }
    }

    func test只有一種夠的那一列寫這種夠了() {
        let found = rows(["t1": 500, TreeSample.custom: 10])
        XCTAssertEqual(found.map(\.goods), [.grain, .clay])
        XCTAssertEqual(found.map(\.isReady), [false, false])
        XCTAssertEqual(found.map { $0.goal?.lack }, [0, 30])
        XCTAssertEqual(found.map(\.share), [1, 0.25])
    }
}

/// 日記、當天清單、倉庫的「這週進」：一趟可以有兩種物資，跟收下那一刻記的（carry）同一個分法。
final class TribeTripGoodsTests: XCTestCase {
    private let day = Sample.key(3)

    private func find(_ beans: [Bean], carry: [String: [GroveLoad]]) -> PixelRackGot? {
        PixelRackGot.find(TribeSample.oneDay(beans), sheet: TribeSheet(carry: carry))
    }

    private func shares(_ got: PixelRackGot?, _ bean: Bean) -> [GroveShare]? {
        guard let got, let item = Receipt.timeline(DayRecord(beans: [bean])).first else {
            return nil
        }
        return got.shares(item, dayKey: day)
    }

    private func share(_ goods: TribeGoods, _ amount: Int) -> GroveShare {
        GroveShare(goods: goods, amount: amount)
    }

    func test一趟兩種加起來等於總份數() throws {
        // 工作帶回石頭；記的是先裝木頭到 30、再裝陶土到 15，剩的才是石頭
        let bean = SackSample.bean("A", at: Moment.local(2026, 11, 3, 9), len: 50, typeId: "t2")
        let loads = [GroveSample.load(.wood, 30), GroveSample.load(.clay, 15)]
        let got = try XCTUnwrap(find([bean], carry: [Tribe.key(of: bean): loads]))
        let found = try XCTUnwrap(shares(got, bean))
        let total = got.total([day])
        XCTAssertEqual(found.map(\.goods), [.wood, .clay, .stone])
        XCTAssertEqual(found.prefix(2).map(\.amount), [30, 15])
        XCTAssertEqual(found.reduce(0) { $0 + $1.amount }, total)
        XCTAssertGreaterThan(total, 50)
        // 那一天、那一段每種物資加起來也是同一個總數
        XCTAssertEqual(got.gains([day]).values.reduce(0, +), total)
        XCTAssertEqual(got.shares(day).reduce(0) { $0 + $1.amount }, total)
        XCTAssertEqual(got.gains([Sample.key(4)]), [:])
    }

    func test沒有記的照標籤那種跟更新前一樣() {
        let old = SackSample.quiet(November.bean(3, 9, 0, len: 25))
        let new = SackSample.quiet(November.bean(3, 11, 0, len: 25, typeId: "t2"))
        let loads = [Tribe.key(of: new): [GroveSample.load(.wood, 10)]]
        let got = find([old, new], carry: loads)
        XCTAssertEqual(shares(got, old), [share(.grain, 25)])
        XCTAssertEqual(shares(got, new), [share(.wood, 10), share(.stone, 15)])
        // 每個標籤換到幾份照舊
        XCTAssertEqual(got?.total([day], typeId: "t1"), 25)
        XCTAssertEqual(got?.total([day], typeId: "t2"), 25)
        XCTAssertEqual(got?.shares(day), [share(.grain, 25), share(.stone, 15), share(.wood, 10)])
    }

    func test兩個自訂標籤的陶土併成一份() {
        var state = TribeSample.oneDay([
            SackSample.quiet(November.bean(3, 9, 0, len: 25, typeId: TreeSample.custom)),
            SackSample.quiet(November.bean(3, 11, 0, len: 30, typeId: TreeSample.other)),
        ])
        for typeId in [TreeSample.custom, TreeSample.other] {
            state.settings.types.append(TagType(id: typeId, name: typeId, len: 25, color: .red))
        }
        let got = PixelRackGot.find(state, sheet: TribeSheet())
        XCTAssertEqual(got?.shares(day), [share(.clay, 55)])
        XCTAssertEqual(got?.gains([day]), [.clay: 55])
    }
}
