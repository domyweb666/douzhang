import SwiftUI

private typealias Art = Tokens.TribeArt

/// 外面叫村民拜一次：seq 變了就播一次
struct PixelWorship: Equatable {
    /// 朝哪一塊地
    var plot: Int
    /// true＝剛蓋好：全體拜。false＝只送了一部分：最近的 1–2 個拜
    var full: Bool
    /// 每次加 1
    var seq: Int
    /// 截圖走查用：定格在舉手那一格，不結束
    var hold = false
}

/// 哪一次崇拜從什麼時候開始播（秒）
struct PixelBegan: Equatable {
    var seq: Int
    var start: Double
}

/// 首頁整頁的部落場景：上面是天空（照時代與深淺色），horizonY 以下是地面與 6×4 的格子，
/// 最底下一排是營火與走動的村民。自己不管安全區，給多大畫多大。
/// 不會動的（天地、地塊）與會動的（精怪、營火、村民、光點）分兩層畫：
/// 村民每走一步只重畫上面那一層；看不到、減少動態、進背景時整幅停著。
struct PixelField: View {
    var era: TribeEra
    /// TribeSnapshot.plots，固定 24 個
    var plots: [TribePlotState]
    var folk: Int
    var hasFire: Bool
    /// 還在出沒的精怪、已經學會儀式的（站在地平線左右兩邊）
    var spirits: [TribeSpiritKind]
    var learned: [TribeSpiritKind]
    /// 地面從這個 y 開始（這個 View 自己的座標，單位點）
    var horizonY: CGFloat
    /// 半頁開著的那一塊：畫一圈框；沒有是 nil
    var picked: Int?
    var worship: PixelWorship?
    /// 這一頁現在看不到（滑到別頁、被整頁蓋住）：停掉走動
    var paused = false
    /// 讀屏念每一塊地的字（畫面給）
    var label: (Int) -> String
    /// 點到第幾塊地（0...23，含還沒開的）。點到別的地方不叫
    var onTap: (Int) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    /// 正在播的那一次崇拜；播完清掉
    @State private var began: PixelBegan?

    var body: some View {
        GeometryReader { proxy in
            let grid = PixelFieldGrid(
                size: proxy.size,
                horizonY: horizonY,
                displayScale: displayScale
            )
            ZStack {
                ground(grid)
                front(grid)
                spoken(grid)
            }
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture().onEnded { tap in
                    if let plot = grid.plot(at: tap.location) {
                        onTap(plot)
                    }
                }
            )
        }
        .onChange(of: worship?.seq, initial: true) { old, new in
            begin(from: old, to: new)
        }
        // 收尾不靠 TimelineView：減少動態或這一頁看不到時它是停著的，村民會卡在舉手
        .task(id: began?.seq) { await finish() }
    }

    /// 不會動的那一層：天地、地平線、地塊、選著的框
    private func ground(_ grid: PixelFieldGrid) -> some View {
        let painter = PixelFieldPainter(
            era: era,
            plots: plots,
            picked: picked,
            dark: colorScheme == .dark,
            grid: grid
        )
        return Canvas { context, size in
            painter.draw(&context, size: size)
        }
        .accessibilityHidden(true)
    }

    /// 會動的那一層。平常一拍走一步，崇拜中快一點
    private func front(_ grid: PixelFieldGrid) -> some View {
        let rite = playing(grid)
        let stopped = paused || reduceMotion || scenePhase == .background
        let gap = rite == nil ? Art.walkBeat : Art.riteBeat
        return TimelineView(.animation(minimumInterval: gap, paused: stopped)) { timeline in
            folkCanvas(grid, rite: rite, date: timeline.date)
        }
        .accessibilityHidden(true)
    }

    private func folkCanvas(_ grid: PixelFieldGrid, rite: PixelRite?, date: Date) -> some View {
        // TimelineView 停著的時候它的時刻會留在過去：至少從這次崇拜開始那一刻算，舉手那格才出得來
        let time = max(date.timeIntervalSinceReferenceDate, rite?.start ?? 0)
        let painter = PixelFolkPainter(
            folk: folk,
            hasFire: hasFire,
            spirits: spirits,
            learned: learned,
            rite: rite,
            still: reduceMotion,
            time: time,
            dark: colorScheme == .dark,
            grid: grid
        )
        return Canvas { context, _ in
            painter.draw(&context)
        }
    }

    /// 讀屏用的看不見的元件，一塊地一個，位置跟畫出來的格子對齊。點兩下等於點那塊地
    private func spoken(_ grid: PixelFieldGrid) -> some View {
        ZStack {
            ForEach(spokenPlots, id: \.self) { index in
                let frame = grid.frame(of: index)
                Color.clear
                    .frame(width: frame.width, height: frame.height)
                    .accessibilityElement()
                    .accessibilityLabel(label(index))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { onTap(index) }
                    .position(x: frame.midX, y: frame.midY)
            }
        }
    }

    /// 讀屏要念哪幾塊：有東西的、空的每塊一個；還沒開墾的每排只念第一塊，不然同一句要聽六次
    private var spokenPlots: [Int] {
        let columns = max(1, TribeRule.gridColumns)
        var lockedRows: Set<Int> = []
        return plots.indices.prefix(TribeRule.plotCount).filter { index in
            guard case .locked = plots[index] else { return true }
            return lockedRows.insert(index / columns).inserted
        }
    }

    /// 現在在播的那一次：外面的訊號還是同一個 seq 才算
    private func playing(_ grid: PixelFieldGrid) -> PixelRite? {
        guard let began, let worship, worship.seq == began.seq else { return nil }
        let width = PixelArtSpirits.villager.width
        let target = grid.share(under: worship.plot, width: width)
        return PixelRite(worship: worship, start: began.start, target: target)
    }

    private func begin(from old: Int?, to new: Int?) {
        guard let new, let worship else {
            began = nil
            return
        }
        // 一出現就帶著的舊訊號不重播（整頁部落蓋上來時，上一次的還留著）；截圖定格例外
        if old == new, !worship.hold {
            return
        }
        began = PixelBegan(seq: new, start: Date.now.timeIntervalSinceReferenceDate)
    }

    /// 播完把狀態清掉。seq 又變了這個 task 會被取消，新的那次自己再等
    private func finish() async {
        guard let current = began, worship?.hold != true else { return }
        try? await Task.sleep(for: .seconds(PixelFolk.length(still: reduceMotion)))
        guard !Task.isCancelled, began?.seq == current.seq else { return }
        began = nil
    }
}
