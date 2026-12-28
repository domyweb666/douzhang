@testable import Douzhang
import XCTest

/// 鈴響跟計時中同一個畫面（12-25）：「今天」那條的位置、地平線那排有沒有頂到狀態列、太陽停在終點。
final class BellLayoutTests: XCTestCase {
    /// 一支手機的場景：寬、從螢幕頂到土層上緣多高、上面安全區、一點幾個像素
    private struct Phone {
        var name: String
        var width: CGFloat
        var tall: CGFloat
        var safeTop: CGFloat
        var scale: CGFloat
    }

    private let phones = [
        Phone(name: "SE", width: 375, tall: 554, safeTop: 20, scale: 2),
        Phone(name: "17", width: 402, tall: 727, safeTop: 62, scale: 3),
        Phone(name: "Pro Max", width: 440, tall: 809, safeTop: 62, scale: 3),
    ]

    /// 平常字級時天空那一塊多高：牌子、物資條、標題、大數字、下面那行
    private let skyTall: CGFloat = 264
    /// 平常字級時「今天」那條多高：一行、兩行
    private let oneLine: CGFloat = 50
    private let twoLines: CGFloat = 74

    private func sky(_ phone: Phone) -> CGRect {
        let top = phone.safeTop + Tokens.Space.m
        return CGRect(x: 0, y: top, width: phone.width, height: skyTall)
    }

    private func grid(_ phone: Phone, era: TribeEra) -> PixelFieldGrid {
        let size = CGSize(width: phone.width, height: phone.tall)
        let line = HomeSkyline.horizon(
            sky: sky(phone),
            size: size,
            displayScale: phone.scale,
            era: era
        )
        return PixelFieldGrid(
            size: size,
            horizonY: line,
            displayScale: phone.scale,
            rows: TribeRule.shownRows(era)
        )
    }

    func test五個時代三種手機地平線那排都在安全區以下() {
        for phone in phones {
            for era in TribeEra.allCases {
                let made = grid(phone, era: era)
                let rise = PixelArtScenery.decor(era).rise * made.unit
                let top = CGFloat(made.horizonPx - rise) / made.scale
                XCTAssertGreaterThan(top, phone.safeTop, "\(phone.name) \(era)")
            }
        }
    }

    func test今天那條的底邊是最後一排地的腳最多蓋兩排() {
        for phone in phones {
            for era in TribeEra.allCases {
                let made = grid(phone, era: era)
                let spot = PixelBellSpot(grid: made)
                let last = made.frame(of: made.shown - 1)
                XCTAssertEqual(spot.foot, last.maxY, accuracy: 0.001)
                XCTAssertEqual(spot.most, last.height * 2, accuracy: 0.001)
                // 一行的那條放得下，營火那一排露在它下面
                XCTAssertGreaterThanOrEqual(spot.most, oneLine, "\(phone.name) \(era)")
                XCTAssertLessThan(spot.foot, phone.tall)
            }
        }
    }

    func test有人舉籃子時今天那條讓到籃子上面() {
        let folk = Tokens.TribeArt.frontFoot + PixelArtPoses.villagerRaise.height
        let tall = folk + PixelArtKeeps.basket.height
        for phone in phones {
            for era in TribeEra.allCases {
                let made = grid(phone, era: era)
                let spot = PixelBellSpot(grid: made, hasSack: true)
                let top = CGFloat(made.heightPx - tall * made.unit) / made.scale
                XCTAssertLessThan(spot.foot, top, "\(phone.name) \(era)")
                // 往上讓了還是在地平線下面，碰不到天空的字
                let horizon = CGFloat(made.horizonPx) / made.scale
                XCTAssertGreaterThan(spot.foot - oneLine, horizon, "\(phone.name) \(era)")
            }
        }
    }

    func test大手機到城邦都放得下兩行小手機石器時代放得下() {
        for phone in phones where phone.name != "SE" {
            for era in TribeEra.allCases {
                let spot = PixelBellSpot(grid: grid(phone, era: era))
                XCTAssertGreaterThanOrEqual(spot.most, twoLines, "\(phone.name) \(era)")
            }
        }
        let small = PixelBellSpot(grid: grid(phones[0], era: .stone))
        XCTAssertGreaterThanOrEqual(small.most, twoLines)
    }

    /// 場景與「今天」那條拿同一份格子：部落還沒算好時當石器時代
    func test沒有部落時格子照石器時代排() {
        let phone = phones[1]
        let plain = HomeSkyline.grid(
            sky: sky(phone),
            size: CGSize(width: phone.width, height: phone.tall),
            displayScale: phone.scale,
            shot: nil
        )
        XCTAssertEqual(plain, grid(phone, era: .stone))
    }

    func test響的那一刻太陽就在終點() {
        let start = Moment.local(2026, 11, 3, 13)
        let run = FocusRun(
            typeId: "t1", len: 25, startedAt: start, endAt: start + 25 * Moment.minute
        )
        let arc = PixelSunArc(run: run, now: run.endAt, top: 80)
        XCTAssertEqual(arc.done, arc.cells)
        XCTAssertEqual(HomeTribeDawn.stepped(Grow.progress(.focus(run), now: run.endAt)), 1)
    }

    // MARK: 「今天」那條的內容

    func test這一趟排在最後起訖照這一趟() {
        let start = Moment.local(2026, 11, 3, 13)
        let run = FocusRun(
            typeId: "t2", len: 50, startedAt: start, endAt: start + 50 * Moment.minute
        )
        var state = Store.blank()
        state.days[Machine.dayKey(of: run)] = November.day(
            November.bean(3, 0, 0, len: 25, typeId: "t1")
        )
        let today = BellToday(state, run: run)
        XCTAssertEqual(today.total, 2)
        XCTAssertEqual(today.dots.map(\.minutes), [25, 50])
        XCTAssertEqual(today.dots.last?.tint, state.tint(typeId: "t2"))
        XCTAssertEqual(today.range, "13:00–13:50")
    }
}
