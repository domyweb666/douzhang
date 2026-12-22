import SwiftUI

private typealias Art = Tokens.TribeArt

extension PixelFieldGrid {
    /// 顧火的人左邊在第幾格：營火左邊
    func keeperCol(width: Int) -> Int {
        let fire = PixelArtScenery.campfire.width
        return max(0, fireCol(width: fire) - Art.keeperGap - width)
    }

    /// 出門那一段第 index 個人左邊在第幾格。每個人一樣快，leaveTime 秒剛好走過整個畫面，
    /// 所以最後一刻一定都在右邊外面；第 0 個留下來，走到營火旁邊
    func leavingCol(_ index: Int, width: Int, start: Double, past: Double) -> Int {
        let from = col(PixelFolk.walk(index: index, time: start), width: width)
        let share = past.isFinite ? min(1, max(0, past / Art.leaveTime)) : 1
        let reach = index == 0 ? keeperCol(width: width) - from : cols
        return from + Int((Double(reach) * share).rounded())
    }
}

/// 出門那一段與出門之後的村民，還有頭上的泡泡。
extension PixelFolkPainter {
    func drawOuting(
        _ outing: PixelOuting,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        let looks = PixelArt.folkLooks(era)
        switch outing {
        case .away:
            // 只剩顧火的那一個，站在營火旁邊不動
            let sprite = PixelArt.folk(0, pose: .walk, looks: looks)
            let col = grid.keeperCol(width: sprite.width)
            stage.stamp(sprite, &context, col: col, foot: grid.frontFoot)
        case let .leaving(start, past):
            let count = min(max(1, folk), TribeRule.folkMax)
            let step = Int(min(max(0, past), Art.leaveTime) / Art.riteBeat) % 2 == 1
            for index in 0 ..< count {
                let sprite = PixelArt.folk(index, pose: .walk, step: step, looks: looks)
                let col = grid.leavingCol(index, width: sprite.width, start: start, past: past)
                stage.stamp(sprite, &context, col: col, foot: grid.frontFoot)
            }
        }
    }

    /// 泡泡在這個人頭頂上，左右對齊他的中間；舉手時跟著高一點
    func drawBubble(
        over sprite: PixelSprite,
        col: Int,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        let bubble = PixelArtTrek.bubble
        let left = col + (sprite.width - bubble.width) / 2
        let foot = grid.frontFoot - (sprite.height + Art.askLift) * grid.unit
        stage.stamp(bubble, &context, col: left, foot: foot)
    }
}
