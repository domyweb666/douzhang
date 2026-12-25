import SwiftUI

/// app 的 logo 那堆營火：聚焦模式中間、紀錄頁側邊欄的 app 名字前面。
/// 格子在 Shared/LogoFireGrid.swift（小工具也畫這一堆，兩邊讀同一份），字查 Tokens.TribeArt.palette。
/// 第二張只動火尖與兩邊的火星，輪流畫就是火在晃。
enum LogoFireArt {
    static let lit = PixelSprite(LogoFireGrid.lit)
    static let litAlt = PixelSprite(LogoFireGrid.litAlt)

    /// 這一刻畫哪一張：一拍換一次
    static func frame(at seconds: Double, beat: Double) -> PixelSprite {
        guard beat > 0 else { return lit }
        return Int((seconds / beat).rounded(.down)) % 2 == 0 ? lit : litAlt
    }

    /// 圖放在這麼大的方塊正中間：左上角在哪、一格多大（螢幕像素）。一格一定是整數，才不會有縫
    static func spot(_ sprite: PixelSprite, size: CGSize, displayScale: CGFloat) -> PixelSpot {
        let widthPx = Int((size.width * displayScale).rounded())
        let heightPx = Int((size.height * displayScale).rounded())
        let most = max(1, sprite.width, sprite.height)
        let unit = max(1, min(widthPx, heightPx) / most)
        return PixelSpot(
            x: (widthPx - sprite.width * unit) / 2,
            y: (heightPx - sprite.height * unit) / 2,
            unit: unit
        )
    }
}

/// 一堆營火。純裝飾，讀屏略過。固定用淺色那組（比較亮）：聚焦模式淺色深色都是黑底，
/// 側邊欄的淺色、深色紙底上也看得清楚。
struct LogoFireView: View {
    var sprite = LogoFireArt.lit
    var size: CGFloat

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let art = sprite
        let inks = PixelInks.scene(dark: false)
        let scale = displayScale
        Canvas { context, canvasSize in
            let spot = LogoFireArt.spot(art, size: canvasSize, displayScale: scale)
            PixelPainter.draw(art, in: &context, at: spot, inks: inks, displayScale: scale)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// 計時中慢慢變大的那堆：每一格直接從時間算大小，不用動畫補，所以回前景、換到聚焦模式都不會追一段。
/// 位子固定是走完時的大小、整堆等比縮放：改 frame 會每次對到像素，一格一格跳。
/// 再做一下的那段已經走完了，固定最大。減少動態時不變大、火也不晃。
struct GrowingLogoFire: View {
    var run: FocusRun
    /// 走完時的大小
    var size: CGFloat
    /// 畫面時鐘
    var now: Millis

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let still = reduceMotion || run.flowed
        // 最後一分鐘輕輕脈動、不出聲（手感層 12-20）；再做一下的那段快到點也一樣。減少動態時不動
        let pulsing = !reduceMotion && Heft.pulses(run, now: now, rule: Tokens.Heft.pulse)
        // 只在背景停：回前景的過場（inactive）就要開始算，露出來的第一格才是對的大小
        let paused = reduceMotion || scenePhase == .background
        let beat = Tokens.ZenLayout.fireBeat
        let gap = min(beat, pulsing ? Tokens.Heft.pulseRedraw : Grow.redraw(run))
        TimelineView(.animation(minimumInterval: gap, paused: paused)) { timeline in
            let seconds = timeline.date.timeIntervalSince1970
            let art = reduceMotion ? LogoFireArt.lit : LogoFireArt.frame(at: seconds, beat: beat)
            LogoFireView(sprite: art, size: size)
                .scaleEffect(scale(at: timeline.date, still: still, pulsing: pulsing))
        }
    }

    /// 兩個時刻取晚的：TimelineView 停著的時候它的時刻會留在過去，火不能縮回去。
    private func scale(at frame: Date, still: Bool, pulsing: Bool) -> CGFloat {
        let time = max(now, frame.timeIntervalSince1970 * Params.msPerSecond)
        let grown = still ? 1 : Grow.scale(Grow.progress(.focus(run), now: time))
        let beat = pulsing ? Heft.pulse(run, now: time, rule: Tokens.Heft.pulse) : 0
        return CGFloat(grown * (1 + beat))
    }
}
