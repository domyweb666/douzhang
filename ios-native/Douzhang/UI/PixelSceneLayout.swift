import CoreGraphics

private typealias Art = Tokens.TribeArt

/// 場景的格線。一格是整數個螢幕像素（unit），整幅切成 cols × rows 格；
/// 寬不夠整除時多出來的像素留在右邊與下面，天空與地面照樣塗滿。
struct PixelGrid: Equatable {
    let unit: Int
    let cols: Int
    let rows: Int

    init(widthPx: Int, heightPx: Int) {
        unit = max(1, widthPx / Art.sceneColumns)
        cols = max(0, widthPx / unit)
        rows = max(0, heightPx / unit)
    }

    /// 從上往下數，場景高的幾成是第幾列
    func row(_ share: Double) -> Int {
        Int((Double(rows) * share).rounded())
    }

    /// width 格寬的東西擺在寬的幾成（0 貼左、1 貼右），左邊是第幾格
    func col(_ share: Double, width: Int) -> Int {
        Int((Double(max(0, cols - width)) * share).rounded())
    }

    /// 一張圖腳踩在第 bottom 列、左邊在第 col 格，左上角在哪
    func spot(col: Int, bottom: Int, sprite: PixelSprite) -> PixelSpot {
        PixelSpot(x: col * unit, y: (bottom - sprite.height) * unit, unit: unit)
    }
}

/// 一棟建築的位子：第幾棟、左邊與腳在哪（螢幕像素）、一格多大。
struct PixelPlot: Equatable {
    var index: Int
    var x: Int
    var bottom: Int
    var unit: Int
}

/// 建築可以用的地方：中間多寬、最後一排到最前一排的腳隔多遠、場景一格多大（都是螢幕像素）。
struct PixelRoom: Equatable {
    var band: Int
    var depth: Int
    var unit: Int
}

/// 建築排得下的排法：一格多大、一排幾棟、幾排。
struct PixelFit: Equatable {
    var unit: Int
    var perRow: Int
    var rows: Int
}

/// 建築怎麼在地上排開：一排放得下就一排；放不下排兩排；再放不下把建築的格子縮小。
/// 都排在左右兩邊留給精怪的那幾格中間，不會超出畫面。
enum PixelLayout {
    /// 一棟佔的寬（含跟下一棟的空隙），單位格
    private static let slot = Art.spriteSide + Art.plotGap

    /// 從原本的大小往下試，一次小一個像素；原本的大小最多兩排，縮小之後最多三排。
    static func fit(count: Int, room: PixelRoom) -> PixelFit {
        var size = max(1, room.unit)
        while size > 1, room.band / (slot * size) * mostRows(size, room: room) < count {
            size -= 1
        }
        let perRow = room.band / (slot * size)
        let need = perRow > 0 ? (count + perRow - 1) / perRow : 1
        let rows = min(max(need, 1), mostRows(size, room: room))
        return PixelFit(unit: size, perRow: perRow, rows: rows)
    }

    /// 這個大小最多排幾排：三排要排與排的距離夠，前排才不會把後排蓋掉太多
    private static func mostRows(_ size: Int, room: PixelRoom) -> Int {
        guard size < room.unit, Art.rowsShrunk > Art.rowsFull else { return Art.rowsFull }
        let tall = Double(Art.spriteSide * size) * Art.rowKeep
        let pitch = Double(room.depth) / Double(Art.rowsShrunk - 1)
        return pitch >= tall ? Art.rowsShrunk : Art.rowsFull
    }

    /// 第 index 排（0 是最後面）的腳在場景高的幾成
    static func share(row index: Int, of rows: Int) -> Double {
        guard rows > 1 else { return Art.soloLine }
        let depth = Art.frontLine - Art.backLine
        return Art.backLine + depth * Double(index) / Double(rows - 1)
    }

    /// count 棟各擺哪：先排後面那排，多出來的給前排。縮到一格一個像素還放不下的，後面的不畫。
    static func plots(count: Int, grid: PixelGrid) -> [PixelPlot] {
        let edge = Art.edgeColumns * grid.unit
        let band = grid.cols * grid.unit - edge * 2
        guard count > 0, band > 0 else { return [] }
        let depth = (grid.row(Art.frontLine) - grid.row(Art.backLine)) * grid.unit
        let plan = fit(count: count, room: PixelRoom(band: band, depth: depth, unit: grid.unit))
        let shown = min(count, plan.perRow * plan.rows)
        let step = slot * plan.unit
        var found: [PixelPlot] = []
        for index in 0 ..< plan.rows {
            let take = (shown - found.count) / (plan.rows - index)
            let used = take * step - Art.plotGap * plan.unit
            let left = edge + (band - used) / 2
            let bottom = grid.row(share(row: index, of: plan.rows)) * grid.unit
            for place in 0 ..< take {
                let x = left + place * step
                found.append(PixelPlot(index: found.count, x: x, bottom: bottom, unit: plan.unit))
            }
        }
        return found
    }
}
