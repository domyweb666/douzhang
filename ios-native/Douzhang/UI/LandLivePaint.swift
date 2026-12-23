import CoreGraphics
import Foundation

private typealias Land = Tokens.Land

/// 會動的那一層：水光、營火、霧裡的動靜、正在散的霧、目標、村民。
/// 疊在地面那張圖上面，沒東西的地方是透明的，所以換一格畫面不用重畫地面。
struct LandLivePainter {
    var scene: LandScene
    var window: LandWindow
    var dark: Bool

    func image(frame: Int) -> CGImage? {
        paper(frame: frame).image()
    }

    func paper(frame: Int) -> LandPaper {
        var brush = LandBrush(
            paper: window.paper,
            inks: .scene(dark: dark),
            noise: LandNoise(seed: scene.map.seed)
        )
        let spots = window.spots.filter { scene.map.tiles[$0] != nil }
        for spot in spots {
            let origin = window.origin(spot)
            if scene.isShown(spot) {
                shown(spot, at: origin, frame: frame, brush: &brush)
            } else if scene.open[spot] == nil, let sign = scene.signs[spot] {
                brush.sign(sign, index: LandBrush.index(spot), frame: frame, at: origin)
                if scene.fits.contains(spot) {
                    brush.fit(at: origin)
                }
            }
        }
        if !scene.hasShut, let target = scene.target {
            goal(target, frame: frame, brush: &brush)
        }
        folk(frame: frame, brush: &brush)
        return brush.paper
    }

    private func shown(
        _ spot: LandSpot,
        at origin: LandSpot,
        frame: Int,
        brush: inout LandBrush
    ) {
        guard case let .open(yard) = scene.look(spot) else { return }
        if yard.isRippling {
            brush.shine(frame: frame, at: origin)
        }
        if spot == .home {
            let isHigh = frame / Land.slow % 2 == 1
            let fire = isHigh ? PixelArtScenery.campfireAlt : PixelArtScenery.campfire
            brush.stamp(fire, Land.homeFire, at: origin)
        }
        if scene.lit.contains(spot) {
            brush.lit(frame: frame, at: origin)
        }
        if let share = scene.veil[spot], share < 1 {
            brush.veil(share, spot: spot, bio: yard.bio, at: origin)
        }
    }

    /// 目標那格的框與旗子、從下一格連過去的虛線。先橫著走再直著走
    private func goal(_ target: LandSpot, frame: Int, brush: inout LandBrush) {
        brush.ring(frame: frame, at: window.origin(target))
        if let next = scene.next, next != target {
            let start = window.origin(next)
            let step = Land.side / Land.dotsPerCell
            let half = (Land.side - Land.dotSide) / 2
            let across = abs(target.x - next.x) * Land.side
            let count = next.gap(target) * Land.dotsPerCell
            for turn in 1 ..< max(1, count) {
                let gone = turn * step
                let east = min(gone, across) * (target.x - next.x).signum()
                let south = max(0, gone - across) * (target.y - next.y).signum()
                let dot = LandBox(half + east, half + south, Land.dotSide, Land.dotSide)
                brush.fill(.gold, dot, at: start)
            }
        }
        // 亮著的那格已經有記號，再插旗會疊在一起
        if !scene.lit.contains(target) {
            brush.stamp(PixelArtScenery.flag, Land.goalFlag, at: window.origin(target))
        }
    }

    /// 家外面的村民，輪流換腳
    private func folk(frame: Int, brush: inout LandBrush) {
        let home = window.origin(.home)
        let looks = PixelArtFolk.looks.count
        for (seat, spot) in Land.folkSpots.prefix(max(0, scene.people)).enumerated() {
            let isStep = frame / Land.slow % Land.slow == seat % Land.slow && frame > 0
            let sprite = PixelArt.folk(seat, pose: .walk, step: isStep, looks: looks)
            brush.stamp(sprite, spot, at: home)
        }
    }
}

extension LandBrush {
    /// 霧裡的動靜。四種的形狀都不一樣，不只靠顏色分
    mutating func sign(_ sign: LandSign, index: Int, frame: Int, at origin: LandSpot) {
        // 每一格錯開，才不會整張地圖一起閃
        let beat = frame + index * 3
        switch sign {
        case .smoke: smoke(beat, at: origin)
        case .glow: glow(beat, index: index, at: origin)
        case .sound: tune(beat, at: origin)
        case .shadow: shadow(beat, at: origin)
        }
    }

    /// 三團煙往上飄，越高越大、越淡
    private mutating func smoke(_ beat: Int, at origin: LandSpot) {
        for puff in 0 ..< Land.smokeCount {
            let age = (beat + puff * Land.smokeGap) % Land.smokeLap
            let wide = 2 + age / Land.smokeGap
            let sway = (sin((Double(age) / 2 + Double(puff)) / 2) * 2).rounded()
            let box = LandBox(
                Land.smokeFoot.x + TribeRule.whole(sway + 2) - 2,
                Land.smokeFoot.y - age / 2,
                wide,
                wide
            )
            fill(age > Land.smokeFade ? .smokeThin : .smoke, box, at: origin)
        }
    }

    private mutating func glow(_ beat: Int, index: Int, at origin: LandSpot) {
        let room = Land.glowRoom
        for spark in 0 ..< Land.glowCount {
            guard (beat + spark * Land.glowCount) % Land.glowLap < Land.glowOn else { continue }
            let x = room.x + noise.roll(index, LandSalt.glowX + spark, room.wide)
            let y = room.y + noise.roll(index, LandSalt.glowY + spark, room.tall)
            cross(.gold, center: .petal, x: x, y: y, at: origin)
        }
    }

    /// 兩個音符上下跳
    private mutating func tune(_ beat: Int, at origin: LandSpot) {
        for note in 0 ..< Land.tuneCount {
            let hop = (beat / Land.slow + note) % Land.tuneHop
            let spot = LandSpot(
                x: origin.x + Land.tuneSpot.x + note * Land.tuneStep.x,
                y: origin.y + Land.tuneSpot.y + note * Land.tuneStep.y + hop
            )
            for box in Land.tuneShape {
                fill(.tune, box, at: spot)
            }
        }
    }

    /// 很大的影子，偶爾眨一下眼
    private mutating func shadow(_ beat: Int, at origin: LandSpot) {
        for box in Land.shadowShape {
            fill(.shadow, box, at: origin)
        }
        guard beat % Land.blinkLap < Land.blinkOpen else { return }
        for eye in Land.shadowEyes {
            fill(.gold, eye, at: origin)
        }
    }

    /// 客人說有東西的那格：一塊深色牌子寫著驚嘆號，一上一下。靠形狀認，不只靠顏色
    mutating func lit(frame: Int, at origin: LandSpot) {
        let lift = frame / Land.slow % 2
        let spot = LandSpot(x: origin.x, y: origin.y - lift)
        fill(.shadow, Land.litPlate, at: spot)
        for box in Land.litShape {
            fill(.gold, box, at: spot)
        }
    }

    /// 手上有東西配得上：動靜右上角一個小「＋」，外面一圈深色才跟霧分得開
    mutating func fit(at origin: LandSpot) {
        for box in Land.fitEdge {
            fill(.shadow, box, at: origin)
        }
        for box in Land.fitShape {
            fill(.gold, box, at: origin)
        }
    }

    /// 選了的那格：一圈會轉的虛線
    mutating func ring(frame: Int, at origin: LandSpot) {
        let last = Land.side - 1
        for step in 0 ..< Land.side where (step + frame / 2) % Land.ringLap < Land.ringOn {
            fill(.gold, LandBox(step, 0, 1, 1), at: origin)
            fill(.gold, LandBox(last, step, 1, 1), at: origin)
            fill(.gold, LandBox(last - step, last, 1, 1), at: origin)
            fill(.gold, LandBox(0, last - step, 1, 1), at: origin)
        }
    }
}
