import SwiftUI

/// 收下之後天空要演的那一段：弧線收掉、太陽升到時間旁邊、雲淡入（PixelTurn 算幾成）。
struct PixelSkyTurn: Equatable {
    /// 收下的時刻（秒）
    var start: Double
    /// 截圖走查用：定格在第幾秒
    var hold: Double?
    /// 鈴響時那條走完的弧線
    var arc: PixelSunArc
}

/// 天空正在演的那一段，一次只有一種。PixelFieldBack 有值才每格重畫，nil＝照平常畫、停著。
/// 要多演一種：這裡加一個 case、PixelFieldPainter.drawAir 加一種畫法，中間傳的都不用動。
enum PixelSkyPlay: Equatable {
    /// 收下之後換頁
    case turn(PixelSkyTurn)
    /// 按開始：太陽下山再升起來（PixelFieldSunup.swift）
    case sunup(PixelSkySunup)

    private var start: Double {
        switch self {
        case let .turn(turn): turn.start
        case let .sunup(sunup): sunup.start
        }
    }

    /// 截圖走查用：定格在第幾秒
    var hold: Double? {
        switch self {
        case let .turn(turn): turn.hold
        case let .sunup(sunup): sunup.hold
        }
    }

    /// 剛從停著變成會動的那一格，時間軸的時刻還是舊的（比開始早）：當成剛開始
    func past(_ date: Date) -> Double {
        hold ?? max(0, date.timeIntervalSinceReferenceDate - start)
    }
}

/// 場景不會動的那一層，分成天空與地面兩張（HH）：收下之後、按開始之後那一秒多只有天空每格重畫，
/// 地塊與地平線上的東西不跟著重畫。兩張都是內容變了才畫。
/// 蓋房子的那一秒多，地面再拆成三張疊著：編號在它之前的、正在蓋的那一塊（只有這一小張 1/30 秒畫一次）、
/// 編號在它之後的，先後跟畫成一張時一樣，前排照樣蓋得住後排的下緣。疊完就回到一張。
/// 換時代的時候這兩張只剩舊時代的天與地，一直停著；新的天地、地平線上的、地塊另外疊在上面，
/// 演完同一下換回來（PixelEraBack.swift）。
struct PixelFieldBack: View {
    var painter: PixelFieldPainter
    /// 景還要照表換的那一份；平常、減少動態、又開始計時是 nil
    var epoch: PixelEraPlay?
    var sky: PixelSkyPlay?
    /// 這一頁看不到、減少動態、進背景
    var isStopped: Bool

    var body: some View {
        let rests = sky == nil || sky?.hold != nil || isStopped
        let base = epoch.map(painter.before) ?? painter
        ZStack(alignment: .topLeading) {
            TimelineView(.animation(paused: rests)) { timeline in
                let past = sky?.past(timeline.date)
                Canvas { context, size in
                    base.drawAir(&context, size: size, play: sky, past: past ?? .infinity)
                }
            }
            // 這一張一直是同一個：蓋的時候少畫幾塊，疊完同一下補回來
            Canvas { context, size in
                base.drawLand(&context, size: size)
            }
            // 多出來的兩張跟上面那一張同一下換，不淡入淡出：半透明的東西疊兩份會閃一下
            if let rising = base.rising {
                raised(rising)
                    .transition(.identity)
                Canvas { context, _ in
                    painter.drawFront(&context, after: rising.build.plot)
                }
                .transition(.identity)
            }
            if let epoch {
                PixelEraBack(painter: painter, epoch: epoch, isStopped: isStopped)
                    .transition(.identity)
            }
        }
        .accessibilityHidden(true)
    }

    /// 正在蓋的那一塊：只鋪它自己會畫到的那一小塊
    private func raised(_ rising: PixelRising) -> some View {
        let area = painter.area(of: rising.build)
        let rests = rising.build.hold != nil || isStopped
        return TimelineView(
            .animation(minimumInterval: Tokens.Layers.beat, paused: rests)
        ) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, _ in
                context.translateBy(x: -area.minX, y: -area.minY)
                painter.drawBuild(rising, time: time, &context)
            }
        }
        .frame(width: area.width, height: area.height)
        .offset(x: area.minX, y: area.minY)
    }
}
