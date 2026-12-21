import CoreGraphics

private typealias Art = Tokens.TribeArt

/// 整頁部落場景的格子。一格是整數個螢幕像素（unit）；地面的 6×4 塊地貼著底邊排，
/// 地面比原本的 fieldRows 高時，多的空在地平線與第一排中間。
/// 寬不夠整除時多出來的像素留在右邊，天空與地面照樣塗滿。
struct PixelFieldGrid: Equatable {
    /// 一格幾個螢幕像素；橫的幾格
    let unit: Int
    let cols: Int
    /// 整幅多寬多高、地平線在哪（螢幕像素，從左上角算）
    let widthPx: Int
    let heightPx: Int
    let horizonPx: Int
    /// 螢幕一點幾個像素
    let scale: CGFloat

    init(size: CGSize, horizonY: CGFloat, displayScale: CGFloat) {
        let dense = PixelFieldLayout.density(displayScale)
        let wide = PixelFieldLayout.pixels(size.width, scale: dense)
        let tall = PixelFieldLayout.pixels(size.height, scale: dense)
        let line = min(PixelFieldLayout.pixels(horizonY, scale: dense), tall)
        scale = dense
        widthPx = wide
        heightPx = tall
        horizonPx = line
        // 寬與地面的高都要放得下：小手機地面矮，格子就跟著小一點
        unit = max(1, min(wide / Art.sceneColumns, (tall - line) / Art.fieldRows))
        cols = wide / unit
    }

    /// 六欄置中：最左邊那一欄的左邊是第幾格
    var edge: Int {
        (cols - TribeRule.gridColumns * Art.plotWide) / 2
    }

    /// 第一排的上緣在第幾個螢幕像素
    private var top: Int {
        foot(row: 0) - Art.plotTall * unit
    }

    /// 最前面那一排（營火、村民）的腳在第幾個螢幕像素
    var frontFoot: Int {
        heightPx - Art.frontFoot * unit
    }

    /// 第 row 排（0 起）的腳在第幾個螢幕像素
    func foot(row: Int) -> Int {
        heightPx - (Art.fieldRows - Art.plotTop - row * Art.plotTall) * unit
    }

    /// 第幾塊地在第幾欄（0 起）。壞的編號也不會是負的
    func column(of plot: Int) -> Int {
        let count = max(1, TribeRule.gridColumns)
        return (plot % count + count) % count
    }

    /// 第幾塊地的左邊在第幾格
    func left(of plot: Int) -> Int {
        edge + column(of: plot) * Art.plotWide
    }

    /// 第幾塊地那一排的腳在第幾個螢幕像素
    func foot(of plot: Int) -> Int {
        foot(row: plot / max(1, TribeRule.gridColumns))
    }

    /// 從 (x, y) 這個螢幕像素算起、幾格寬幾格高的一塊，換成點
    func rect(x: Int, y: Int, cols: Int, rows: Int) -> CGRect {
        CGRect(
            x: CGFloat(x) / scale,
            y: CGFloat(y) / scale,
            width: CGFloat(cols * unit) / scale,
            height: CGFloat(rows * unit) / scale
        )
    }

    /// 第幾塊地的框（點，PixelField 的座標）
    func frame(of plot: Int) -> CGRect {
        rect(
            x: left(of: plot) * unit,
            y: foot(of: plot) - Art.plotTall * unit,
            cols: Art.plotWide,
            rows: Art.plotTall
        )
    }

    /// 點在哪一塊地上；不在格子上（天空、兩邊、最前面那一排）回 nil
    func plot(at point: CGPoint) -> Int? {
        guard point.x.isFinite, point.y.isFinite else { return nil }
        let wide = CGFloat(Art.plotWide * unit)
        let tall = CGFloat(Art.plotTall * unit)
        let across = (point.x * scale - CGFloat(edge * unit)) / wide
        let down = (point.y * scale - CGFloat(top)) / tall
        guard across >= 0, across < CGFloat(TribeRule.gridColumns) else { return nil }
        guard down >= 0, down < CGFloat(TribeRule.gridRows) else { return nil }
        return Int(down) * TribeRule.gridColumns + Int(across)
    }

    /// width 格寬的東西擺在寬的幾成（0 貼左、1 貼右），左邊是第幾格
    func col(_ share: Double, width: Int) -> Int {
        guard share.isFinite else { return 0 }
        return Int((Double(max(0, cols - width)) * min(1, max(0, share))).rounded())
    }

    /// width 格寬的東西站在這塊地的正下方時，在寬的幾成（col(_:width:) 反過來）
    func share(under plot: Int, width: Int) -> Double {
        let room = cols - width
        guard room > 0 else { return 0 }
        let mid = Double(left(of: plot)) + Double(Art.plotWide - width) / 2
        return min(1, max(0, mid / Double(room)))
    }

    /// 一張圖左邊在第 col 格、腳踩在第 foot 個螢幕像素，左上角在哪
    func spot(col: Int, foot: Int, sprite: PixelSprite) -> PixelSpot {
        PixelSpot(x: col * unit, y: foot - sprite.height * unit, unit: unit)
    }
}

enum PixelFieldLayout {
    /// 換算成螢幕像素時最多算到這麼大：壞掉的尺寸不能讓 Int 轉換當掉
    private static let mostPixels: CGFloat = 100_000

    /// 螢幕一點幾個像素；拿到壞的數字當 1
    static func density(_ displayScale: CGFloat) -> CGFloat {
        displayScale.isFinite && displayScale > 0 ? displayScale : 1
    }

    /// 點 → 螢幕像素。NaN、負的當 0
    static func pixels(_ points: CGFloat, scale: CGFloat) -> Int {
        let value = points * scale
        guard value.isFinite, value > 0 else { return 0 }
        return Int(min(value, mostPixels))
    }

    /// 這麼寬的場景，地面原本要多高（點）：整頁部落算 horizonY 用
    static func naturalGround(width: CGFloat, displayScale: CGFloat) -> CGFloat {
        let dense = density(displayScale)
        let unit = max(1, pixels(width, scale: dense) / Art.sceneColumns)
        return CGFloat(Art.fieldRows * unit) / dense
    }
}
