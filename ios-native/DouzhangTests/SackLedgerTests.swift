@testable import Douzhang
import XCTest

/// 開包多帶的跟「換到」對帳（規格 8.2 第 1 條）：對不上的話倉庫與分析的「換到」會整個不見。
final class SackLedgerTests: XCTestCase {
    private let day = Sample.key(3)

    private func amount(_ got: PixelRackGot?, _ bean: Bean) -> Int? {
        guard let got, let item = Receipt.timeline(DayRecord(beans: [bean], voids: [])).first else {
            return nil
        }
        return got.shares(item, dayKey: day).map { $0.reduce(0) { $0 + $1.amount } }
    }

    func test有開包多帶的照樣對得上帳() {
        let mine = SackSample.hourly("CBAS", from: 6)
        let work = SackSample.hourly("A", from: 11, len: 45, typeId: "t2")
        let state = TribeSample.oneDay(mine + work)
        let keys = [TreeSample.key("t1", .tech, 3), TreeSample.key("t1", .tech, 2)]
        let tree = TreeSample.log(keys, time: Moment.local(2026, 11, 2, 0))
        let got = PixelRackGot.find(state, tree: tree)
        XCTAssertNotNil(got)
        // 每趟多 3 份，第一趟再多每天那 10 份
        XCTAssertEqual(mine.map { amount(got, $0) }, [38, 33, 41, 53])
        XCTAssertEqual(work.map { amount(got, $0) }, [68])
        let earned = Tribe.earned(state, tree: tree)
        XCTAssertEqual(got?.total([day], typeId: "t1"), earned["t1"])
        XCTAssertEqual(got?.total([day], typeId: "t2"), earned["t2"])
        XCTAssertEqual(got?.sacks, Tribe.sacks(state))
    }

    func test撞號又不在同一天有多帶的就整份不給() {
        let first = SackSample.bean("A", at: Moment.local(2026, 11, 3, 9))
        var second = SackSample.plain(at: Moment.local(2026, 11, 4, 9), len: 25)
        second.id = first.id
        var state = TribeSample.oneDay([first])
        state.days[Sample.key(4)] = DayRecord(beans: [second], voids: [])
        XCTAssertNil(PixelRackGot.find(state, tree: TreeLog()))
    }
}
