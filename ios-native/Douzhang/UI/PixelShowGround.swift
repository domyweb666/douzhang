import SwiftUI

private typealias Art = Tokens.TribeArt
private typealias Show = Tokens.TreeShowArt

/// 地上的六種與房子上的兩種。row 從哪裡算起各自寫在說明裡。
extension PixelShow {
    /// 小花：散在地面上，三個顏色輪流（ink）。row 從地平線算；不會動
    static func flowers(room: PixelShowRoom) -> [PixelDab] {
        let band = max(1, room.ground - Show.flowerKeep)
        let tones = max(1, Show.flowers.count)
        return (0 ..< Show.flowerCount).map { index in
            PixelDab(
                col: strew(index, step: Show.flowerAcross, room: room.cols),
                row: Show.flowerTop + strew(index, step: Show.flowerDown, room: band),
                ink: index % tones
            )
        }
    }

    /// 螢火：在最前面那一排飄，一隻一隻輪流暗掉、左右晃。row 從底邊算（負的往上）
    static func fireflies(tick: Int, room: PixelShowRoom) -> [PixelDab] {
        (0 ..< Show.flyCount).compactMap { index -> PixelDab? in
            let phase = (tick + index * Show.flyPhase) % Show.flyLoop
            guard phase < Show.flyLit else { return nil }
            // sin 在 -1...1，乘出來就那幾格，轉整數不會出界
            let turn = Double(tick + index * Show.flyTurn) / Show.flyWave
            let sway = Int((sin(turn) * Show.flySwing).rounded())
            let home = strew(index, step: Show.flyAcross, room: room.cols)
            let drop = strew(index, step: Show.flyRise, room: Show.flyBand)
            return PixelDab(col: wrapped(home + sway, room: room.cols), row: drop - Show.flyLow)
        }
    }

    /// 火星：每隔一陣在地塊那一帶迸幾顆，往上、往兩邊散；其他時候沒有。row 從地平線算
    static func embers(tick: Int, room: PixelShowRoom) -> [PixelDab] {
        let step = tick % Show.emberEvery
        guard step < Show.emberFor else { return [] }
        let count = Show.emberCount
        let left = (room.cols - (count - 1) * Show.emberGap) / 2
        return (0 ..< count).map { index in
            // 單數顆往右、雙數顆往左
            let side = index % 2 * 2 - 1
            return PixelDab(
                col: left + index * Show.emberGap + step * side,
                row: Show.emberTop + index % Show.emberRows * Show.emberDown - step * Show.emberRise
            )
        }
    }

    /// 彩旗：沿著地平線一根一根插（ink 0 是桿子），旗面一上一下飄、一面換一個顏色（ink 1 起）。
    /// row 從地平線算
    static func flags(tick: Int, room: PixelShowRoom) -> [PixelDab] {
        let flutter = isEarly(tick, loop: Show.flagLoop) ? 0 : 1
        let top = Show.poleSink - Show.poleTall
        let tones = max(1, Show.flags.count)
        let cols = stride(from: Show.flagFirst, to: room.cols, by: max(1, Show.flagEvery))
        return cols.enumerated().flatMap { index, col -> [PixelDab] in
            [
                PixelDab(col: col, row: top, tall: Show.poleTall),
                PixelDab(
                    col: col + 1,
                    row: top + flutter,
                    wide: Show.flagWide,
                    tall: Show.flagTall,
                    ink: 1 + index % tones
                ),
            ]
        }
    }

    /// 燈籠：沿著地平線掛一排，一條線（ink 0）吊著一顆，兩個顏色輪流亮（ink 1、2）。row 從地平線算
    static func lanterns(tick: Int, room: PixelShowRoom) -> [PixelDab] {
        let lamp = isEarly(tick, loop: Show.lampLoop) ? 1 : 2
        let side = Show.lampSide
        let cols = stride(from: Show.lampFirst, to: room.cols, by: max(1, Show.lampEvery))
        return cols.flatMap { col -> [PixelDab] in
            [
                PixelDab(col: col + side / 2, row: -Show.lampLift, tall: Show.stringTall),
                PixelDab(
                    col: col,
                    row: Show.stringTall - Show.lampLift,
                    wide: side,
                    tall: side,
                    ink: lamp
                ),
            ]
        }
    }

    /// 營火上面多的那兩截火，兩個顏色輪流（ink）。left 是營火左邊第幾格；row 從營火的腳算
    static func flame(tick: Int, left: Int, fire: PixelSprite) -> [PixelDab] {
        let ink = isEarly(tick, loop: Show.flameLoop) ? 0 : 1
        let big = Show.flameBig
        let small = Show.flameSmall
        return [
            PixelDab(
                col: left + (fire.width - big) / 2,
                row: -fire.height - big,
                wide: big,
                tall: big,
                ink: ink
            ),
            PixelDab(
                col: left + (fire.width - small) / 2,
                row: -fire.height - big - small,
                wide: small,
                tall: small,
                ink: ink
            ),
        ]
    }

    /// 一棟房子的煙：從屋頂右邊冒出來，一拍一拍往上飄、左右晃，飄到頂再從頭；隔壁的錯開。
    /// left 是圖左邊第幾格；row 從那一排的腳算
    static func smoke(tick: Int, house: PixelShowHouse, left: Int) -> PixelDab {
        let age = wrapped(tick + house.plot * Show.smokeGap, room: Show.smokeLap)
        return PixelDab(
            col: left + house.wide - Show.smokeInset + age % max(1, Show.smokeSway),
            row: -house.tall - Show.smokeLift - age / 2,
            wide: Show.smokeSide,
            tall: Show.smokeSide
        )
    }

    /// 一棟房子的光：比圖往外多一圈，底下不多。left、row 同上
    static func glow(house: PixelShowHouse, left: Int) -> PixelDab {
        let edge = Show.glowEdge
        return PixelDab(
            col: left - edge,
            row: -house.tall - edge,
            wide: house.wide + edge * 2,
            tall: house.tall + edge
        )
    }
}

/// 不會動的那一層：小花長在地上，畫在地塊前面，房子蓋到的地方看不到。
extension PixelFieldPainter {
    func drawFlowers(_ context: inout GraphicsContext, stage: PixelStage) {
        guard shows.has(.flowers) else { return }
        let tones = Show.flowers.map { PixelShow.tone($0, dark: dark) }
        let dabs = PixelShow.flowers(room: grid.room)
        stage.fill(dabs, &context, base: grid.horizonPx, tones: tones)
    }
}

/// 會動的那一層：地平線上的、房子上的、營火、最前面那一排的。
extension PixelFolkPainter {
    /// 彩旗與燈籠
    func drawEdge(_ context: inout GraphicsContext, stage: PixelStage) {
        let room = grid.room
        let pole = PixelShow.tone(Show.pole, dark: dark)
        if show.shows.has(.flags) {
            let dabs = PixelShow.flags(tick: show.tick, room: room)
            let tones = [pole] + Show.flags.map { PixelShow.tone($0, dark: dark) }
            stage.fill(dabs, &context, base: grid.horizonPx, tones: tones)
        }
        if show.shows.has(.lanterns) {
            let dabs = PixelShow.lanterns(tick: show.tick, room: room)
            let tones = [pole] + Show.lamps.map { PixelShow.tone($0, dark: dark) }
            stage.fill(dabs, &context, base: grid.horizonPx, tones: tones)
        }
    }

    /// 房子上的：光先畫，煙在上面
    func drawHouses(_ context: inout GraphicsContext, stage: PixelStage) {
        guard !show.houses.isEmpty else { return }
        let lit = PixelShow.isEarly(show.tick, loop: Show.glowLoop)
        let glow = PixelShow.tone(Show.glow, dark: dark, opacity: Show.glowOpacity)
        let smoke = PixelShow.tone(Show.smoke, dark: dark, opacity: Show.smokeOpacity)
        for house in show.houses where grid.shows(house.plot) {
            let left = grid.left(of: house.plot) + (Art.plotWide - house.wide) / 2
            // 換時代時還沒跳到新位置的那一排，煙跟著房子
            let slip = eraSlip(row: house.plot / max(1, TribeRule.gridColumns))
            let foot = grid.foot(of: house.plot) + slip
            if house.glows, lit {
                let halo = PixelShow.glow(house: house, left: left)
                stage.fill([halo], &context, base: foot, tone: glow)
            }
            if house.smokes {
                let puff = PixelShow.smoke(tick: show.tick, house: house, left: left)
                stage.fill([puff], &context, base: foot, tone: smoke)
            }
        }
    }

    /// 營火燒得更旺：畫在營火上面
    func drawFlame(_ context: inout GraphicsContext, stage: PixelStage) {
        guard show.shows.has(.bonfire) else { return }
        let fire = PixelArtScenery.campfire
        let left = grid.fireCol(width: fire.width)
        let dabs = PixelShow.flame(tick: show.tick, left: left, fire: fire)
        let tones = Show.flames.map { PixelShow.tone($0, dark: dark) }
        stage.fill(dabs, &context, base: grid.frontFoot, tones: tones)
    }

    /// 螢火（最前面那一排）與火星（地塊那一帶）
    func drawGlints(_ context: inout GraphicsContext, stage: PixelStage) {
        let room = grid.room
        if show.shows.has(.fireflies) {
            let dabs = PixelShow.fireflies(tick: show.tick, room: room)
            let tone = PixelShow.tone(Show.firefly, dark: dark)
            stage.fill(dabs, &context, base: grid.heightPx, tone: tone)
        }
        if show.shows.has(.sparks) {
            let dabs = PixelShow.embers(tick: show.tick, room: room)
            let tone = PixelShow.tone(Show.ember, dark: dark)
            stage.fill(dabs, &context, base: grid.horizonPx, tone: tone)
        }
    }
}
