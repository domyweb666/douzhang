@testable import Douzhang
import XCTest

/// 還在出沒的精怪在部落裡走：走到哪、走哪一條縫、點得到的框在哪。
final class PixelRoamTests: XCTestCase {
    private let art = Tokens.TribeArt.self
    private let kinds = TribeSpiritKind.allCases

    /// 一般手機那麼大：1179×2622 像素、一點三個像素，地面 936 像素（跟 PixelFieldTests 同一個）
    private func phoneGrid() -> PixelFieldGrid {
        PixelFieldGrid(
            size: CGSize(width: 393, height: 874),
            horizonY: 562,
            displayScale: 3
        )
    }

    /// 小手機：750×1334 像素、一點兩個像素，地面只有 424 像素
    private func smallGrid() -> PixelFieldGrid {
        PixelFieldGrid(
            size: CGSize(width: 375, height: 667),
            horizonY: 455,
            displayScale: 2
        )
    }

    /// 抽幾個時刻：從頭開始的、像真的時鐘那麼大的、停著時用的那一刻
    private func sampleTimes() -> [Double] {
        let early = (0 ..< 40).map { Double($0) * 13 }
        let clock = (0 ..< 40).map { 800_000_000 + Double($0) * art.walkBeat }
        return early + clock + [art.roamRest]
    }

    func test走到哪永遠在零到一同樣的時刻同樣的位置壞掉的數字不當掉() {
        for kind in kinds {
            for tick in 0 ..< 2000 {
                let time = Double(tick) * art.walkBeat
                let share = PixelRoam.share(kind, time: time)
                XCTAssertGreaterThanOrEqual(share, 0)
                XCTAssertLessThanOrEqual(share, 1)
                XCTAssertEqual(share, PixelRoam.share(kind, time: time))
            }
            for broken in [Double.nan, Double.infinity, -Double.infinity, 1e300, -1e300] {
                let share = PixelRoam.share(kind, time: broken)
                XCTAssertGreaterThanOrEqual(share, 0)
                XCTAssertLessThanOrEqual(share, 1)
            }
        }
        // 真的會走：一趟裡最左與最右差很多
        let trail = (0 ..< 200).map { PixelRoam.share(.chatter, time: Double($0)) }
        XCTAssertGreaterThan((trail.max() ?? 0) - (trail.min() ?? 0), 0.8)
    }

    func test兩隻同一刻不在同一個位置() {
        let apart = (0 ..< 20).filter { tick in
            let time = Double(tick) * 13
            let gap = PixelRoam.share(.chatter, time: time) - PixelRoam.share(.knocker, time: time)
            return abs(gap) > 0.05
        }
        XCTAssertGreaterThanOrEqual(apart.count, 15)
    }

    func test兩隻走不同排的縫() {
        XCTAssertEqual(PixelRoam.lane(.chatter), 0)
        XCTAssertEqual(PixelRoam.lane(.knocker), 1)
        XCTAssertNotEqual(PixelRoam.lane(.chatter), PixelRoam.lane(.knocker))
    }

    /// 每隻、每個時刻的框：整個在 whole 裡、在地平線以下、中心點在框裡
    private func checkFrames(_ field: PixelFieldGrid, whole: CGRect, horizonY: CGFloat) {
        for kind in kinds {
            for time in sampleTimes() {
                let frame = field.frame(of: kind, time: time)
                XCTAssertTrue(whole.contains(frame), "\(kind) \(time)")
                XCTAssertGreaterThanOrEqual(frame.minY, horizonY, "\(kind) \(time)")
                XCTAssertTrue(frame.contains(CGPoint(x: frame.midX, y: frame.midY)))
                XCTAssertEqual(frame, field.frame(of: kind, time: time))
            }
        }
    }

    func test精怪的框在畫面裡在地平線以下中心點落在框裡() {
        let phone = CGRect(x: 0, y: 0, width: 393, height: 874)
        let small = CGRect(x: 0, y: 0, width: 375, height: 667)
        checkFrames(phoneGrid(), whole: phone, horizonY: 562)
        checkFrames(smallGrid(), whole: small, horizonY: 455)
        // 兩隻一上一下，框不疊在一起：點下去不會兩隻都算
        let field = phoneGrid()
        for time in sampleTimes() {
            let upper = field.frame(of: .chatter, time: time)
            let lower = field.frame(of: .knocker, time: time)
            XCTAssertLessThanOrEqual(upper.maxY, lower.minY)
        }
        // 壞掉的大小、壞掉的時刻不當掉
        let empty = PixelFieldGrid(size: .zero, horizonY: 0, displayScale: 3)
        XCTAssertTrue(empty.frame(of: .chatter, time: Double.nan).minX.isFinite)
    }

    func test每個時代右下角那樣東西在畫面裡不碰到營火() {
        let fire = PixelArtScenery.campfire.width
        for field in [phoneGrid(), smallGrid()] {
            let fireEnd = field.fireCol(width: fire) + fire
            for era in TribeEra.allCases {
                let decor = PixelArtScenery.decor(era)
                let wide = max(decor.corner.width, decor.cornerAlt?.width ?? 0)
                let col = field.cornerCol(width: wide, fireWidth: fire)
                XCTAssertGreaterThanOrEqual(col ?? -1, fireEnd, "\(era)")
                XCTAssertEqual((col ?? 0) + wide, field.cols - art.cornerInset, "\(era)")
                // 兩張同寬：換另一張不會跳位置
                XCTAssertEqual(decor.cornerAlt?.width ?? decor.corner.width, decor.corner.width)
            }
        }
        // 窄到放不下就不畫，不疊在營火上
        let empty = PixelFieldGrid(size: .zero, horizonY: 0, displayScale: 3)
        XCTAssertNil(empty.cornerCol(width: fire, fireWidth: fire))
        // 石器的那一樣就是營火本身（畫的時候靠這個不畫兩堆）
        XCTAssertEqual(PixelArtScenery.decor(.stone).corner, PixelArtScenery.campfire)
    }

    func test精怪的框比圖大一圈圖就在框的正中間() throws {
        let field = phoneGrid()
        let cell = CGFloat(field.unit) / field.scale
        let reach = CGFloat(art.spiritTouch) * cell
        for kind in kinds {
            let sprite = try XCTUnwrap(PixelArt.spirit(kind))
            for time in sampleTimes() {
                let frame = field.frame(of: kind, time: time)
                let wide = CGFloat(sprite.width + art.spiritTouch * 2) * cell
                let tall = CGFloat(sprite.height + art.spiritTouch * 2) * cell
                XCTAssertEqual(frame.width, wide, accuracy: 0.001)
                XCTAssertEqual(frame.height, tall, accuracy: 0.001)
                // 圖本身：左邊在 roamCol、腳在 roamFoot
                let left = CGFloat(field.roamCol(kind, time: time)) * cell
                let foot = CGFloat(field.roamFoot(kind)) / field.scale
                XCTAssertEqual(frame.minX, left - reach, accuracy: 0.001)
                XCTAssertEqual(frame.maxY, foot + reach, accuracy: 0.001)
            }
            // 腳在那一排的腳下面 roamDrop 格
            let row = field.foot(row: PixelRoam.lane(kind))
            XCTAssertEqual(field.roamFoot(kind), row + art.roamDrop * field.unit)
        }
    }
}
