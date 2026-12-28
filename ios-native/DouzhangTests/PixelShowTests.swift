@testable import Douzhang
import XCTest

private let show = Tokens.TreeShowArt.self

/// 祭典的畫面：22 種都有畫法、每一拍畫在哪、停著的時候哪些不畫。
final class PixelShowTests: XCTestCase {
    /// 一般手機那麼大：橫的 131 格、天空 187 格、地面 104 格
    private let room = PixelShowRoom(cols: 131, sky: 187, ground: 104)
    private let none = PixelShowRoom(cols: 0, sky: 0, ground: 0)

    func test二十二種都有畫法照規格那張表分在六個地方() {
        XCTAssertEqual(TreeShow.allCases.count, 22)
        var counts: [PixelShowPlace: Int] = [:]
        for kind in TreeShow.allCases {
            counts[PixelShow.place(kind), default: 0] += 1
        }
        let want: [PixelShowPlace: Int] = [
            .sky: 7, .whole: 2, .ground: 6, .house: 2, .folk: 4, .burst: 1,
        ]
        XCTAssertEqual(counts, want)
        XCTAssertEqual(PixelShow.place(.smoke), .house)
        XCTAssertEqual(PixelShow.place(.fireworks), .burst)
    }

    func test第幾拍只看時刻停著與壞掉的時刻固定() {
        XCTAssertEqual(PixelShow.tick(0, still: false), 0)
        XCTAssertEqual(PixelShow.tick(show.beat * 10.5, still: false), 10)
        let late = PixelShow.tick(820_000_000, still: false)
        XCTAssertEqual(late, PixelShow.tick(820_000_000, still: false))
        XCTAssertLessThan(Double(late), show.tickLoop)
        for broken in [Double.nan, .infinity, -.infinity] {
            XCTAssertEqual(PixelShow.tick(broken, still: false), show.restTick)
        }
        XCTAssertEqual(PixelShow.tick(123_456, still: true), show.restTick)
        XCTAssertEqual(PixelShow.wrapped(-3, room: 10), 7)
        XCTAssertEqual(PixelShow.wrapped(25, room: 10), 5)
        XCTAssertEqual(PixelShow.wrapped(5, room: 0), 0)
    }

    func test天上的都在天空裡同一拍畫同一張() {
        for tick in 0 ..< 400 {
            let stars = PixelShow.stars(tick: tick, room: room)
            let high = stars + PixelShow.aurora(tick: tick, room: room)
                + PixelShow.kite(tick: tick, room: room) + PixelShow.meteor(tick: tick, room: room)
            for dab in high {
                XCTAssertLessThan(dab.row + dab.tall, 1, "\(tick)")
                XCTAssertGreaterThan(dab.row, -room.sky, "\(tick)")
                XCTAssertGreaterThanOrEqual(dab.col, 0, "\(tick)")
                XCTAssertLessThan(dab.col, room.cols, "\(tick)")
            }
            XCTAssertEqual(PixelShow.birds(tick: tick, room: room).count, show.birdGaps.count * 3)
            XCTAssertEqual(stars, PixelShow.stars(tick: tick, room: room))
            let flying = tick % show.meteorEvery < show.meteorSteps
            XCTAssertEqual(PixelShow.meteor(tick: tick, room: room).isEmpty, !flying, "\(tick)")
        }
        // 停著的那一拍看得到星星、極光橫過整個天空
        XCTAssertFalse(PixelShow.stars(tick: show.restTick, room: room).isEmpty)
        let bands = PixelShow.aurora(tick: 0, room: room)
        XCTAssertEqual(bands.count, (room.cols + 1) / show.auroraWide)
    }

    func test多的雲從畫面外飄進來彩虹每一圈都有顏色() {
        let cloud = PixelArtScenery.cloud.width
        var seen: Set<Int> = []
        for tick in 0 ..< 2000 {
            let cols = PixelShow.clouds(tick: tick, room: room, width: cloud)
            XCTAssertEqual(cols.count, show.cloudLifts.count)
            for col in cols {
                XCTAssertGreaterThanOrEqual(col, -cloud)
                XCTAssertLessThan(col, room.cols)
            }
            seen.insert(cols[0])
        }
        XCTAssertGreaterThan(seen.count, room.cols)
        let arcs = PixelShow.rainbow()
        XCTAssertEqual(Set(arcs.map(\.ink)), Set(show.rainbow.indices))
        XCTAssertEqual(arcs.map(\.row).max(), -show.rainbowLift)
        XCTAssertEqual(arcs.map(\.row).min(), -show.rainbowLift - show.rainbowReach)
    }

    func test雨一陣一陣花瓣一直飄都在畫面裡() {
        for tick in 0 ..< 400 {
            let drops = PixelShow.rain(tick: tick, room: room)
            let raining = tick % show.rainEvery < show.rainFor
            XCTAssertEqual(drops.count, raining ? show.rainCount : 0, "\(tick)")
            let leaves = PixelShow.petals(tick: tick, room: room)
            XCTAssertEqual(leaves.count, show.petalCount)
            for dab in drops + leaves {
                XCTAssertTrue((0 ..< room.cols).contains(dab.col), "\(tick)")
                XCTAssertTrue((0 ..< room.rows).contains(dab.row), "\(tick)")
            }
        }
        let early = PixelShow.petals(tick: 1, room: room)
        XCTAssertNotEqual(early, PixelShow.petals(tick: 2, room: room))
    }

    func test地上的小花螢火火星彩旗燈籠() {
        let blooms = PixelShow.flowers(room: room)
        XCTAssertEqual(blooms.count, show.flowerCount)
        XCTAssertEqual(Set(blooms.map(\.ink)).count, show.flowers.count)
        let band = show.flowerTop ..< room.ground - show.flowerKeep + show.flowerTop
        for dab in blooms {
            XCTAssertTrue((0 ..< room.cols).contains(dab.col))
            XCTAssertTrue(band.contains(dab.row))
        }
        for tick in 0 ..< 200 {
            for dab in PixelShow.fireflies(tick: tick, room: room) {
                XCTAssertTrue((0 ..< room.cols).contains(dab.col), "\(tick)")
                XCTAssertTrue((-show.flyLow ..< 0).contains(dab.row), "\(tick)")
            }
            let bursting = tick % show.emberEvery < show.emberFor
            let embers = PixelShow.embers(tick: tick, room: room)
            XCTAssertEqual(embers.count, bursting ? show.emberCount : 0, "\(tick)")
            let cloths = PixelShow.flags(tick: tick, room: room).filter { $0.ink > 0 }
            XCTAssertTrue(cloths.allSatisfy { $0.ink <= show.flags.count })
            let lamps = PixelShow.lanterns(tick: tick, room: room).filter { $0.ink > 0 }
            XCTAssertEqual(Set(lamps.map(\.ink)).count, 1, "\(tick)")
            // 燈籠整顆在地平線上面：不會疊到第一排的屋頂
            XCTAssertTrue(lamps.allSatisfy { $0.row + $0.tall <= 0 })
        }
        XCTAssertEqual(PixelShow.flags(tick: 0, room: room).count, 12)
        XCTAssertEqual(PixelShow.lanterns(tick: 0, room: room).count, 14)
    }

    func test營火多的那兩截疊在火上面左右置中() {
        let fire = PixelArtScenery.campfire
        let dabs = PixelShow.flame(tick: 0, left: 60, fire: fire)
        XCTAssertEqual(dabs.count, 2)
        XCTAssertEqual(dabs[0].row + dabs[0].tall, -fire.height)
        XCTAssertEqual(dabs[1].row + dabs[1].tall, dabs[0].row)
        for dab in dabs {
            XCTAssertEqual(dab.col * 2 + dab.wide, 60 * 2 + fire.width)
        }
        let later = PixelShow.flame(tick: show.flameLoop / 2, left: 60, fire: fire)
        XCTAssertNotEqual(dabs[0].ink, later[0].ink)
    }

    func test大小是零不當掉() {
        for tick in [0, 3, 999_999] {
            XCTAssertEqual(PixelShow.aurora(tick: tick, room: none), [])
            XCTAssertEqual(PixelShow.flags(tick: tick, room: none), [])
            XCTAssertEqual(PixelShow.lanterns(tick: tick, room: none), [])
            XCTAssertEqual(PixelShow.petals(tick: tick, room: none).count, show.petalCount)
            XCTAssertEqual(PixelShow.flowers(room: none).count, show.flowerCount)
            XCTAssertEqual(PixelShow.clouds(tick: tick, room: none, width: 0), [0, 0])
            let rest = PixelShow.stars(tick: tick, room: none)
                + PixelShow.birds(tick: tick, room: none) + PixelShow.kite(tick: tick, room: none)
                + PixelShow.embers(tick: tick, room: none)
                + PixelShow.fireflies(tick: tick, room: none)
            XCTAssertTrue(rest.allSatisfy { $0.wide > 0 && $0.tall > 0 })
        }
    }
}

/// 房子上的、村民的、煙火，還有多久重畫一次。
final class PixelShowFolkTests: XCTestCase {
    private let room = PixelShowRoom(cols: 131, sky: 187, ground: 104)

    private func built(_ typeId: String, tier: Int, paid: Int = 100) -> TribeBuilt {
        TribeBuilt(
            typeId: typeId,
            god: TribeRule.god(typeId),
            goods: TribeRule.goods(TribeRule.god(typeId)),
            tagName: "",
            color: .red,
            tier: tier,
            paid: paid,
            cost: 100,
            canGive: 0,
            laterFirst: false
        )
    }

    private func frame(_ list: [TreeShow], tick: Int, still: Bool = false) -> PixelShowFrame {
        let shows = PixelShows(list: Dictionary(uniqueKeysWithValues: list.map { ($0, []) }))
        return PixelShowFrame(shows: shows, tick: tick, still: still)
    }

    func test只有點過的那幾條線蓋好的大房子冒煙發亮() {
        let plots: [TribePlotState] = [
            .done(built("t2", tier: 2)), .done(built("t2", tier: 0)),
            .site(built("t2", tier: 3, paid: 40)), .done(built("t1", tier: 1)),
            .empty, .locked(.farming), .done(built("t4", tier: 5)),
        ]
        let shows = PixelShows(list: [.smoke: ["t2", "t1"], .glow: ["t4"], .rain: []])
        let houses = PixelShow.houses(plots, shows: shows, shown: 24)
        XCTAssertEqual(houses.map(\.plot), [0, 3, 6])
        XCTAssertEqual(houses.map(\.smokes), [true, true, false])
        XCTAssertEqual(houses.map(\.glows), [false, false, true])
        XCTAssertEqual(houses[0].wide, PixelArt.building(.forge, tier: 2).width)
        // 畫面上沒排到的、沒點過冒煙發亮的：沒有
        XCTAssertEqual(PixelShow.houses(plots, shows: shows, shown: 3).map(\.plot), [0])
        XCTAssertEqual(PixelShow.houses(plots, shows: PixelShows(list: [.rain: []]), shown: 24), [])
        XCTAssertTrue(shows.has(.rain))
        XCTAssertFalse(shows.has(.petals))
        // 煙在屋頂上面，一拍一拍往上
        let low = PixelShow.smoke(tick: 0, house: houses[0], left: 10)
        let high = PixelShow.smoke(tick: show.smokeLap - 1, house: houses[0], left: 10)
        XCTAssertLessThanOrEqual(low.row + low.tall, -houses[0].tall)
        XCTAssertLessThan(high.row, low.row)
        // 只有發亮的那一棟掛燈
        XCTAssertEqual(houses.map(\.lights.bulbs.isEmpty), [true, true, false])
    }

    func test沒點過的時候跟以前一樣多久畫一次也一樣() {
        let empty = PixelShowFrame()
        XCTAssertEqual(empty.shows, PixelShows())
        XCTAssertFalse(empty.booms)
        XCTAssertEqual(empty.gap(0.42), 0.42)
        for tick in 0 ..< 200 {
            XCTAssertNil(PixelShow.hop(frame([], tick: tick)))
            XCTAssertNil(PixelShow.hop(frame([.rain, .visitors, .runner], tick: tick)))
        }
        // 只有不會動的：不用畫得比較快；有會動的才照祭典的拍子，停著又回到平常
        XCTAssertEqual(frame([.rainbow, .flowers, .visitors, .fireworks], tick: 0).gap(0.42), 0.42)
        XCTAssertEqual(frame([.rainbow, .stars], tick: 0).gap(0.42), show.beat)
        XCTAssertEqual(frame([.stars], tick: 0).gap(0.05), 0.05)
        XCTAssertEqual(frame([.stars], tick: 0, still: true).gap(0.42), 0.42)
        for kind in TreeShow.allCases where PixelShow.place(kind) != .folk {
            let quiet: Set<TreeShow> = [.rainbow, .flowers, .fireworks]
            XCTAssertEqual(PixelShow.isLively(kind), !quiet.contains(kind), kind.rawValue)
        }
    }

    func test戰舞跳起來歡呼只舉手停著的時候都不舉() {
        var jumped = 0
        var raised = 0
        for tick in 0 ..< 400 {
            let dance = PixelShow.hop(frame([.dance], tick: tick))
            XCTAssertEqual(dance != nil, tick % show.danceEvery < show.danceFor, "\(tick)")
            jumped += (dance ?? 0) > 0 ? 1 : 0
            let cheer = PixelShow.hop(frame([.cheer], tick: tick))
            XCTAssertEqual(cheer != nil, tick % show.cheerEvery < show.cheerFor, "\(tick)")
            XCTAssertEqual(cheer ?? 0, 0)
            raised += cheer == nil ? 0 : 1
            XCTAssertNil(PixelShow.hop(frame([.dance, .cheer], tick: tick, still: true)))
        }
        XCTAssertGreaterThan(jumped, 0)
        XCTAssertGreaterThan(raised, 0)
    }

    func test外地人與跑的人都在畫面裡跑的比走的快() {
        var ran = 0.0
        var walked = 0.0
        for tick in 0 ..< 500 {
            let time = Double(tick) * show.beat
            let next = time + show.beat
            for seat in 0 ..< show.visitorCount {
                let here = PixelShow.visitor(seat, time: time)
                XCTAssertTrue((0 ... 1).contains(here))
                walked += abs(PixelShow.visitor(seat, time: next) - here)
            }
            XCTAssertTrue((0 ... 1).contains(PixelShow.runner(time: time)))
            ran += abs(PixelShow.runner(time: next) - PixelShow.runner(time: time))
        }
        XCTAssertGreaterThan(ran, walked)
        XCTAssertEqual(PixelShow.runner(time: .nan), 0)
        XCTAssertEqual(PixelShow.visitor(0, time: .infinity), 0)
        XCTAssertNotEqual(PixelShow.visitor(0, time: 50), PixelShow.visitor(1, time: 50))
    }

    func test煙火在一次崇拜裡放完越開越大定格在中間() {
        let whole = Double(show.burstSteps) * show.beat
        XCTAssertLessThanOrEqual(whole, PixelFolk.length(still: false))
        let worship = PixelWorship(plot: 2, full: true, seq: 1)
        let rite = PixelRite(worship: worship, start: 1000, target: 0.5)
        XCTAssertEqual(PixelShow.burstStep(time: 1000, rite: rite), 0)
        XCTAssertEqual(PixelShow.burstStep(time: 1000 + show.beat * 4.5, rite: rite), 4)
        XCTAssertNil(PixelShow.burstStep(time: 999, rite: rite))
        let over = show.beat * Double(show.burstSteps) + 0.01
        XCTAssertNil(PixelShow.burstStep(time: 1000 + over, rite: rite))
        XCTAssertNil(PixelShow.burstStep(time: .nan, rite: rite))
        var held = rite
        held.worship.hold = true
        XCTAssertEqual(PixelShow.burstStep(time: 9999, rite: held), show.burstHold)
        XCTAssertEqual(PixelShow.burst(step: -1, room: room), [])
        XCTAssertEqual(PixelShow.burst(step: show.burstSteps, room: room), [])
        var before = 0
        for step in 0 ..< show.burstSteps {
            let dabs = PixelShow.burst(step: step, room: room)
            XCTAssertEqual(dabs.count, show.burstRays * show.burstShares.count)
            XCTAssertEqual(Set(dabs.map(\.ink)).count, show.bursts.count)
            XCTAssertTrue(dabs.allSatisfy { $0.row < 0 }, "\(step)")
            let first = dabs.filter { $0.ink == 0 }.map(\.col)
            let spread = (first.max() ?? 0) - (first.min() ?? 0)
            XCTAssertGreaterThanOrEqual(spread, before, "\(step)")
            before = spread
        }
        XCTAssertGreaterThan(before, 0)
    }
}
