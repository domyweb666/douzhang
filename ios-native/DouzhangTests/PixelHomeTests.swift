@testable import Douzhang
import XCTest

/// 首頁三態換成像素介面之後的純算（介面改版 DD2）：太陽弧線分幾格走到第幾格、弧線的框與點、
/// 地平線放多高。
final class PixelHomeTests: XCTestCase {
    private let start = Moment.local(2026, 11, 3, 13)

    // MARK: 太陽弧線分幾格

    func test一小時以內一分鐘一格() {
        XCTAssertEqual(PixelSunArc.each(minutes: 25), 1)
        XCTAssertEqual(PixelSunArc.cells(minutes: 25), 25)
        XCTAssertEqual(PixelSunArc.each(minutes: 60), 1)
        XCTAssertEqual(PixelSunArc.cells(minutes: 60), 60)
    }

    func test超過一小時一格代表兩三分鐘() {
        // 61 分：兩分鐘一格，31 格（最後一格只有一分鐘）
        XCTAssertEqual(PixelSunArc.each(minutes: 61), 2)
        XCTAssertEqual(PixelSunArc.cells(minutes: 61), 31)
        XCTAssertEqual(PixelSunArc.each(minutes: 90), 2)
        XCTAssertEqual(PixelSunArc.cells(minutes: 90), 45)
        XCTAssertEqual(PixelSunArc.cells(minutes: 120), 60)
        // 121 分：三分鐘一格，41 格
        XCTAssertEqual(PixelSunArc.each(minutes: 121), 3)
        XCTAssertEqual(PixelSunArc.cells(minutes: 121), 41)
        XCTAssertEqual(PixelSunArc.each(minutes: 180), 3)
        XCTAssertEqual(PixelSunArc.cells(minutes: 180), 60)
    }

    func test再長也不超過六十格() {
        for minutes in [181.0, 240, 600, 1440, 5000] {
            XCTAssertLessThanOrEqual(
                PixelSunArc.cells(minutes: minutes), Tokens.PixelHome.arcMost, "\(minutes)"
            )
        }
        // 最長當 1440 分算：24 分鐘一格，60 格
        XCTAssertEqual(PixelSunArc.each(minutes: 5000), 24)
        XCTAssertEqual(PixelSunArc.cells(minutes: 5000), 60)
    }

    func test不滿一分鐘與壞掉的數字當一格() {
        XCTAssertEqual(PixelSunArc.cells(minutes: 0.5), 1)
        XCTAssertEqual(PixelSunArc.cells(minutes: 0), 1)
        XCTAssertEqual(PixelSunArc.cells(minutes: -3), 1)
        XCTAssertEqual(PixelSunArc.cells(minutes: .nan), 1)
        // 尾巴不滿一分鐘也算一格
        XCTAssertEqual(PixelSunArc.cells(minutes: 25.5), 26)
    }

    // MARK: 走到第幾格

    func test每滿一分鐘走一格() {
        XCTAssertEqual(PixelSunArc.done(elapsedMs: 0, minutes: 25), 0)
        XCTAssertEqual(PixelSunArc.done(elapsedMs: 10 * Moment.minute, minutes: 25), 10)
        // 差 0.4 秒到第十分鐘：算走到了；差 0.6 秒：還在第九格
        XCTAssertEqual(PixelSunArc.done(elapsedMs: 10 * Moment.minute - 400, minutes: 25), 10)
        XCTAssertEqual(PixelSunArc.done(elapsedMs: 10 * Moment.minute - 600, minutes: 25), 9)
    }

    func test長的趟每滿一格的分鐘數才走一格() {
        // 90 分兩分鐘一格：45 分走到第 22 格
        XCTAssertEqual(PixelSunArc.done(elapsedMs: 45 * Moment.minute, minutes: 90), 22)
        // 180 分三分鐘一格：90 分走到第 30 格
        XCTAssertEqual(PixelSunArc.done(elapsedMs: 90 * Moment.minute, minutes: 180), 30)
    }

    func test走過頭停在最後一格壞掉的時間不走() {
        XCTAssertEqual(PixelSunArc.done(elapsedMs: 30 * Moment.minute, minutes: 25), 25)
        XCTAssertEqual(PixelSunArc.done(elapsedMs: -5 * Moment.minute, minutes: 25), 0)
        XCTAssertEqual(PixelSunArc.done(elapsedMs: .nan, minutes: 25), 0)
    }

    func test從這一趟算出弧線() {
        let run = FocusRun(
            typeId: "t1", len: 25, startedAt: start, endAt: start + 25 * Moment.minute
        )
        let arc = PixelSunArc(run: run, now: start + 10 * Moment.minute, top: 80)
        XCTAssertEqual(arc, PixelSunArc(top: 80, cells: 25, done: 10))
    }

    func test再做一下的那一段整條走完() {
        var run = FocusRun(
            typeId: "t1", len: 25, startedAt: start, endAt: start + 25 * Moment.minute
        )
        run.flowed = true
        let arc = PixelSunArc(run: run, now: start + 40 * Moment.minute, top: 80)
        XCTAssertEqual(arc.cells, 25)
        XCTAssertEqual(arc.done, 25)
    }

    // MARK: 弧線的框與點

    func test弧線的框左右縮進去下緣比地平線高() {
        // 一格 3 點：左右各縮 9 格＝27 點，下緣比地平線高 20 格＝60 點
        let box = PixelSunArc.box(width: 393, top: 100, horizon: 500, cell: 3)
        XCTAssertEqual(box, CGRect(x: 27, y: 100, width: 339, height: 340))
    }

    func test最高點比下緣還低時框沒有高度() {
        let box = PixelSunArc.box(width: 393, top: 460, horizon: 500, cell: 3)
        XCTAssertEqual(box.height, 0)
        XCTAssertEqual(box.minY, 440)
        // 窄到縮不進去：寬度是 0，不是負的
        XCTAssertEqual(PixelSunArc.box(width: 40, top: 100, horizon: 500, cell: 3).width, 0)
    }

    func test弧線兩端在下緣最高點在正中() {
        let box = CGRect(x: 27, y: 100, width: 339, height: 340)
        let left = PixelSunArc.point(in: box, at: 0)
        XCTAssertEqual(left.x, 27, accuracy: 1e-9)
        XCTAssertEqual(left.y, 440, accuracy: 1e-9)
        let peak = PixelSunArc.point(in: box, at: 0.5)
        XCTAssertEqual(peak.x, 196.5, accuracy: 1e-9)
        XCTAssertEqual(peak.y, 100, accuracy: 1e-9)
        let right = PixelSunArc.point(in: box, at: 1)
        XCTAssertEqual(right.x, 366, accuracy: 1e-9)
        XCTAssertEqual(right.y, 440, accuracy: 1e-9)
    }

    func test弧線上的點超出範圍就停在兩端() {
        let box = CGRect(x: 27, y: 100, width: 339, height: 340)
        XCTAssertEqual(PixelSunArc.point(in: box, at: -1).x, 27, accuracy: 1e-9)
        XCTAssertEqual(PixelSunArc.point(in: box, at: 2).x, 366, accuracy: 1e-9)
        XCTAssertEqual(PixelSunArc.point(in: box, at: .nan).x, 366, accuracy: 1e-9)
    }

    // MARK: 地平線

    func test大手機地面拿原本的大小() {
        // 天空那一塊下緣 300，加上間距還碰不到：地平線＝場景高 − 地面原本的高
        let sky = CGRect(x: 0, y: 60, width: 393, height: 240)
        XCTAssertEqual(HomeSkyline.horizon(sky: sky, height: 700, ground: 312), 388)
    }

    func test小手機與大字級先讓天空那一塊放得下() {
        // 天空那一塊下緣 420：地平線讓到它下面再留間距，地面跟著變矮
        let sky = CGRect(x: 0, y: 20, width: 320, height: 400)
        let line = HomeSkyline.horizon(sky: sky, height: 560, ground: 312)
        XCTAssertEqual(line, 420 + Tokens.TribePage.skyGap)
        XCTAssertGreaterThan(line, 560 - 312)
    }

    func test地平線不會壓到天空那一塊() {
        for bottom in stride(from: CGFloat(100), through: 700, by: 50) {
            let sky = CGRect(x: 0, y: 0, width: 393, height: bottom)
            let line = HomeSkyline.horizon(sky: sky, height: 700, ground: 312)
            XCTAssertGreaterThanOrEqual(line, bottom + Tokens.TribePage.skyGap, "\(bottom)")
            XCTAssertGreaterThanOrEqual(line, 388, "\(bottom)")
        }
    }
}

/// 首頁物資條一排幾格、這一趟換幾份（用部落自己的算法試算）、新加的那兩句字。
final class PixelHomeGainTests: XCTestCase {
    private let noon = Moment.local(2026, 11, 3, 12)

    // MARK: 物資條一排幾格

    func test五種以內一排五格() {
        XCTAssertEqual(TribeStockRow.perRow(count: 1, isBig: false), 5)
        XCTAssertEqual(TribeStockRow.perRow(count: 5, isBig: false), 5)
    }

    func test超過五種或大字級一排三格() {
        XCTAssertEqual(TribeStockRow.perRow(count: 6, isBig: false), 3)
        XCTAssertEqual(TribeStockRow.perRow(count: 2, isBig: true), 3)
        XCTAssertEqual(TribeStockRow.perRow(count: 6, isBig: true), 3)
    }

    // MARK: 這一趟換幾份

    /// 11 月 3 日已經有一顆「工作」這麼多分鐘（從半夜開始算，收下時刻都在中午以前）。
    private func worked(_ minutes: Double) -> AppState {
        var record = Store.blank()
        record.days[Sample.key(3)] = November.day(
            November.bean(3, 0, 0, len: minutes, typeId: "t2")
        )
        return record
    }

    private func gain(_ record: AppState, len: Double) -> Int {
        let trip = HomeYield.Trip(
            typeId: "t2",
            len: len,
            dayKey: Sample.key(3),
            keptAt: noon + len * Moment.minute
        )
        return HomeYield.amount(record, tree: TreeLog(), trip: trip)
    }

    func test平常一分鐘換一份() {
        XCTAssertEqual(gain(Store.blank(), len: 25), 25)
        XCTAssertEqual(gain(worked(100), len: 50), 50)
    }

    func test當天滿六小時之後減半() {
        // 已經 360 分：再 30 分只給 15 份
        XCTAssertEqual(gain(worked(360), len: 30), 15)
        // 已經 350 分：前 10 分全額、後 20 分減半
        XCTAssertEqual(gain(worked(350), len: 30), 20)
    }

    func test當天滿十小時之後是零() {
        XCTAssertEqual(gain(worked(600), len: 25), 0)
        // 已經 590 分：只剩 10 分還給，減半是 5 份
        XCTAssertEqual(gain(worked(590), len: 25), 5)
    }

    func test壞掉的長度是零而且不動原本的紀錄() {
        let record = worked(100)
        XCTAssertEqual(gain(record, len: 0), 0)
        XCTAssertEqual(gain(record, len: -5), 0)
        XCTAssertEqual(gain(record, len: .nan), 0)
        XCTAssertEqual(record.days[Sample.key(3)]?.beans.count, 1)
    }

    /// 介面改版 DD8：專注中那一行原本只拿原本的長度算，延長過的那一趟會比鈴響頁寫的少。
    func test計時中延長過的那一段也算跟鈴響頁同一個數字() {
        var longer = FocusRun(
            typeId: "t2", len: 25, startedAt: noon, endAt: noon + 40 * Moment.minute
        )
        longer.flowed = true
        longer.flowMin = 15
        let trip = HomeYield.trip(of: longer, typeId: "t2")
        XCTAssertEqual(trip.typeId, "t2")
        XCTAssertEqual(trip.len, 40)
        XCTAssertEqual(trip.dayKey, Machine.dayKey(of: longer))
        XCTAssertEqual(trip.keptAt, longer.endAt)
        let blank = Store.blank()
        let amount = HomeYield.amount(blank, tree: TreeLog(), trip: trip)
        XCTAssertEqual(amount, 40)
        let bell = PixelBellGain.find(blank, run: longer, tree: TreeLog(), stocks: [])
        XCTAssertEqual(bell?.amount, amount)
    }

    func test計時中沒延長的那一趟就是原本的長度() {
        let plain = FocusRun(
            typeId: "t2", len: 25, startedAt: noon, endAt: noon + 25 * Moment.minute
        )
        let trip = HomeYield.trip(of: plain, typeId: "t2")
        XCTAssertEqual(trip.len, 25)
        XCTAssertEqual(HomeYield.amount(Store.blank(), tree: TreeLog(), trip: trip), 25)
    }

    // MARK: 新加的字

    func test待機那一行講這一趟多長換什麼幾份() {
        XCTAssertEqual(
            WordsPixelHome.idleYield(
                tag: "專注",
                len: 25,
                shares: [
                    GroveShare(goods: .wood, amount: 15), GroveShare(goods: .stone, amount: 10),
                ]
            ),
            "專注 25 分，帶回木頭 15、石頭 10"
        )
        XCTAssertEqual(
            WordsPixelHome.idleYield(
                tag: "工作",
                len: 50,
                shares: [GroveShare(goods: .stone, amount: 20)]
            ),
            "工作 50 分，帶回石頭 20"
        )
    }

    func test專注中那一行講走完換什麼幾份() {
        XCTAssertEqual(
            WordsPixelHome.focusYield([GroveShare(goods: .grain, amount: 25)]), "走完帶回穀子 25"
        )
    }
}
