@testable import Douzhang
import XCTest

private typealias Art = Tokens.Strata

/// 下地窖：走到幾成、途中反向接不接得上、兩層中間有沒有縫、什麼時候淡、掉土。
final class StrataGlideTests: XCTestCase {
    private let deep = 640.0
    private let scale = 3.0

    private func down(at now: Double = 0) -> StrataGlide {
        StrataGlide(isBelow: false).turned(below: true, now: now, isStill: false)
    }

    private func ticks(to end: Double) -> [Double] {
        Array(stride(from: 0.0, through: end, by: 1.0 / 120))
    }

    func test曲線兩頭是零和一一路往上起步軟停得更軟() {
        XCTAssertEqual(StrataGlide.curve(0), 0)
        XCTAssertEqual(StrataGlide.curve(1), 1)
        XCTAssertEqual(StrataGlide.curve(-3), 0)
        XCTAssertEqual(StrataGlide.curve(.infinity), 1)
        XCTAssertEqual(StrataGlide.curve(.nan), 1)
        // 原型的式子 1-(1-t)³(1+3t)
        XCTAssertEqual(StrataGlide.curve(0.5), 0.6875, accuracy: 0.000_001)
        var before = 0.0
        for part in ticks(to: 1) {
            let share = StrataGlide.curve(part)
            XCTAssertGreaterThanOrEqual(share, before)
            before = share
        }
        XCTAssertLessThan(StrataGlide.curve(0.05), 0.05)
        XCTAssertLessThan(1 - StrataGlide.curve(0.95), StrataGlide.curve(0.05))
    }

    func test停著的時候在原地地窖不在畫面樹上() {
        let ground = StrataGlide(isBelow: false)
        XCTAssertFalse(ground.showsCellar)
        XCTAssertFalse(ground.isMoving)
        XCTAssertEqual(ground.past(at: 123), .infinity)
        XCTAssertEqual(ground.share(at: .infinity), 0)
        XCTAssertEqual(ground.rise(at: .infinity, deep: deep, scale: scale), 0)
        XCTAssertEqual(ground.deckFade(at: .infinity), 1)

        let below = StrataGlide(isBelow: true)
        XCTAssertTrue(below.showsCellar)
        XCTAssertTrue(below.coversGround)
        XCTAssertEqual(below.rise(at: .infinity, deep: deep, scale: scale), deep)
        XCTAssertEqual(below.drop(at: .infinity, deep: deep, scale: scale), 0)
        XCTAssertEqual(below.roomFade(at: .infinity), 1)
        XCTAssertEqual(below.paperFade(at: .infinity), 1)
        XCTAssertEqual(below.turfFade(at: .infinity), 1)
        XCTAssertEqual(below.lag(at: .infinity, row: 3, deep: deep), 0)
    }

    func test兩層一起移中間沒有縫() {
        let back = StrataGlide(isBelow: true).turned(below: false, now: 0, isStill: false)
        for glide in [down(), back] {
            // 全長不是整數像素也一樣
            for long in [deep, 611.4, 0] {
                let whole = (long * scale).rounded() / scale
                for past in ticks(to: glide.ends) {
                    let rise = glide.rise(at: past, deep: long, scale: scale)
                    let drop = glide.drop(at: past, deep: long, scale: scale)
                    XCTAssertEqual(rise + drop, whole, accuracy: 0.000_001)
                    XCTAssertEqual(rise * scale, (rise * scale).rounded(), accuracy: 0.000_001)
                }
                let last = glide.drop(at: glide.ends, deep: long, scale: scale)
                XCTAssertEqual(last, glide.isBelow ? 0 : whole, accuracy: 0.000_001)
            }
        }
    }

    func test途中反向從當下的位置接連點不跳() {
        var glide = down(at: 100)
        var now = 100.0
        for step in 1 ... 8 {
            now += 0.07 + Double(step % 3) * 0.05
            let before = glide.past(at: now)
            let next = glide.turned(below: step % 2 == 0, now: now, isStill: false)
            for row in 0 ... Art.lateMost {
                let was = glide.share(at: before, row: row)
                let starts = next.share(at: next.past(at: now), row: row)
                XCTAssertEqual(starts, was, accuracy: 0.000_001)
            }
            glide = next
        }
        XCTAssertEqual(glide.share(at: glide.ends), glide.isBelow ? 1 : 0)
    }

    func test同一個方向再點一次不重頭走() {
        let glide = down(at: 10)
        XCTAssertEqual(glide.turned(below: true, now: 10.2, isStill: false), glide)
        let ground = StrataGlide(isBelow: false)
        XCTAssertEqual(ground.turned(below: false, now: 10, isStill: false), ground)
    }

    func test走完停好狀態跟一開始就停在那裡一樣() {
        XCTAssertEqual(down().settled, StrataGlide(isBelow: true))
        let back = down().turned(below: false, now: 0.2, isStill: false)
        XCTAssertTrue(back.showsCellar)
        XCTAssertEqual(back.settled, StrataGlide(isBelow: false))
        XCTAssertFalse(back.settled.showsCellar)
    }

    func test手機時鐘被往回調當剛出發() {
        XCTAssertEqual(down(at: 50).past(at: 20), 0)
        XCTAssertEqual(down(at: 50).past(at: .nan), .infinity)
    }

    func test面板下去時一張比一張晚回地面一起走() {
        let glide = down()
        for past in ticks(to: glide.ends) {
            for row in 1 ... Art.lateMost {
                let lag = glide.lag(at: past, row: row, deep: deep)
                // 晚的永遠在下面，不會疊到前一張
                XCTAssertGreaterThanOrEqual(lag, glide.lag(at: past, row: row - 1, deep: deep))
            }
        }
        // 比最多的那一張還後面的，跟它一起停
        XCTAssertEqual(glide.share(at: 0.3, row: 40), glide.share(at: 0.3, row: Art.lateMost))
        XCTAssertEqual(glide.lag(at: glide.ends, row: Art.lateMost, deep: deep), 0)
        let back = StrataGlide(isBelow: true).turned(below: false, now: 0, isStill: false)
        for past in ticks(to: back.ends) {
            XCTAssertEqual(back.lag(at: past, row: 4, deep: deep), 0)
        }
    }

    func test土層的鈕淡掉跟地窖的牌子淡入是同一段剛出發就點得到() {
        let glide = down()
        XCTAssertEqual(glide.deckFade(at: 0), 1)
        XCTAssertEqual(glide.roomFade(at: 0), Art.faintest)
        for past in ticks(to: glide.ends) {
            let share = glide.share(at: past)
            let deck = glide.deckFade(at: past)
            let room = glide.roomFade(at: past)
            XCTAssertGreaterThanOrEqual(min(deck, room), Art.faintest)
            if share <= Art.swapFrom {
                XCTAssertEqual(deck, 1)
            } else {
                // 走到四成時行囊那張紙不能是半透明的
                XCTAssertEqual(glide.paperFade(at: past), 1)
            }
            if share >= Art.swapFrom + Art.swapOver {
                XCTAssertEqual(room, 1, accuracy: 0.000_001)
            }
            // 還看得到主畫面的時候不畫第二條草地
            if share <= Art.turfFrom {
                XCTAssertEqual(glide.turfFade(at: past), 0)
            }
        }
        XCTAssertEqual(glide.turfFade(at: Art.time), 1, accuracy: 0.000_001)
    }

    func test走的時候地窖不鋪底停好才鋪() {
        XCTAssertFalse(down().coversGround)
        XCTAssertFalse(StrataGlide.posed(.half).coversGround)
        XCTAssertTrue(down().settled.coversGround)
    }

    func test減少動態只淡不移() {
        let glide = StrataGlide(isBelow: false).turned(below: true, now: 0, isStill: true)
        XCTAssertEqual(glide.ends, Art.stillTime)
        XCTAssertTrue(glide.coversGround)
        for past in ticks(to: glide.ends) {
            XCTAssertEqual(glide.rise(at: past, deep: deep, scale: scale), 0)
            XCTAssertEqual(glide.drop(at: past, deep: deep, scale: scale), 0)
            XCTAssertEqual(glide.lag(at: past, row: 2, deep: deep), 0)
            XCTAssertEqual(glide.deckFade(at: past), 1)
            XCTAssertEqual(glide.roomFade(at: past), 1)
            XCTAssertEqual(glide.paperFade(at: past), 1)
            XCTAssertEqual(glide.turfFade(at: past), 1)
            XCTAssertTrue(StrataCrumb.all(glide, at: past).isEmpty)
        }
        XCTAssertEqual(glide.veil(at: 0), Art.faintest)
        XCTAssertEqual(glide.veil(at: glide.ends), 1)
        XCTAssertEqual(down().veil(at: 0), 1)
    }

    func test定格在說好的那幾成() {
        let half = StrataGlide.posed(.half)
        XCTAssertEqual(half.share(at: half.past(at: 0)), 0.4, accuracy: 0.000_1)
        let late = StrataGlide.posed(.late)
        XCTAssertEqual(late.share(at: late.past(at: 99)), 0.85, accuracy: 0.000_1)
        XCTAssertFalse(late.isMoving)
        XCTAssertTrue(late.showsCellar)
        let crumbs = StrataGlide.posed(.crumbs)
        XCTAssertFalse(StrataCrumb.all(crumbs, at: crumbs.past(at: 0)).isEmpty)
        // 截圖走查把 page 換成倉庫時不會又排一趟
        XCTAssertEqual(half.turned(below: true, now: 5, isStill: false), half)
    }

    func test掉土只有下去走完之前淡完() {
        let glide = down()
        XCTAssertTrue(StrataCrumb.all(glide, at: Art.crumbWait - 0.01).isEmpty)
        XCTAssertTrue(StrataCrumb.all(glide, at: glide.ends + 0.01).isEmpty)
        XCTAssertTrue(StrataCrumb.all(glide, at: .infinity).isEmpty)
        var most = 0
        for past in ticks(to: glide.ends) {
            let crumbs = StrataCrumb.all(glide, at: past)
            most = max(most, crumbs.count)
            for crumb in crumbs {
                XCTAssertTrue((0 ..< Art.crumbCols).contains(crumb.col))
                XCTAssertGreaterThan(crumb.drop, 0)
                XCTAssertLessThanOrEqual(crumb.drop + Art.crumbCell, Art.crumbTall)
                XCTAssertTrue(crumb.fade > 0 && crumb.fade <= 1)
            }
        }
        XCTAssertEqual(most, Art.crumbCount)
        let back = glide.turned(below: false, now: 0.6, isStill: false)
        XCTAssertTrue(StrataCrumb.all(back, at: 0.5).isEmpty)
    }
}
