@testable import Douzhang
import XCTest

/// 疊房子那一份什麼時候建、什麼時候收掉（算法在 PixelBuildPlayTests）。
/// 收掉之後 play 是 nil、還沒到的震與拜都不來：場景就是真的狀態。
@MainActor
final class TribeDeskRaisingTests: XCTestCase {
    private let now = Moment.local(2026, 11, 18, 12)
    private let seat = UUID()
    private lazy var book = TribeBook(folder: nil, defaults: nil)
    /// 11 月 3 日一趟「工作」60 分：小東西 50 份蓋得完，以前的工地只夠送一部分
    private let state: AppState = {
        var record = Store.blank()
        record.days[Sample.key(3)] = November.day(
            SackSample.quiet(November.bean(3, 8, 0, len: 60, typeId: "t2"))
        )
        return record
    }()

    private func makeDesk(isWatched: Bool = true) -> TribeDesk {
        let desk = TribeDesk()
        desk.refresh(state, book: book, now: now)
        if isWatched {
            desk.watch(seat, isOn: true)
        }
        return desk
    }

    private func start(_ desk: TribeDesk, tier: Int = 0, at plot: Int = 0) throws {
        let offers = desk.snapshot?.offers ?? []
        let offer = try XCTUnwrap(offers.first { $0.god == .forge && $0.tier == tier })
        desk.tap(plot)
        desk.start(offer, state: state, book: book, now: now)
    }

    func test看得到才疊資料當場就是真的疊完才拜才震才講() async throws {
        let desk = makeDesk()
        try start(desk)
        let play = try XCTUnwrap(desk.raising.play)
        XCTAssertTrue(play.layers.isWhole)
        XCTAssertTrue(play.wasEmpty)
        // 等半頁收起來
        XCTAssertLessThan(play.past(Date.now.timeIntervalSinceReferenceDate), 0)
        XCTAssertEqual(desk.snapshot?.plots[0].built?.isDone, true)
        XCTAssertNil(desk.picked)
        XCTAssertNil(desk.worship)
        XCTAssertNil(desk.toast)
        XCTAssertEqual(desk.finished, 0)
        try await Task.sleep(for: .seconds(Tokens.Layers.sheetWait + play.layers.done + 0.3))
        // 雲端機器會整台頓一兩秒，睡醒時還沒輪到疊完那一下
        await CloudStage.until("疊完") {
            desk.finished == 1 && desk.raising.play?.isRaised != false
        }
        XCTAssertEqual(desk.finished, 1)
        XCTAssertEqual(desk.worship, PixelWorship(plot: 0, full: true, seq: 1, cheers: true))
        XCTAssertNotNil(desk.toast)
        XCTAssertTrue(desk.raising.play?.isRaised ?? true)
        XCTAssertEqual(desk.raising.knock?.isDone, true)
        try await Task.sleep(for: .seconds(1))
        await CloudStage.until("光點散完") { !desk.isRaising }
        XCTAssertEqual(desk.finished, 1)
    }

    func test只送一部分疊到那個高度不震() async throws {
        book.adopt(TribeSheet(plots: [0: TribeSample.plot("t2", tier: 1, paid: 10)]))
        let desk = makeDesk()
        desk.tap(0)
        desk.give(state: state, book: book, now: now)
        let play = try XCTUnwrap(desk.raising.play)
        XCTAssertFalse(play.layers.isWhole)
        XCTAssertGreaterThan(play.layers.into, 0)
        try await Task.sleep(for: .seconds(Tokens.Layers.sheetWait + play.ends + 0.4))
        await CloudStage.until("疊到那個高度") { !desk.isRaising }
        XCTAssertEqual(desk.finished, 0)
        XCTAssertEqual(desk.worship, PixelWorship(plot: 0, full: false, seq: 1))
    }

    func test沒有場景在看就當場蓋好() throws {
        let desk = makeDesk(isWatched: false)
        try start(desk)
        XCTAssertNil(desk.raising.play)
        XCTAssertEqual(desk.finished, 1)
        XCTAssertEqual(desk.worship, PixelWorship(plot: 0, full: true, seq: 1))
        XCTAssertNotNil(desk.toast)
    }

    func test又開始計時收掉之後不拜不震不講() async throws {
        let desk = makeDesk()
        try start(desk)
        desk.leftHome(.focus)
        XCTAssertFalse(desk.isRaising)
        try await Task.sleep(for: .seconds(2.3))
        XCTAssertNil(desk.worship)
        XCTAssertNil(desk.toast)
        XCTAssertNil(desk.raising.knock)
        XCTAssertEqual(desk.finished, 0)
    }

    func test看不到了或換一頁看直接是真的那句話照講() throws {
        let desk = makeDesk()
        try start(desk)
        desk.watch(seat, isOn: false, speaks: true)
        XCTAssertFalse(desk.isRaising)
        XCTAssertNotNil(desk.toast)
        XCTAssertEqual(desk.finished, 0)
        XCTAssertNil(desk.worship)
        // 整頁部落蓋上來：多一個場景也收
        let other = makeDesk()
        other.tap(0)
        other.clear(state: state, book: book, now: now)
        try start(other)
        XCTAssertTrue(other.isRaising)
        other.watch(UUID(), isOn: true)
        XCTAssertFalse(other.isRaising)
    }

    func test拆掉搬家別台改了那塊地都收掉() throws {
        let desk = makeDesk()
        try start(desk)
        desk.tap(0)
        desk.clear(state: state, book: book, now: now)
        XCTAssertFalse(desk.isRaising)
        try start(desk)
        XCTAssertTrue(desk.isRaising)
        desk.beginMove(from: 0)
        desk.place(at: 1, state: state, book: book, trips: nil, now: now)
        XCTAssertFalse(desk.isRaising)
        desk.tap(1)
        desk.clear(state: state, book: book, now: now)
        try start(desk)
        // 沒經過畫面就變了：跟別台合進來一樣
        desk.refresh(state, book: book, now: now)
        XCTAssertTrue(desk.isRaising)
        book.reset()
        desk.refresh(state, book: book, now: now)
        XCTAssertFalse(desk.isRaising)
        XCTAssertNil(desk.raising.owed)
    }

    func test地面只有正在疊的時候切開那一小張跟那塊地對齊() throws {
        let desk = makeDesk()
        try start(desk)
        let play = try XCTUnwrap(desk.raising.play)
        let grid = PixelFieldGrid(
            size: CGSize(width: 402, height: 727),
            horizonY: 424,
            displayScale: 3
        )
        var painter = PixelFieldPainter(
            era: .stone,
            plots: desk.snapshot?.plots ?? [],
            picked: nil,
            dark: false,
            grid: grid
        )
        XCTAssertNil(painter.rising)
        painter.build = play
        XCTAssertEqual(painter.rising?.build, play)
        let area = painter.area(of: play)
        let frame = grid.frame(of: play.plot)
        XCTAssertEqual(area.maxY, frame.maxY, accuracy: 0.001)
        XCTAssertLessThanOrEqual(area.minX, frame.minX)
        XCTAssertGreaterThanOrEqual(area.maxX, frame.maxX)
        // 疊完了、地上沒有東西：照真的狀態畫成一張
        var last = play
        last.isRaised = true
        painter.build = last
        XCTAssertNil(painter.rising)
        painter.build = play
        painter.plots = []
        XCTAssertNil(painter.rising)
    }

    func test定格三張跳起來那張村民也定格() throws {
        let desk = makeDesk(isWatched: false)
        try start(desk)
        desk.pose(raising: .stack)
        XCTAssertNotNil(desk.raising.play?.hold)
        XCTAssertEqual(desk.worship?.hold, false)
        desk.pose(raising: .hop)
        XCTAssertEqual(desk.worship?.hold, true)
        XCTAssertEqual(desk.worship?.cheers, true)
    }
}
