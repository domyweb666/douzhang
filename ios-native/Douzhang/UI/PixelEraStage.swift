import CoreGraphics

/// 換時代時場景的格子：佈景高低不一樣，地平線會跟著時代換。整段要用同一條，格子才不會變大變小。
extension PixelKneelStage {
    /// 這一趟換到 era：地平線取收下前的與新時代的兩條裡比較低的，收下那一刻一次換好
    func lowered(for era: TribeEra) -> PixelKneelStage {
        guard lines.indices.contains(era.rawValue), lines[era.rawValue] > horizonPx
        else { return self }
        var next = self
        next.horizonPx = lines[era.rawValue]
        let grid = next.grid(rows: TribeRule.shownRowsMin)
        next.unit = grid.unit
        next.cols = grid.cols
        return next
    }

    /// 跟場景畫的時候同一份格子。高與地平線落在那個像素的正中間，換回像素時不會少一個
    func grid(rows: Int) -> PixelFieldGrid {
        PixelFieldGrid(
            size: CGSize(width: width, height: (Double(heightPx) + 0.5) / scale),
            horizonY: (Double(horizonPx) + 0.5) / scale,
            displayScale: scale,
            rows: rows
        )
    }
}

extension PixelFieldGrid {
    /// 一樣大、一樣的地平線，只差排幾排
    func rowed(_ count: Int) -> PixelFieldGrid {
        var next = self
        next.rows = min(TribeRule.gridRows, max(TribeRule.shownRowsMin, count))
        return next
    }
}
