@testable import Douzhang
import XCTest

/// 新手帶路在畫面上的那幾件事：村民講哪一句、什麼時候收掉、休息那頁點地開什麼。
@MainActor
final class TribeDeskGuideTests: XCTestCase {
    private let now = GuideSample.now
    private let state = TribeSample.have(["t1": 25])

    private func makeDesk(_ record: AppState, book: TribeBook) -> TribeDesk {
        let desk = TribeDesk()
        desk.refresh(record, book: book, now: now)
        return desk
    }

    private func makeBook() -> TribeBook {
        TribeBook(folder: nil, defaults: nil)
    }

    /// 跟用手點一樣：點地、選單只有一樣、按「蓋」。
    private func plant(_ desk: TribeDesk, _ record: AppState, book: TribeBook) {
        desk.tap(1)
        guard case let .plant(offer)? = desk.snapshot?.step else {
            XCTFail("還沒到蓋第一樣")
            return
        }
        desk.start(offer, state: record, book: book, now: now)
    }

    func test第一次打開講去專注休息那頁不講() {
        let desk = makeDesk(Store.blank(), book: makeBook())
        let talk = desk.talk(goods: .stone, isResting: false)
        XCTAssertEqual(talk, TribeTalk(text: WordsTribeGuide.focus(.stone), pose: .walk))
        XCTAssertNil(desk.talk(goods: .stone, isResting: true))
        XCTAssertFalse(desk.asksForPlot)
        XCTAssertTrue(desk.isTalking)
    }

    func test收下第一趟休息那頁直接點地蓋好才換回開整頁() throws {
        let book = makeBook()
        let desk = makeDesk(state, book: book)
        let ask = TribeTalk(text: WordsTribeGuide.plant, pose: .raise)
        XCTAssertEqual(desk.talk(goods: .grain, isResting: true), ask)
        XCTAssertEqual(desk.talk(goods: .grain, isResting: false), ask)
        XCTAssertTrue(desk.asksForPlot)
        XCTAssertNil(desk.firstBuilt)
        XCTAssertFalse(desk.opensWhole(.rest))
        XCTAssertFalse(desk.opensWhole(.idle))
        plant(desk, state, book: book)
        XCTAssertNil(desk.picked)
        XCTAssertEqual(desk.finished, 1)
        XCTAssertEqual(desk.worship, PixelWorship(plot: 1, full: true, seq: 1))
        XCTAssertEqual(desk.firstBuilt?.paid, 25)
        XCTAssertFalse(desk.asksForPlot)
        XCTAssertTrue(desk.opensWhole(.rest))
        XCTAssertFalse(desk.opensWhole(.idle))
        let item = try XCTUnwrap(desk.snapshot?.grove.next.item)
        let next = TribeTalk(text: WordsTribeGuide.next(item), pose: .raise)
        XCTAssertEqual(desk.talk(goods: .grain, isResting: true), next)
        // 蓋過的當下已經算過，畫面不用再算一次
        XCTAssertTrue(desk.isFresh(book, sheet: nil))
    }

    func test開始下一趟就收掉村民走回去() {
        let book = makeBook()
        let desk = makeDesk(state, book: book)
        plant(desk, state, book: book)
        // 只是把部落關掉、響了：還是同一步
        for phase in [Phase.idle, .bell, .rest] {
            desk.leftHome(phase)
            XCTAssertNotNil(desk.firstBuilt)
            XCTAssertNil(desk.hushed)
        }
        desk.leftHome(.focus)
        XCTAssertNil(desk.firstBuilt)
        XCTAssertNil(desk.talk(goods: .grain, isResting: false))
        XCTAssertNotNil(desk.hushed)
        // 不到五分鐘就停、沒有紀錄：再開始一次也沒有人在講話，不用再走回去
        desk.hushed = nil
        desk.refresh(state, book: book, now: now)
        XCTAssertNil(desk.firstBuilt)
        desk.leftHome(.focus)
        XCTAssertNil(desk.firstBuilt)
        XCTAssertNil(desk.hushed)
    }

    func test開始計時就把拜的訊號收掉停下來不會再拜一次() {
        let book = makeBook()
        let desk = makeDesk(state, book: book)
        plant(desk, state, book: book)
        for phase in [Phase.idle, .bell, .rest] {
            desk.leftHome(phase)
            XCTAssertNotNil(desk.worship)
        }
        desk.leftHome(.focus)
        XCTAssertNil(desk.worship)
        // 下一次拜照樣是新的一次
        desk.bow(at: 1, full: true, shakes: false)
        XCTAssertEqual(desk.worship?.seq, 2)
    }

    func test還在第一步就開始不會記成過了() {
        let book = makeBook()
        let desk = makeDesk(Store.blank(), book: book)
        desk.leftHome(.focus)
        XCTAssertFalse(desk.hasMovedOn)
        XCTAssertNotNil(desk.hushed)
        XCTAssertNotNil(desk.talk(goods: .grain, isResting: false))
    }

    func test清除資料之後從第一句重新來() {
        let book = makeBook()
        let desk = makeDesk(state, book: book)
        plant(desk, state, book: book)
        desk.leftHome(.focus)
        XCTAssertTrue(desk.hasMovedOn)
        book.reset()
        desk.refresh(Store.blank(), book: book, now: now)
        XCTAssertEqual(desk.snapshot?.step, .focus)
        desk.leftHome(.focus)
        desk.refresh(state, book: book, now: now)
        plant(desk, state, book: book)
        XCTAssertNotNil(desk.firstBuilt)
    }

    func test別台拆光了只有時刻變也要重算() {
        let book = makeBook()
        let desk = makeDesk(state, book: book)
        XCTAssertTrue(desk.asksForPlot)
        book.take([TribeSheet(marks: [6: now])])
        XCTAssertTrue(book.plots.isEmpty)
        XCTAssertFalse(desk.isFresh(book, sheet: nil))
        desk.refresh(state, book: book, now: now)
        XCTAssertFalse(desk.asksForPlot)
        XCTAssertNil(desk.talk(goods: .grain, isResting: false))
    }
}

/// 泡泡的尾巴、位置，與講完話走回去的那一段。
final class PixelTalkTests: XCTestCase {
    private let unit: CGFloat = 3

    func test尾巴一階一階縮底色在線裡面() {
        let line = PixelTalkMath.tail(unit: unit, isFace: false)
        let face = PixelTalkMath.tail(unit: unit, isFace: true)
        XCTAssertEqual(line.map(\.width), [15, 9, 3])
        XCTAssertEqual(line.map(\.minY), [3, 6, 9])
        XCTAssertEqual(face.map(\.width), [15, 9, 3])
        XCTAssertEqual(face.map(\.minY), [0, 3, 6])
        let size = PixelTalkMath.tailSize(unit: unit)
        XCTAssertEqual(size, CGSize(width: 15, height: 12))
        // 每一列都置中、不超出尾巴的框
        for bar in line + face {
            XCTAssertEqual(bar.midX, size.width / 2)
            XCTAssertLessThanOrEqual(bar.maxY, size.height)
        }
    }

    func test尾巴對著村民不跑到角外面() {
        XCTAssertEqual(PixelTalkMath.tailLeft(tipX: 100, unit: unit), 93)
        XCTAssertEqual(PixelTalkMath.tailLeft(tipX: 0, unit: unit), 6)
        // 泡泡再窄，尾巴右邊也還有角的位置
        XCTAssertEqual(PixelTalkMath.least(tipX: 100, unit: unit), 114)
        XCTAssertEqual(PixelTalkMath.least(tipX: 0, unit: unit), 27)
    }

    func test尖在講話的村民頭頂營火的左邊() {
        let grid = PixelFieldGrid(
            size: CGSize(width: 393, height: 700),
            horizonY: 388,
            displayScale: 3
        )
        let fire = grid.fireCol(width: PixelArtScenery.campfire.width)
        for era in TribeEra.allCases {
            for pose in [PixelPose.walk, .raise] {
                let tip = grid.talkTip(pose, era: era)
                XCTAssertGreaterThan(tip.x, Tokens.PixelTalk.side)
                XCTAssertLessThan(tip.x, CGFloat(fire * grid.unit) / grid.scale)
                XCTAssertGreaterThan(tip.y, 388)
                XCTAssertLessThan(tip.y, CGFloat(grid.frontFoot) / grid.scale)
            }
        }
    }

    func test走回去走到第幾格走完了就沒有() throws {
        let whole = Tokens.TribeArt.leaveTime
        let first = try XCTUnwrap(PixelTalkMath.walker(since: 1000, time: 1000, cols: 150))
        XCTAssertEqual(first, Tokens.TribeArt.askShare * 142, accuracy: 1e-9)
        let last = try XCTUnwrap(
            PixelTalkMath.walker(since: 1000, time: 1000 + whole - 1e-6, cols: 150)
        )
        let usual = PixelStroll.col(0, time: 1000 + whole, cols: 150)
        XCTAssertEqual(last, usual, accuracy: 0.01)
        XCTAssertNil(PixelTalkMath.walker(since: 1000, time: 1000 + whole, cols: 150))
        XCTAssertNil(PixelTalkMath.walker(since: .nan, time: 1000, cols: 150))
    }

    func test講完從講話的地方走回去不用跳的() {
        let start = Tokens.TribeArt.askShare
        let whole = Tokens.TribeArt.leaveTime
        // 畫面的時刻可能比講完那一刻早一點點：站在原地
        XCTAssertEqual(PixelTalkMath.strolled(to: 0.9, past: -0.1), start)
        XCTAssertEqual(PixelTalkMath.strolled(to: 0.9, past: 0), start)
        XCTAssertEqual(PixelTalkMath.strolled(to: 0.9, past: whole / 2), 0.6, accuracy: 1e-9)
        XCTAssertEqual(PixelTalkMath.strolled(to: 0.9, past: whole), 0.9, accuracy: 1e-9)
        XCTAssertEqual(PixelTalkMath.strolled(to: 0.1, past: whole * 9), 0.1, accuracy: 1e-9)
        // 從頭到尾一格畫面走不到兩格
        let beat = 1.0 / 60
        var last = start
        for tick in 0 ... 80 {
            let here = PixelTalkMath.strolled(to: 1, past: Double(tick) * beat)
            XCTAssertLessThan(abs(here - last) * 112, 2)
            last = here
        }
    }
}

/// 新手帶路的字與讀屏。
final class WordsTribeGuideTests: XCTestCase {
    private func offer(_ cost: Int) throws -> TribeOffer {
        let shot = GuideSample.shot(TribeSample.have(["t1": cost]))
        return try XCTUnwrap(GuideSample.small(shot))
    }

    func test第一句的物資跟著標籤換讀屏接成一句() {
        XCTAssertEqual(WordsTribeGuide.focus(.stone), "按「開始」去專注，\n我去幫你搬石頭。")
        XCTAssertEqual(
            WordsTribeGuide.spoken(WordsTribeGuide.focus(.clay)),
            "村民說：按「開始」去專注，我去幫你搬陶土。"
        )
        XCTAssertEqual(
            WordsTribeGuide.spoken(WordsTribeGuide.plant),
            "村民說：搬回來了！這些夠蓋第一樣，點一塊地。"
        )
        XCTAssertEqual(
            WordsTribeGuide.spoken(WordsTribeGuide.next(nil)),
            "村民說：下一趟搬回來的，再挑一樣蓋。"
        )
        // 一棵樹（LL 規格 4.2）：帶下一樣的名字
        let well = GroveItem(god: .earth, tier: 2)
        XCTAssertEqual(
            WordsTribeGuide.spoken(WordsTribeGuide.next(well)),
            "村民說：下一趟先搬水井缺的，想換就去科技樹釘別的。"
        )
    }

    func test選單下面那一行() throws {
        let gain = Tribe.lastGain(TribeSample.have(["t1": 25]))
        XCTAssertEqual(
            try WordsTribeGuide.firstNote(offer(25), gain: gain),
            "第一樣東西，這一趟換到幾份就收幾份。之後的麥田一個 50 份。"
        )
        // 倉庫裡不只這一趟的
        XCTAssertEqual(
            try WordsTribeGuide.firstNote(offer(40), gain: gain),
            "第一樣東西，倉庫有幾份就收幾份。之後的麥田一個 50 份。"
        )
        XCTAssertEqual(
            try WordsTribeGuide.firstNote(offer(50), gain: gain),
            "第一樣東西收 50 份，之後的麥田也是一個 50 份。"
        )
    }

    func test花光寫用完了讀屏念同一個說法() throws {
        let plots = [0: GuideSample.first(25)]
        let shot = GuideSample.shot(TribeSample.have(["t1": 25]), plots: plots)
        let stock = try XCTUnwrap(shot.stock("t1"))
        XCTAssertEqual(stock.balance, 0)
        // 花光的那一格還在，不會整條不見
        let rows = TribeStockRow.rows(shot.stocks, first: "grain")
        XCTAssertEqual(rows.map { $0.map(\.id) }, [["grain"]])
        XCTAssertEqual(WordsTribeGuide.usedUp, "用完了")
        let spoken = WordsTribeUI.stockSpoken(stock)
        XCTAssertTrue(spoken.hasPrefix("穀子" + WordsTribeGuide.usedUp), spoken)
        let built = try XCTUnwrap(TribeSample.built(shot.plots[0]))
        XCTAssertEqual(WordsTribeGuide.built(built), "麥田蓋好了")
    }
}
