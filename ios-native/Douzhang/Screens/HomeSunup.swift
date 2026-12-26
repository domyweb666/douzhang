import SwiftUI

/// 按開始之後從待機換成計時中的那一段（II 第二批甲）：什麼時候按的、待機那一頁留下來淡掉的字、
/// 村民怎麼看日出。TribeDesk 拿著（TribeDesk+Sunup），演完清成 nil；快慢都在 PixelSunup。
/// 減少動態、部落關掉、不是在這一頁按的，不會有這一份，直接是計時中的樣子。
struct HomeSunup {
    /// 按下、狀態換好的那一刻（秒）
    var start: Double
    /// 待機那一頁寫的東西；截圖定格沒有
    var faces: HomeIdleFaces?
    var watch: PixelWatchPlan?
    /// 收下換頁還沒轉完就按了開始：轉到第幾秒
    var turned: Double?
    /// 截圖走查用：定格在第幾秒
    var hold: Double?
    /// 天空演完了、只剩村民走回去：天空停掉不再每格重畫，淡掉的字也收掉
    var isRisen = false

    /// 場景的天空要的那幾樣；演完了是 nil。foot 是現在算的待機太陽的腳，待機那時量到的優先
    func sky(foot: CGFloat) -> PixelSkyPlay? {
        guard !isRisen else { return nil }
        return .sunup(PixelSkySunup(
            start: start,
            hold: hold,
            clockFoot: faces?.frames.sunFoot ?? foot,
            turned: turned
        ))
    }
}

extension View {
    /// 按開始之後這一塊照 PixelSunup 淡入或淡掉。沒有在演就是 usual 的樣子（平常是原樣）。
    /// isOn 是 false 就不理：同一個 View 在別的態也用的時候
    func sunup(
        _ part: PixelSunup.Part,
        isOn: Bool = true,
        usual: PixelTurn.Look = PixelTurn.Look()
    ) -> some View {
        modifier(HomeSunupIn(part: part, isOn: isOn, usual: usual))
    }
}

/// 從部落那一份拿現在有沒有在演。
private struct HomeSunupIn: ViewModifier {
    var part: PixelSunup.Part
    var isOn: Bool
    var usual: PixelTurn.Look
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    func body(content: Content) -> some View {
        let play = isOn ? desk?.sunup.play : nil
        content.modifier(HomeFadeRun(play, part: part, usual: usual))
    }
}

private extension HomeFadeRun {
    init(_ play: HomeSunup?, part: PixelSunup.Part, usual: PixelTurn.Look = PixelTurn.Look()) {
        self.init(
            start: play?.start,
            hold: play?.hold,
            ends: PixelSunup.ends(part),
            usual: usual
        ) { past in
            PixelSunup.look(part, at: past)
        }
    }
}

/// 掛在場景上：按開始演到一半，不在計時中了、看不到了就當場收掉（TribeDesk.dropSunup）。
struct HomeSunupKeep: ViewModifier {
    var phase: Phase
    /// 人在地窖
    var away: Bool
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        let isGone = scenePhase == .background
        let hides = TribeSceneRule.hidesSunup(phase, away: away, inBackground: isGone)
        content
            .onChange(of: hides) { _, hides in
                if hides {
                    desk?.dropSunup()
                }
            }
            // 進聚焦模式、部落關掉：場景整個不見，沒有人看得到了
            .onDisappear { desk?.dropSunup() }
            // 地平線留到看不到的時候才放：按開始有演的那一次沒放（TribeDesk.leftHome）
            .onChange(of: isGone) { _, gone in
                if gone {
                    desk?.floor = nil
                }
            }
    }
}

/// 記下待機那一頁這一塊在螢幕上的框：按開始之後照原位疊一份淡掉（HomeIdleGhost）。
struct IdleMark: ViewModifier {
    var path: WritableKeyPath<IdleFrames, CGRect>

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .global)
        } action: { frame in
            FeelCues.shared.idle[keyPath: path] = frame
        }
    }
}

/// 待機那一頁的牌子、換什麼那一行、大時間旁的箭頭、土層的鈕：疊在原位淡掉，
/// 底下一開始就是計時中那一頁。物資條不在這裡：它在計時中那一頁本來就佔著位子（HomeStockSlot）。
/// 只是畫：不收點擊、讀屏略過（HomeFeel 掛的那一層管）。
struct HomeIdleGhost: View {
    var faces: HomeIdleFaces
    var play: HomeSunup
    /// 這一層在螢幕上的左上角
    var origin: CGPoint

    var body: some View {
        ZStack {
            HomeTopPlateRow(era: faces.era, ready: faces.ready, showsSound: true)
                .modifier(spot(faces.frames.plates, .words))
            HomeIdleLines(type: faces.type, len: faces.len, line: faces.line)
                .modifier(spot(faces.frames.lines, .words))
            HomeTimeArrows()
                .modifier(spot(faces.frames.arrows, .words))
            HomeIdleDeckRow(type: faces.type, onStart: { _ in }, onTag: {})
                .modifier(spot(faces.frames.deck, .deck))
        }
        // 字級上限跟原本那一頁一樣（HomePage）
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func spot(_ frame: CGRect, _ part: PixelSunup.Part) -> IdleGhostSpot {
        IdleGhostSpot(frame: frame, origin: origin, part: part, play: play)
    }
}

/// 擺回原位再淡掉。沒量到框（那一塊沒出現過）就不畫。
private struct IdleGhostSpot: ViewModifier {
    var frame: CGRect
    var origin: CGPoint
    var part: PixelSunup.Part
    var play: HomeSunup

    func body(content: Content) -> some View {
        if frame.width > 0 {
            content
                .frame(width: frame.width, height: frame.height)
                .modifier(HomeFadeRun(play, part: part))
                // 收下換頁還沒淡入完就按了開始：從那時候的濃淡往下淡
                .opacity(play.turned.map { PixelTurn.look(.words, at: $0).opacity } ?? 1)
                .position(x: frame.midX - origin.x, y: frame.midY - origin.y)
        }
    }
}
