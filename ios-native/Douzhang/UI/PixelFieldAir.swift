import SwiftUI

private typealias Art = Tokens.TribeArt
private typealias Home = Tokens.PixelHome

/// 雲與樹什麼時候要重畫：只排真的會變的那幾個時刻，中間一格都不畫。停著就只畫現在這一張。
struct PixelBreezeTimes: TimelineSchedule {
    enum Kind: Equatable {
        case clouds
        case trees(Int)
    }

    var kind: Kind
    var isStopped: Bool

    func entries(from start: Date, mode _: TimelineScheduleMode) -> UnfoldFirstSequence<Date> {
        let kind = kind
        let isStopped = isStopped
        return sequence(first: start) { last in
            guard !isStopped else { return nil }
            let time = last.timeIntervalSinceReferenceDate
            let next: Double? = switch kind {
            case .clouds: PixelBreeze.nextCloud(after: time)
            case let .trees(count): PixelBreeze.nextLean(after: time, trees: count)
            }
            return next.map(Date.init(timeIntervalSinceReferenceDate:))
        }
    }
}

/// 雲那一層：飄到哪由 PixelCloudDrift 畫，收下換頁的淡入、按開始的淡掉在這裡只換整層的濃淡，
/// 所以是從飄到的那個位置淡掉，不用跟著每格重畫。
struct PixelCloudLayer: View {
    var painter: PixelFieldPainter
    var sky: PixelSkyPlay?
    var isStopped: Bool
    var hold: Double?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let rests = sky == nil || sky?.hold != nil || isStopped
        var drift = PixelCloudDrift(
            painter: painter,
            isStill: reduceMotion,
            isStopped: isStopped,
            hold: hold
        )
        if case let .sunup(sunup) = sky {
            // 計時中的版面已經沒有雲了：剛按開始的這一段照待機的位置畫
            drift.place = .clock(sunup.clockFoot)
        }
        return TimelineView(.animation(paused: rests)) { timeline in
            drift.equatable()
                .opacity(PixelCloudLayer.fade(sky, past: sky?.past(timeline.date) ?? .infinity))
        }
    }

    /// 雲這一格幾成濃
    static func fade(_ sky: PixelSkyPlay?, past: Double) -> Double {
        switch sky {
        case .turn: PixelTurn.cloud(past)
        case let .sunup(play): PixelSunup.cloud(past) * (play.turned.map(PixelTurn.cloud) ?? 1)
        case nil: 1
        }
    }
}

/// 飄著的雲：幾秒動一格，一次只重畫雲那一條。減少動態停在原本的位置。
struct PixelCloudDrift: View, Equatable {
    /// 雲排在哪：天空沒有字的時候貼著地平線上面；首頁跟大時間同一排（腳在第幾點）；計時中不畫
    enum Place: Equatable {
        case sky
        case clock(CGFloat)
        case none
    }

    var era: TribeEra
    var grid: PixelFieldGrid
    var dark: Bool
    var place: Place
    /// 減少動態
    var isStill: Bool
    var isStopped: Bool
    var hold: Double?

    init(painter: PixelFieldPainter, isStill: Bool, isStopped: Bool, hold: Double?) {
        era = painter.era
        grid = painter.grid
        dark = painter.dark
        self.isStill = isStill
        self.isStopped = isStopped
        self.hold = hold
        if painter.arc != nil {
            place = .none
        } else {
            place = painter.clockFoot.map { .clock($0) } ?? .sky
        }
    }

    var body: some View {
        let cloud = PixelArtScenery.cloud
        let unit = CGFloat(grid.unit) / grid.scale
        let tall = CGFloat(cloud.height) * unit
        let rests = isStopped || hold != nil || place == .none || homes.isEmpty
        TimelineView(PixelBreezeTimes(kind: .clouds, isStopped: rests)) { timeline in
            let time = hold ?? timeline.date.timeIntervalSinceReferenceDate
            let cols = cols(at: isStill ? 0 : PixelBreeze.cloudStep(time))
            Canvas { context, _ in
                let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
                for col in cols {
                    stage.stamp(cloud, &context, col: col, foot: cloud.height * grid.unit)
                }
            }
        }
        .frame(height: tall)
        .offset(y: CGFloat(foot) / grid.scale - tall)
        .accessibilityHidden(true)
    }

    /// 原本的位置（寬的幾成）。這個時代沒有雲就是空的；首頁只畫一朵
    private var homes: [Double] {
        let clouds = PixelArtScenery.decor(era).clouds
        switch place {
        case .sky: return clouds
        case .clock: return clouds.isEmpty ? [] : [Home.cloudShare]
        case .none: return []
        }
    }

    private func cols(at step: Int) -> [Int] {
        let width = PixelArtScenery.cloud.width
        return homes.map { share in
            let home = grid.col(share, width: width)
            guard place == .sky else { return home + PixelBreeze.cloudSway(step) }
            return PixelBreeze.cloudDrift(step, home: home, width: width, cols: grid.cols)
        }
    }

    /// 雲的腳在第幾個螢幕像素。首頁的中線跟太陽對齊
    private var foot: Int {
        guard case let .clock(clockFoot) = place else {
            return grid.horizonPx - Art.cloudLift * grid.unit
        }
        let raise = (PixelArtScenery.sun.height - PixelArtScenery.cloud.height) / 2 * grid.unit
        return PixelFieldLayout.pixels(clockFoot, scale: grid.scale) - raise
    }
}

/// 地平線上那一排：柵欄或牆、遠處的樹、石頭、旗子。偶爾有一棵樹的樹梢晃一下，
/// 只重畫這一條，地面與地塊不跟著畫。換時代的那幾秒由 PixelEraBack 畫，這裡空著；
/// 樹只歪一格，剛好在晃的時候換過去也只是回到正的那一格，跟平常晃完一樣。
struct PixelHorizonLayer: View, Equatable {
    var era: TribeEra
    var grid: PixelFieldGrid
    var dark: Bool
    var isBare: Bool
    var isCalm: Bool
    var hold: Double?

    var body: some View {
        let decor = PixelArtScenery.decor(era)
        let trees = decor.trees
        let foot = (decor.rise + Art.horizonSink) * grid.unit
        let times = PixelBreezeTimes(
            kind: .trees(trees.count),
            isStopped: isCalm || isBare || hold != nil
        )
        TimelineView(times) { timeline in
            let time = hold ?? timeline.date.timeIntervalSinceReferenceDate
            let lean = isCalm ? nil : PixelBreeze.lean(time, trees: trees.count)
            Canvas { context, _ in
                guard !isBare, grid.cols > 0, grid.heightPx > 0 else { return }
                draw(decor, lean: lean.map { (trees[$0.tree], $0.side) }, foot: foot, &context)
            }
        }
        .frame(height: CGFloat(foot) / grid.scale)
        .offset(y: CGFloat(grid.horizonPx - decor.rise * grid.unit) / grid.scale)
        .accessibilityHidden(true)
    }

    /// foot 是腳在這一條裡的第幾個螢幕像素
    private func draw(
        _ decor: PixelDecor,
        lean: (prop: Int, side: Int)?,
        foot: Int,
        _ context: inout GraphicsContext
    ) {
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        if let tile = decor.tile, tile.width > 0 {
            // 多鋪一格：寬不夠整除時右邊會多出不到一格，沒鋪到牆會缺一條
            for col in stride(from: 0, to: grid.cols + 1, by: tile.width) {
                stage.stamp(tile, &context, col: col, foot: foot)
            }
        }
        for (index, prop) in decor.far.enumerated() {
            let col = grid.col(prop.share, width: prop.sprite.width)
            if let lean, lean.prop == index {
                let bent = prop.sprite.leaned(lean.side)
                stage.stamp(bent, &context, col: col - abs(lean.side), foot: foot)
            } else {
                stage.stamp(prop.sprite, &context, col: col, foot: foot)
            }
        }
    }
}
