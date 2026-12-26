import SwiftUI

private typealias Show = Tokens.TreeShowArt

/// 村民的四種與蓋好那一下的煙火。
extension PixelShow {
    /// 村民這一拍要不要舉手、跳幾格高；nil＝照常走。戰舞是跳起來，歡呼只舉手。
    /// 停著的時候不舉：定格在舉手會像卡住
    static func hop(_ frame: PixelShowFrame) -> Int? {
        guard !frame.still else { return nil }
        let tick = frame.tick
        if frame.shows.has(.dance), tick % Show.danceEvery < Show.danceFor {
            return isEarly(tick, loop: Show.hopLoop) ? Show.danceHop : 0
        }
        if frame.shows.has(.cheer), tick % Show.cheerEvery < Show.cheerFor {
            return 0
        }
        return nil
    }

    /// 第 seat 個外地人走到橫的幾成：跟村民同一種走法，慢一點；位子接在村民後面，不會跟誰並排走
    static func visitor(_ seat: Int, time: Double) -> Double {
        PixelFolk.walk(index: TribeRule.folkMax + seat, time: time * Show.visitorPace)
    }

    /// 跑的人在橫的幾成：左右來回，一趟 runLap 秒
    static func runner(time: Double) -> Double {
        guard time.isFinite else { return 0 }
        return PixelFolk.wave(time / Show.runLap)
    }

    /// 煙火放到第幾拍：截圖定格的固定在開到一半那一拍；還沒開始、放完了是 nil
    static func burstStep(time: Double, rite: PixelRite) -> Int? {
        if rite.worship.hold {
            return Show.burstHold
        }
        let past = time - rite.start
        guard past.isFinite, past >= 0 else { return nil }
        let step = TribeRule.whole(past / Show.beat)
        return step < Show.burstSteps ? step : nil
    }

    /// 煙火：幾朵各自一圈一圈往外開，後面的一朵比一朵大、比一朵低（ink 是第幾朵）。
    /// step 是開始之後第幾拍；row 從地平線算
    static func burst(step: Int, room: PixelShowRoom) -> [PixelDab] {
        guard step >= 0, step < Show.burstSteps else { return [] }
        let rays = max(1, Show.burstRays)
        return Show.burstShares.enumerated().flatMap { index, share -> [PixelDab] in
            let reach = Double(step) * Show.burstGrow + Double(index) * Show.burstStagger
            let midCol = Double(room.cols) * share
            let midRow = Double(index * Show.burstDrop - Show.burstLift)
            return (0 ..< rays).map { ray in
                // 半徑最多幾十格、中心在畫面裡，轉整數不會出界
                let turn = Double(ray) / Double(rays) * 2 * Double.pi
                return PixelDab(
                    col: Int((midCol + reach * cos(turn)).rounded()),
                    row: Int((midRow + reach * sin(turn)).rounded()),
                    ink: index
                )
            }
        }
    }
}

extension PixelFolkPainter {
    /// 外地人與跑的人：畫在村民後面。不算進村民數、不跟著拜；停著的時候站在固定的地方
    func drawExtras(step: Bool, _ context: inout GraphicsContext, stage: PixelStage) {
        let now = show.still ? Show.restTime : time
        if show.shows.has(.visitors) {
            let looks = PixelArtFolk.looks.count
            for seat in 0 ..< Show.visitorCount {
                let sprite = PixelArt.folk(
                    Show.visitorLook + seat,
                    pose: .walk,
                    step: step && !show.still,
                    looks: looks
                )
                let col = grid.col(PixelShow.visitor(seat, time: now), width: sprite.width)
                stage.stamp(sprite, &context, col: col, foot: grid.frontFoot)
            }
        }
        if show.shows.has(.runner) {
            // 腳一拍換一次，比走路的快
            let quick = !show.still && show.tick % 2 == 1
            let looks = PixelArt.folkLooks(shownEra)
            let sprite = PixelArt.folk(0, pose: .walk, step: quick, looks: looks)
            let col = grid.col(PixelShow.runner(time: now), width: sprite.width)
            stage.stamp(sprite, &context, col: col, foot: grid.frontFoot)
        }
    }

    /// 煙火：大房子蓋好、全體在拜的那幾秒；停著的時候不畫
    func drawBurst(_ context: inout GraphicsContext, stage: PixelStage) {
        guard show.booms, !show.still, let rite,
              let step = PixelShow.burstStep(time: time, rite: rite) else { return }
        let dabs = PixelShow.burst(step: step, room: grid.room)
        let tones = Show.bursts.map { PixelShow.tone($0, dark: dark) }
        stage.fill(dabs, &context, base: grid.horizonPx, tones: tones)
    }
}
