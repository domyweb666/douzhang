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

    func draw(_ context: inout GraphicsContext) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        // 第幾拍（0 或 1）：單數拍營火換一張、精怪浮起一格、村民換另一隻腳；
        // 減少動態時固定第 0 拍。時刻再大也先取餘數才轉整數，不會超出範圍
        let beats = time / Art.walkBeat
        let moving = !still && beats.isFinite
        let beat = moving ? Int(beats.truncatingRemainder(dividingBy: 2).magnitude) : 0
        drawShowsBack(&context, stage: stage)
        drawSpirit(.chatter, left: true, beat: beat, &context, stage: stage)
        drawSpirit(.knocker, left: false, beat: beat, &context, stage: stage)
        if hasFire {
            let fire = beat == 1 ? PixelArtScenery.campfireAlt : PixelArtScenery.campfire
            stage.stamp(fire, &context, col: grid.fireCol(width: fire.width), foot: grid.frontFoot)
            drawFlame(&context, stage: stage)
        }
        drawCorner(beat: beat, &context, stage: stage)
        drawGuests(beat: beat, &context, stage: stage)
        if let outing {
            drawOuting(outing, &context, stage: stage)
        } else {
            drawExtras(step: beat == 1, &context, stage: stage)
            drawFolk(step: beat == 1, &context, stage: stage)
        }
        drawSparks(&context, stage: stage)
        drawShowsFront(&context, stage: stage)
    }

    /// 這個時代右下角那樣東西（麥田、大旗、鐵砧、噴泉）：最前面那一排的右邊，畫在村民後面。
    /// 單數拍換另一張（有的話）。石器的那一樣就是營火本身，上面畫過了，不畫兩堆
    private func drawCorner(beat: Int, _ context: inout GraphicsContext, stage: PixelStage) {
        let decor = PixelArtScenery.decor(era)
        let fire = PixelArtScenery.campfire
        let width = decor.corner.width
        guard decor.corner != fire,
              let col = grid.cornerCol(width: width, fireWidth: fire.width) else { return }
        let sprite = beat == 1 ? decor.cornerAlt ?? decor.corner : decor.corner
        stage.stamp(sprite, &context, col: col, foot: grid.frontFoot)
    }

    /// 在講話的那一個站什麼姿勢；拜的那幾秒跟著拜，就是 nil
    private var standing: PixelPose? {
        rite == nil ? talk : nil
    }

    /// 第一個村民剛講完話就從那裡走回去；其他人、減少動態照平常的位置
    private func share(_ index: Int, _ usual: Double) -> Double {
        guard index == 0, !still, let hushed else { return usual }
        return PixelTalkMath.strolled(to: usual, past: time - hushed)
    }

    /// 最前面那一排的村民：走路時一拍換一隻腳，舉手、彎腰不看 step
    private func drawFolk(step: Bool, _ context: inout GraphicsContext, stage: PixelStage) {
        let stays = asking || talk != nil
        let count = min(max(stays ? 1 : 0, folk), TribeRule.folkMax)
        let looks = PixelArt.folkLooks(era)
        // 祭典的舉手與跳：沒有在拜的時候才有，拜的那幾秒照拜的走
        let hop = rite == nil ? PixelShow.hop(show) : nil
        // 有話要講的是第 0 個，最後畫：別人走過去時蓋不到他與泡泡
        let order = stays ? Array((0 ..< count).reversed()) : Array(0 ..< count)
        for index in order {
            let stance = PixelFolk.stance(
                index: index,
                count: count,
                time: time,
                rite: rite,
                still: still
            )
            let asks = stays && index == 0
            let lift = asks ? nil : hop
            let posed = asks ? standing : nil
            let usual = cheers && rite == nil ? PixelPose.raise : stance.pose
            let pose = posed ?? (lift == nil ? usual : .raise)
            let sprite = PixelArt.folk(index, pose: pose, step: step && posed == nil, looks: looks)
            let col = asks
                ? grid.askCol(width: sprite.width)
                : grid.col(share(index, stance.share), width: sprite.width)
            let foot = grid.frontFoot - (lift ?? 0) * grid.unit
            stage.stamp(sprite, &context, col: col, foot: foot)
            if asks, asking {
                drawBubble(over: sprite, col: col, &context, stage: stage)
            }
        }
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
        let foot = grid.roamFoot(kind) - lift * grid.unit
        stage.stamp(sprite, &context, col: col, foot: foot)
    }

    /// 光點在那塊地上面左右排開，單數顆起點高一點
    private func drawSparks(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let rite else { return }
        let rises = PixelFolk.sparks(time: time, rite: rite, still: still)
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
