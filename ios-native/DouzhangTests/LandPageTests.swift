@testable import Douzhang
import XCTest

/// 迷霧地圖畫面自己的算法：從哪一格開始畫、霧散了幾成、捲到哪裡、東西怎麼排、讀屏先念哪一格。
@MainActor
final class LandPageTests: XCTestCase {
    private let berry = TripItem.find(TripFind(place: .river, number: 1))
    private let nest = TripItem.find(TripFind(place: .forest, number: 5))
    private let stone = TripItem.find(TripFind(place: .mountain, number: 1))

    private func shot(
        items: [TripItem] = [.fire],
        fresh: Set<TripItem> = [],
        made: [MixKind: Millis] = [:],
        edge: Set<LandSpot> = [],
        signs: [LandSpot: LandSign] = [:]
    ) -> TripSnapshot {
        var next = TripShotSample.blank()
        next.items = items
        next.fresh = fresh
        next.made = made
        next.edge = edge
        next.signs = signs
        return next
    }

    // MARK: 從哪一格開始畫

    func test那一格擺在中間而且蓋滿畫面() {
        let center = CGPoint(x: 200, y: 300)
        let size = CGSize(width: 400, height: 800)
        let frame = LandFrame(spot: .home, center: center, size: size)
        XCTAssertEqual(frame.top, LandSpot(x: -4, y: -6))
        XCTAssertEqual(frame.offset, CGSize(width: -16, height: -12))
        XCTAssertEqual(frame.columns, 9)
        XCTAssertEqual(frame.rows, 17)
        let cell = Tokens.Land.cell
        XCTAssertGreaterThanOrEqual(frame.offset.width + CGFloat(frame.columns) * cell, 400)
        XCTAssertGreaterThanOrEqual(frame.offset.height + CGFloat(frame.rows) * cell, 800)
    }

    func test點的地方對到同一格() {
        let spot = LandSpot(x: 3, y: -2)
        let center = CGPoint(x: 187.5, y: 211.3)
        let frame = LandFrame(
            spot: spot,
            center: center,
            size: CGSize(width: 375, height: 667)
        )
        let cell = Tokens.Land.cell
        XCTAssertEqual(frame.spot(at: center), spot)
        XCTAssertEqual(frame.spot(at: .zero), frame.top)
        let right = CGPoint(x: center.x + cell, y: center.y)
        XCTAssertEqual(frame.spot(at: right), LandSpot(x: 4, y: -2))
        let above = CGPoint(x: center.x, y: center.y - cell)
        XCTAssertEqual(frame.spot(at: above), LandSpot(x: 3, y: -3))
    }

    /// 整數點在兩倍、三倍的螢幕上都是整數個像素，圖不會糊。
    func test往左上挪的是整數點() {
        for step in 0 ..< 10 {
            let center = CGPoint(x: 196.5 + Double(step) / 7, y: 250 + Double(step) / 3)
            let size = CGSize(width: 393, height: 852)
            let offset = LandFrame(spot: .home, center: center, size: size).offset
            XCTAssertEqual(offset.width, offset.width.rounded())
            XCTAssertEqual(offset.height, offset.height.rounded())
            XCTAssertLessThanOrEqual(offset.width, 0)
            XCTAssertLessThanOrEqual(offset.height, 0)
        }
    }

    func test整張外圍多畫三格雲() {
        let area = LandFrame.whole(LandMaker.map(7))
        XCTAssertEqual(area.top, LandSpot(x: -8, y: -8))
        XCTAssertEqual(area.columns, 17)
        XCTAssertEqual(area.rows, 17)
    }

    func test手機比整張高就多補幾格雲() {
        let map = LandMaker.map(7)
        XCTAssertEqual(LandFrame.rim(map, filling: .zero), 3)
        XCTAssertEqual(LandFrame.rim(map, filling: CGSize(width: 375, height: 667)), 3)
        let tall = CGSize(width: 440, height: 956)
        let area = LandFrame.whole(map, rim: LandFrame.rim(map, filling: tall))
        XCTAssertGreaterThanOrEqual(CGFloat(area.rows) * Tokens.Land.cell, tall.height)
    }

    // MARK: 霧與捲動

    func test霧照階散開() {
        XCTAssertEqual(LandStrip.share(-1), 0)
        XCTAssertEqual(LandStrip.share(0), 0)
        XCTAssertEqual(LandStrip.share(Tokens.LandPage.veilTime / 2), 0.5)
        XCTAssertEqual(LandStrip.share(Tokens.LandPage.veilTime * 0.51), 0.5)
        XCTAssertEqual(LandStrip.share(Tokens.LandPage.veilTime), 1)
        XCTAssertEqual(LandStrip.share(99), 1)
    }

    func test打開時擺中間但不捲出外面() {
        XCTAssertEqual(LandScrollView.offset(400, room: 400, content: 800), 200)
        XCTAssertEqual(LandScrollView.offset(100, room: 400, content: 800), 0)
        XCTAssertEqual(LandScrollView.offset(780, room: 400, content: 800), 400)
        XCTAssertEqual(LandScrollView.offset(100, room: 900, content: 800), 0)
    }

    // MARK: 東西與讀屏

    func test剛到手的在前用完的在後() {
        // 野莓只能湊果醬，湊成了就用完
        let made: [MixKind: Millis] = [.jam: 1]
        let now = shot(items: [.fire, nest, berry, stone], fresh: [nest], made: made)
        XCTAssertEqual(MixBoard.order(now), [nest, stone, .fire, berry])
    }

    func test讀屏先念近的看得到動靜的也念() {
        let near = LandSpot(x: 0, y: -1)
        let side = LandSpot(x: 1, y: 0)
        let far = LandSpot(x: 2, y: -2)
        let now = shot(edge: [side, near], signs: [far: .smoke, near: .sound])
        XCTAssertEqual(LandSpoken.fog(now), [near, side, far])
        // 不在邊緣的只講動靜，不講地形
        XCTAssertEqual(LandSpoken.text(far, in: now), "家的東北邊 4 格，那邊在冒煙。")
        XCTAssertEqual(LandSpoken.text(near, in: now).hasPrefix("家的北邊 1 格，"), true)
    }

    func test讀屏念得到亮著的與還能改建的據點() {
        let lit = LandSpot(x: 1, y: 0)
        let tent = LandSpot(x: 2, y: -3)
        let stone = LandSpot(x: -4, y: 0)
        var now = shot()
        now.news = [lit: TripGuest(number: 0, who: 4, isBack: false)]
        now.camps = [.home: 0, tent: 0, stone: 2]
        XCTAssertEqual(LandSpoken.lit(now), [lit])
        // 家從左上的「部落」進，改到最高的不用再念
        XCTAssertEqual(LandSpoken.camps(now), [tent])
    }
}
