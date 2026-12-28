import SwiftUI

private typealias Show = Tokens.TreeShowArt

/// 天上的七種（row 從地平線算，負的在天上）與整個畫面的兩種（row 從最上面算）。
extension PixelShow {
    /// 星星：橫的平均排開、高低錯開，一顆一顆輪流暗掉
    static func stars(tick: Int, room: PixelShowRoom) -> [PixelDab] {
        let count = Show.starCount
        return (0 ..< count).compactMap { index -> PixelDab? in
            let phase = (tick + index * Show.starPhase) % Show.starLoop
            guard phase < Show.starLit else { return nil }
            let col = (index * 2 + 1) * room.cols / max(1, count * 2)
            let lift = Show.starLow + strew(index, step: Show.starRise, room: Show.starBand)
            return PixelDab(col: col, row: -lift)
        }
    }

    /// 流星：每隔一陣劃過一顆，往左下飛；其他時候沒有
    static func meteor(tick: Int, room: PixelShowRoom) -> [PixelDab] {
        let step = tick % Show.meteorEvery
        guard step < Show.meteorSteps else { return [] }
        let from = TribeRule.whole(Double(room.cols) * Show.meteorShare)
        return [
            PixelDab(
                col: from - step * Show.meteorRun,
                row: step * Show.meteorFall - Show.meteorLift,
                wide: Show.meteorWide
            ),
        ]
    }

    /// 極光：一條橫過整個天空的光，一段一段上下擺
    static func aurora(
        tick: Int,
        room: PixelShowRoom,
        lift: Int = Show.auroraLift,
        sway: Double = Show.auroraSwing
    ) -> [PixelDab] {
        let wide = max(1, Show.auroraWide)
        return stride(from: 0, to: room.cols, by: wide).map { col in
            // sin 在 -1...1，乘出來就那幾格，轉整數不會出界
            let swing = sin(Double(col + tick) / Show.auroraWave) * sway
            return PixelDab(
                col: col,
                row: Int(swing.rounded()) - lift,
                wide: wide,
                tall: Show.auroraTall
            )
        }
    }

    /// 多的那幾朵雲左邊各在第幾格：從左邊外面飄進來，右邊飄出去再從左邊回來
    static func clouds(tick: Int, room: PixelShowRoom, width: Int) -> [Int] {
        let lap = max(1, room.cols + width)
        let paces = Show.cloudPaces
        return paces.indices.map { index in
            let gone = tick / max(1, paces[index]) + index * lap / paces.count
            return gone % lap - width
        }
    }

    /// 鳥：兩隻一前一後從左飛到右，中間那一點一上一下是翅膀
    static func birds(
        tick: Int,
        room: PixelShowRoom,
        lift: Int = Show.birdLift
    ) -> [PixelDab] {
        let lap = max(1, room.cols + Show.birdLead * 2)
        let lead = (tick * Show.birdRun / max(1, Show.birdSlow)) % lap - Show.birdLead
        let flap = isEarly(tick, loop: Show.birdFlap) ? 0 : 1
        return Show.birdGaps.flatMap { gap -> [PixelDab] in
            let row = gap / 2 - lift
            return [
                PixelDab(col: lead + gap, row: row),
                PixelDab(col: lead + gap + 1, row: row - 1 + flap),
                PixelDab(col: lead + gap + 2, row: row),
            ]
        }
    }

    /// 風箏：一小塊（ink 0）上下飄，下面拖一條斜斜的線（ink 1）
    static func kite(
        tick: Int,
        room: PixelShowRoom,
        share: Double = Show.kiteShare,
        lift: Int = Show.kiteLift
    ) -> [PixelDab] {
        // 上下就那幾格，轉整數不會出界
        let bob = Int((sin(Double(tick) / Show.kiteWave) * Show.kiteBob).rounded())
        let col = TribeRule.whole(Double(room.cols) * share)
        let top = bob - lift
        let side = Show.kiteSide
        let body = PixelDab(col: col, row: top, wide: side, tall: side)
        let tail = (1 ... max(1, Show.kiteTail)).map { knot in
            PixelDab(col: col + side / 2 + knot, row: top + side - 1 + knot * 2, ink: 1)
        }
        return [body] + tail
    }

    /// 首頁的極光：夾在物資條與「在做什麼」中間那一條空的地方，擺得小一點。
    /// foot 是大時間那一排的腳比地平線高幾格、cell 是一格幾點；給的是帶子上緣離地平線幾格
    static func auroraLift(foot: Int, cell: CGFloat) -> Int {
        let rise = Tokens.PixelHome.auroraRise / max(1, cell)
        let sway = Tokens.PixelHome.auroraSway
        return foot + Int((Double(rise) + sway).rounded(.up)) + Show.auroraTall
    }

    /// 彩虹：一圈比一圈小的半圓，一圈一個顏色（ink 是第幾圈）。貼著地平線左邊，不會動
    static func rainbow(lift: Int = Show.rainbowLift) -> [PixelDab] {
        let reach = Show.rainbowReach
        return Show.rainbow.indices.flatMap { band -> [PixelDab] in
            let radius = reach - band
            return (0 ... max(0, reach * 2)).compactMap { step -> PixelDab? in
                let side = radius * radius - (step - reach) * (step - reach)
                guard side >= 0 else { return nil }
                let rise = TribeRule.whole(Double(side).squareRoot().rounded())
                return PixelDab(
                    col: Show.rainbowLeft + step,
                    row: -lift - rise,
                    ink: band
                )
            }
        }
    }

    /// 雨：每隔一陣下幾拍，一條一條斜著往下掉，掉出畫面從上面回來；其他時候沒有
    static func rain(tick: Int, room: PixelShowRoom) -> [PixelDab] {
        guard tick % Show.rainEvery < Show.rainFor else { return [] }
        return (0 ..< Show.rainCount).map { drop in
            PixelDab(
                col: wrapped(drop * Show.rainAcross + tick * Show.rainRun, room: room.cols),
                row: wrapped(drop * Show.rainDown + tick * Show.rainFall, room: room.rows),
                tall: Show.rainTall
            )
        }
    }

    /// 花瓣：一直慢慢往右下飄
    static func petals(tick: Int, room: PixelShowRoom) -> [PixelDab] {
        (0 ..< Show.petalCount).map { leaf in
            PixelDab(
                col: wrapped(leaf * Show.petalAcross + tick * Show.petalRun, room: room.cols),
                row: wrapped(leaf * Show.petalDown + tick * Show.petalFall, room: room.rows)
            )
        }
    }
}

/// 不會動的那一層：彩虹畫在太陽與雲後面。
extension PixelFieldPainter {
    func drawRainbow(_ context: inout GraphicsContext, stage: PixelStage) {
        guard shows.has(.rainbow) else { return }
        let tones = Show.rainbow.map {
            PixelShow.tone($0, dark: dark, opacity: Show.rainbowOpacity)
        }
        // 首頁最下面那行字就在地平線上面：彩虹放低一點，頂端不碰到字
        let hasWords = clockFoot != nil || arc != nil
        let lift = hasWords ? Tokens.PixelHome.rainbowLift : Show.rainbowLift
        stage.fill(PixelShow.rainbow(lift: lift), &context, base: grid.horizonPx, tones: tones)
    }
}

/// 會動的那一層：天上的、整個畫面的、煙火。
extension PixelFolkPainter {
    /// 畫在精怪、營火、村民後面的：天上的、地平線上的、房子上的
    func drawShowsBack(_ context: inout GraphicsContext, stage: PixelStage) {
        guard !show.shows.list.isEmpty else { return }
        drawHeights(&context, stage: stage)
        drawFliers(&context, stage: stage)
        drawEdge(&context, stage: stage)
        drawHouses(&context, stage: stage)
    }

    /// 畫在村民前面的：螢火、火星、雨、花瓣、煙火（煙火在 PixelShowFolk.swift）
    func drawShowsFront(_ context: inout GraphicsContext, stage: PixelStage) {
        guard !show.shows.list.isEmpty else { return }
        drawGlints(&context, stage: stage)
        drawFalls(&context, stage: stage)
        drawBurst(&context, stage: stage)
    }

    /// 極光、星星、流星
    private func drawHeights(_ context: inout GraphicsContext, stage: PixelStage) {
        let room = grid.room
        let base = grid.horizonPx
        if show.shows.has(.aurora) {
            let dabs = aurora(room, cell: stage.cell)
            let tone = PixelShow.tone(Show.aurora, dark: dark, opacity: Show.auroraOpacity)
            stage.fill(dabs, &context, base: base, tone: tone)
        }
        let white = PixelShow.tone(Show.star, dark: dark)
        if show.shows.has(.stars) {
            let dabs = PixelShow.stars(tick: show.tick, room: room)
            stage.fill(dabs, &context, base: base, tone: white)
        }
        if show.shows.has(.meteor), !show.still {
            let dabs = PixelShow.meteor(tick: show.tick, room: room)
            stage.fill(dabs, &context, base: base, tone: white)
        }
    }

    private func aurora(_ room: PixelShowRoom, cell: CGFloat) -> [PixelDab] {
        guard let foot = show.skyFoot else { return PixelShow.aurora(tick: show.tick, room: room) }
        return PixelShow.aurora(
            tick: show.tick,
            room: room,
            lift: PixelShow.auroraLift(foot: foot, cell: cell),
            sway: Tokens.PixelHome.auroraSway
        )
    }

    /// 多的雲、鳥、風箏。首頁的天空有大時間：雲不畫（會飄過數字），
    /// 鳥貼著樹頂飛，風箏放在大時間左下的空地
    private func drawFliers(_ context: inout GraphicsContext, stage: PixelStage) {
        let room = grid.room
        let base = grid.horizonPx
        let isClear = show.words == .none
        if show.shows.has(.clouds), isClear {
            let cloud = PixelArtScenery.cloud
            let cols = PixelShow.clouds(tick: show.tick, room: room, width: cloud.width)
            for (col, lift) in zip(cols, Show.cloudLifts) {
                stage.stamp(cloud, &context, col: col, foot: base - lift * grid.unit)
            }
        }
        let line = PixelShow.tone(Show.bird, dark: dark)
        if show.shows.has(.birds) {
            let low = PixelArtScenery.decor(shownEra).rise + Tokens.PixelHome.birdGap
            let lift = isClear ? Show.birdLift : low
            let dabs = PixelShow.birds(tick: show.tick, room: room, lift: lift)
            stage.fill(dabs, &context, base: base, tone: line)
        }
        if show.shows.has(.kite) {
            let dabs = kite(room)
            let tones = [PixelShow.tone(Show.kite, dark: dark), line]
            stage.fill(dabs, &context, base: base, tones: tones)
        }
    }

    private func kite(_ room: PixelShowRoom) -> [PixelDab] {
        typealias Home = Tokens.PixelHome
        switch show.words {
        case .none:
            return PixelShow.kite(tick: show.tick, room: room)
        case .idle:
            let share = Home.kiteShareIdle
            return PixelShow.kite(tick: show.tick, room: room, share: share, lift: Home.kiteLift)
        case .focus:
            let share = Home.kiteShareFocus
            return PixelShow.kite(tick: show.tick, room: room, share: share, lift: Home.kiteLift)
        }
    }

    /// 雨與花瓣：整個畫面都有；停著的時候不畫
    private func drawFalls(_ context: inout GraphicsContext, stage: PixelStage) {
        guard !show.still else { return }
        let room = grid.room
        if show.shows.has(.rain) {
            let dabs = PixelShow.rain(tick: show.tick, room: room)
            let tone = PixelShow.tone(Show.rain, dark: dark, opacity: Show.rainOpacity)
            stage.fill(dabs, &context, base: 0, tone: tone)
        }
        if show.shows.has(.petals) {
            let dabs = PixelShow.petals(tick: show.tick, room: room)
            stage.fill(dabs, &context, base: 0, tone: PixelShow.tone(Show.petal, dark: dark))
        }
    }
}
