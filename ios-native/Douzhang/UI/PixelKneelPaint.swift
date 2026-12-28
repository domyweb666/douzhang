import SwiftUI

private typealias Art = Tokens.Glow

/// 天上照下來的那道光：形狀整場都一樣，先排好，每一格只換濃淡。
struct PixelBeam {
    let outer: Path
    let core: Path
    let halo: Path

    init(plan: PixelKneelPlan, grid: PixelFieldGrid) {
        var outer = Path()
        var core = Path()
        var halo = Path()
        let middle = grid.cols / 2
        let pile = Int(plan.pile)
        let foot = grid.heightPx - Tokens.Kneel.pileFoot * grid.unit
        // 第 row 格、中間往兩邊各 half 格的一條
        func bar(_ row: Int, half: Int) -> CGRect {
            grid.rect(
                x: (middle - half) * grid.unit,
                y: foot - (pile - row) * grid.unit,
                cols: half * 2,
                rows: 1
            )
        }
        // 多畫一格：高不夠整除時零頭在最上面
        for row in -1 ..< max(0, pile) {
            let half = Art.beamHalf + Int(max(0, Double(row)) / Double(max(1, pile)) * Art.beamGrow)
            outer.addRect(bar(row, half: half + abs(row % 2)))
            core.addRect(bar(row, half: max(1, half - Art.beamInset)))
        }
        for row in -Art.haloRows ... Art.haloRows {
            let flat = Double(row) / Art.haloFlat
            let half = Int((Art.haloHalf * (1 - flat * flat).squareRoot()).rounded())
            halo.addRect(bar(pile + row - 1, half: half))
        }
        self.outer = outer
        self.core = core
        self.halo = halo
    }
}

extension PixelArtRite {
    /// 壓扁一格的小包：拿掉中間一列，像素還是整齊的
    static let flatParcels = parcels.mapValues { sprite in
        PixelSprite(sprite.rows.enumerated().filter { $0.offset != 2 }.map(\.element))
    }
}

/// 收下祭拜裡村民以外的東西。格子照收下那一刻的算，從正中間與底邊量，換頁後大小變了也對得上。
extension PixelFolkPainter {
    /// 光、物資小包與它們的灰：在營火與村民後面。跳進地窖的那段超出場景底邊，被土層蓋住
    func drawKneelBack(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let kneel, !kneel.isStill, let past = kneel.past(time) else { return }
        let plan = kneel.plan
        let light = plan.light(at: past)
        if light > 0, let beam {
            fill(beam.outer, Art.beam, fade: Art.beamFade * light, &context)
            fill(beam.core, Art.core, fade: Art.coreFade * light, &context)
            fill(beam.halo, Art.beam, fade: Art.haloFade * light, &context)
        }
        for spot in plan.parcels(at: past) {
            if spot.isFalling {
                draw(tail(of: spot), tone: Art.mote, plan: plan, &context)
            }
            let table = spot.squash > 0 ? PixelArtRite.flatParcels : PixelArtRite.parcels
            guard let sprite = table[kneel.goods] else { continue }
            let col = Int(spot.col.rounded()) + shift(plan)
            stage.stamp(sprite, &context, col: col, foot: line(Int(spot.foot.rounded()), plan))
        }
        draw(plan.landDust(at: past), tone: Art.dust, plan: plan, &context)
    }

    /// 額頭貼地的灰、飄的光點、光圈：在村民前面
    func drawKneelFront(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let kneel, !kneel.isStill, let past = kneel.past(time) else { return }
        let plan = kneel.plan
        let foot = Double(plan.cue.rows - Tokens.TribeArt.frontFoot)
        draw(plan.bowDust(at: past, foot: foot), tone: Art.dust, plan: plan, &context)
        draw(plan.rings(at: past), tone: Art.mote, plan: plan, &context)
        let spark = PixelArtSmalls.spark
        for (index, mote) in plan.motes(at: past).enumerated() {
            guard index % Art.moteBigEvery == 0 else {
                draw([mote], tone: Art.mote, plan: plan, &context)
                continue
            }
            var soft = context
            soft.opacity = mote.fade
            let col = mote.col - 1 + shift(plan)
            stage.stamp(spark, &soft, col: col, foot: line(mote.row, plan))
        }
    }

    /// 往下掉的小包上面拖的那一條
    private func tail(of spot: PixelParcelSpot) -> [PixelMote] {
        (1 ... Art.tails).flatMap { step -> [PixelMote] in
            let top = Int(spot.foot.rounded()) - Tokens.Kneel.parcelTall - step * 2
            let col = Int(spot.col.rounded()) + Tokens.Kneel.parcelWide / 2
            let fade = Art.tailFade - Double(step) * Art.tailStep
            return [
                PixelMote(col: col, row: top, fade: fade),
                PixelMote(col: col, row: top + 1, fade: fade),
            ]
        }
    }

    /// 正中間差幾格（換頁後一格的大小變了才不是 0）
    private func shift(_ plan: PixelKneelPlan) -> Int {
        grid.cols / 2 - plan.middle
    }

    /// 收下那一刻的第 row 格在第幾個螢幕像素：從底邊往上量
    private func line(_ row: Int, _ plan: PixelKneelPlan) -> Int {
        grid.heightPx - (plan.cue.rows - row) * grid.unit
    }

    private func fill(
        _ path: Path,
        _ tone: TintPair,
        fade: Double,
        _ context: inout GraphicsContext
    ) {
        context.fill(path, with: .color(tone.rgb(dark: dark).color.opacity(fade)))
    }

    private func draw(
        _ motes: [PixelMote],
        tone: TintPair,
        plan: PixelKneelPlan,
        _ context: inout GraphicsContext
    ) {
        guard !motes.isEmpty else { return }
        let color = tone.rgb(dark: dark).color
        let aside = shift(plan)
        for mote in motes where mote.fade > 0 {
            let rect = grid.rect(
                x: (mote.col + aside) * grid.unit,
                y: line(mote.row, plan),
                cols: mote.side,
                rows: mote.side
            )
            context.fill(Path(rect), with: .color(color.opacity(mote.fade)))
        }
    }
}

/// 第一包落地那一下，整個場景往下兩點再往回一點。只挪位置，裡面不重畫；減少動態、定格、沒有物資都不挪。
/// 換時代時地面微微震、最大的一座落定往下震，照它自己的時間表挪（shakes），兩個加在一起。
/// 挪的那幾格，天空往上、地面往下各多鋪一條，上下緣才不會露出底下的紙色。
struct PixelShake: ViewModifier {
    var play: PixelKneelPlay?
    /// 景還要照表換的那一份；平常是 nil
    var epoch: PixelEraPlay?
    /// 平常的場景：上下緣補它的天空與地面的顏色。換時代還沒擴散完之前補舊時代的
    var scene: PixelFieldPainter
    @State private var drop = CGFloat.zero
    @State private var quake = CGFloat.zero
    @State private var jolt = CGSize.zero

    /// 收下的時刻加落地的秒數；提早收掉的不挪
    private var hit: Double? {
        guard let play, !play.isStill, play.hold == nil, play.plan.cut == nil,
              let land = play.plan.firstLand else { return nil }
        return play.plan.cue.start + land
    }

    func body(content: Content) -> some View {
        content
            .background { edges }
            .background { sides }
            .offset(x: jolt.width, y: drop + quake + jolt.height)
            .task(id: hit) { await shake() }
            .task(id: trembles) { await tremble() }
            .task(id: opens) { await open() }
    }

    /// 開包的時間表；沒在開、定格的不震
    private var opens: SackPlan? {
        play?.hold == nil ? play?.sack : nil
    }

    /// 開包會左右挪：四邊都多鋪一圈，地平線以上是天、以下是地
    private var sides: some View {
        let room = CGFloat(Tokens.Sack.joltMost)
        let line = CGFloat(scene.grid.horizonPx) / scene.grid.scale
        return VStack(spacing: .zero) {
            scene.skyTone.frame(height: line + room)
            scene.groundTone
        }
        .padding(-room)
        .opacity(jolt == .zero ? 0 : 1)
    }

    /// 換時代第 0 秒的時刻；沒在演、截圖定格的不震
    private var trembles: Double? {
        epoch?.hold == nil ? epoch?.plan.start : nil
    }

    /// 場景上緣外面、下緣外面的那兩條，跟著場景一起挪；沒在挪的時候看不到
    private var edges: some View {
        let room: (above: Double, below: Double) = epoch == nil
            ? (0, 0) : PixelEraPlan.shakeRoom
        let above = CGFloat(max(Tokens.Kneel.shakeDown, room.above))
        let below = CGFloat(max(-Tokens.Kneel.shakeBack, room.below))
        var painter = scene
        if let epoch, epoch.ground != .new {
            painter = scene.before(epoch)
        }
        return VStack(spacing: .zero) {
            painter.skyTone.frame(height: above)
            Spacer(minLength: .zero)
            painter.groundTone.frame(height: below)
        }
        .padding(.top, -above)
        .padding(.bottom, -below)
        .opacity(drop == .zero && quake == .zero ? 0 : 1)
    }

    private func shake() async {
        drop = .zero
        guard let hit else { return }
        let left = hit - Date.now.timeIntervalSinceReferenceDate
        guard left > 0, left < Tokens.Kneel.backMost else { return }
        let half = Tokens.Kneel.shakeHalf
        let steps = [
            (left, Tokens.Kneel.shakeDown),
            (half, Tokens.Kneel.shakeBack),
            (Tokens.Kneel.shakeTime - half, 0),
        ]
        for (wait, next) in steps {
            try? await Task.sleep(for: .seconds(wait))
            // 被換掉的那一次不動：新的那一次一開始就歸零了
            guard !Task.isCancelled else { return }
            drop = CGFloat(next)
        }
    }

    /// 開包的那幾下：照時刻醒來問這一格挪幾點，醒晚了直接跳到該在的地方
    private func open() async {
        jolt = .zero
        guard let plan = opens else { return }
        for moment in plan.joltTimes {
            let left = plan.cue.start + moment - Date.now.timeIntervalSinceReferenceDate
            guard left < Tokens.Kneel.backMost else { return }
            if left > 0 {
                try? await Task.sleep(for: .seconds(left))
            }
            guard !Task.isCancelled else { return }
            let now = Date.now.timeIntervalSinceReferenceDate - plan.cue.start
            let shove = plan.jolt(at: max(moment, now))
            jolt = CGSize(width: shove.x, height: shove.y)
        }
    }

    /// 照時間表一下一下挪。每一下都照現在的時刻問，醒晚了直接跳到該在的地方
    private func tremble() async {
        quake = .zero
        guard let plan = epoch?.plan, trembles != nil else { return }
        for moment in plan.shakes {
            let left = plan.start + moment - Date.now.timeIntervalSinceReferenceDate
            guard left < Tokens.Kneel.backMost else { return }
            if left > 0 {
                try? await Task.sleep(for: .seconds(left))
            }
            guard !Task.isCancelled else { return }
            let now = Date.now.timeIntervalSinceReferenceDate - plan.start
            quake = CGFloat(plan.shake(after: moment, now: now))
        }
    }
}
