import SwiftUI

/// 收下之後天空要演的那一段：弧線收掉、太陽升到時間旁邊、雲淡入（PixelTurn 算幾成）。
struct PixelSkyTurn: Equatable {
    /// 收下的時刻（秒）
    var start: Double
    /// 截圖走查用：定格在第幾秒
    var hold: Double?
    /// 鈴響時那條走完的弧線
    var arc: PixelSunArc

    /// 剛從停著變成會動的那一格，時間軸的時刻還是舊的（比收下早）：當成剛收下
    func past(_ date: Date) -> Double {
        hold ?? max(0, date.timeIntervalSinceReferenceDate - start)
    }
}

/// 場景不會動的那一層，分成天空與地面兩張（HH）：收下之後那一秒只有天空每格重畫，
/// 地塊與地平線上的東西不跟著重畫；蓋房子的那一秒多只有地面 1/30 秒畫一次，疊完就停。
/// 其他時候兩張都是內容變了才畫。
struct PixelFieldBack: View {
    var painter: PixelFieldPainter
    var turn: PixelSkyTurn?
    /// 這一頁看不到、減少動態、進背景
    var isStopped: Bool

    var body: some View {
        let rests = turn == nil || turn?.hold != nil || isStopped
        let builds = painter.stacking != nil && painter.build?.hold == nil && !isStopped
        ZStack {
            TimelineView(.animation(paused: rests)) { timeline in
                let past = turn?.past(timeline.date)
                Canvas { context, size in
                    painter.drawAir(&context, size: size, turn: turn, past: past ?? .infinity)
                }
            }
            TimelineView(
                .animation(minimumInterval: Tokens.Layers.beat, paused: !builds)
            ) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, size in
                    painter.drawLand(&context, size: size, time: time)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
