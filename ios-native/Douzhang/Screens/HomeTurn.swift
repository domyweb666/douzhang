import SwiftUI

/// 收下之後從鈴響換成休息（或待機）的那一段：什麼時候開始、弧線幾格、鈴響那一頁留下來淡掉的字。
/// TribeDesk 拿著，轉完清成 nil；快慢都在 PixelTurn。減少動態、部落關掉不會有這一份，直接換頁。
struct HomeTurn {
    /// 收下的時刻，跟祭拜（PixelKneelCue.start）同一個
    var start: Double
    /// 這一趟的弧線幾格：鈴響時整條走完，從左邊收掉
    var cells: Int
    var faces: BellFaces?
    /// 截圖走查用：定格在太陽升到一半
    var isPosed = false

    init(start: Double, cells: Int, isPosed: Bool = false) {
        self.start = start
        self.cells = cells
        self.isPosed = isPosed
    }

    init(start: Double, faces: BellFaces?) {
        let run = faces?.run
        self.start = start
        cells = run.map { PixelSunArc(run: $0, now: $0.endAt, top: .zero).cells } ?? 0
        self.faces = faces
    }

    /// 這一刻轉到第幾秒：還沒轉完就按了開始，太陽與雲從那裡接（TribeDesk+Sunup）
    func past(at now: Double) -> Double {
        max(0, now - start)
    }

    /// 定格的那一塊停在第幾秒；平常是 nil
    func hold(_ part: PixelTurn.Part) -> Double? {
        isPosed ? PixelTurn.pose(part) : nil
    }

    /// 場景的天空要的那幾樣。top 是弧線最高那一點（場景的座標）
    func sky(top: CGFloat) -> PixelSkyTurn {
        PixelSkyTurn(
            start: start,
            hold: isPosed ? PixelTurn.sunHalf : nil,
            arc: PixelSunArc(top: top, cells: cells, done: cells)
        )
    }
}

extension View {
    /// 換頁時這一塊照 PixelTurn 淡入、滑下來。沒有在換頁就是原樣；點得到的地方一開始就是新的那一頁。
    func turns(_ part: PixelTurn.Part) -> some View {
        modifier(HomeTurnIn(part: part))
    }
}

/// 從部落那一份拿現在有沒有在換頁。
private struct HomeTurnIn: ViewModifier {
    var part: PixelTurn.Part
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    func body(content: Content) -> some View {
        content.modifier(HomeTurnRun(part: part, turn: desk?.turn))
    }
}

/// 一塊照收下之後第幾秒換樣子。
struct HomeTurnRun: ViewModifier {
    var part: PixelTurn.Part
    var turn: HomeTurn?

    func body(content: Content) -> some View {
        content.modifier(HomeFadeRun(
            start: turn?.start,
            hold: turn?.hold(part),
            ends: PixelTurn.ends(part)
        ) { past in
            PixelTurn.look(part, at: past)
        })
    }
}

/// 一塊的時鐘：出現時從 start 到現在的那一秒接著走，等速走到這一塊不再變（ends）為止。
/// 不用 TimelineView：每一格只有透明度與位移在動，裡面的字不重算。
/// 轉到一半才出現的（很快按了「回來了」）也從同一個時刻接，不重頭來。
/// 收下換頁（HomeTurn）與按開始（HomeSunup）用同一個，差別只有 look 問誰。
struct HomeFadeRun: ViewModifier {
    private let start: Double?
    private let hold: Double?
    private let ends: Double
    private let usual: PixelTurn.Look
    private let look: (Double) -> PixelTurn.Look
    @State private var past: Double

    /// start 是 nil＝沒有在演，畫 usual 的樣子；hold 是截圖定格的那一秒
    init(
        start: Double?,
        hold: Double?,
        ends: Double,
        usual: PixelTurn.Look = PixelTurn.Look(),
        look: @escaping (Double) -> PixelTurn.Look
    ) {
        self.start = start
        self.hold = hold
        self.ends = ends
        self.usual = usual
        self.look = look
        _past = State(initialValue: HomeFadeRun.elapsed(since: start))
    }

    func body(content: Content) -> some View {
        content
            .modifier(HomeFade(look: start == nil ? nil : look, usual: usual, past: hold ?? past))
            .onAppear(perform: run)
            // 這一塊已經在畫面上、才開始演的
            .onChange(of: start) { _, _ in run() }
    }

    private func run() {
        let left = ends - past
        guard start != nil, hold == nil, left > 0 else { return }
        withAnimation(Tokens.Motion.steady(left)) { past = ends }
    }

    /// 開始到現在幾秒；手機時鐘被改過（負的）當剛開始。沒有在演是 0，用不到
    private static func elapsed(since start: Double?) -> Double {
        guard let start else { return 0 }
        return max(0, Date.now.timeIntervalSinceReferenceDate - start)
    }
}

/// 照第幾秒換樣子。past 由 SwiftUI 一格一格補，樣子問 look；沒有在演（nil）是 usual。
private struct HomeFade: ViewModifier, Animatable {
    var look: ((Double) -> PixelTurn.Look)?
    var usual: PixelTurn.Look
    var past: Double

    var animatableData: Double {
        get { past }
        set { past = newValue }
    }

    func body(content: Content) -> some View {
        let now = look?(past) ?? usual
        content
            .opacity(now.opacity)
            .offset(y: CGFloat(now.drop))
    }
}
