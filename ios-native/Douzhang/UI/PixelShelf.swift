import SwiftUI

private typealias Art = Tokens.TribeArt

/// 擺出來的那一排怎麼排：第一樣從第幾格開始、隔幾格一樣、排得下幾樣。
struct PixelShelf: Equatable {
    var start: Int
    var pitch: Int
    var count: Int
}

extension PixelFieldGrid {
    /// 擺 count 樣怎麼排：一樣 shelfSlot 格寬加 shelfGap 格空，整排置中，畫面放不下的不擺。
    /// 兩邊站著儀式（learned）而且會被擋到時，在兩個儀式中間擠一點，不然頭尾兩樣會看不到
    func shelf(count: Int, learned: [TribeSpiritKind] = []) -> PixelShelf {
        let step = Art.shelfSlot + Art.shelfGap
        let room = max(0, (cols + Art.shelfGap) / step)
        let shown = min(max(0, count), TripRule.shelfMax, room)
        guard shown > 0 else { return PixelShelf(start: 0, pitch: step, count: 0) }
        let start = (cols - (shown * step - Art.shelfGap)) / 2
        let left = ritualRoom(.chatter, learned: learned)
        let right = ritualRoom(.knocker, learned: learned)
        if start >= left, start >= right {
            return PixelShelf(start: start, pitch: step, count: shown)
        }
        let free = cols - left - right
        let squeezed = (free - Art.shelfSlot) / max(1, shown - 1)
        let pitch = min(step, max(Art.shelfTight, squeezed))
        let total = (shown - 1) * pitch + Art.shelfSlot
        let pushed = left + (free - total) / 2
        return PixelShelf(
            start: min(max(0, pushed), max(0, cols - total)),
            pitch: pitch,
            count: shown
        )
    }

    /// 學會的儀式從那一邊算起佔掉幾格；還沒學會是 0
    private func ritualRoom(_ kind: TribeSpiritKind, learned: [TribeSpiritKind]) -> Int {
        guard learned.contains(kind), let sprite = PixelArt.ritual(kind) else { return 0 }
        return Art.spiritInset + sprite.width
    }

    /// 那一排的腳踩在第幾個螢幕像素
    var shelfFoot: Int {
        horizonPx + Art.shelfSink * unit
    }

    /// 第幾樣的圖左邊在第幾格：在自己那一份裡水平置中
    func shelfCol(_ index: Int, width: Int, in shelf: PixelShelf) -> Int {
        shelf.start + index * shelf.pitch + (Art.shelfSlot - width) / 2
    }

    /// 第幾樣點得到的框（點，PixelField 的座標）；沒排到的回 .zero
    func shelfFrame(_ index: Int, in shelf: PixelShelf) -> CGRect {
        guard index >= 0, index < shelf.count else { return .zero }
        let slot = rect(
            x: (shelf.start + index * shelf.pitch) * unit,
            y: shelfFoot - Art.shelfTall * unit,
            cols: Art.shelfSlot,
            rows: Art.shelfTall
        )
        return PixelFieldGrid.reachable(slot)
    }

    /// 點到擺出來的第幾樣。小手機上框會疊到隔壁，疊到時算中心比較近的那一樣
    func shelfIndex(at point: CGPoint, in shelf: PixelShelf) -> Int? {
        let hits = (0 ..< shelf.count).filter { shelfFrame($0, in: shelf).contains(point) }
        return hits.min { left, right in
            let gapLeft = abs(shelfFrame(left, in: shelf).midX - point.x)
            let gapRight = abs(shelfFrame(right, in: shelf).midX - point.x)
            return gapLeft < gapRight
        }
    }

    /// 頭上有泡泡的村民左邊在第幾格
    func askCol(width: Int) -> Int {
        col(Art.askShare, width: width)
    }

    /// 泡泡加村民整個點得到的框（點，PixelField 的座標）
    var askFrame: CGRect {
        let folk = PixelArtSpirits.villager
        let bubble = PixelArtTrek.bubble
        let wide = max(folk.width, bubble.width)
        let tall = folk.height + Art.askLift + bubble.height
        let left = askCol(width: folk.width) + (folk.width - wide) / 2
        let body = rect(x: left * unit, y: frontFoot - tall * unit, cols: wide, rows: tall)
        return PixelFieldGrid.reachable(body)
    }

    /// 太小的框撐到手指點得到：左右平均撐，上下只往上撐，才不會搶到下面那排地
    static func reachable(_ frame: CGRect) -> CGRect {
        let wide = max(frame.width, Art.touchSide)
        let tall = max(frame.height, Art.touchSide)
        return CGRect(x: frame.midX - wide / 2, y: frame.maxY - tall, width: wide, height: tall)
    }
}

extension PixelFieldPainter {
    /// 擺出來的那排：柵欄、城牆的前面，房子的後面
    func drawShelf(_ context: inout GraphicsContext, stage: PixelStage) {
        let plan = grid.shelf(count: shelf.count, learned: learned)
        for (index, item) in shelf.prefix(plan.count).enumerated() {
            let sprite = PixelArt.item(item)
            let col = grid.shelfCol(index, width: sprite.width, in: plan)
            stage.stamp(sprite, &context, col: col, foot: grid.shelfFoot)
        }
    }
}
