import SwiftUI

/// 見聞卡上面那一條小地圖：剛走開的那格在正中間，霧慢慢散開。
/// 後面還沒給看的格子一直蓋著。減少動態、從別頁回來的不演，霧直接不見。讀屏略過，下面有字。
struct LandStrip: View {
    var shot: TripSnapshot
    var spot: LandSpot
    /// 這一趟後面還沒給看的
    var later: [LandSpot]
    /// 先停多久才開始散（秒）
    var wait: Double
    @Environment(PagerMotion.self) private var pager: PagerMotion?
    @State private var began: Date?
    @State private var isClear: Bool

    init(
        shot: TripSnapshot,
        spot: LandSpot,
        later: [LandSpot],
        plays: Bool,
        wait: Double
    ) {
        self.shot = shot
        self.spot = spot
        self.later = later
        self.wait = wait
        _isClear = State(initialValue: !plays)
    }

    private var away: Bool {
        guard let pager else { return false }
        return pager.rest != .home
    }

    var body: some View {
        let base = LandScene(shot)
        GeometryReader { proxy in
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            let frame = LandFrame(spot: spot, center: center, size: proxy.size)
            TimelineView(
                .animation(
                    minimumInterval: Tokens.LandPage.veilBeat,
                    paused: isClear || began == nil
                )
            ) { timeline in
                LandCanvas(
                    scene: veiled(base, share: share(timeline.date)),
                    top: frame.top,
                    columns: frame.columns,
                    rows: frame.rows,
                    paused: away
                )
                .offset(frame.offset)
                .frame(
                    width: proxy.size.width,
                    height: proxy.size.height,
                    alignment: .topLeading
                )
            }
        }
        .frame(height: Tokens.LandPage.strip)
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Shape.radiusButton))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task { await clear() }
    }

    private func share(_ date: Date) -> Double {
        if isClear {
            return 1
        }
        return began.map { LandStrip.share(date.timeIntervalSince($0)) } ?? 0
    }

    /// 開始散之後幾秒，散了幾成。分成幾階：同一階不用重畫。
    static func share(_ past: Double) -> Double {
        let steps = Tokens.LandPage.veilSteps
        let done = min(max(0, past / Tokens.LandPage.veilTime), 1)
        return (done * steps).rounded(.down) / steps
    }

    private func veiled(_ base: LandScene, share: Double) -> LandScene {
        var scene = base
        for hidden in later {
            scene.veil[hidden] = 0
        }
        if share < 1 {
            scene.veil[spot] = share
        }
        return scene
    }

    private func clear() async {
        guard !isClear else { return }
        try? await Task.sleep(for: .seconds(wait))
        guard !Task.isCancelled else { return }
        began = .now
        try? await Task.sleep(for: .seconds(Tokens.LandPage.veilTime))
        guard !Task.isCancelled else { return }
        isClear = true
    }
}
