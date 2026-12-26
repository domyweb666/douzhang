import SwiftUI

private typealias Art = Tokens.TribeArt

/// 外面叫村民拜一次：seq 變了就播一次
struct PixelWorship: Equatable {
    /// 朝哪一塊地；nil＝不是蓋在部落的地上（據點、招待、乾糧），在營火旁邊朝天空拜
    var plot: Int?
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

/// 會動的那一層裡每一格都一樣、先算好一次的：正在拜的那一次、祭典、收下祭拜的光。
struct PixelFrontReady {
    var rite: PixelRite?
    var fest: PixelShowFrame
    var beam: PixelBeam?
}

/// 首頁整頁的部落場景：上面是天空（照時代與深淺色），horizonY 以下是地面與六欄的格子
/// （排幾排自己照時代與擺法算：四到六排，排數多一排就矮一點），
/// 最底下一排是營火與走動的村民。自己不管安全區，給多大畫多大。
/// 不會動的（天地、地塊）與會動的（精怪、營火、村民、光點）分兩層畫：
/// 村民每走一步只重畫上面那一層；看不到、減少動態、進背景時整幅停著。
/// 還在出沒的精怪在兩排地中間來回走，點得到；學會的儀式站在地平線兩邊。
/// 計時中村民出門，只留一個顧火（點擊與讀屏在 PixelFieldTouch.swift）。
struct PixelField: View {
    var era: TribeEra
    /// TribeSnapshot.plots，固定 TribeRule.plotCount 個；畫面上只排得到前面 rows 排
    var plots: [TribePlotState]
    var folk: Int
    var hasFire: Bool
    /// 還在出沒的精怪（在地面上走）、已經學會儀式的（站在地平線左右兩邊）
    var spirits: [TribeSpiritKind]
    var learned: [TribeSpiritKind]
    /// 地面從這個 y 開始（這個 View 自己的座標，單位點）
    var horizonY: CGFloat
    /// 半頁開著的那一塊：畫一圈框；沒有是 nil
    var picked: Int?
    var worship: PixelWorship?
    /// 這個場景現在不演崇拜（計時中、休息只看的時候）。拜到第幾次照樣知道，之後開放了不補演
    var skipsRites = false
    /// 這一頁現在看不到（滑到別頁、被整頁蓋住）：停掉走動
    var paused = false
    /// 計時中的進度 0...1：太陽升到幾成、天色亮到幾成。nil＝平常（等於 1）
    var dawn: Double?
    /// 計時中太陽走的弧線：有值就畫弧線、太陽停在走到的那一格；nil＝太陽在平常的位置
    var arc: PixelSunArc?
    /// 首頁待機與休息：太陽與雲的腳在這個 y，靠左右兩邊，讓開大時間與字；nil＝照平常貼著地平線
    var clockFoot: CGFloat?
    /// 讀屏念每一塊地的字（畫面給）
    var label: (Int) -> String
    /// 點到第幾塊地（畫面上排到的那幾排，含還沒開的）。點到別的地方不叫
    var onTap: (Int) -> Void
    /// 點到還在出沒的精怪。點到的時候不叫 onTap
    var onSpirit: (TribeSpiritKind) -> Void = { _ in }
    /// 讀屏念那隻精怪的字（畫面給）
    var spiritLabel: (TribeSpiritKind) -> String = { _ in "" }
    /// 一個村民頭上有泡泡，停在營火左邊等人點
    var asking = false
    var onAsk: () -> Void = {}
    var askLabel = ""
    /// 等著招待的客人（第幾位的長相），站在營火右邊；點哪一位都叫 onGuest
    var guests: [Int] = []
    var onGuest: (() -> Void)?
    var guestLabel: (Int) -> String = { _ in "" }
    /// 客人留下的東西，照先後。只畫最新的幾樣，不收點擊
    var goodies: [Int] = []
    var goodyLabel = ""
    /// 有值＝村民出門了：地面只留一個顧火，遠遠的人影照 progress 走
    var trek: PixelTrek?
    /// 按開始的那一刻：接下來 leaveTime 秒村民走出右邊；減少動態直接不見。沒有 trek 時不看它
    var leavingAt: Date?
    /// 點過的祭典（TreeShot.shows）：哪幾種畫面開著；值是標籤編號，冒煙與發亮只畫在那幾條線的房子上
    var shows: [TreeShow: [String]] = [:]
    /// 選地模式：空地的「＋」變金色
    var planting = false
    /// 有值＝第一個村民照這個姿勢站在營火左邊講話（泡泡由外面疊，PixelTalk）
    var talk: PixelPose?
    /// 有值＝第一個村民在這一刻（秒）講完話，正從營火左邊走回去
    var hushed: Double?
    /// 正在演的收下祭拜：村民照它的時間表走，物資與光疊在地塊前面
    var kneel: PixelKneelPlay?
    /// 收下之後天空從鈴響換成休息的那一秒
    var turn: PixelSkyTurn?

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.folkCheers) private var folkCheers

    /// 正在播的那一次崇拜；播完清掉
    @State private var began: PixelBegan?
    /// 哪一次出門已經走完了：走完就停掉重畫
    @State private var departed: Date?

    var body: some View {
        GeometryReader { proxy in
            let grid = PixelFieldGrid(
                size: proxy.size,
                horizonY: horizonY,
                displayScale: displayScale,
                rows: rows
            )
            ZStack {
                ground(grid)
                front(grid)
                spoken(grid)
            }
            .modifier(PixelShake(play: kneel))
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture().onEnded { tap in
                    touch(tap.location, grid: grid)
                }
            )
        }
        .onChange(of: worship?.seq, initial: true) { old, new in
            begin(from: old, to: new)
        }
        // 收尾不靠 TimelineView：減少動態或這一頁看不到時它是停著的，村民會卡在舉手
        .task(id: began?.seq) { await finish() }
        .task(id: leavingAt) { await depart() }
    }

    /// 不會動的那一層：天地、地平線、地塊、選著的框（PixelFieldBack.swift）
    private func ground(_ grid: PixelFieldGrid) -> some View {
        let painter = PixelFieldPainter(
            era: era,
            plots: plots,
            picked: picked,
            dark: colorScheme == .dark,
            grid: grid,
            dawn: PixelDawn.clamp(dawn),
            arc: arc,
            clockFoot: clockFoot,
            trek: trek,
            goodies: goodies,
            shows: PixelShows(list: shows),
            planting: planting
        )
        return PixelFieldBack(painter: painter, turn: turn, isStopped: stopped)
    }

    /// 會動的那一層。平常 0.12 秒、計時中 0.42 秒，崇拜中快一點，收下祭拜與走出門那一段最快；
    /// 點過會動的祭典就照祭典的拍子（PixelShow.swift）。
    /// 出門之後整層停著：計時中不一直重畫
    private func front(_ grid: PixelFieldGrid) -> some View {
        let rite = playing(grid)
        let leaving = isLeaving
        // 哪幾種祭典、哪幾棟冒煙在這裡先算好：裡面每一拍只填第幾拍，不重找一次
        let fest = showFrame(grid, rite: rite)
        let usual = PixelKneelPlay.gap(
            kneel,
            isWalking: leaving || hushed != nil,
            isRiting: rite != nil,
            isFocusing: isSlow
        )
        let gap = fest.gap(usual)
        // 光的形狀整場都一樣：在這裡排一次，裡面每一格只換濃淡
        let ready = PixelFrontReady(
            rite: rite,
            fest: fest,
            beam: kneel.map { PixelBeam(plan: $0.plan, grid: grid) }
        )
        let rests = stopped || (trek != nil && !leaving)
        return TimelineView(.animation(minimumInterval: gap, paused: rests)) { timeline in
            folkCanvas(
                grid,
                ready: ready,
                date: timeline.date,
                outing: outing(leaving: leaving, date: timeline.date)
            )
        }
        .accessibilityHidden(true)
    }

    private func folkCanvas(
        _ grid: PixelFieldGrid,
        ready: PixelFrontReady,
        date: Date,
        outing: PixelOuting?
    ) -> some View {
        let rite = ready.rite
        // TimelineView 停著的時候它的時刻會留在過去：至少從這次崇拜開始那一刻算，舉手那格才出得來
        let time = max(date.timeIntervalSinceReferenceDate, rite?.start ?? 0)
        var show = ready.fest
        show.tick = PixelShow.tick(time, still: show.still)
        show.words = words
        let painter = PixelFolkPainter(
            era: era,
            folk: folk,
            hasFire: hasFire,
            spirits: spirits,
            learned: learned,
            rite: rite,
            still: reduceMotion,
            time: time,
            roamTime: roamTime(date),
            dark: colorScheme == .dark,
            grid: grid,
            asking: showsAsk,
            outing: outing,
            guests: guests,
            show: show,
            talk: talk,
            hushed: hushed,
            cheers: folkCheers,
            isSlow: isSlow,
            kneel: kneel,
            beam: ready.beam
        )
        return Canvas { context, _ in
            painter.draw(&context)
        }
    }

    /// 現在在播的那一次：外面的訊號還是同一個 seq 才算
    private func playing(_ grid: PixelFieldGrid) -> PixelRite? {
        guard !skipsRites, let began, let worship, worship.seq == began.seq else { return nil }
        let width = PixelArtSpirits.villager.width
        let target = worship.plot.map { grid.share(under: $0, width: width) } ?? Art.skyShare
        return PixelRite(worship: worship, start: began.start, target: target)
    }

    private func begin(from old: Int?, to new: Int?) {
        guard let new, let worship, PixelFolk.begins(worship, after: old, isSkipped: skipsRites)
        else {
            began = nil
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

    /// 走動現在是不是停著：這一頁看不到、減少動態、進背景
    var stopped: Bool {
        paused || reduceMotion || scenePhase == .background
    }

    /// 村民正在走出畫面。停著的、已經走完的、一出現就過了那幾秒的都不算
    private var isLeaving: Bool {
        guard trek != nil, let leavingAt, !stopped, departed != leavingAt else { return false }
        return Date.now.timeIntervalSince(leavingAt) < Art.leaveTime
    }

    private func outing(leaving: Bool, date: Date) -> PixelOuting? {
        guard trek != nil else { return nil }
        guard leaving, let leavingAt else { return .away }
        let start = leavingAt.timeIntervalSinceReferenceDate
        let past = max(0, date.timeIntervalSinceReferenceDate - start)
        return .leaving(start: start, past: past)
    }

    /// 走完記下來，讓上面那一層停掉。手機時鐘被往回調也最多等 leaveTime 秒
    private func depart() async {
        guard let leavingAt else { return }
        let left = Art.leaveTime - Date.now.timeIntervalSince(leavingAt)
        if left > 0 {
            try? await Task.sleep(for: .seconds(min(left, Art.leaveTime)))
        }
        guard !Task.isCancelled else { return }
        departed = leavingAt
    }
}

private extension PixelField {
    /// 計時中（鈴響不算）：畫得少，省電也不分心
    var isSlow: Bool {
        dawn != nil && !folkCheers
    }

    /// 天空有沒有字：計時中有弧線，待機與休息有大時間
    var words: PixelShowWords {
        if arc != nil {
            return .focus
        }
        return clockFoot == nil ? .none : .idle
    }
}
