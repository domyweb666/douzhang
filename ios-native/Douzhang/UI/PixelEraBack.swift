import SwiftUI

private typealias Art = Tokens.Era

/// 換時代時疊在舊時代天地上面的，由下往上：新的天地（從營火往外露出來）→ 小花 → 地平線那一排 → 地塊。
/// 一層一個 View，各讀各的 PixelEraPace：哪一層醒了、停了只叫醒它自己，停著的不重畫。
/// 三層都停著時畫出來跟平常畫成一張一樣，頭尾換過去才不會跳。
struct PixelEraBack: View {
    /// 平常的那一份（新時代、新的格子）
    let painter: PixelFieldPainter
    let epoch: PixelEraPlay
    let isStopped: Bool
    let airHold: Double?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            PixelEraTideLayer(
                epoch: epoch,
                heaven: heaven,
                clouds: PixelCloudDrift(
                    painter: painter,
                    isStill: reduceMotion,
                    isStopped: isStopped,
                    hold: airHold
                ),
                isStopped: isStopped
            )
            if painter.shows.has(.flowers) {
                Canvas { context, _ in
                    painter.drawMeadow(&context)
                }
            }
            PixelEraSkylineLayer(epoch: epoch, painter: painter, isStopped: isStopped)
            PixelEraPlotsLayer(epoch: epoch, painter: painter, isStopped: isStopped)
        }
    }

    private var heaven: PixelEraHeaven {
        PixelEraHeaven(
            era: epoch.plan.cue.into,
            grid: painter.grid,
            dark: painter.dark,
            clockFoot: painter.clockFoot,
            hasRainbow: painter.shows.has(.rainbow)
        )
    }
}

/// 新時代的天與地。擴散的那 1.35 秒每格都會經過這裡，但是收的東西都沒變，
/// 所以只畫第一次，之後只換外面的遮罩。
struct PixelEraHeaven: View, Equatable {
    let era: TribeEra
    let grid: PixelFieldGrid
    let dark: Bool
    let clockFoot: CGFloat?
    let hasRainbow: Bool

    var body: some View {
        let painter = barePainter
        Canvas { context, size in
            painter.drawAir(&context, size: size, play: nil, past: .infinity)
            painter.drawLand(&context, size: size)
        }
    }

    private var barePainter: PixelFieldPainter {
        PixelFieldPainter(
            era: era,
            plots: [],
            picked: nil,
            dark: dark,
            grid: grid,
            clockFoot: clockFoot,
            shows: PixelShows(list: hasRainbow ? [.rainbow: []] : [:]),
            isBare: true
        )
    }
}

/// 擴散的那一圈：一段一段對齊格子的長方形，邊是像素的鋸齒。蓋滿之後就是一整塊。
struct PixelEraRing: Shape {
    let wave: PixelEraWave
    let grid: PixelFieldGrid
    /// 幾格；0 什麼都沒有
    let radius: Double

    func path(in rect: CGRect) -> Path {
        guard radius < wave.reach else { return Path(rect) }
        var path = Path()
        for index in wave.bands.indices {
            if let box = wave.box(index, radius: radius, grid: grid) {
                path.addRect(box)
            }
        }
        return path
    }
}

/// 新的天地。收下那一刻就建好，跪拜那幾秒先畫起來等：遮罩半徑是 0，什麼都不露、時鐘停著。
/// 等到開始擴散才建的話，第一次畫整張天地會剛好落在最忙的那一格。
/// 蓋滿之後留著不動，底下舊的就不用重畫成新的。
private struct PixelEraTideLayer: View {
    let epoch: PixelEraPlay
    let heaven: PixelEraHeaven
    /// 新時代的雲：自己照時刻飄，跟底下舊時代的同一個位置，演完換回平常那一層也是
    let clouds: PixelCloudDrift
    let isStopped: Bool

    var body: some View {
        let pace = epoch.paces.tide
        TimelineView(.animation(paused: !pace.isAwake || isStopped)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            spread(epoch.plan.radii(at: pace.past(epoch.past(time))))
        }
    }

    /// 亮圈墊在下面，新的切小一點疊上去：露出來的那一邊就是亮的
    private func spread(_ radii: PixelEraRadii) -> some View {
        let sharp = FillStyle(antialiased: false)
        return ZStack {
            ring(radii.rim)
                .fill(Art.rim.rgb(dark: heaven.dark).color, style: sharp)
            ZStack(alignment: .topLeading) {
                heaven.equatable()
                clouds.equatable()
            }
            .clipShape(ring(radii.shown), style: sharp)
        }
    }

    private func ring(_ radius: Double) -> PixelEraRing {
        PixelEraRing(wave: epoch.plan.wave, grid: heaven.grid, radius: radius)
    }
}

/// 地平線那一排：舊的沉下去、新的立起來，與它們的灰。只鋪它會畫到的那一條。
private struct PixelEraSkylineLayer: View {
    let epoch: PixelEraPlay
    let painter: PixelFieldPainter
    let isStopped: Bool

    var body: some View {
        let pace = epoch.paces.skyline
        let band = epoch.plan.skylineBand
        let top = CGFloat(band.top) / painter.grid.scale
        let foot = CGFloat(band.foot) / painter.grid.scale
        TimelineView(.animation(
            minimumInterval: Tokens.Glow.busyBeat,
            paused: !pace.isAwake || isStopped
        )) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let past = pace.past(epoch.past(time))
            Canvas { context, _ in
                context.translateBy(x: 0, y: -top)
                painter.drawSkyline(epoch.plan, at: past, &context)
            }
        }
        .frame(height: foot - top)
        .offset(y: top)
    }
}

/// 地塊：一排一排跳到新的位置、多開的翻開；選著的框一直照新的格子。
private struct PixelEraPlotsLayer: View {
    let epoch: PixelEraPlay
    let painter: PixelFieldPainter
    let isStopped: Bool

    var body: some View {
        let pace = epoch.paces.plots
        TimelineView(.animation(
            minimumInterval: Tokens.Glow.busyBeat,
            paused: !pace.isAwake || isStopped
        )) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let past = pace.past(epoch.past(time))
            Canvas { context, _ in
                painter.drawPlots(epoch.plan, at: past, &context)
            }
        }
    }
}
