import SwiftUI

private typealias Art = Tokens.TribeArt

/// 計時中遠遠走過去的人影：幾個人、走到幾成。
/// 位置只看 progress，外面給的階數沒變就不用重畫。
struct PixelTrek: Equatable {
    var count: Int
    var progress: Double
}

extension PixelFieldGrid {
    /// 每個人影的左邊在第幾格，由左到右。整隊從寬的一成走到九成，頭尾都不會超出去
    func trekCols(_ trek: PixelTrek) -> [Int] {
        let count = min(max(0, trek.count), Art.trekMost)
        guard count > 0 else { return [] }
        let step = PixelArtTrek.stride.width + Art.trekGap
        let span = count * step - Art.trekGap
        let low = Double(cols) * Art.trekFrom
        let high = max(low, Double(cols) * Art.trekInto - Double(span))
        let lead = low + (high - low) * PixelDawn.clamp(trek.progress)
        let left = Int(lead.rounded())
        return (0 ..< count).map { left + $0 * step }
    }
}

extension PixelFieldPainter {
    /// 遠遠的人影：走在地平線前面、房子後面
    func drawTrek(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let trek else { return }
        let foot = grid.horizonPx + Art.trekSink * grid.unit
        for (index, col) in grid.trekCols(trek).enumerated() {
            // 走到哪決定換哪隻腳，前後兩個人錯開
            let even = (col + index) % 2 == 0
            let sprite = even ? PixelArtTrek.stride : PixelArtTrek.pass
            stage.stamp(sprite, &context, col: col, foot: foot)
        }
    }
}
