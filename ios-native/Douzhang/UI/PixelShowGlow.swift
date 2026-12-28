import SwiftUI

private typealias Art = Tokens.TribeArt
private typealias Show = Tokens.TreeShowArt

/// 發亮的一棟：沿著屋頂輪廓的一串小燈（ink 是第幾個顏色）、透光的門窗。
/// col 從圖的左邊算、row 從那一排的腳算（負的往上）。
struct PixelShowLights: Equatable {
    var bulbs: [PixelDab] = []
    var panes: [PixelDab] = []
}

/// 祭典「房子發光」。原本是整棟蓋一塊半透明的黃，看起來像被選起來；
/// 改成照每一張圖自己的輪廓掛燈，窗戶與門洞換成亮的。
extension PixelShow {
    /// 第 index 塊地那一棟的燈與光。被前面幾排的房子擋住的那幾格不亮：
    /// 燈畫在會動的那一層，在所有房子前面，不扣掉會穿過前面的房子。
    static func lights(_ plots: [TribePlotState], at index: Int, pitch: Int) -> PixelShowLights {
        guard let sprite = plots[index].built?.sprite else { return PixelShowLights() }
        let ahead = fronts(plots, before: index, pitch: pitch)
        let found = lights(sprite)
        let shift = (Art.plotWide - sprite.width) / 2
        let isSeen = { (dab: PixelDab) in
            !ahead.contains { $0.covers(col: dab.col + shift, row: dab.row) }
        }
        return PixelShowLights(
            bulbs: found.bulbs.filter(isSeen),
            panes: found.panes.filter(isSeen)
        )
    }

    /// 一張圖自己的燈與光，還沒看有沒有被擋住
    static func lights(_ sprite: PixelSprite) -> PixelShowLights {
        let tall = sprite.height
        let grid = sprite.rows.map(Array.init)
        let every = max(1, Show.bulbEvery)
        let spots = stride(from: Show.bulbFirst, to: sprite.width, by: every).compactMap { col in
            // 這一欄最上面那一格就是輪廓
            grid.firstIndex { $0[col] != Art.clearKey }.flatMap { row in
                grid[row][col] == Show.bulbKey ? (col: col, row: row - tall) : nil
            }
        }
        let tones = max(1, Show.bulbs.count)
        let bulbs = spots.enumerated().map { order, spot in
            PixelDab(col: spot.col, row: spot.row, ink: order % tones)
        }
        // 一格一塊：有沒有被前面擋住要一格一格看
        let panes = sprite.runs.filter { $0.key == Show.paneKey }.flatMap { run in
            (0 ..< run.length).map { PixelDab(col: run.col + $0, row: run.row - tall) }
        }
        return PixelShowLights(bulbs: bulbs, panes: panes)
    }

    /// 一顆燈亮著時往上下左右散的光
    static func halo(_ bulb: PixelDab) -> [PixelDab] {
        [(0, -1), (-1, 0), (1, 0), (0, 1)].map { across, down in
            PixelDab(col: bulb.col + across, row: bulb.row + down)
        }
    }

    /// 前面幾排同一欄、高得擋得到這一棟的
    private static func fronts(
        _ plots: [TribePlotState],
        before index: Int,
        pitch: Int
    ) -> [PixelShowFront] {
        guard pitch > 0 else { return [] }
        return stride(from: 1, to: Art.spriteTall / pitch + 1, by: 1).compactMap { step in
            let plot = index + step * TribeRule.gridColumns
            guard plots.indices.contains(plot),
                  let sprite = plots[plot].built?.sprite else { return nil }
            return PixelShowFront(sprite: sprite, drop: step * pitch)
        }
    }
}

/// 擋在前面的一棟：什麼圖、腳比後面那一棟低幾格
private struct PixelShowFront {
    var sprite: PixelSprite
    var drop: Int

    /// 蓋不蓋得到這一格。col 從那塊地的左邊算、row 從後面那一棟的腳算
    func covers(col: Int, row: Int) -> Bool {
        let line = sprite.height + row - drop
        let spot = col - (Art.plotWide - sprite.width) / 2
        guard sprite.rows.indices.contains(line) else { return false }
        let keys = Array(sprite.rows[line])
        return keys.indices.contains(spot) && keys[spot] != Art.clearKey
    }
}

extension PixelFolkPainter {
    /// 門窗的光 → 亮著那幾顆散開的光 → 每一顆燈。亮的與暗的一半一半輪流，暗的只剩燈自己
    func drawLights(
        _ lights: PixelShowLights,
        left: Int,
        foot: Int,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        let isEarly = PixelShow.isEarly(show.tick, loop: Show.glowLoop)
        let lit = lights.bulbs.enumerated().filter { ($0.offset % 2 == 0) == isEarly }
        let warm = PixelShow.tone(Show.glow, dark: dark)
        let soft = PixelShow.tone(Show.glow, dark: dark, opacity: Show.glowHalo)
        let bulbs = Show.bulbs.map { PixelShow.tone($0, dark: dark) }
        let moved = { (dabs: [PixelDab]) in
            dabs.map { dab -> PixelDab in
                var next = dab
                next.col += left
                return next
            }
        }
        let halos = lit.flatMap { PixelShow.halo($0.element) }
        stage.fill(moved(lights.panes), &context, base: foot, tone: warm)
        stage.fill(moved(halos), &context, base: foot, tone: soft)
        stage.fill(moved(lights.bulbs), &context, base: foot, tones: bulbs)
    }
}
