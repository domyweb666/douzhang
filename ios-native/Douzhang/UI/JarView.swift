import QuartzCore
import SwiftUI

/// 番茄堆：這週的番茄躺在最下面（週一清空）；收下一顆就從上緣掛下來，晃一晃斷了才掉，落地那一幀「啵」＋短觸覺。
/// 傾斜手機番茄跟著滾（設定可關）、點一下彈、碰撞有聲音與觸覺、掉幀就退成靜止版（點了亮一下）。
/// 物理在 Core/JarPhysics.swift，現場在 JarScene；這裡只負責每一幀畫出來。
struct JarView: View {
    /// 這週的番茄（依時間排）：分鐘決定大小，標籤決定顏色
    var beans: [JarBean]
    /// 設定裡「聲音」那條音量軸（0–1），0＝不出聲
    var volume: Double
    var tilt: Bool
    /// 殼保管的「番茄堆上次看到幾顆」：鈴響時番茄堆不在畫面上，回來要知道哪顆是新的
    @Binding var seen: Int?
    /// 開始鈕的框（待機那頁往上送的）：番茄撞到會被擋
    var startButton: Anchor<CGRect>?

    @Environment(AppModel.self) private var model
    @Environment(PagerMotion.self) private var pager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 出現時才拿、而且只建一次（殼保管，這頁拆掉再掛回來接著用）。寫成預設值的話，主畫面每重算一次就多建一個丟掉的現場；
    /// 而且第一次畫可能早於接上 onKnown，「上次看到幾顆」記不到，新的一顆就直接躺在底。
    @State private var scene: JarScene?
    /// 盒子很小，主畫面重算時多建一個丟掉不要緊；量框的通知可能比 onAppear 早到，所以一開始就有
    @State private var place = JarPlace()

    /// 三頁正在滑、或停在別頁：凍著不畫，不跟滑頁搶手。這頁滑走了其實還掛著
    private var frozen: Bool {
        pager.rest != .home
    }

    var body: some View {
        ZStack {
            if let scene {
                JarCanvas(scene: scene, beans: beans, seen: seen, frozen: frozen)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGRect?.self) { proxy in
            startButton.map { proxy[$0] }
        } action: { frame in
            place.start = frame
            placeObstacles()
        }
        // 滑頁時每一格都在變：只存著，停好在這一頁時才會換算分頁列
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .global)
        } action: { frame in
            if place.setScreen(frame) {
                placeObstacles()
            }
        }
        .onChange(of: pager.tabBar, initial: true) { _, frame in
            if place.setTabBar(frame) {
                placeObstacles()
            }
        }
        .contentShape(Rectangle())
        .gesture(
            SpatialTapGesture().onEnded { tap in
                scene?.tap(x: tap.location.x, y: tap.location.y)
            }
        )
        .accessibilityElement()
        .accessibilityLabel(a11yLabel)
        .onAppear(perform: start)
        .onDisappear { scene?.stop() }
        .onChange(of: beans) { _, next in scene?.follow(next, drops: seen != nil) }
        // 殼說整份換過了（同步、匯入）：照現在的躺好，再回報看到幾顆，
        // 不然下次收下的那顆會被當成早就看過，不掉下來
        .onChange(of: seen) { _, next in
            if next == nil {
                scene?.follow(beans, drops: false)
            }
        }
        .onChange(of: volume) { _, next in scene?.soundVolume = next }
        .onChange(of: tilt) { _, next in scene?.setTilt(next) }
        .onChange(of: frozen) { _, next in scene?.setFrozen(next) }
        .onChange(of: reduceMotion) { _, next in
            scene?.reduceMotion = next
            scene?.setTilt(tilt)
        }
        .task(id: pager.rest) { await followPager(pager.rest) }
    }

    private var a11yLabel: String {
        beans.isEmpty ? Words.weekBeans : "\(Words.weekBeans) \(beans.count)"
    }

    private func start() {
        let current = model.jarScene ?? JarScene()
        model.jarScene = current
        current.soundVolume = volume
        current.reduceMotion = reduceMotion
        current.active = !frozen
        current.setFrozen(frozen)
        current.onKnown = { count in
            // 番茄堆是在畫的過程中回報的：排到這一幀之後再記，不在畫到一半時改狀態
            Task { @MainActor in seen = count }
        }
        // 接回 onKnown 之後才跟上：不在畫面上時收下的那顆，回報的顆數才記得到
        current.resume(beans, seen: seen)
        // 接回時掉幀重新數、可能不再是靜止版：之後才看要不要開感測器
        current.setTilt(tilt)
        scene = current
        placeObstacles()
    }

    /// 殼保管的現場：還沒出現時量到的框，出現時再補擺。
    private func placeObstacles() {
        model.jarScene?.setObstacles(place.obstacles)
    }

    /// 停穩了再開關感測器：停下那一拍手指可能馬上又滑走。
    private func followPager(_ page: Page?) async {
        guard let page else { return }
        try? await Task.sleep(for: .seconds(Tokens.Motion.pageSettle))
        if !Task.isCancelled {
            scene?.setActive(page == .home, tilt: tilt)
        }
    }
}

/// 番茄堆的每一幀：跟著螢幕刷新（JarClock）。睡著或凍著時時鐘停掉，不再每格重畫。
private struct JarCanvas: View {
    var scene: JarScene
    var beans: [JarBean]
    var seen: Int?
    var frozen: Bool

    @State private var clock = JarClock()
    @State private var sprites = JarSprites()
    @Environment(\.displayScale) private var displayScale
    /// 番茄四色跟著深淺模式換：換了深淺這裡也會重畫一次，先畫好的圖整批重畫
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let running = !(scene.asleep || frozen)
        // 在這裡讀：每一格時刻一變，這頁就重畫一次
        let now = clock.now
        // 換主題（四色跟著換）也在這裡讀：睡著的番茄堆也會重畫一次。每格只拿一次，不每顆去讀
        let tints = Tokens.Tomato.tints
        let dark = scheme == .dark
        Canvas { context, size in
            #if DEBUG
                let began = CACurrentMediaTime()
                let interval = JarMeter.signposter.beginInterval("番茄堆一格")
            #endif
            scene.layout(width: size.width, height: size.height, beans: beans, seen: seen)
            // 時鐘還沒開（剛醒來那一下）只畫不走：不拿停下來之前的舊時刻算
            if let now {
                scene.advance(now: now)
            }
            drawPile(&context, tints: tints, dark: dark)
            drawVines(&context, tints: tints)
            #if DEBUG
                JarMeter.signposter.endInterval("番茄堆一格", interval)
                if let now {
                    let spent = CACurrentMediaTime() - began
                    clock.meter.frame(now: now, steps: scene.lastSteps, work: spent)
                }
            #endif
        }
        .onAppear { clock.run(running) }
        .onDisappear { clock.stop() }
        .onChange(of: running) { _, next in clock.run(next) }
    }

    /// 畫的是前後兩步之間的位置：物理一秒固定走 120 步，螢幕刷新落在哪裡就補到哪裡。
    /// 每種顏色先畫好的圖只做位移、旋轉、縮放；靜止版亮著的那陣子顏色會變，照原本一筆一筆畫。
    private func drawPile(_ context: inout GraphicsContext, tints: TomatoTints, dark: Bool) {
        let blend = scene.blend
        var resolved: [TomatoColor: GraphicsContext.ResolvedImage] = [:]
        for body in scene.world.bodies {
            let shown = body.between(blend)
            let tag = scene.color(of: body)
            if resolved[tag] == nil, !scene.glow.isOn {
                let image = sprites.image(tag, tints: tints, dark: dark, scale: displayScale)
                resolved[tag] = image.map { context.resolve($0) }
            }
            guard let sprite = resolved[tag] else {
                TomatoArt.draw(
                    &context,
                    center: CGPoint(x: shown.x, y: shown.y),
                    radius: shown.radius,
                    angle: shown.angle,
                    fill: fill(body, tints: tints, dark: dark)
                )
                continue
            }
            var layer = context
            layer.translateBy(x: shown.x, y: shown.y)
            layer.rotate(by: .radians(shown.angle))
            let side = shown.radius * 2
            let spot = CGRect(x: -shown.radius, y: -shown.radius, width: side, height: side)
            layer.draw(sprite, in: spot)
        }
    }

    /// 藤與還掛在上面的那顆：蒂頭朝著支點。
    private func drawVines(_ context: inout GraphicsContext, tints: TomatoTints) {
        let behind = (1 - scene.blend) * JarTuning.tick
        for vine in scene.vines.all {
            let time = vine.age - behind
            JarVineArt.draw(&context, vine: vine, time: time)
            guard vine.isHolding else { continue }
            let pose = vine.pose(at: time)
            TomatoArt.draw(
                &context,
                center: CGPoint(x: pose.x, y: pose.y),
                radius: vine.radius,
                angle: -pose.angle,
                fill: tints.color(vine.bean.color)
            )
        }
    }

    /// 標籤色；靜止版被點到的那顆往白色靠（調色的算法跟計時中由青轉紅同一個）。
    private func fill(_ body: JarBody, tints: TomatoTints, dark: Bool) -> Color {
        let tag = scene.color(of: body)
        guard scene.glow.isOn else { return tints.color(tag) }
        let glow = scene.glow.strength(of: body.id) * Tokens.Opacity.tapGlow
        let base = tints.rgb(tag, dark: dark)
        return Grow.ripeColor(glow, unripe: base, ripe: Tokens.Tomato.shine).color
    }
}
