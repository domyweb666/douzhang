import SwiftUI

/// 待機與休息那頁後面的部落：往外撐掉頁面的內距，上到狀態列後面、下到土層的上緣。
/// 地平線照天空那一塊的框算（HomeSkyline；skyline 換成這一層自己的座標）。部落關掉就只鋪紙。
/// 新手的前兩趟，村民頭上的泡泡疊在場景上（HomeTalk）；收下第一趟要蓋第一樣時，休息那頁也直接點地。
/// 左右滑到一半就先停掉走動（PagerMotion.rest 是空的），停回主畫面再走，滑的時候才不搶畫格。
struct HomeTribeBack: View {
    var skyline: Anchor<CGRect>?
    /// 整頁部落或樹頁蓋在上面：這一個停著，也不開半頁、不收選地模式的點擊
    var covered: Bool
    /// 休息那頁才給：場景只看、不開半頁（蓋東西照舊在整頁部落），點它就開整頁部落。
    /// 讀屏略過這一層，走天空上那一行的按鈕（HomeRest）。新手要蓋第一樣時例外（TribeDesk.asksForPlot）
    var onOpen: (() -> Void)?
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(PagerMotion.self) private var pager: PagerMotion?
    @Environment(\.displayScale) private var displayScale
    @Environment(\.homeGoalTall) private var goalTall

    private var away: Bool {
        guard let pager else { return model.page != .home }
        return pager.rest != .home
    }

    var body: some View {
        if let book, book.isOn {
            if let skyline {
                yard(skyline)
            }
        } else {
            HomePlainBack()
        }
    }

    private func yard(_ skyline: Anchor<CGRect>) -> some View {
        GeometryReader { proxy in
            let horizonY = horizon(sky: proxy[skyline], size: proxy.size)
            ZStack {
                scene(
                    horizonY: horizonY,
                    clockFoot: HomeSkyline.clockFoot(sky: proxy[skyline], goal: goalTall)
                )
                HomeTalk(talk: talk, size: proxy.size, horizonY: horizonY)
            }
            // 停在同一頁就講完了（又蓋一樣、搬走第一樣）：走回去，不用跳的。按開始的在 leftHome
            .onChange(of: talk == nil) { _, isQuiet in
                if isQuiet, !covered {
                    desk?.hush()
                }
            }
        }
        .padding(.horizontal, -Tokens.Layout.screenMargin)
        .ignoresSafeArea(edges: .top)
    }

    /// 休息那頁：第一樣蓋好前後是同一個場景，只換點不點得到，半頁收起來與村民拜的那一下才不會斷。
    /// 剛蓋好時場景不收點擊（點了開整頁部落），可是不算 locked：要拜、要輕震。
    @ViewBuilder
    private func scene(horizonY: CGFloat, clockFoot: CGFloat) -> some View {
        if let onOpen {
            let shut = !(desk?.asksForPlot ?? false)
            field(
                horizonY: horizonY,
                clockFoot: clockFoot,
                locked: shut && desk?.firstBuilt == nil
            )
            .allowsHitTesting(!shut)
            .contentShape(Rectangle())
            .gesture(TapGesture().onEnded { onOpen() }, including: shut ? .all : .subviews)
            .accessibilityHidden(shut)
        } else {
            field(horizonY: horizonY, clockFoot: clockFoot, locked: false)
        }
    }

    private func field(horizonY: CGFloat, clockFoot: CGFloat, locked: Bool) -> some View {
        TribeYard(
            horizonY: horizonY,
            paused: away || covered,
            presents: !covered,
            locked: locked,
            clockFoot: clockFoot,
            talk: talk?.pose,
            sheetOutside: true
        )
    }

    /// 村民現在講的那一句；不用帶路是 nil。
    private var talk: TribeTalk? {
        let god = TribeRule.god(model.state.settings.typeId)
        return desk?.talk(goods: TribeRule.goods(god), isResting: onOpen != nil)
    }

    private func horizon(sky: CGRect, size: CGSize) -> CGFloat {
        HomeSkyline.horizon(
            sky: sky,
            height: size.height,
            ground: PixelFieldLayout.naturalGround(width: size.width, displayScale: displayScale),
            rise: PixelArtScenery.decor(desk?.snapshot?.era ?? .stone).rise
        )
    }
}

/// 首頁地塊的半頁掛在這裡，不掛在場景上：休息到點換成待機時場景會換一個，
/// 開著的選單要留著（正蓋到一半不把人趕走）。整頁部落開著時由整頁自己開（TribeYard），樹頁蓋著時不開。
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
