import SwiftUI

private typealias Art = Tokens.Era

/// 換時代時會動的那一層多畫的（營火、灰、煙火），與村民、右下角、精怪、煙跟著哪個時代。
/// 沒在換時代（epoch 是 nil）每一樣都直接回平常的，畫出來跟以前一樣。
extension PixelFolkPainter {
    // MARK: 跟著哪個時代

    /// 跑的人的衣服、鳥飛多高：跟左上牌子同一刻換
    var shownEra: TribeEra {
        guard let epoch else { return era }
        return epoch.plan.plate(at: epoch.scenePast(time))
    }

    /// 右下角畫哪個時代的；舊的收掉、新的還沒來那一段是 nil
    var cornerEra: TribeEra? {
        guard let epoch else { return era }
        switch epoch.plan.corner(at: epoch.scenePast(time)) {
        case .old: return epoch.plan.cue.from
        case .empty: return nil
        case .new: return epoch.plan.cue.into
        }
    }

    /// 第 row 排現在離新的位置差幾個螢幕像素
    func eraSlip(row: Int) -> Int {
        guard let epoch else { return 0 }
        return epoch.plan.slip(row, at: epoch.scenePast(time))
    }

    // MARK: 村民

    /// 這個人照換時代的時間表走。還在跪拜（第 0 秒之前）、演完了是 nil，照平常的先後問
    func eraGait(_ index: Int) -> PixelGait? {
        guard let epoch, let past = epoch.past(time) else { return nil }
        let plan = epoch.plan
        guard past >= 0 || kneel == nil || plan.cut != nil else { return nil }
        return fitted(plan.folk(index, at: past).gait, from: plan.cue.kneel.cue.cols)
    }

    /// 這個人的衣服：那個時代有幾種長相、被掃到的那一下用的亮色；沒在換時代是 nil
    func eraSuit(_ index: Int) -> (looks: Int, flash: PixelStage?)? {
        guard let epoch else { return nil }
        let cue = epoch.plan.cue
        let suit = epoch.plan.suit(index, at: epoch.scenePast(time))
        let flash = PixelInks.flash(Art.flash, dark: dark)
        return (
            PixelArt.folkLooks(suit.isNew ? cue.into : cue.from),
            suit.isFlash ? PixelStage(grid: grid, inks: flash) : nil
        )
    }

    // MARK: 營火

    /// 腳邊那圈光、疊在平常那一團後面的火苗
    func drawEraFlare(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let epoch else { return }
        let flare = epoch.plan.flare(at: epoch.scenePast(time))
        guard flare > 0 else { return }
        var glow = Path()
        for row in -Art.glowRows ... Art.glowRows {
            let half = PixelEraPlan.glow(flare, row: row)
            guard half > 0 else { continue }
            glow.addRect(grid.rect(
                x: (grid.cols / 2 - half) * grid.unit,
                y: grid.frontFoot + (row - 1) * grid.unit,
                cols: half * 2,
                rows: 1
            ))
        }
        let tone = Art.glow.rgb(dark: dark).color.opacity(Art.glowFade)
        context.fill(glow, with: .color(tone))
        for flame in PixelEraPlan.flames(flare, time: time) {
            let fire = PixelFlame.frames[flame.step]
            stage.stamp(
                fire,
                &context,
                col: grid.fireCol(width: fire.width) + flame.aside,
                foot: grid.frontFoot - flame.lift * grid.unit
            )
        }
    }

    /// 比平常多出來的火星；沒有是空的
    var eraEmbers: [PixelMote] {
        guard let epoch else { return [] }
        let past = epoch.scenePast(time)
        return PixelEraPlan.embers(epoch.plan.flare(at: past), at: past)
    }

    // MARK: 灰、煙火

    /// 右下角換好、地翻開的灰
    func drawEraDust(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let epoch else { return }
        let past = epoch.scenePast(time)
        for dust in epoch.plan.dust(at: past, isSkyline: false) {
            let base: Int = switch dust.line {
            case .skyline: grid.horizonPx + Tokens.TribeArt.horizonSink * grid.unit
            case .front: grid.frontFoot
            case let .row(row): grid.foot(row: row) + epoch.plan.slip(row, at: past)
            }
            let tone = epoch.plan.cue.tint(dust.tone).rgb(dark: dark).color
            stage.scatter(dust.motes, &context, base: base, tone: tone)
        }
    }

    /// 三發煙火：在這一層的最底下，祭典、營火、村民都在它前面
    func drawEraWorks(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let epoch else { return }
        for spark in epoch.plan.sparks(at: epoch.scenePast(time)) {
            let tint: TintPair = switch spark.tone {
            case .trail: Art.trail
            case let .burst(index): Art.bursts[index % Art.bursts.count]
            case .core: Art.core
            }
            let tone = tint.rgb(dark: dark).color
            stage.scatter([spark.mote], &context, base: grid.horizonPx, tone: tone)
        }
    }
}
