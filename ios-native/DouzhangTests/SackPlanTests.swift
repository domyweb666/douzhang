@testable import Douzhang
import XCTest

enum SackShowSample {
    static func plan(
        _ grade: SackGrade,
        tech: Int = 0,
        hasRare: Bool = true,
        isStill: Bool = false
    ) -> SackPlan {
        let extras: [Int] = [0, 9, 23, 45]
        let isRare = hasRare && grade == .s
        return SackPlan(SackCue(
            start: 1000,
            grade: grade,
            base: 45,
            tech: tech,
            extra: extras[grade.rawValue],
            rare: isRare ? .berries : nil,
            teases: isRare ? [.berries, .dog, .blueStone] : [],
            isStill: isStill
        ))
    }

    static let place = SackPlace(
        stage: PixelKneelStage(
            unit: 9, cols: 131, heightPx: 2106, horizonPx: 1338, scale: 3, width: 393
        ),
        top: 158,
        seat: SackSeat(col: -16, foot: 56)
    )

    static func gain(
        _ grade: SackGrade,
        bonus: Int = 0,
        rare: SackRare? = nil,
        isFirst: Bool = false
    ) -> TribeGain {
        let extras: [Int] = [0, 9, 23, 45]
        let extra = extras[grade.rawValue]
        var gain = TribeGain(
            key: "k",
            time: 0,
            typeId: "work",
            goods: .stone,
            tagName: "工作",
            color: .red,
            minutes: 45,
            amount: 45 + bonus + extra,
            isFirst: isFirst,
            era: nil
        )
        gain.bonus = bonus
        gain.sack = SackOpen(grade: grade, extra: extra, rare: rare)
        return gain
    }
}

/// 開包的時間表：每一拍對規格 5.2 那張表，數字、聲音、震動、跳過。
final class SackPlanTests: XCTestCase {
    private let close = 1e-9

    func test四級每一拍的時刻() {
        let hits = [0.72, 1.02, 1.36, 1.74]
        let panels = [1.14, 1.44, 1.78, 2.16]
        let ends = [1.62, 2.24, 2.58, 4.629]
        for grade in SackGrade.allCases {
            let plan = SackShowSample.plan(grade)
            let spot = grade.rawValue
            XCTAssertEqual(plan.hit, hits[spot], accuracy: close)
            XCTAssertEqual(plan.panel, panels[spot], accuracy: close)
            XCTAssertEqual(plan.ends, ends[spot], accuracy: close)
            XCTAssertEqual(plan.tiers.count, spot + 1)
            XCTAssertEqual(plan.baseEnds, panels[spot] + 0.36, accuracy: close)
        }
        let top = SackShowSample.plan(.s)
        XCTAssertEqual(top.tiers, [0.36, 0.62, 0.92, 1.26])
        XCTAssertEqual(top.rare?.from ?? 0, 2.96, accuracy: close)
        XCTAssertEqual(top.rare?.shows ?? 0, 3.869, accuracy: close)
        XCTAssertEqual(top.rare?.settles ?? 0, 4.509, accuracy: close)
        XCTAssertEqual(SackShowSample.plan(.s, hasRare: false).ends, 2.96, accuracy: close)
    }

    func test光一級一級亮到自己那一級() {
        for grade in SackGrade.allCases {
            let plan = SackShowSample.plan(grade)
            XCTAssertNil(plan.tier(at: 0.3))
            for (level, from) in plan.tiers.enumerated() {
                XCTAssertEqual(plan.tier(at: from), level)
            }
            XCTAssertNil(plan.tier(at: plan.hit))
        }
    }

    func test任何時刻都有答案() {
        for grade in SackGrade.allCases {
            let plan = SackShowSample.plan(grade, tech: 13)
            for past in [-5, 0, 0.3, plan.hit, plan.last, 1e9, .infinity, -.infinity] {
                XCTAssertGreaterThanOrEqual(plan.dim(at: past), 0)
                XCTAssertLessThanOrEqual(plan.dim(at: past), 1)
                _ = plan.bag(at: past, seat: SackShowSample.place.seat)
                _ = plan.mark(at: past)
                _ = plan.prize(at: past)
                _ = plan.flash(at: past)
                _ = plan.rays(at: past)
                _ = plan.rareRays(at: past)
                _ = SackSparks(plan, place: SackShowSample.place).list(at: past)
            }
            XCTAssertEqual(plan.got(at: -5), 0)
            XCTAssertEqual(plan.got(at: 1e9), plan.cue.total)
        }
    }

    func test物資條先加保底與技術再加多帶的() {
        for grade in SackGrade.allCases {
            let plan = SackShowSample.plan(grade, tech: 13)
            XCTAssertEqual(plan.got(at: plan.panel), 0)
            XCTAssertEqual(plan.got(at: plan.baseEnds), 58)
            XCTAssertEqual(plan.got(at: plan.extraEnds), plan.cue.total)
            var before = 0
            for past in stride(from: 0.0, through: plan.last, by: 1.0 / 60) {
                XCTAssertGreaterThanOrEqual(plan.got(at: past), before)
                before = plan.got(at: past)
            }
        }
    }

    func test演完什麼都收掉只剩面板() {
        for grade in SackGrade.allCases {
            let plan = SackShowSample.plan(grade)
            let past = plan.last
            XCTAssertEqual(plan.dim(at: past), 0)
            XCTAssertEqual(plan.flash(at: past), 0)
            XCTAssertNil(plan.bag(at: past, seat: SackShowSample.place.seat))
            XCTAssertNil(plan.rays(at: past))
            XCTAssertNil(plan.rareRays(at: past))
            XCTAssertNil(plan.prize(at: past))
            XCTAssertTrue(SackSparks(plan, place: SackShowSample.place).list(at: past).isEmpty)
            XCTAssertEqual(plan.mark(at: past), SackMark(grow: 1, share: 1))
            XCTAssertEqual(plan.shown(at: past), 1)
            XCTAssertEqual(plan.rareShown(at: past), grade == .s ? 1 : 0)
        }
    }

    func test震完停在原地() {
        for grade in SackGrade.allCases {
            let plan = SackShowSample.plan(grade)
            let last = plan.joltTimes.last ?? 0
            XCTAssertEqual(plan.jolt(at: last).x, 0)
            XCTAssertEqual(plan.jolt(at: last).y, 0)
            for level in plan.tiers.indices.dropFirst() {
                // 每升一級的那一下，最後一次醒來也回到原地
                let ends = plan.tiers[level] + 0.081
                XCTAssertTrue(plan.joltTimes.contains { abs($0 - ends) < 1e-6 })
                XCTAssertEqual(plan.jolt(at: ends).x, 0)
            }
            for moment in plan.joltTimes {
                XCTAssertLessThanOrEqual(abs(plan.jolt(at: moment).x), Tokens.Sack.joltMost)
            }
        }
    }

    func test輪著閃最後停在要給的那一樣() throws {
        let plan = SackShowSample.plan(.s)
        let rare = try XCTUnwrap(plan.rare)
        var seen: Set<SackRare> = []
        for past in stride(from: rare.from, to: rare.shows, by: 0.01) {
            try seen.insert(XCTUnwrap(plan.prize(at: past)).rare)
        }
        XCTAssertEqual(seen, [.berries, .dog, .blueStone])
        XCTAssertEqual(plan.prize(at: rare.shows - 0.001)?.rare, .berries)
        XCTAssertEqual(plan.prize(at: rare.shows)?.grow, 1.6)
        // 只剩一樣沒拿：不輪，直接亮相
        var cue = plan.cue
        cue.teases = []
        let single = try XCTUnwrap(SackPlan(cue).rare)
        XCTAssertEqual(single.from, single.shows)
    }

    func test震動次數() {
        for grade in SackGrade.allCases {
            for isStill in [false, true] {
                let plan = SackShowSample.plan(grade, isStill: isStill)
                let beats = SackBeat.list(plan)
                var cue = KneelSample.cue(folk: 3)
                cue.opens = isStill ? nil : plan.hit
                let kneel = PixelKneelPlay(
                    plan: PixelKneelPlan(cue), goods: .stone, isStill: isStill
                )
                let bowed = PixelRiteBeat.list(kneel).filter { $0.kind == .bowed }.count
                // 加上按下的那一下
                let felt = 1 + beats.filter(\.isFelt).count + bowed
                XCTAssertEqual(felt, isStill ? 1 : grade == .s ? 4 : 3)
                XCTAssertEqual(beats.map(\.time), beats.map(\.time).sorted())
                let counts = beats.compactMap { beat -> Int? in
                    guard case let .count(left) = beat.kind else { return nil }
                    return left
                }
                XCTAssertEqual(counts.last, 0)
                XCTAssertEqual(counts, counts.sorted(by: >))
            }
        }
    }
}

/// 正在演的那一包：跳過、停著、淡掉。
final class SackPlayTests: XCTestCase {
    private func play(_ grade: SackGrade, isStill: Bool = false) throws -> SackPlay {
        try XCTUnwrap(SackPlay(
            gain: SackShowSample.gain(grade, bonus: 13, rare: grade == .s ? .berries : nil),
            teases: [.berries, .dog],
            start: 1000,
            place: SackShowSample.place,
            isStill: isStill
        ))
    }

    func test從收下的那一趟拆出三份() throws {
        let cue = try play(.a).plan.cue
        XCTAssertEqual([cue.base, cue.tech, cue.extra], [45, 13, 23])
        var none = SackShowSample.gain(.a)
        none.sack = nil
        XCTAssertNil(SackPlay(
            gain: none, teases: [], start: 0, place: SackShowSample.place, isStill: false
        ))
    }

    func test點一下跳到結果再點一下收掉() throws {
        let show = try play(.s)
        XCTAssertEqual(show.past(1001), 1, accuracy: 1e-9)
        let skipped = show.tapped(at: 1001)
        XCTAssertEqual(skipped.past(1001), show.plan.last)
        XCTAssertEqual(skipped.plan.got(at: skipped.past(1001)), show.plan.cue.total)
        XCTAssertEqual(skipped.closes, 1005, accuracy: 1e-9)
        let closed = skipped.tapped(at: 1002)
        XCTAssertEqual(closed.gone, 1002.2, accuracy: 1e-9)
        XCTAssertEqual(closed.tapped(at: 1002.1), closed)
        XCTAssertEqual(closed.fade(1002.2), 0, accuracy: 1e-6)
    }

    func test面板自己收() throws {
        for grade in SackGrade.allCases {
            let show = try play(grade)
            let wait = grade == .s ? 4.0 : 2.5
            XCTAssertEqual(show.closes, 1000 + show.plan.ends + wait, accuracy: 1e-9)
            XCTAssertEqual(show.fade(show.closes), 1)
        }
    }

    func test減少動態一開始就是結果只淡入() throws {
        let show = try play(.s, isStill: true)
        XCTAssertEqual(show.past(1000), show.plan.last)
        XCTAssertEqual(show.plan.got(at: 0), show.plan.cue.total)
        XCTAssertEqual(show.fade(1000), 0)
        XCTAssertEqual(show.fade(1000.3), 1, accuracy: 1e-6)
        XCTAssertTrue(show.plan.joltTimes.isEmpty)
    }

    func test祭拜從蓋到那一格開始照等級分輕重() throws {
        for (grade, bows) in zip(SackGrade.allCases, [1, 2, 3, 3]) {
            let show = try play(grade)
            let usual = KneelSample.cue(folk: 3, amount: 68, start: 1000)
            let plan = PixelKneelPlan(usual.opened(by: show))
            XCTAssertEqual(plan.drop.burst, show.plan.hit)
            XCTAssertEqual(plan.bows, bows)
            XCTAssertEqual(plan.downs.count, bows)
            XCTAssertNil(plan.drop.token(at: 0.1))
            XCTAssertNil(plan.firstLand)
            XCTAssertEqual(plan.drop.split, Double(SackShowSample.place.core))
            for parcel in plan.drop.parcels {
                XCTAssertGreaterThan(parcel.foot, plan.drop.split)
            }
            // 落地不再動物資條
            for beat in PixelRiteBeat.list(PixelKneelPlay(plan: plan, goods: .stone)) {
                guard case let .land(_, left) = beat.kind else { continue }
                XCTAssertNil(left)
            }
        }
        let still = try play(.c, isStill: true)
        let usual = KneelSample.cue(folk: 3)
        XCTAssertEqual(usual.opened(by: still), usual)
    }

    func test扛包的是離營火最近的那一個() {
        for time in [0.0, 33, 800_000_000] {
            let who = SackPlace.porter(folk: 5, time: time, cols: 131)
            let far = (0 ..< 5).map { abs(PixelStroll.col($0, time: time, cols: 131) - 61.5) }
            XCTAssertEqual(who.map { far[$0] }, far.min())
        }
        XCTAssertNil(SackPlace.porter(folk: 0, time: 0, cols: 131))
    }
}
