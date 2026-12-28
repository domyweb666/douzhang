import SwiftUI

/// 首頁後面的部落，四態共用這一個（HH 第二段；原本待機與休息、計時中與鈴響各一個，換態就重建）。
/// HomeScreen 掛在四態那一串 if/else 外面，換態只換給它的數字：村民、太陽、正在拜的那一次接得上。
///
/// 要一直是同一個，這個檔裡不准用 if 切四態：
/// - 四態包在同一個 TimelineView 裡。只有計時中要照太陽的節奏重算，別的態也包著，把間隔放很長。
/// - 點擊、手勢、讀屏是同一串修飾子切開關（TribeSceneRule），不是各寫一份。
/// - 天空那一塊的框沒拿到就當成零，不用 if 包：少一格就拆掉重建，村民會跳。
/// 唯一的 if 是部落開著沒有：關掉就只鋪紙。
///
/// 往外撐掉頁面的內距，上到狀態列後面、下到土層的上緣。地平線照天空那一塊的框算（HomeSkyline）。
/// 計時中與鈴響：只看不能點，太陽沿弧線走、天色照進度變（HomeTribeDawn），鈴響時村民舉手。
/// 休息：點哪裡都開整頁部落；新手收下第一趟要蓋第一樣時直接在這裡點地。
/// 新手的前兩趟，村民頭上的泡泡疊在場景上（HomeTalk）。
struct HomeTribeScene: View {
    var frames: HomeFrames
    /// 「下一樣」那一顆連留白多高：太陽與雲要跟大時間同一排
    var goalTall: CGFloat
    /// 整頁部落或樹頁蓋在上面：這一個停著，也不開半頁、不收選地模式的點擊
    var covered: Bool
    /// 改長度的整頁刻度尺蓋在上面。不併進 covered：場景照走，只是看不到的收下祭拜要收掉
    var dialing: Bool
    /// 開整頁部落
    var onOpen: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.displayScale) private var displayScale
    @Environment(\.scenePhase) private var scenePhase

    /// 人在地窖：停掉走動
    private var away: Bool {
        model.page != .home
    }

    private var rule: TribeSceneRule {
        TribeSceneRule(
            phase: TribeSceneRule.phase(
                hasFocus: model.state.focusRun != nil,
                hasRest: model.state.restRun != nil,
                clock: model.phase
            ),
            asksForPlot: desk?.asksForPlot ?? false,
            hasBuilt: desk?.firstBuilt != nil
        )
    }

    var body: some View {
        GeometryReader { page in
            let foot = frames.stage.map { page[$0].maxY } ?? page.size.height
            layer
                .padding(.bottom, max(0, page.size.height - foot))
        }
        // 泡泡的字最大到哪跟首頁一樣（HomePage）
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    @ViewBuilder private var layer: some View {
        if let book, book.isOn {
            yard
        } else {
            HomePlainBack()
        }
    }

    private var yard: some View {
        let mark = TribeTalkMark(phase: rule.phase, isTalking: talk != nil)
        return GeometryReader { proxy in
            let sky = frames.sky.map { proxy[$0] } ?? .zero
            let horizonY = horizon(sky: sky, size: proxy.size)
            let spot = stage(proxy, sky: sky, horizonY: horizonY)
            ZStack {
                scene(sky: sky, horizonY: horizonY)
                // 換態時泡泡照舊直接換一個，不淡：要一直是同一個的只有場景
                // 正在疊房子時先不講：講的是「蓋好了，再挑一樣」
                HomeTalk(
                    talk: isRaising ? nil : talk,
                    size: proxy.size,
                    horizonY: horizonY
                )
                .id(mark.phase)
            }
            // 收下那一刻照這個大小排祭拜的位子（TribeDesk.beginKneel）
            .onChange(of: spot, initial: true) { _, now in
                desk?.stage = now
            }
            // 按開始時地面照待機的這個高度不動。只在待機記：換了頁再量就是新的那一頁的了
            .onChange(of: rule.phase == .idle ? spot.floor : nil, initial: true) { _, now in
                if let now {
                    FeelCues.shared.idle.floor = now
                }
            }
            // 按開始時太陽從待機的這個位置沉下去
            .onChange(of: rule.phase == .idle ? sunFoot(sky) : nil, initial: true) { _, now in
                if let now {
                    FeelCues.shared.idle.sunFoot = now
                }
            }
        }
        .padding(.horizontal, -Tokens.Layout.screenMargin)
        .ignoresSafeArea(edges: .top)
        .onChange(of: hidesKneel) { _, hides in
            if hides {
                desk?.dropKneel(speaks: !rule.isRunning)
            }
        }
        // 換時代演到一半離開、那句話還欠著：回來看得到了才講
        .onChange(of: !hidesKneel && scenePhase == .active) { _, isSeen in
            if isSeen {
                desk?.tellEra(rule.phase)
            }
        }
        .modifier(HomeSunupKeep(phase: rule.phase, away: away))
        .modifier(HomePorterPick(isRinging: rule.cheers))
        // 停在同一態就講完了（又蓋一樣、搬走第一樣）：走回去，不用跳的。按開始的在 leftHome
        .onChange(of: mark) { old, new in
            if new.hushes(after: old), !covered {
                desk?.hush()
            }
        }
    }

    private var hidesKneel: Bool {
        TribeSceneRule.hidesKneel(
            away: away,
            covered: covered,
            dialing: dialing,
            inBackground: scenePhase == .background
        )
    }

    /// 待機與休息時太陽與雲的腳
    private func sunFoot(_ sky: CGRect) -> CGFloat {
        HomeSkyline.clockFoot(sky: sky, goal: goalTall)
    }

    private func stage(
        _ proxy: GeometryProxy,
        sky: CGRect,
        horizonY: CGFloat
    ) -> PixelKneelStage {
        let grid = PixelFieldGrid(
            size: proxy.size,
            horizonY: horizonY,
            displayScale: displayScale
        )
        let frame = proxy.frame(in: .global)
        return PixelKneelStage(
            unit: grid.unit,
            cols: grid.cols,
            heightPx: grid.heightPx,
            horizonPx: grid.horizonPx,
            scale: grid.scale,
            left: frame.minX,
            top: frame.minY,
            width: proxy.size.width,
            lines: HomeSkyline.lines(sky: sky, size: proxy.size, displayScale: displayScale)
        )
    }

    /// 剛蓋好第一樣時場景不收點擊（點了開整頁部落），可是不算 locked：要拜、要輕震。
    private func scene(sky: CGRect, horizonY: CGFloat) -> some View {
        let mode = rule
        let run = mode.isRunning ? model.state.focusRun : nil
        // 計時中從這一趟開始那一刻數起，整分鐘那一拍剛好會算到
        let start = Date(timeIntervalSince1970: (run?.startedAt ?? .zero) / Params.msPerSecond)
        let beat = mode.beat(
            running: Tokens.TribePage.dawnBeat,
            resting: Tokens.TribePage.restBeat
        )
        return TimelineView(.periodic(from: start, by: beat)) { _ in
            field(mode, run: run, sky: sky, horizonY: horizonY)
        }
        .allowsHitTesting(mode.takesPlots)
        .contentShape(Rectangle())
        .gesture(
            TapGesture().onEnded { onOpen() },
            including: mode.opensWhole ? .all : .subviews
        )
        .allowsHitTesting(!mode.isRunning)
        .accessibilityHidden(mode.isSilent)
    }

    private func field(
        _ mode: TribeSceneRule,
        run: FocusRun?,
        sky: CGRect,
        horizonY: CGFloat
    ) -> some View {
        let dawn = run.map { HomeTribeDawn(run: $0, isRinging: mode.cheers) }
        let peak = sky.minY + Tokens.PixelHome.arcDrop
        return TribeYard(
            horizonY: horizonY,
            paused: mode.isPaused(away: away, covered: covered),
            presents: !covered,
            dawn: dawn?.share,
            locked: mode.isLocked,
            arc: dawn?.arc(top: peak),
            clockFoot: dawn == nil ? sunFoot(sky) : nil,
            skyFoot: sunFoot(sky),
            // 正在疊房子：還站在講話的地方，手先放下來
            talk: talk.map { isRaising ? .walk : $0.pose },
            sheetOutside: true,
            kneel: desk?.kneel,
            sky: skyPlay(isRunning: dawn != nil, sky: sky),
            watch: desk?.sunup.play?.watch,
            epoch: desk?.epoch.play
        )
        .environment(\.folkCheers, mode.cheers)
        .environment(\.folkPorter, mode.cheers ? desk?.porter : nil)
    }

    /// 天空正在演哪一段。收下之後換頁：太陽從弧線終點升到時間旁邊；按開始：太陽下山再從左邊升起來
    private func skyPlay(isRunning: Bool, sky: CGRect) -> PixelSkyPlay? {
        if isRunning {
            return desk?.sunup.play?.sky(foot: sunFoot(sky))
        }
        guard let turn = desk?.turn else { return nil }
        return .turn(turn.sky(top: sky.minY + Tokens.PixelHome.arcDrop))
    }

    /// 村民現在講的那一句；不用帶路、計時中與鈴響是 nil。收下祭拜與換時代演完才講。
    private var talk: TribeTalk? {
        guard !rule.isRunning, desk?.kneel == nil, desk?.epoch.play == nil else { return nil }
        let god = TribeRule.god(model.state.settings.typeId)
        return desk?.talk(goods: TribeRule.goods(god), isResting: rule.phase == .rest)
    }

    private var isRaising: Bool {
        desk?.isRaising ?? false
    }

    private func horizon(sky: CGRect, size: CGSize) -> CGFloat {
        let fresh = HomeSkyline.horizon(
            sky: sky,
            size: size,
            displayScale: displayScale,
            era: desk?.snapshot?.era ?? .stone
        )
        let dense = PixelFieldLayout.density(displayScale)
        let floor = desk?.floor?.y(
            width: size.width,
            heightPx: PixelFieldLayout.pixels(size.height, scale: dense),
            scale: dense
        )
        return TribeSceneRule.horizon(fresh, floor: floor)
    }
}

/// 首頁地塊的半頁掛在這裡，不掛在場景上：休息到點換成待機時，開著的選單要留著
/// （正蓋到一半不把人趕走）。整頁部落開著時由整頁自己開（TribeYard），樹頁蓋著時不開。
struct HomePlotHost: View {
    var desk: TribeDesk
    var presents: Bool

    var body: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .modifier(TribePlotHost(desk: desk, presents: presents && !desk.tree.isOpen))
            // 字最大到哪跟首頁一樣（HomePage）
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// 疊在場景上的那一句：位置跟場景用同一組格子算，尾巴才指得到村民。換一句時淡一下，減少動態直接換。
struct HomeTalk: View {
    var talk: TribeTalk?
    var size: CGSize
    var horizonY: CGFloat
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let talk, let era = desk?.snapshot?.era {
                PixelTalk(text: talk.text, tip: grid.talkTip(talk.pose, era: era), size: size)
                    .id(talk.text)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : Tokens.Motion.transition, value: talk)
        .allowsHitTesting(false)
    }

    /// 最前面那一排的位置不看排幾排，所以不用給 rows。
    private var grid: PixelFieldGrid {
        PixelFieldGrid(size: size, horizonY: horizonY, displayScale: displayScale)
    }
}
