import SwiftUI

/// 聚焦模式中間那支火炬（12-25 起取代旗子）。24×24 格，字查 Tokens.TribeArt.palette。
/// 兩張輪流就是火在晃：火尖偏一格、多一顆火星，握把不動。
enum TorchArt {
    static let lit = PixelSprite([
        "...........kk...........",
        "..........kffk..........",
        "..........kfofk.........",
        ".........kfoofk.........",
        ".........kfooofk........",
        "........kfoowoofk.......",
        ".......kroowwoofk.......",
        ".......kroowwoork.......",
        "......krroowwoorrk......",
        "......krrooowoorrk......",
        "......krrroooorrrk......",
        ".......krrrrrrrrk.......",
        ".......kBBBBBBBBk.......",
        ".......kbBbBbBbBk.......",
        "........kBBBBBBk........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        "..........kkkk..........",
    ])

    static let litAlt = PixelSprite([
        "..............f.........",
        "............kk..........",
        "...........kffk.........",
        "..........kfoofk........",
        ".........kfooofk........",
        "........kfoowofk........",
        ".......kfoowwoork.......",
        ".......kroowwoork.......",
        "......krroowwoorrk......",
        "......krroowooorrk......",
        "......krrroooorrrk......",
        ".......krrrrrrrrk.......",
        ".......kBBBBBBBBk.......",
        ".......kbBbBbBbBk.......",
        "........kBBBBBBk........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        ".........kbbBBk.........",
        "..........kkkk..........",
    ])

    /// 這一刻畫哪一張：一拍換一次
    static func frame(at seconds: Double, beat: Double) -> PixelSprite {
        guard beat > 0 else { return lit }
        return Int((seconds / beat).rounded(.down)) % 2 == 0 ? lit : litAlt
    }
}

/// 一支火炬。純裝飾，讀屏略過。聚焦模式淺色深色都是黑底，所以固定用淺色那組（比較亮）。
struct TorchView: View {
    var sprite = TorchArt.lit
    var size: CGFloat

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let art = sprite
        let inks = PixelInks.scene(dark: false)
        let scale = displayScale
        Canvas { context, canvasSize in
            let spot = FlagArt.spot(art, size: canvasSize, displayScale: scale)
            PixelPainter.draw(art, in: &context, at: spot, inks: inks, displayScale: scale)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// 計時中慢慢變大的那支：每一格直接從時間算大小，不用動畫補，所以回前景、換到聚焦模式都不會追一段。
/// 位子固定是走完時的大小、整支等比縮放：改 frame 會每次對到像素，一格一格跳。
/// 再做一下的那段已經走完了，固定最大。減少動態時不變大、火也不晃。
struct GrowingTorch: View {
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
        let beat = Tokens.ZenLayout.torchBeat
        let gap = min(beat, pulsing ? Tokens.Heft.pulseRedraw : Grow.redraw(run))
        TimelineView(.animation(minimumInterval: gap, paused: paused)) { timeline in
            let seconds = timeline.date.timeIntervalSince1970
            let art = reduceMotion ? TorchArt.lit : TorchArt.frame(at: seconds, beat: beat)
            TorchView(sprite: art, size: size)
                .scaleEffect(scale(at: timeline.date, still: still, pulsing: pulsing))
        }
    }

    /// 兩個時刻取晚的：TimelineView 停著的時候它的時刻會留在過去，火炬不能縮回去。
    private func scale(at frame: Date, still: Bool, pulsing: Bool) -> CGFloat {
        let time = max(now, frame.timeIntervalSince1970 * Params.msPerSecond)
        let grown = still ? 1 : Grow.scale(Grow.progress(.focus(run), now: time))
        let beat = pulsing ? Heft.pulse(run, now: time, rule: Tokens.Heft.pulse) : 0
        return CGFloat(grown * (1 + beat))
    }
}
