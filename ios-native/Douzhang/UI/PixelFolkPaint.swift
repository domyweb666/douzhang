import SwiftUI

private typealias Art = Tokens.TribeArt

/// 場景會動的那一層：兩邊的儀式、走動的精怪、營火、右下角那樣東西、走動的村民、崇拜時的光點。
/// time 是這一格的時刻（秒）；不動的時候給同一個數字就會畫出同一張。
struct PixelFolkPainter {
    /// 哪個時代：村民有幾種長相看它
    var era: TribeEra
    var folk: Int
    var hasFire: Bool
    var spirits: [TribeSpiritKind]
    var learned: [TribeSpiritKind]
    var rite: PixelRite?
    var still: Bool
    var time: Double
    /// 精怪走到哪用的時刻（秒）：停著的時候 PixelField 給固定的 roamRest，跟點擊判斷同一個
    var roamTime: Double
    var dark: Bool
    var grid: PixelFieldGrid
    /// 第一個村民停下來、頭上有泡泡
    var asking = false
    /// 村民正在出門、或已經出門了；nil＝都在家
    var outing: PixelOuting?
    /// 等著招待的客人（PixelGuests.swift）
    var guests: [Int] = []
    /// 點過的祭典這一格要畫的（PixelShow.swift）；預設什麼都沒有
    var show = PixelShowFrame()
    /// 第一個村民正在講話：照這個姿勢站著不走動。泡泡是另外疊的字，這裡不畫
    var talk: PixelPose?
    /// 第一個村民講完話的那一刻（秒）：從講話的地方走回去
    var hushed: Double?
    /// 鈴響時大家舉著手，照常走動。在拜的那幾秒照拜的走
    var cheers = false
    /// 計時中畫得少：營火慢慢換、沒有火星
    var isSlow = false
    /// 按開始之後天空還在演：第幾秒。營火先照平常的速度燒、火星跟雲一起淡掉；nil＝沒有在演
    var sunup: Double?
    /// 正在演的收下祭拜，與先算好的那道光（PixelKneelPaint.swift）
    var kneel: PixelKneelPlay?
    var beam: PixelBeam?
    /// 正在播的那一次小拜怎麼跑（PixelBegan.swift）；正在蓋的那一塊地的灰與光點（PixelBuildPaint.swift）
    var visit: PixelBegan?
    var build: PixelBuildPlay?
    /// 按開始之後停下來看日出（PixelWatch.swift）
    var watch: PixelWatchPlan?
    /// 正在演的換時代（PixelEraFolkPaint.swift）；減少動態沒有
    var epoch: PixelEraPlay?

    func draw(_ context: inout GraphicsContext) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        // 第幾拍（0 或 1）：單數拍精怪浮起一格、計時中的營火換一張（村民的腳看 PixelStroll）；
        // 減少動態時固定第 0 拍。時刻再大也先取餘數才轉整數，不會超出範圍
        let beats = time / Art.walkBeat
        let moving = !still && beats.isFinite
        let beat = moving ? Int(beats.truncatingRemainder(dividingBy: 2).magnitude) : 0
        drawEraWorks(&context, stage: stage)
        drawShowsBack(&context, stage: stage)
        drawSpirit(.chatter, left: true, beat: beat, &context, stage: stage)
        drawSpirit(.knocker, left: false, beat: beat, &context, stage: stage)
        drawBuildDust(&context, stage: stage)
        // 物資疊在營火後面：地塊之後、村民之前
        drawKneelBack(&context, stage: stage)
        if hasFire {
            drawEraFlare(&context, stage: stage)
            drawFire(beat: beat, &context, stage: stage)
            drawFlame(&context, stage: stage)
        }
        drawCorner(beat: beat, &context, stage: stage)
        drawEraDust(&context, stage: stage)
        drawGuests(beat: beat, &context, stage: stage)
        if let outing {
            drawOuting(outing, &context, stage: stage)
        } else {
            drawExtras(step: beat == 1, &context, stage: stage)
            drawFolk(&context, stage: stage)
        }
        drawKneelFront(&context, stage: stage)
        drawSparks(&context, stage: stage)
        drawShowsFront(&context, stage: stage)
    }

    /// 這個時代右下角那樣東西（麥田、大旗、鐵砧、噴泉）：最前面那一排的右邊，畫在村民後面。
    /// 單數拍換另一張（有的話）。石器的那一樣就是營火本身，上面畫過了，不畫兩堆。
    /// 換時代時有一段收掉了、新的還沒來
    private func drawCorner(beat: Int, _ context: inout GraphicsContext, stage: PixelStage) {
        guard let era = cornerEra else { return }
        let decor = PixelArtScenery.decor(era)
        let fire = PixelArtScenery.campfire
        let width = decor.corner.width
        guard decor.corner != fire,
              let col = grid.cornerCol(width: width, fireWidth: fire.width) else { return }
        let sprite = beat == 1 ? decor.cornerAlt ?? decor.corner : decor.corner
        stage.stamp(sprite, &context, col: col, foot: grid.frontFoot)
    }

    /// 學會了畫儀式，站在地平線兩邊不動；還在出沒的在兩排地中間來回走
    /// （單數拍浮起一格、換另一格動作，兩隻錯開）；都不是就不畫
    private func drawSpirit(
        _ kind: TribeSpiritKind,
        left: Bool,
        beat: Int,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        if learned.contains(kind) {
            guard let sprite = PixelArt.ritual(kind) else { return }
            let col = left ? Art.spiritInset : grid.cols - Art.spiritInset - sprite.width
            let foot = grid.horizonPx + Art.spiritSink * grid.unit
            stage.stamp(sprite, &context, col: col, foot: foot)
            return
        }
        // 量位置與點得到的框都用第一格；兩格同寬同高，換哪一格都站在同一個地方
        guard spirits.contains(kind),
              let sprite = PixelArt.spirit(kind, step: beat == 1) else { return }
        let lift = (beat + PixelRoam.lane(kind)) % 2
        let col = grid.roamCol(kind, time: roamTime)
        let slip = eraSlip(row: PixelRoam.lane(kind))
        let foot = grid.roamFoot(kind) + slip - lift * grid.unit
        stage.stamp(sprite, &context, col: col, foot: foot)
    }

    /// 光點在那塊地上面左右排開，單數顆起點高一點
    private func drawSparks(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let rite else { return }
        let rises = visit.flatMap { play in play.plan?.sparks(at: play.past(time)) }
            ?? PixelFolk.sparks(time: time, rite: rite, still: still)
        let spark = PixelArtSmalls.spark
        guard !rises.isEmpty else { return }
        guard let plot = rite.worship.plot else {
            drawSkySparks(rises, &context, stage: stage)
            return
        }
        guard grid.shows(plot) else { return }
        let left = grid.left(of: plot)
        let foot = grid.foot(of: plot)
        let room = Art.plotWide - spark.width
        for (index, rise) in rises.enumerated() {
            let col = left + room * index / max(1, rises.count - 1)
            let lift = Art.sparkBase + (index % 2) * Art.sparkStep + rise
            stage.stamp(spark, &context, col: col, foot: foot - lift * grid.unit)
        }
    }
}
