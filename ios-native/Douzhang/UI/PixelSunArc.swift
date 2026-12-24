import Foundation

/// 專注中太陽走的弧線：一趟分成幾格、走到第幾格。畫在場景那一層（PixelFieldSky.swift），這裡只有算法。
/// 一分鐘一格；長的趟（超過 arcMost 分）擠不下，一格改成代表好幾分鐘。太陽停在走到的那一格。
struct PixelSunArc: Equatable {
    /// 弧線最高那一點在哪（場景自己的座標，點）
    var top: CGFloat
    /// 一共幾格、走過幾格
    var cells: Int
    var done: Int

    /// 這一趟此刻的弧線。再做一下的那一段（flowed）整條都走完了。
    init(run: FocusRun, now: Millis, top: CGFloat) {
        let minutes = (run.endAt - run.startedAt) / Params.msPerMinute
        let count = PixelSunArc.cells(minutes: minutes)
        self.top = top
        cells = count
        done = run.flowed
            ? count
            : PixelSunArc.done(elapsedMs: now - run.startedAt, minutes: minutes)
    }

    init(top: CGFloat, cells: Int, done: Int) {
        self.top = top
        self.cells = cells
        self.done = done
    }

    /// 整趟算幾分鐘：不滿一分鐘的尾巴也算一格，最少一分鐘。壞掉的數字當一分鐘
    private static func whole(_ minutes: Double) -> Int {
        guard minutes.isFinite, minutes > 1 else { return 1 }
        return Int(min(minutes, Tokens.PixelHome.arcLongest).rounded(.up))
    }

    /// 一格代表幾分鐘：60 分以內 1、120 分以內 2、180 分以內 3
    static func each(minutes: Double) -> Int {
        let most = max(1, Tokens.PixelHome.arcMost)
        return (whole(minutes) + most - 1) / most
    }

    /// 一共幾格：25 分 25 格、90 分 45 格、180 分 60 格
    static func cells(minutes: Double) -> Int {
        let step = each(minutes: minutes)
        return (whole(minutes) + step - 1) / step
    }

    /// 走過幾格（0 到 cells）：每滿一格的分鐘數走一格
    static func done(elapsedMs: Millis, minutes: Double) -> Int {
        guard elapsedMs.isFinite, elapsedMs > 0 else { return 0 }
        let span = Double(each(minutes: minutes)) * Params.msPerMinute
        let passed = ((elapsedMs + Tokens.PixelHome.arcSlackMs) / span).rounded(.down)
        return Int(min(passed, Double(cells(minutes: minutes))))
    }

    /// 弧線是半個橢圓，這是它的外框：左右各縮 arcInset 格，下緣比地平線高 arcLift 格。cell 是場景一格幾點
    static func box(width: CGFloat, top: CGFloat, horizon: CGFloat, cell: CGFloat) -> CGRect {
        let inset = CGFloat(Tokens.PixelHome.arcInset) * cell
        let base = horizon - CGFloat(Tokens.PixelHome.arcLift) * cell
        return CGRect(
            x: inset,
            y: min(top, base),
            width: max(0, width - inset * 2),
            height: max(0, base - top)
        )
    }

    /// 弧線上的一點：share 0 是左下那一端、0.5 是最高點、1 是右下那一端
    static func point(in box: CGRect, at share: Double) -> CGPoint {
        let turn = Double.pi * (share.isFinite ? min(1, max(0, share)) : 1)
        return CGPoint(
            x: box.midX - box.width / 2 * CGFloat(cos(turn)),
            y: box.maxY - box.height * CGFloat(sin(turn))
        )
    }
}
