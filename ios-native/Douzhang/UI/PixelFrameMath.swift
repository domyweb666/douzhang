import Foundation

/// 一顆像素框拆成的幾塊長方形。
struct PixelFrameParts: Equatable {
    /// 整顆（含線、不含凸起）
    var block: CGRect
    /// 線裡面那塊底
    var face: CGRect
    /// 凸起那一條：貼在整顆下面、左右各縮一條線。按下去或沒有凸起時高度是 0
    var foot: CGRect
    /// 貼著上面那條線的亮線
    var glint: CGRect
}

/// 像素框的座標，都是純函式（PixelFrameTests 逐條查）。只用 Foundation，不碰畫面的型別。
enum PixelFrameMath {
    /// 長方形四個角各切掉 unit 見方，剩下的十二個頂點：從上邊的左端開始，順時針。
    /// 長方形比兩個 unit 還小時缺口跟著縮（最多切到一半），點不會跑到長方形外面；空的長方形回空的。
    static func corners(in rect: CGRect, unit: CGFloat) -> [CGPoint] {
        guard !rect.isNull, !rect.isInfinite, rect.width > 0, rect.height > 0 else { return [] }
        let notch = max(0, min(unit, rect.width / 2, rect.height / 2))
        let left = rect.minX
        let right = rect.maxX
        let top = rect.minY
        let bottom = rect.maxY
        return [
            CGPoint(x: left + notch, y: top),
            CGPoint(x: right - notch, y: top),
            CGPoint(x: right - notch, y: top + notch),
            CGPoint(x: right, y: top + notch),
            CGPoint(x: right, y: bottom - notch),
            CGPoint(x: right - notch, y: bottom - notch),
            CGPoint(x: right - notch, y: bottom),
            CGPoint(x: left + notch, y: bottom),
            CGPoint(x: left + notch, y: bottom - notch),
            CGPoint(x: left, y: bottom - notch),
            CGPoint(x: left, y: top + notch),
            CGPoint(x: left + notch, y: top + notch),
        ]
    }

    /// 這塊位子裡的像素框怎麼分：下面留 depth 給凸起；sunk 是按下去，凸起收掉、整顆往下移同樣的距離。
    /// 位子太小時線與凸起跟著縮，不會算出負的寬高。
    static func parts(
        in rect: CGRect,
        unit: CGFloat,
        depth: CGFloat,
        sunk: Bool
    ) -> PixelFrameParts {
        let drop = max(0, min(depth, rect.height))
        let block = CGRect(
            x: rect.minX,
            y: rect.minY + (sunk ? drop : 0),
            width: rect.width,
            height: rect.height - drop
        )
        let edge = max(0, min(unit, block.width / 2, block.height / 2))
        let face = CGRect(
            x: block.minX + edge,
            y: block.minY + edge,
            width: block.width - edge * 2,
            height: block.height - edge * 2
        )
        let foot = CGRect(x: face.minX, y: block.maxY, width: face.width, height: sunk ? 0 : drop)
        let glint = CGRect(
            x: face.minX,
            y: face.minY,
            width: face.width,
            height: min(edge, face.height)
        )
        return PixelFrameParts(block: block, face: face, foot: foot, glint: glint)
    }

    /// 寬高收到整數個螢幕像素，左上角不動：線才會剛好落在像素上，不糊（場景的像素圖也是對到整數像素）。
    /// 位置 SwiftUI 排版時已經對好，這裡只管除不盡的寬高（三顆一樣寬的鈕會遇到）。
    static func snapped(_ rect: CGRect, scale: CGFloat) -> CGRect {
        guard scale > 0, !rect.isNull, !rect.isInfinite else { return rect }
        return CGRect(
            x: rect.minX,
            y: rect.minY,
            width: (rect.width * scale).rounded() / scale,
            height: (rect.height * scale).rounded() / scale
        )
    }
}
