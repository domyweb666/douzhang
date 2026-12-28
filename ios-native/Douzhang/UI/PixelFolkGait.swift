import SwiftUI

private typealias Glow = Tokens.Glow

/// 營火的四張：兩張圖，再左右翻過各一張。先翻好放著，不在每一格重畫時翻。
enum PixelFlame {
    static let frames = [
        PixelArtScenery.campfire,
        PixelArtScenery.campfireAlt,
        PixelArtScenery.campfire.mirrored,
        PixelArtScenery.campfireAlt.mirrored,
    ]
}

/// 最前面那一排的村民：平常側身走路、鈴響舉手跳、收下祭拜、小拜、講話，每一種都換成同一種 PixelGait 再畫。
extension PixelFolkPainter {
    /// 計時中畫得少：營火照原本兩張慢慢換、沒有火星，免得一頓一頓分心。減少動態固定第一張。
    /// 剛按開始、天空還在演的時候照平常燒，火星慢慢淡掉：一格就全不見會看到它閃一下
    func drawFire(beat: Int, _ context: inout GraphicsContext, stage: PixelStage) {
        let isLively = !still && (!isSlow || sunup != nil)
        let step = isLively ? PixelDust.fireStep(time) : beat
        let fire = PixelFlame.frames[step]
        stage.stamp(fire, &context, col: grid.fireCol(width: fire.width), foot: grid.frontFoot)
        let left = sunup.map { PixelSunup.cloud($0) } ?? 1
        guard isLively, left > 0 else { return }
        for ember in PixelDust.embers(time) + eraEmbers {
            let tone = ember.fade < 0.5 ? Glow.emberCool : Glow.emberHot
            let rect = grid.rect(
                x: (grid.cols / 2 + ember.col) * grid.unit,
                y: grid.frontFoot + ember.row * grid.unit,
                cols: 1,
                rows: 1
            )
            context.fill(
                Path(rect),
                with: .color(tone.rgb(dark: dark).color.opacity(ember.fade * left))
            )
        }
    }

    func drawFolk(_ context: inout GraphicsContext, stage: PixelStage) {
        let asker = kneel?.plan.cue.asker ?? epoch?.plan.cue.kneel.cue.asker
        let stays = talk != nil || asker != nil
        let count = min(max(stays ? 1 : 0, folk), TribeRule.folkMax)
        let looks = PixelArt.folkLooks(era)
        // 有話要講的是第 0 個，最後畫：別人走過去時蓋不到他與泡泡
        let order = stays ? Array((0 ..< count).reversed()) : Array(0 ..< count)
        for index in order {
            let carries = cheers && porter == index
            var gait = eraGait(index) ?? stance(index, count: count)
            if carries {
                gait.move = .raise
            }
            let suit = eraSuit(index)
            let sprite = figure(index, gait: gait, looks: suit?.looks ?? looks)
            let col = gait.left(width: sprite.width, cols: grid.cols)
            let brush = suit?.flash ?? stage
            let foot = grid.frontFoot - gait.lift * grid.unit
            brush.stamp(sprite, &context, col: col, foot: foot)
            if carries {
                let bag = PixelArtSack.bag
                let side = col + (sprite.width - bag.width) / 2
                stage.stamp(bag, &context, col: side, foot: foot - sprite.height * grid.unit)
            }
            if gait.move == .runWide {
                drawHeel(gait, &context)
            }
        }
    }

    /// 跑步腳張開的那一格，腳後跟帶起一點灰
    private func drawHeel(_ gait: PixelGait, _ context: inout GraphicsContext) {
        let spot = gait.left(width: Tokens.Kneel.body, cols: grid.cols)
        let col = gait.isLeft ? spot + Tokens.Kneel.body + 1 : spot - 2
        let rect = grid.rect(
            x: col * grid.unit,
            y: grid.frontFoot - grid.unit,
            cols: 1,
            rows: 1
        )
        let tone = Glow.dust.rgb(dark: dark).color.opacity(Glow.puffFade)
        context.fill(Path(rect), with: .color(tone))
    }

    private func figure(_ index: Int, gait: PixelGait, looks: Int) -> PixelSprite {
        let side = PixelArtRite.folk(index, move: gait.move, isLeft: gait.isLeft, kinds: looks)
        let pose: PixelPose = switch gait.move {
        case .raise: .raise
        case .bow: .bow
        default: .walk
        }
        return side ?? PixelArt.folk(index, pose: pose, looks: looks)
    }

    /// 這個人這一格在哪、什麼樣子；換時代的那一段先問 eraGait，不到這裡。先後：
    /// 收下祭拜 → 在講話 → 小拜 → 看日出 → 祭典 → 鈴響 →
    /// 剛講完走回去 → 平常
    private func stance(_ index: Int, count: Int) -> PixelGait {
        if let kneel, let past = kneel.past(time) {
            return kneeling(kneel, index: index, at: past)
        }
        if index == 0, talk != nil {
            return asked()
        }
        if let visit, let plan = visit.plan {
            // 沒去拜的照平常走，祭典的舉手也照舊
            if plan.leads(index) {
                return fitted(plan.gait(index, at: visit.past(time)), from: plan.cols)
            }
        } else if let rite {
            let here = PixelFolk.stance(
                index: index,
                count: count,
                time: time,
                rite: rite,
                still: still
            )
            return PixelFolk.gait(here, index: index, time: time, still: still, cols: grid.cols)
        }
        if let watch, !still, let gait = watch.gait(index, time: time) {
            return fitted(gait, from: watch.cols)
        }
        var usual = strolled(index)
        if let hop = PixelShow.hop(show) {
            usual.move = .raise
            usual.lift = hop
        } else if cheers {
            return still
                ? PixelGait(col: usual.col, move: .raise)
                : PixelStroll.cheer(index, time: time, cols: grid.cols)
        }
        return usual
    }

    /// 演出照收下那一刻的格子排；換頁後格子的大小變了就照比例換到現在這麼寬
    private func kneeling(_ play: PixelKneelPlay, index: Int, at past: Double) -> PixelGait {
        fitted(play.gait(index, at: past, frozen: time), from: play.plan.cue.cols)
    }

    /// 排的時候橫的是 from 格，現在不一樣寬就照比例換過來
    func fitted(_ gait: PixelGait, from: Int) -> PixelGait {
        guard from != grid.cols, from > Tokens.Kneel.body else { return gait }
        let body = Tokens.Kneel.body
        var next = gait
        next.col *= Double(max(0, grid.cols - body)) / Double(from - body)
        return next
    }

    /// 在講話的那一個：照那個姿勢站在營火左邊；拜的那幾秒站著不舉手，剛蓋好的時候在原地跟著跳
    private func asked() -> PixelGait {
        let spot = Double(grid.askCol(width: Tokens.Kneel.body))
        if let visit, let lift = visit.plan?.hop(0, at: visit.past(time)) {
            return PixelGait(col: spot, move: .raise, lift: lift)
        }
        let move: PixelMove = switch rite == nil ? talk : nil {
        case .raise: .raise
        case .bow: .bow
        case .walk, nil: .front
        }
        return PixelGait(col: spot, move: move)
    }

    /// 平常走路；第一個村民剛講完話就從講話的地方走回去。減少動態站著看你
    private func strolled(_ index: Int) -> PixelGait {
        var gait = PixelStroll.gait(index, time: time, cols: grid.cols)
        if still {
            return PixelGait(col: gait.col, move: .front)
        }
        guard index == 0, let hushed,
              let spot = PixelTalkMath.walker(since: hushed, time: time, cols: grid.cols)
        else { return gait }
        gait.col = spot
        gait.isLeft = PixelStroll.share(index, time: time) < Tokens.TribeArt.askShare
        let feet = max(0, time - hushed) / Tokens.Kneel.backStep
        gait.move = Int(feet) % 2 == 1 ? .step : .stand
        return gait
    }
}
